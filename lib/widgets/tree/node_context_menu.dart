import 'package:flutter/material.dart';
import '../../models/member.dart';

class NodeContextMenu {
  /// Show a context menu anchored near the node with actions like delete, edit, etc.
  static Future<String?> show({
    required BuildContext context,
    required Member member,
    required Offset globalPosition,
    bool canEdit = true,
  }) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    return showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        overlay.size.width - globalPosition.dx,
        overlay.size.height - globalPosition.dy,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 8,
      items: [
        PopupMenuItem(
          value: 'focus',
          child: _MenuRow(
            icon: Icons.center_focus_strong,
            label: 'Focus on ${member.firstName}',
            color: Colors.blue,
          ),
        ),
        PopupMenuItem(
          value: 'details',
          child: _MenuRow(
            icon: Icons.info_outline,
            label: 'View Details',
            color: Colors.teal,
          ),
        ),
        if (canEdit) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'add_child',
            child: _MenuRow(
              icon: Icons.arrow_downward,
              label: 'Add Child',
              color: Colors.green,
            ),
          ),
          PopupMenuItem(
            value: 'add_parent',
            child: _MenuRow(
              icon: Icons.arrow_upward,
              label: 'Add Parent',
              color: Colors.orange,
            ),
          ),
          if (member.spouseId == null)
            PopupMenuItem(
              value: 'add_spouse',
              child: _MenuRow(
                icon: Icons.favorite,
                label: 'Add Spouse',
                color: Colors.pink,
              ),
            ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'delete',
            child: _MenuRow(
              icon: Icons.delete_outline,
              label: 'Remove from Tree',
              color: Colors.red,
            ),
          ),
        ],
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label),
      ],
    );
  }
}
