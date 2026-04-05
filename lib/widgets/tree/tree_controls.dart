import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/tree_provider.dart';

class TreeControls extends StatelessWidget {
  final VoidCallback? onCenterFocused;

  const TreeControls({super.key, this.onCenterFocused});

  @override
  Widget build(BuildContext context) {
    return Consumer<TreeProvider>(
      builder: (context, treeProv, _) {
        final focused = treeProv.focusedMember;
        if (focused == null) return const SizedBox.shrink();

        return Card(
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Focused: ${focused.fullName}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    // Ancestor depth
                    _DepthChip(
                      label: 'Ancestors',
                      icon: Icons.arrow_upward,
                      currentDepth: treeProv.ancestorDepth,
                      onChanged: treeProv.setAncestorDepth,
                    ),
                    // Descendant depth
                    _DepthChip(
                      label: 'Descendants',
                      icon: Icons.arrow_downward,
                      currentDepth: treeProv.descendantDepth,
                      onChanged: treeProv.setDescendantDepth,
                    ),
                    // Center button
                    if (onCenterFocused != null)
                      ActionChip(
                        avatar: const Icon(Icons.center_focus_strong, size: 18),
                        label: const Text('Center'),
                        onPressed: onCenterFocused,
                      ),
                    // Clear focus
                    ActionChip(
                      avatar: const Icon(Icons.clear, size: 18),
                      label: const Text('Show All'),
                      onPressed: () => treeProv.setFocusedMember(null),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DepthChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final int currentDepth;
  final ValueChanged<int> onChanged;

  const _DepthChip({
    required this.label,
    required this.icon,
    required this.currentDepth,
    required this.onChanged,
  });

  String _depthLabel(int depth) {
    if (depth == -1) return '∞';
    if (depth == 0) return 'None';
    return '$depth';
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      child: Chip(
        avatar: Icon(icon, size: 18),
        label: Text('$label: ${_depthLabel(currentDepth)}'),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 0, child: Text('None')),
        const PopupMenuItem(value: 1, child: Text('1 level (Parents/Children)')),
        const PopupMenuItem(
            value: 2, child: Text('2 levels (Grandparents/Grandchildren)')),
        const PopupMenuItem(value: 3, child: Text('3 levels')),
        const PopupMenuItem(value: 5, child: Text('5 levels')),
        const PopupMenuItem(value: -1, child: Text('Unlimited (∞)')),
      ],
      onSelected: onChanged,
    );
  }
}
