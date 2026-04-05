import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../models/member.dart';
import '../../providers/tree_provider.dart';
import '../../providers/auth_provider.dart';
import 'tree_layout_engine.dart';
import 'member_node.dart';
import 'tree_controls.dart';
import 'relationship_connector.dart';
import 'node_context_menu.dart';

class TreeCanvas extends StatefulWidget {
  const TreeCanvas({super.key});

  @override
  State<TreeCanvas> createState() => _TreeCanvasState();
}

class _TreeCanvasState extends State<TreeCanvas> with TickerProviderStateMixin {
  final TransformationController _transformController =
      TransformationController();

  // Drag state
  String? _draggingMemberId;
  Offset? _dragStartCanvasPos; // original position of dragged node
  String? _dragTargetMemberId; // node currently hovered during drag
  Offset? _dragLineStart; // for the connecting line while dragging
  Offset? _dragLineEnd;
  bool _isDragging = false;

  // Used to suppress InteractiveViewer panning while node is being dragged
  bool _blockViewerGestures = false;

  // Delete confirmation
  late AnimationController _deleteAnimController;
  late Animation<double> _deleteAnimation;
  String? _deletingMemberId;

  @override
  void initState() {
    super.initState();
    _deleteAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _deleteAnimation = CurvedAnimation(
      parent: _deleteAnimController,
      curve: Curves.easeInBack,
    );
  }

  @override
  void dispose() {
    _transformController.dispose();
    _deleteAnimController.dispose();
    super.dispose();
  }

  void _centerOnFocusedMember(Map<String, NodePosition> positions,
      String? focusedId, BoxConstraints constraints) {
    if (focusedId == null || !positions.containsKey(focusedId)) return;

    final pos = positions[focusedId]!;
    final viewCenter = Offset(
      constraints.maxWidth / 2,
      constraints.maxHeight / 2,
    );
    final nodeCenter = Offset(
      pos.x + MemberNode.width / 2,
      pos.y + MemberNode.height / 2,
    );

    final matrix = Matrix4.identity()
      ..setTranslationRaw(
        viewCenter.dx - nodeCenter.dx,
        viewCenter.dy - nodeCenter.dy,
        0,
      );

    _transformController.value = matrix;
  }

  /// Convert a global screen position to canvas coordinates
  Offset _globalToCanvas(Offset global) {
    final matrix = _transformController.value.clone()..invert();
    final canvasPoint = MatrixUtils.transformPoint(matrix, global);
    return canvasPoint;
  }

  /// Calculate proximity between drag point and nearest node
  double _distanceToNode(Offset canvasPos, NodePosition nodePos) {
    const canvasOffset = Offset(2000, 2000);
    final nodeCenter = Offset(
      nodePos.x + canvasOffset.dx + MemberNode.width / 2,
      nodePos.y + canvasOffset.dy + MemberNode.height / 2,
    );
    return (canvasPos - nodeCenter).distance;
  }

  void _onNodeDragStart(String memberId, DragStartDetails details,
      Map<String, NodePosition> positions) {
    final pos = positions[memberId];
    if (pos == null) return;

    const canvasOffset = Offset(2000, 2000);
    setState(() {
      _isDragging = true;
      _draggingMemberId = memberId;
      _blockViewerGestures = true;
      _dragStartCanvasPos = Offset(
        pos.x + canvasOffset.dx + MemberNode.width / 2,
        pos.y + canvasOffset.dy + MemberNode.height / 2,
      );
      _dragLineStart = _dragStartCanvasPos;
      _dragLineEnd = _dragStartCanvasPos;
    });
  }

  void _onNodeDragUpdate(String memberId, DragUpdateDetails details,
      Map<String, NodePosition> positions) {
    if (_draggingMemberId != memberId) return;

    final canvasPos = _globalToCanvas(details.globalPosition);

    // Find closest node (not self)
    String? closest;
    double closestDist = double.infinity;
    for (final entry in positions.entries) {
      if (entry.key == memberId) continue;
      final dist = _distanceToNode(canvasPos, entry.value);
      if (dist < closestDist) {
        closestDist = dist;
        closest = entry.key;
      }
    }

    setState(() {
      _dragLineEnd = canvasPos;
      _dragTargetMemberId = closestDist < 120 ? closest : null;
    });
  }

  void _onNodeDragEnd(String memberId, DragEndDetails details,
      Map<String, NodePosition> positions) {
    final targetId = _dragTargetMemberId;

    setState(() {
      _isDragging = false;
      _draggingMemberId = null;
      _dragLineStart = null;
      _dragLineEnd = null;
      _dragTargetMemberId = null;
      _blockViewerGestures = false;
    });

    if (targetId != null && targetId != memberId) {
      _showRelationshipPicker(memberId, targetId, positions);
    }
  }

  Future<void> _showRelationshipPicker(String sourceId, String targetId,
      Map<String, NodePosition> positions) async {
    final treeProv = context.read<TreeProvider>();
    final source = treeProv.getMember(sourceId);
    final target = treeProv.getMember(targetId);
    if (source == null || target == null) return;

    final result = await RelationshipConnector.showRelationshipPicker(
      context: context,
      source: source,
      target: target,
      position: Offset.zero,
      treeProv: treeProv,
    );

    if (result == null || !mounted) return;

    switch (result) {
      case RelationshipType.child:
        // target becomes child of source
        _linkAsChild(treeProv, parentId: sourceId, childId: targetId);
        break;
      case RelationshipType.parent:
        // target becomes parent of source
        _linkAsChild(treeProv, parentId: targetId, childId: sourceId);
        break;
      case RelationshipType.spouse:
        _linkAsSpouse(treeProv, sourceId, targetId);
        break;
    }
  }

  void _linkAsChild(TreeProvider treeProv,
      {required String parentId, required String childId}) {
    final parent = treeProv.getMember(parentId);
    final child = treeProv.getMember(childId);
    if (parent == null || child == null) return;

    if (parent.gender == Gender.male) {
      child.fatherId = parentId;
    } else {
      child.motherId = parentId;
    }

    if (!parent.childrenIds.contains(childId)) {
      parent.childrenIds.add(childId);
    }

    // If parent has spouse, also set as parent
    if (parent.spouseId != null) {
      final spouse = treeProv.getMember(parent.spouseId!);
      if (spouse != null) {
        if (spouse.gender == Gender.male) {
          child.fatherId = spouse.id;
        } else {
          child.motherId = spouse.id;
        }
        if (!spouse.childrenIds.contains(childId)) {
          spouse.childrenIds.add(childId);
        }
      }
    }

    treeProv.updateMember(child);
    treeProv.updateMember(parent);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${child.firstName} linked as child of ${parent.firstName}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _linkAsSpouse(TreeProvider treeProv, String id1, String id2) {
    final m1 = treeProv.getMember(id1);
    final m2 = treeProv.getMember(id2);
    if (m1 == null || m2 == null) return;

    m1.spouseId = id2;
    m2.spouseId = id1;
    treeProv.updateMember(m1);
    treeProv.updateMember(m2);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${m1.firstName} and ${m2.firstName} linked as spouses'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleContextMenu(String action, String memberId) {
    final treeProv = context.read<TreeProvider>();

    switch (action) {
      case 'focus':
        treeProv.setFocusedMember(memberId);
        break;
      case 'details':
        context.go('/tree/member/$memberId');
        break;
      case 'add_child':
        context.go('/tree/add-member?parentId=$memberId&relationship=child');
        break;
      case 'add_parent':
        context.go('/tree/add-member?parentId=$memberId&relationship=parent');
        break;
      case 'add_spouse':
        context.go('/tree/add-member?parentId=$memberId&relationship=spouse');
        break;
      case 'delete':
        _confirmDelete(memberId);
        break;
    }
  }

  Future<void> _confirmDelete(String memberId) async {
    final treeProv = context.read<TreeProvider>();
    final member = treeProv.getMember(memberId);
    if (member == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.warning_amber_rounded,
            color: Colors.red, size: 40),
        title: const Text('Remove from Tree?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Remove ${member.fullName} from the family tree?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Connections to parents, children, and spouse will be broken.',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _deletingMemberId = memberId);
      _deleteAnimController.forward(from: 0).then((_) {
        treeProv.removeMember(memberId);
        if (mounted) setState(() => _deletingMemberId = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TreeProvider>(
      builder: (context, treeProv, _) {
        if (treeProv.currentTree == null) {
          return const Center(
            child: Text('No tree selected. Go back and select or create one.'),
          );
        }

        final visibleMembers = treeProv.getVisibleMembers();
        if (visibleMembers.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_tree_outlined,
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                const Text('No members yet'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => context.go('/tree/add-member'),
                  icon: const Icon(Icons.person_add),
                  label: const Text('Add First Member'),
                ),
              ],
            ),
          );
        }

        final engine = TreeLayoutEngine(treeProv);
        final positions = engine.computeLayout(visibleMembers);

        final auth = context.read<AuthProvider>();
        final canEdit = auth.currentUser != null;

        return LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                // Main interactive tree area
                IgnorePointer(
                  ignoring: _blockViewerGestures,
                  child: InteractiveViewer(
                    transformationController: _transformController,
                    constrained: false,
                    boundaryMargin: const EdgeInsets.all(1000),
                    minScale: 0.2,
                    maxScale: 3.0,
                    child: SizedBox(
                      width: 4000,
                      height: 4000,
                      child: Stack(
                        children: [
                          // Connection lines
                          CustomPaint(
                            size: const Size(4000, 4000),
                            painter: _TreeConnectionPainter(
                              positions: positions,
                              members: {
                                for (final m in visibleMembers) m.id: m
                              },
                              offset: const Offset(2000, 2000),
                              dragLineStart: _dragLineStart,
                              dragLineEnd: _dragLineEnd,
                              isDragging: _isDragging,
                              hasTarget: _dragTargetMemberId != null,
                            ),
                          ),
                          // Member nodes
                          ...positions.entries.map((entry) {
                            final member = treeProv.getMember(entry.key);
                            if (member == null) return const SizedBox.shrink();

                            final isDeleting =
                                _deletingMemberId == member.id;
                            final isFocused =
                                member.id == treeProv.focusedMemberId;

                            Widget node = MemberNode(
                              member: member,
                              isFocused: isFocused,
                              isClaimed: member.isClaimed,
                              isDragTarget:
                                  _dragTargetMemberId == member.id,
                              isBeingDragged:
                                  _draggingMemberId == member.id,
                              onTap: () {
                                treeProv.setFocusedMember(member.id);
                              },
                              onDoubleTap: () {
                                context.go('/tree/member/${member.id}');
                              },
                              onLongPress: canEdit
                                  ? () async {
                                      // Get global position for the menu
                                      final nodeCanvasPos = Offset(
                                        entry.value.x + 2000 +
                                            MemberNode.width / 2,
                                        entry.value.y + 2000 +
                                            MemberNode.height / 2,
                                      );
                                      final globalPos =
                                          MatrixUtils.transformPoint(
                                        _transformController.value,
                                        nodeCanvasPos,
                                      );

                                      final action =
                                          await NodeContextMenu.show(
                                        context: context,
                                        member: member,
                                        globalPosition: globalPos,
                                        canEdit: canEdit,
                                      );

                                      if (action != null && mounted) {
                                        _handleContextMenu(
                                            action, member.id);
                                      }
                                    }
                                  : null,
                              onDragStart: canEdit
                                  ? (details) => _onNodeDragStart(
                                      member.id, details, positions)
                                  : null,
                              onDragUpdate: canEdit
                                  ? (details) => _onNodeDragUpdate(
                                      member.id, details, positions)
                                  : null,
                              onDragEnd: canEdit
                                  ? (details) => _onNodeDragEnd(
                                      member.id, details, positions)
                                  : null,
                            );

                            // Delete animation
                            if (isDeleting) {
                              node = AnimatedBuilder(
                                animation: _deleteAnimation,
                                builder: (context, child) {
                                  return Opacity(
                                    opacity: 1.0 - _deleteAnimation.value,
                                    child: Transform.scale(
                                      scale: 1.0 -
                                          _deleteAnimation.value * 0.5,
                                      child: child,
                                    ),
                                  );
                                },
                                child: node,
                              );
                            }

                            // Add delete button on focused node
                            if (isFocused && canEdit && !isDeleting) {
                              node = Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  node,
                                  Positioned(
                                    top: -12,
                                    right: -12,
                                    child: Material(
                                      color: Colors.red,
                                      shape: const CircleBorder(),
                                      elevation: 4,
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () =>
                                            _confirmDelete(member.id),
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(Icons.close,
                                              size: 16,
                                              color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }

                            return Positioned(
                              left: entry.value.x + 2000,
                              top: entry.value.y + 2000,
                              child: node,
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),

                // Drag instruction hint
                if (_isDragging)
                  Positioned(
                    top: 16,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: AnimatedOpacity(
                        opacity: _isDragging ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: _dragTargetMemberId != null
                                ? Colors.amber.shade100
                                : Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(40),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Text(
                            _dragTargetMemberId != null
                                ? 'Release to connect!'
                                : 'Drag to another member to connect',
                            style: TextStyle(
                              color: _dragTargetMemberId != null
                                  ? Colors.amber.shade900
                                  : Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Depth controls overlay
                if (!_isDragging)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: TreeControls(
                      onCenterFocused: () => _centerOnFocusedMember(
                          positions, treeProv.focusedMemberId, constraints),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TreeConnectionPainter extends CustomPainter {
  final Map<String, NodePosition> positions;
  final Map<String, Member> members;
  final Offset offset;
  final Offset? dragLineStart;
  final Offset? dragLineEnd;
  final bool isDragging;
  final bool hasTarget;

  _TreeConnectionPainter({
    required this.positions,
    required this.members,
    required this.offset,
    this.dragLineStart,
    this.dragLineEnd,
    this.isDragging = false,
    this.hasTarget = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final spousePaint = Paint()
      ..color = Colors.pink.shade300
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final drawn = <String>{};

    for (final entry in positions.entries) {
      final member = members[entry.key];
      if (member == null) continue;

      final myPos = entry.value;
      final myCenter = Offset(
        myPos.x + offset.dx + MemberNode.width / 2,
        myPos.y + offset.dy + MemberNode.height,
      );
      final myTop = Offset(
        myPos.x + offset.dx + MemberNode.width / 2,
        myPos.y + offset.dy,
      );

      // Draw spouse connection
      if (member.spouseId != null &&
          positions.containsKey(member.spouseId) &&
          !drawn.contains('${member.id}-${member.spouseId}-spouse') &&
          !drawn.contains('${member.spouseId}-${member.id}-spouse')) {
        final spousePos = positions[member.spouseId]!;
        final spouseLeft = Offset(
          spousePos.x + offset.dx,
          spousePos.y + offset.dy + MemberNode.height / 2,
        );
        final myRight = Offset(
          myPos.x + offset.dx + MemberNode.width,
          myPos.y + offset.dy + MemberNode.height / 2,
        );

        canvas.drawLine(myRight, spouseLeft, spousePaint);
        drawn.add('${member.id}-${member.spouseId}-spouse');
      }

      // Draw parent-child connections
      for (final childId in member.childrenIds) {
        if (!positions.containsKey(childId)) continue;
        final key = '${member.id}-$childId';
        if (drawn.contains(key)) continue;

        final childPos = positions[childId]!;
        final childTop = Offset(
          childPos.x + offset.dx + MemberNode.width / 2,
          childPos.y + offset.dy,
        );

        final midY = (myCenter.dy + childTop.dy) / 2;
        final path = Path()
          ..moveTo(myCenter.dx, myCenter.dy)
          ..lineTo(myCenter.dx, midY)
          ..lineTo(childTop.dx, midY)
          ..lineTo(childTop.dx, childTop.dy);

        canvas.drawPath(path, paint);
        drawn.add(key);
      }

      // Parent connections
      if (member.fatherId != null &&
          positions.containsKey(member.fatherId) &&
          !drawn.contains('${member.fatherId}-${member.id}')) {
        final fatherPos = positions[member.fatherId]!;
        final fatherBottom = Offset(
          fatherPos.x + offset.dx + MemberNode.width / 2,
          fatherPos.y + offset.dy + MemberNode.height,
        );
        final midY = (fatherBottom.dy + myTop.dy) / 2;
        final path = Path()
          ..moveTo(fatherBottom.dx, fatherBottom.dy)
          ..lineTo(fatherBottom.dx, midY)
          ..lineTo(myTop.dx, midY)
          ..lineTo(myTop.dx, myTop.dy);

        canvas.drawPath(path, paint);
        drawn.add('${member.fatherId}-${member.id}');
      }

      if (member.motherId != null &&
          positions.containsKey(member.motherId) &&
          !drawn.contains('${member.motherId}-${member.id}')) {
        final motherPos = positions[member.motherId]!;
        final motherBottom = Offset(
          motherPos.x + offset.dx + MemberNode.width / 2,
          motherPos.y + offset.dy + MemberNode.height,
        );
        final midY = (motherBottom.dy + myTop.dy) / 2;
        final path = Path()
          ..moveTo(motherBottom.dx, motherBottom.dy)
          ..lineTo(motherBottom.dx, midY)
          ..lineTo(myTop.dx, midY)
          ..lineTo(myTop.dx, myTop.dy);

        canvas.drawPath(path, paint);
        drawn.add('${member.motherId}-${member.id}');
      }
    }

    // Draw drag connection line
    if (isDragging && dragLineStart != null && dragLineEnd != null) {
      final dragPaint = Paint()
        ..color = hasTarget ? Colors.amber : Colors.green.shade400
        ..strokeWidth = hasTarget ? 3 : 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      if (hasTarget) {
        // Draw dashed-like effect with dots
        final path = Path()
          ..moveTo(dragLineStart!.dx, dragLineStart!.dy)
          ..lineTo(dragLineEnd!.dx, dragLineEnd!.dy);

        // Solid line with glow
        canvas.drawPath(path, dragPaint);

        // Glow effect
        final glowPaint = Paint()
          ..color = Colors.amber.withAlpha(60)
          ..strokeWidth = 8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawPath(path, glowPaint);
      } else {
        // Dashed line
        _drawDashedLine(
            canvas, dragLineStart!, dragLineEnd!, dragPaint, 8, 5);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint,
      double dashLength, double gapLength) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance == 0) return;

    final unitDx = dx / distance;
    final unitDy = dy / distance;

    var drawn = 0.0;
    var drawing = true;
    while (drawn < distance) {
      final segLen =
          drawing ? dashLength : gapLength;
      final remaining = distance - drawn;
      final len = math.min(segLen, remaining);

      if (drawing) {
        canvas.drawLine(
          Offset(start.dx + unitDx * drawn, start.dy + unitDy * drawn),
          Offset(
              start.dx + unitDx * (drawn + len),
              start.dy + unitDy * (drawn + len)),
          paint,
        );
      }

      drawn += len;
      drawing = !drawing;
    }
  }

  @override
  bool shouldRepaint(covariant _TreeConnectionPainter oldDelegate) => true;
}
