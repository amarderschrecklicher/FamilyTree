import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/member.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tree_provider.dart';
import '../../providers/photo_provider.dart';

class MemberDetailScreen extends StatelessWidget {
  final String memberId;

  const MemberDetailScreen({super.key, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final treeProv = context.watch<TreeProvider>();
    final auth = context.watch<AuthProvider>();
    final photoProv = context.watch<PhotoProvider>();
    final member = treeProv.getMember(memberId);

    if (member == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Member Not Found')),
        body: const Center(child: Text('This member could not be found.')),
      );
    }

    final father = member.fatherId != null
        ? treeProv.getMember(member.fatherId!)
        : null;
    final mother = member.motherId != null
        ? treeProv.getMember(member.motherId!)
        : null;
    final spouse = member.spouseId != null
        ? treeProv.getMember(member.spouseId!)
        : null;
    final children = member.childrenIds
        .map((id) => treeProv.getMember(id))
        .whereType<Member>()
        .toList();
    final photos = photoProv.getPhotosForMember(memberId);
    final canEdit = auth.currentUser != null &&
        treeProv.canUserEditMember(auth.currentUser!.id, memberId);

    return Scaffold(
      appBar: AppBar(
        title: Text(member.fullName),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _showEditDialog(context, member, treeProv),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile header
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: member.gender == Gender.male
                              ? Colors.blue.shade100
                              : Colors.pink.shade100,
                          child: Icon(
                            member.gender == Gender.male
                                ? Icons.person
                                : Icons.person_outline,
                            size: 40,
                            color: member.gender == Gender.male
                                ? Colors.blue.shade700
                                : Colors.pink.shade700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          member.fullName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (member.isClaimed)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified,
                                    size: 16, color: Colors.green.shade600),
                                const SizedBox(width: 4),
                                Text('Verified Member',
                                    style: TextStyle(
                                        color: Colors.green.shade600)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Info card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Information',
                            style: Theme.of(context).textTheme.titleMedium),
                        const Divider(),
                        if (member.dateOfBirth != null)
                          _InfoRow('Born',
                              '${member.dateOfBirth!.day}/${member.dateOfBirth!.month}/${member.dateOfBirth!.year}'),
                        if (member.dateOfDeath != null)
                          _InfoRow('Died',
                              '${member.dateOfDeath!.day}/${member.dateOfDeath!.month}/${member.dateOfDeath!.year}'),
                        if (member.birthPlace != null)
                          _InfoRow('Birth Place', member.birthPlace!),
                        _InfoRow('Gender', member.gender.name[0].toUpperCase() +
                            member.gender.name.substring(1)),
                        if (member.phone != null)
                          _InfoRow('Phone', member.phone!),
                        if (member.email != null)
                          _InfoRow('Email', member.email!),
                        if (member.bio != null && member.bio!.isNotEmpty)
                          _InfoRow('Bio', member.bio!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Relationships card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Relationships',
                            style: Theme.of(context).textTheme.titleMedium),
                        const Divider(),
                        if (father != null)
                          _RelativeRow(
                            'Father',
                            father,
                            onTap: () =>
                                context.go('/tree/member/${father.id}'),
                          ),
                        if (mother != null)
                          _RelativeRow(
                            'Mother',
                            mother,
                            onTap: () =>
                                context.go('/tree/member/${mother.id}'),
                          ),
                        if (spouse != null)
                          _RelativeRow(
                            'Spouse',
                            spouse,
                            onTap: () =>
                                context.go('/tree/member/${spouse.id}'),
                          ),
                        if (children.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('Children (${children.length})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          ...children.map((child) => _RelativeRow(
                                child.gender == Gender.male ? 'Son' : 'Daughter',
                                child,
                                onTap: () =>
                                    context.go('/tree/member/${child.id}'),
                              )),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Actions
                if (canEdit)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Actions',
                            style: Theme.of(context).textTheme.titleMedium),
                        const Divider(),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => context.go(
                                '/tree/add-member?parentId=$memberId&relationship=child',
                              ),
                              icon: const Icon(Icons.child_care),
                              label: const Text('Add Child'),
                            ),
                            if (father == null || mother == null)
                              OutlinedButton.icon(
                                onPressed: () => context.go(
                                  '/tree/add-member?parentId=$memberId&relationship=parent',
                                ),
                                icon: const Icon(Icons.escalator_warning),
                                label: const Text('Add Parent'),
                              ),
                            if (spouse == null)
                              OutlinedButton.icon(
                                onPressed: () => context.go(
                                  '/tree/add-member?parentId=$memberId&relationship=spouse',
                                ),
                                icon: const Icon(Icons.favorite),
                                label: const Text('Add Spouse'),
                              ),
                            OutlinedButton.icon(
                              onPressed: () {
                                treeProv.setFocusedMember(memberId);
                                context.go('/tree');
                              },
                              icon: const Icon(Icons.center_focus_strong),
                              label: const Text('Focus in Tree'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    ),
                  ),
                const SizedBox(height: 12),

                // Claim this member
                if (!member.isClaimed && auth.currentUser != null)
                  Card(
                    color: Colors.amber.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Icon(Icons.how_to_reg, size: 32),
                          const SizedBox(height: 8),
                          const Text(
                            'Is this you?',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Claim this profile to link it to your account.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () =>
                                _showClaimDialog(context, member, treeProv, auth),
                            child: const Text('Yes, this is me'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),

                // Photos
                if (photos.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Photos (${photos.length})',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium),
                              TextButton(
                                onPressed: () => context.go('/photos'),
                                child: const Text('View All'),
                              ),
                            ],
                          ),
                          const Divider(),
                          SizedBox(
                            height: 100,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: photos.length,
                              itemBuilder: (context, i) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => context
                                      .go('/photos/${photos[i].id}'),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      width: 100,
                                      height: 100,
                                      color: Colors.grey.shade200,
                                      child: const Icon(Icons.photo,
                                          color: Colors.grey),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showClaimDialog(BuildContext context, Member member,
      TreeProvider treeProv, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Identity'),
        content: Text(
          'Are you sure you are ${member.fullName}? '
          'This will link this family member profile to your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              treeProv.claimMember(member.id, auth.currentUser!.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Profile claimed successfully!')),
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
      BuildContext context, Member member, TreeProvider treeProv) {
    final firstNameCtrl = TextEditingController(text: member.firstName);
    final lastNameCtrl = TextEditingController(text: member.lastName);
    final bioCtrl = TextEditingController(text: member.bio ?? '');
    final phoneCtrl = TextEditingController(text: member.phone ?? '');
    final emailCtrl = TextEditingController(text: member.email ?? '');
    final birthPlaceCtrl =
        TextEditingController(text: member.birthPlace ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Member'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: firstNameCtrl,
                decoration: const InputDecoration(labelText: 'First Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: lastNameCtrl,
                decoration: const InputDecoration(labelText: 'Last Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: birthPlaceCtrl,
                decoration: const InputDecoration(labelText: 'Birth Place'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: bioCtrl,
                decoration: const InputDecoration(labelText: 'Bio'),
                maxLines: 3,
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
              treeProv.updateMember(member.copyWith(
                firstName: firstNameCtrl.text.trim(),
                lastName: lastNameCtrl.text.trim(),
                bio: bioCtrl.text.trim().isEmpty ? null : bioCtrl.text.trim(),
                phone: phoneCtrl.text.trim().isEmpty
                    ? null
                    : phoneCtrl.text.trim(),
                email: emailCtrl.text.trim().isEmpty
                    ? null
                    : emailCtrl.text.trim(),
                birthPlace: birthPlaceCtrl.text.trim().isEmpty
                    ? null
                    : birthPlaceCtrl.text.trim(),
              ));
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: Colors.grey)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _RelativeRow extends StatelessWidget {
  final String relationship;
  final Member member;
  final VoidCallback? onTap;

  const _RelativeRow(this.relationship, this.member, {this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: member.gender == Gender.male
            ? Colors.blue.shade100
            : Colors.pink.shade100,
        child: Icon(
          member.gender == Gender.male ? Icons.person : Icons.person_outline,
          size: 16,
          color: member.gender == Gender.male
              ? Colors.blue.shade700
              : Colors.pink.shade700,
        ),
      ),
      title: Text(member.fullName),
      subtitle: Text(relationship),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: onTap,
    );
  }
}
