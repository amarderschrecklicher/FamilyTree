import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tree_provider.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/responsive_layout.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final treeProv = context.watch<TreeProvider>();
    final user = auth.currentUser;
    final trees = user != null ? treeProv.getTreesForUser(user.id) : [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Tree'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => context.go('/profile'),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Welcome card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, ${user?.displayName ?? 'Guest'}!',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Manage your family trees and connect with relatives.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Quick actions
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ActionCard(
                      icon: Icons.add_circle_outline,
                      label: 'New Tree',
                      onTap: () => _showCreateTreeDialog(context),
                    ),
                    _ActionCard(
                      icon: Icons.account_tree,
                      label: 'View Tree',
                      onTap: trees.isNotEmpty
                          ? () {
                              treeProv.selectTree(trees.first.id);
                              context.go('/tree');
                            }
                          : null,
                    ),
                    _ActionCard(
                      icon: Icons.photo_library,
                      label: 'Photos',
                      onTap: trees.isNotEmpty
                          ? () => context.go('/photos')
                          : null,
                    ),
                    _ActionCard(
                      icon: Icons.people,
                      label: 'Permissions',
                      onTap: trees.isNotEmpty
                          ? () => context.go('/permissions')
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Tree list
                Text(
                  'Your Trees',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (trees.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.account_tree_outlined,
                              size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          const Text('No family trees yet'),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => _showCreateTreeDialog(context),
                            child: const Text('Create Your First Tree'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () => _loadDemoData(context),
                            child: const Text('Load Demo Data'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: trees.length,
                      itemBuilder: (context, index) {
                        final tree = trees[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.account_tree),
                            title: Text(tree.name),
                            subtitle: Text(
                              '${tree.memberIds.length} members • Created ${_formatDate(tree.createdAt)}',
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                size: 16),
                            onTap: () {
                              treeProv.selectTree(tree.id);
                              context.go('/tree');
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreateTreeDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Family Tree'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Tree Name',
                hintText: 'e.g., The Smith Family',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
              maxLines: 2,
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
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final auth = context.read<AuthProvider>();
              final treeProv = context.read<TreeProvider>();
              treeProv.createTree(
                name,
                auth.currentUser!.id,
                description: descController.text.trim().isEmpty
                    ? null
                    : descController.text.trim(),
              );
              Navigator.pop(ctx);
              context.go('/tree');
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _loadDemoData(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final treeProv = context.read<TreeProvider>();
    treeProv.loadDemoData(auth.currentUser!.id);
    context.go('/tree');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ResponsiveLayout.isMobile(context) ? 150 : 160,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon,
                    size: 32,
                    color: onTap != null
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: onTap != null ? null : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
