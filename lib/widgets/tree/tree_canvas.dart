import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../models/member.dart';
import '../../providers/tree_provider.dart';
import 'tree_layout_engine.dart';
import 'member_node.dart';
import 'tree_controls.dart';

class TreeCanvas extends StatefulWidget {
  const TreeCanvas({super.key});

  @override
  State<TreeCanvas> createState() => _TreeCanvasState();
}

class _TreeCanvasState extends State<TreeCanvas> {
  final TransformationController _transformController =
      TransformationController();

  @override
  void dispose() {
    _transformController.dispose();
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

        return LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                InteractiveViewer(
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
                          ),
                        ),
                        // Member nodes
                        ...positions.entries.map((entry) {
                          final member = treeProv.getMember(entry.key);
                          if (member == null) return const SizedBox.shrink();

                          return Positioned(
                            left: entry.value.x + 2000,
                            top: entry.value.y + 2000,
                            child: MemberNode(
                              member: member,
                              isFocused:
                                  member.id == treeProv.focusedMemberId,
                              isClaimed: member.isClaimed,
                              onTap: () {
                                treeProv.setFocusedMember(member.id);
                              },
                              onDoubleTap: () {
                                context.go('/tree/member/${member.id}');
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                // Depth controls overlay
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

  _TreeConnectionPainter({
    required this.positions,
    required this.members,
    required this.offset,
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

        // Draw heart-like connector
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

        // Draw an L-shaped connector
        final midY = (myCenter.dy + childTop.dy) / 2;
        final path = Path()
          ..moveTo(myCenter.dx, myCenter.dy)
          ..lineTo(myCenter.dx, midY)
          ..lineTo(childTop.dx, midY)
          ..lineTo(childTop.dx, childTop.dy);

        canvas.drawPath(path, paint);
        drawn.add(key);
      }

      // If this member has parents, draw connection from parent to this node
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
  }

  @override
  bool shouldRepaint(covariant _TreeConnectionPainter oldDelegate) => true;
}
