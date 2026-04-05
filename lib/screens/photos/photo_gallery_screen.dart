import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/photo.dart';
import '../../providers/auth_provider.dart';
import '../../providers/photo_provider.dart';
import '../../providers/tree_provider.dart';
import '../../widgets/common/app_drawer.dart';

class PhotoGalleryScreen extends StatelessWidget {
  const PhotoGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final photoProv = context.watch<PhotoProvider>();
    final treeProv = context.watch<TreeProvider>();
    final auth = context.watch<AuthProvider>();
    final tree = treeProv.currentTree;

    final photos = tree != null ? photoProv.getPhotosForTree(tree.id) : <Photo>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Gallery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_tree),
            onPressed: () => context.go('/tree'),
            tooltip: 'Back to Tree',
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: photos.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_library_outlined,
                      size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text('No photos yet'),
                  const SizedBox(height: 8),
                  Text(
                    'Upload photos and tag family members',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        _showUploadDialog(context, photoProv, treeProv, auth),
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text('Upload Photo'),
                  ),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(8),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: photos.length,
                itemBuilder: (context, index) {
                  final photo = photos[index];
                  return GestureDetector(
                    onTap: () => context.go('/photos/${photo.id}'),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.photo,
                                  size: 48, color: Colors.grey),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (photo.caption != null &&
                                    photo.caption!.isNotEmpty)
                                  Text(
                                    photo.caption!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                if (photo.tags.isNotEmpty)
                                  Text(
                                    photo.tags
                                        .map((t) => t.memberName)
                                        .join(', '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: tree != null
          ? FloatingActionButton(
              onPressed: () =>
                  _showUploadDialog(context, photoProv, treeProv, auth),
              tooltip: 'Upload Photo',
              child: const Icon(Icons.add_a_photo),
            )
          : null,
    );
  }

  void _showUploadDialog(BuildContext context, PhotoProvider photoProv,
      TreeProvider treeProv, AuthProvider auth) {
    final captionCtrl = TextEditingController();
    final members = treeProv.allMembers;
    final selectedTags = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Upload Photo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Placeholder for photo selection
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('Tap to select photo',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: captionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Caption',
                    hintText: 'Describe this photo...',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                const Text('Tag Members:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                if (members.isEmpty)
                  const Text('No members to tag',
                      style: TextStyle(color: Colors.grey))
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: members.map((m) {
                      final isSelected = selectedTags.contains(m.id);
                      return FilterChip(
                        label: Text(m.fullName),
                        selected: isSelected,
                        onSelected: (selected) {
                          setDialogState(() {
                            if (selected) {
                              selectedTags.add(m.id);
                            } else {
                              selectedTags.remove(m.id);
                            }
                          });
                        },
                      );
                    }).toList(),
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
                final tags = selectedTags.map((id) {
                  final member = treeProv.getMember(id)!;
                  return PhotoTag(
                    memberId: id,
                    memberName: member.fullName,
                  );
                }).toList();

                photoProv.addPhoto(
                  treeId: treeProv.currentTree!.id,
                  uploadedByUserId: auth.currentUser!.id,
                  url: 'placeholder://photo',
                  caption: captionCtrl.text.trim().isEmpty
                      ? null
                      : captionCtrl.text.trim(),
                  tags: tags,
                );

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Photo uploaded!')),
                );
              },
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }
}
