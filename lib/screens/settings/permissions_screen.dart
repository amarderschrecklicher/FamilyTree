import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/permission.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tree_provider.dart';
import '../../widgets/common/app_drawer.dart';

class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final treeProv = context.watch<TreeProvider>();
    final auth = context.watch<AuthProvider>();
    final tree = treeProv.currentTree;

    if (tree == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Permissions')),
        body: const Center(child: Text('No tree selected')),
      );
    }

    final isOwner = tree.ownerId == auth.currentUser?.id;
    final permissions = treeProv.getPermissionsForTree(tree.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions & Access'),
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tree info card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tree.name,
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          'Owner: ${isOwner ? "You" : tree.ownerId}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        Text(
                          '${tree.memberIds.length} members',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Permission info
                Card(
                  color: Colors.blue.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline,
                                color: Colors.blue.shade700),
                            const SizedBox(width: 8),
                            Text('Permission Levels',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _PermissionInfoRow(
                          'Viewer',
                          'Can view the tree but not make edits',
                        ),
                        _PermissionInfoRow(
                          'Editor',
                          'Can edit within their allowed level range',
                        ),
                        _PermissionInfoRow(
                          'Admin',
                          'Can edit anything and manage permissions',
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Default: 1 level up, unlimited levels down from the anchor member.',
                          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Current permissions
                Text('Current Permissions',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),

                if (permissions.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('No permissions set yet')),
                    ),
                  )
                else
                  ...permissions.map((perm) => Card(
                        child: ListTile(
                          leading: Icon(_roleIcon(perm.role)),
                          title: Text('User: ${perm.userId.substring(0, 8)}...'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Role: ${perm.role.name.toUpperCase()}'),
                              Text(
                                'Edit: ${_levelLabel(perm.editLevelsUp)} up, ${_levelLabel(perm.editLevelsDown)} down',
                                style: const TextStyle(fontSize: 12),
                              ),
                              if (perm.anchorMemberId != null)
                                Text(
                                  'Anchor: ${treeProv.getMember(perm.anchorMemberId!)?.fullName ?? 'Unknown'}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                            ],
                          ),
                          trailing: isOwner
                              ? PopupMenuButton<String>(
                                  onSelected: (value) {
                                    switch (value) {
                                      case 'edit':
                                        _showEditPermissionDialog(
                                            context, perm, treeProv);
                                        break;
                                      case 'remove':
                                        treeProv
                                            .removePermission(perm.id);
                                        break;
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'remove',
                                      child: Text('Remove',
                                          style:
                                              TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                      )),

                if (isOwner) ...[
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () =>
                        _showAddPermissionDialog(context, treeProv, auth),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Add Permission'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _roleIcon(PermissionRole role) {
    switch (role) {
      case PermissionRole.viewer:
        return Icons.visibility;
      case PermissionRole.editor:
        return Icons.edit;
      case PermissionRole.admin:
        return Icons.admin_panel_settings;
    }
  }

  String _levelLabel(int level) {
    if (level == -1) return '∞';
    if (level == 0) return 'none';
    return '$level';
  }

  void _showAddPermissionDialog(
      BuildContext context, TreeProvider treeProv, AuthProvider auth) {
    final userIdCtrl = TextEditingController();
    var role = PermissionRole.editor;
    var levelsUp = 1;
    var levelsDown = -1;
    String? anchorMemberId;
    final members = treeProv.allMembers;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Permission'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: userIdCtrl,
                  decoration: const InputDecoration(
                    labelText: 'User Email or ID',
                    hintText: 'Enter the user email',
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Role:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                ...PermissionRole.values.map((r) {
                  return ListTile(
                    title: Text(r.name[0].toUpperCase() + r.name.substring(1)),
                    leading: Radio<PermissionRole>(
                      value: r,
                      groupValue: role,
                      onChanged: (v) => setDialogState(() => role = v!),
                    ),
                    dense: true,
                    onTap: () => setDialogState(() => role = r),
                  );
                }),
                const SizedBox(height: 8),
                const Text('Edit Levels Up:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                DropdownButton<int>(
                  value: levelsUp,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('None')),
                    DropdownMenuItem(value: 1, child: Text('1 level')),
                    DropdownMenuItem(value: 2, child: Text('2 levels')),
                    DropdownMenuItem(value: 3, child: Text('3 levels')),
                    DropdownMenuItem(value: -1, child: Text('Unlimited')),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => levelsUp = v!),
                ),
                const SizedBox(height: 8),
                const Text('Edit Levels Down:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                DropdownButton<int>(
                  value: levelsDown,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('None')),
                    DropdownMenuItem(value: 1, child: Text('1 level')),
                    DropdownMenuItem(value: 2, child: Text('2 levels')),
                    DropdownMenuItem(value: 3, child: Text('3 levels')),
                    DropdownMenuItem(value: -1, child: Text('Unlimited')),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => levelsDown = v!),
                ),
                const SizedBox(height: 8),
                const Text('Anchor Member:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                DropdownButton<String?>(
                  value: anchorMemberId,
                  isExpanded: true,
                  hint: const Text('Select anchor member'),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('None (full tree)')),
                    ...members.map((m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(m.fullName),
                        )),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => anchorMemberId = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (userIdCtrl.text.trim().isEmpty) return;
                treeProv.addPermission(
                  treeId: treeProv.currentTree!.id,
                  userId: userIdCtrl.text.trim(),
                  role: role,
                  editLevelsUp: levelsUp,
                  editLevelsDown: levelsDown,
                  anchorMemberId: anchorMemberId,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditPermissionDialog(
      BuildContext context, TreePermission perm, TreeProvider treeProv) {
    var role = perm.role;
    var levelsUp = perm.editLevelsUp;
    var levelsDown = perm.editLevelsDown;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Permission'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Role:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              ...PermissionRole.values.map((r) {
                return ListTile(
                  title: Text(r.name[0].toUpperCase() + r.name.substring(1)),
                  leading: Radio<PermissionRole>(
                    value: r,
                    groupValue: role,
                    onChanged: (v) => setDialogState(() => role = v!),
                  ),
                  dense: true,
                  onTap: () => setDialogState(() => role = r),
                );
              }),
              const SizedBox(height: 8),
              const Text('Edit Levels Up:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              DropdownButton<int>(
                value: levelsUp,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('None')),
                  DropdownMenuItem(value: 1, child: Text('1 level')),
                  DropdownMenuItem(value: 2, child: Text('2 levels')),
                  DropdownMenuItem(value: 3, child: Text('3 levels')),
                  DropdownMenuItem(value: -1, child: Text('Unlimited')),
                ],
                onChanged: (v) =>
                    setDialogState(() => levelsUp = v!),
              ),
              const SizedBox(height: 8),
              const Text('Edit Levels Down:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              DropdownButton<int>(
                value: levelsDown,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 0, child: Text('None')),
                  DropdownMenuItem(value: 1, child: Text('1 level')),
                  DropdownMenuItem(value: 2, child: Text('2 levels')),
                  DropdownMenuItem(value: 3, child: Text('3 levels')),
                  DropdownMenuItem(value: -1, child: Text('Unlimited')),
                ],
                onChanged: (v) =>
                    setDialogState(() => levelsDown = v!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                perm.role = role;
                perm.editLevelsUp = levelsUp;
                perm.editLevelsDown = levelsDown;
                treeProv.updatePermission(perm);
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionInfoRow extends StatelessWidget {
  final String title;
  final String description;

  const _PermissionInfoRow(this.title, this.description);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          Expanded(
            child: Text(description, style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
