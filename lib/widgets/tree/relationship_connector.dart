import 'package:flutter/material.dart';
import '../../models/member.dart';
import '../../providers/tree_provider.dart';

enum RelationshipType { child, parent, spouse }

class RelationshipConnector {
  /// Show a radial popup to choose the relationship between two members
  /// [source] is the node being dragged, [target] is the node it was dropped on
  static Future<RelationshipType?> showRelationshipPicker({
    required BuildContext context,
    required Member source,
    required Member target,
    required Offset position,
    TreeProvider? treeProv,
  }) async {
    // Filter out relationships that already exist
    final options = <_RelOption>[];
    final errors = <RelationshipType, String>{};

    // Validate parent option
    final sourceHasFather = source.fatherId != null;
    final sourceHasMother = source.motherId != null;
    if (target.gender == Gender.male && !sourceHasFather ||
        target.gender == Gender.female && !sourceHasMother ||
        target.gender == Gender.other && !sourceHasFather && !sourceHasMother) {
      // Additional validation
      final validationError = treeProv?.validateRelationship(
        sourceId: source.id,
        targetId: target.id,
        relationshipType: 'parent',
      );
      if (validationError == null) {
        options.add(_RelOption(
          type: RelationshipType.parent,
          label: 'Set as Parent',
          subtitle: '${target.fullName} → parent of ${source.fullName}',
          icon: Icons.arrow_upward,
          color: Colors.orange,
        ));
      } else {
        errors[RelationshipType.parent] = validationError;
      }
    }

    // Validate child option
    final targetHasFather = target.fatherId != null;
    final targetHasMother = target.motherId != null;
    if (source.gender == Gender.male && !targetHasFather ||
        source.gender == Gender.female && !targetHasMother ||
        source.gender == Gender.other && !targetHasFather && !targetHasMother) {
      final validationError = treeProv?.validateRelationship(
        sourceId: source.id,
        targetId: target.id,
        relationshipType: 'child',
      );
      if (validationError == null) {
        options.add(_RelOption(
          type: RelationshipType.child,
          label: 'Set as Child',
          subtitle: '${target.fullName} → child of ${source.fullName}',
          icon: Icons.arrow_downward,
          color: Colors.blue,
        ));
      } else {
        errors[RelationshipType.child] = validationError;
      }
    }

    // Validate spouse option
    if (source.spouseId == null && target.spouseId == null) {
      final validationError = treeProv?.validateRelationship(
        sourceId: source.id,
        targetId: target.id,
        relationshipType: 'spouse',
      );
      if (validationError == null) {
        options.add(_RelOption(
          type: RelationshipType.spouse,
          label: 'Set as Spouse',
          subtitle: '${source.fullName} ↔ ${target.fullName}',
          icon: Icons.favorite,
          color: Colors.pink,
        ));
      } else {
        errors[RelationshipType.spouse] = validationError;
      }
    }

    if (options.isEmpty) {
      // Show the first validation error if any, otherwise generic message
      final errorMsg = errors.isNotEmpty
          ? errors.values.first
          : 'No available relationships between ${source.fullName} and ${target.fullName}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return null;
    }

    return showDialog<RelationshipType>(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => _RelationshipPickerDialog(
        source: source,
        target: target,
        options: options,
      ),
    );
  }
}

class _RelOption {
  final RelationshipType type;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;

  _RelOption({
    required this.type,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class _RelationshipPickerDialog extends StatefulWidget {
  final Member source;
  final Member target;
  final List<_RelOption> options;

  const _RelationshipPickerDialog({
    required this.source,
    required this.target,
    required this.options,
  });

  @override
  State<_RelationshipPickerDialog> createState() =>
      _RelationshipPickerDialogState();
}

class _RelationshipPickerDialogState extends State<_RelationshipPickerDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutBack,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.link, size: 22),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Connect Members', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Visual preview of connection
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _MiniMemberChip(member: widget.source),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.sync_alt, color: Colors.grey),
                  ),
                  _MiniMemberChip(member: widget.target),
                ],
              ),
            ),
            // Relationship options
            ...widget.options.map((opt) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: opt.color.withAlpha(20),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(opt.type),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: opt.color.withAlpha(40),
                              child: Icon(opt.icon, color: opt.color, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(opt.label,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: opt.color,
                                      )),
                                  Text(opt.subtitle,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600])),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right, color: opt.color),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(null),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class _MiniMemberChip extends StatelessWidget {
  final Member member;

  const _MiniMemberChip({required this.member});

  @override
  Widget build(BuildContext context) {
    final isMale = member.gender == Gender.male;
    final color = isMale ? Colors.blue : Colors.pink;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isMale ? Icons.person : Icons.person_outline,
              size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            member.firstName,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
