import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/tree_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/tree/tree_canvas.dart';

class TreeViewScreen extends StatelessWidget {
  const TreeViewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final treeProv = context.watch<TreeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(treeProv.currentTree?.name ?? 'Family Tree'),
        actions: [
          if (treeProv.focusedMember != null) ...[
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'Member Details',
              onPressed: () {
                context.go('/tree/member/${treeProv.focusedMemberId}');
              },
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.person_add),
              tooltip: 'Add Relative',
              onSelected: (value) {
                context.go(
                  '/tree/add-member?parentId=${treeProv.focusedMemberId}&relationship=$value',
                );
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'child',
                  child: ListTile(
                    leading: Icon(Icons.arrow_downward),
                    title: Text('Add Child'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem(
                  value: 'parent',
                  child: ListTile(
                    leading: Icon(Icons.arrow_upward),
                    title: Text('Add Parent'),
                    dense: true,
                  ),
                ),
                const PopupMenuItem(
                  value: 'spouse',
                  child: ListTile(
                    leading: Icon(Icons.favorite),
                    title: Text('Add Spouse'),
                    dense: true,
                  ),
                ),
              ],
            ),
          ],
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'photos':
                  context.go('/photos');
                  break;
                case 'permissions':
                  context.go('/permissions');
                  break;
                case 'add_first':
                  context.go('/tree/add-member');
                  break;
              }
            },
            itemBuilder: (context) => [
              if (treeProv.allMembers.isEmpty)
                const PopupMenuItem(
                  value: 'add_first',
                  child: Text('Add First Member'),
                ),
              const PopupMenuItem(
                value: 'photos',
                child: Text('Photo Gallery'),
              ),
              const PopupMenuItem(
                value: 'permissions',
                child: Text('Manage Permissions'),
              ),
            ],
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: const TreeCanvas(),
      floatingActionButton: treeProv.allMembers.isNotEmpty
          ? FloatingActionButton(
              onPressed: () {
                if (treeProv.focusedMemberId != null) {
                  context.go(
                    '/tree/add-member?parentId=${treeProv.focusedMemberId}&relationship=child',
                  );
                } else {
                  context.go('/tree/add-member');
                }
              },
              tooltip: 'Add Member',
              child: const Icon(Icons.person_add),
            )
          : null,
    );
  }
}
