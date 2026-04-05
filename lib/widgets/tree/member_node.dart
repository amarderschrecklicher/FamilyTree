import 'package:flutter/material.dart';
import '../../models/member.dart';

class MemberNode extends StatefulWidget {
  final Member member;
  final bool isFocused;
  final bool isClaimed;
  final bool isDragTarget;
  final bool isBeingDragged;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;
  final Function(DragStartDetails)? onDragStart;
  final Function(DragUpdateDetails)? onDragUpdate;
  final Function(DragEndDetails)? onDragEnd;

  static const double width = 160;
  static const double height = 90;

  const MemberNode({
    super.key,
    required this.member,
    this.isFocused = false,
    this.isClaimed = false,
    this.isDragTarget = false,
    this.isBeingDragged = false,
    required this.onTap,
    this.onDoubleTap,
    this.onLongPress,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
  });

  @override
  State<MemberNode> createState() => _MemberNodeState();
}

class _MemberNodeState extends State<MemberNode>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(MemberNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isDragTarget && !oldWidget.isDragTarget) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isDragTarget && oldWidget.isDragTarget) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMale = widget.member.gender == Gender.male;
    final baseColor = isMale
        ? const Color(0xFF42A5F5)
        : const Color(0xFFEF5350);

    final borderColor = widget.isDragTarget
        ? Colors.amber
        : widget.isFocused
            ? theme.colorScheme.primary
            : Colors.white.withAlpha(80);
    final borderWidth = widget.isDragTarget
        ? 3.5
        : widget.isFocused
            ? 3.0
            : 1.5;

    Widget nodeContent = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: MemberNode.width,
      height: MemberNode.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseColor.withAlpha(widget.isBeingDragged ? 180 : 230),
            baseColor.withAlpha(widget.isBeingDragged ? 140 : 180),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: widget.isDragTarget
                ? Colors.amber.withAlpha(120)
                : widget.isBeingDragged
                    ? theme.colorScheme.primary.withAlpha(150)
                    : widget.isFocused
                        ? theme.colorScheme.primary.withAlpha(100)
                        : Colors.black26,
            blurRadius: widget.isBeingDragged ? 16 : widget.isFocused ? 12 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isMale ? Icons.person : Icons.person_outline,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    widget.member.fullName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            if (widget.member.dateOfBirth != null) ...[
              const SizedBox(height: 4),
              Text(
                '${widget.member.dateOfBirth!.year}${widget.member.dateOfDeath != null ? ' - ${widget.member.dateOfDeath!.year}' : ''}',
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontSize: 11,
                ),
              ),
            ],
            if (widget.isClaimed) ...[
              const SizedBox(height: 2),
              Icon(
                Icons.verified,
                color: Colors.white.withAlpha(220),
                size: 14,
              ),
            ],
          ],
        ),
      ),
    );

    // Wrap with pulse animation when this is a drag target
    if (widget.isDragTarget) {
      nodeContent = AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: child,
          );
        },
        child: nodeContent,
      );
    }

    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap,
      onLongPress: widget.onLongPress,
      onPanStart: widget.onDragStart,
      onPanUpdate: widget.onDragUpdate,
      onPanEnd: widget.onDragEnd,
      child: nodeContent,
    );
  }
}
