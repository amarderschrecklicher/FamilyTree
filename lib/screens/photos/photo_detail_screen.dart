import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/member.dart';
import '../../models/photo.dart';
import '../../providers/photo_provider.dart';
import '../../providers/tree_provider.dart';

class PhotoDetailScreen extends StatelessWidget {
  final String photoId;

  const PhotoDetailScreen({super.key, required this.photoId});

  @override
  Widget build(BuildContext context) {
    final photoProv = context.watch<PhotoProvider>();
    final treeProv = context.watch<TreeProvider>();
    final photo = photoProv.getPhoto(photoId);

    if (photo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Photo Not Found')),
        body: const Center(child: Text('This photo could not be found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Tag Member',
            onPressed: () =>
                _showTagDialog(context, photo, photoProv, treeProv),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Photo',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Photo?'),
                  content: const Text(
                      'This action cannot be undone.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () {
                        photoProv.deletePhoto(photoId);
                        Navigator.pop(ctx);
                        context.go('/photos');
                      },
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.red),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Photo display
                Container(
                  height: 300,
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(Icons.photo, size: 80, color: Colors.grey),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Caption
                      if (photo.caption != null &&
                          photo.caption!.isNotEmpty) ...[
                        Text(
                          photo.caption!,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                      ],

                      // Upload date
                      Text(
                        'Uploaded ${photo.uploadedAt.day}/${photo.uploadedAt.month}/${photo.uploadedAt.year}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(height: 16),

                      // Tagged members
                      if (photo.tags.isNotEmpty) ...[
                        Text('Tagged Members',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: photo.tags.map((tag) {
                            return Chip(
                              avatar: const Icon(Icons.person, size: 16),
                              label: Text(tag.memberName),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                photoProv.removeTagFromPhoto(
                                    photoId, tag.memberId);
                              },
                            );
                          }).toList(),
                        ),
                      ] else
                        Text(
                          'No members tagged in this photo',
                          style: TextStyle(color: Colors.grey[500]),
                        ),

                      const SizedBox(height: 16),

                      // Edit caption
                      OutlinedButton.icon(
                        onPressed: () => _showEditCaptionDialog(
                            context, photo, photoProv),
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit Caption'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTagDialog(BuildContext context, Photo photo,
      PhotoProvider photoProv, TreeProvider treeProv) {
    final members = treeProv.allMembers;
    final alreadyTagged = photo.tags.map((t) => t.memberId).toSet();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tag a Member'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: members.length,
            itemBuilder: (context, index) {
              final member = members[index];
              final isTagged = alreadyTagged.contains(member.id);
              return ListTile(
                leading: Icon(
                  member.gender == Gender.male
                      ? Icons.person
                      : Icons.person_outline,
                ),
                title: Text(member.fullName),
                trailing: isTagged
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                enabled: !isTagged,
                onTap: isTagged
                    ? null
                    : () {
                        photoProv.addTagToPhoto(
                          photoId,
                          PhotoTag(
                            memberId: member.id,
                            memberName: member.fullName,
                          ),
                        );
                        Navigator.pop(ctx);
                      },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showEditCaptionDialog(
      BuildContext context, Photo photo, PhotoProvider photoProv) {
    final controller = TextEditingController(text: photo.caption ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Caption'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter caption...',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              photoProv.updateCaption(photoId, controller.text.trim());
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
