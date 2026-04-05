import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/member.dart';
import '../../providers/tree_provider.dart';

class AddMemberScreen extends StatefulWidget {
  final String? parentId;
  final String? relationship; // 'child', 'parent', 'spouse', or null for standalone

  const AddMemberScreen({super.key, this.parentId, this.relationship});

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _maidenNameController = TextEditingController();
  final _birthPlaceController = TextEditingController();
  final _bioController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  Gender _gender = Gender.male;
  DateTime? _dateOfBirth;
  DateTime? _dateOfDeath;

  @override
  void initState() {
    super.initState();
    // Pre-fill last name from parent if available
    if (widget.parentId != null) {
      final treeProv = context.read<TreeProvider>();
      final parent = treeProv.getMember(widget.parentId!);
      if (parent != null) {
        _lastNameController.text = parent.lastName;
      }
    }

    // Auto-set gender based on relationship
    if (widget.relationship == 'spouse') {
      final treeProv = context.read<TreeProvider>();
      final member = treeProv.getMember(widget.parentId!);
      if (member != null) {
        _gender = member.gender == Gender.male ? Gender.female : Gender.male;
      }
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _maidenNameController.dispose();
    _birthPlaceController.dispose();
    _bioController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isBirth}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 30)),
      firstDate: DateTime(1800),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isBirth) {
          _dateOfBirth = picked;
        } else {
          _dateOfDeath = picked;
        }
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final treeProv = context.read<TreeProvider>();
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();

    try {
      if (widget.parentId != null && widget.relationship != null) {
        switch (widget.relationship) {
          case 'child':
            treeProv.addChild(
              parentId: widget.parentId!,
              firstName: firstName,
              lastName: lastName,
              gender: _gender,
              dateOfBirth: _dateOfBirth,
              birthPlace: _birthPlaceController.text.trim().isEmpty
                  ? null
                  : _birthPlaceController.text.trim(),
            );
            break;
          case 'parent':
            treeProv.addParent(
              childId: widget.parentId!,
              firstName: firstName,
              lastName: lastName,
              gender: _gender,
              dateOfBirth: _dateOfBirth,
              birthPlace: _birthPlaceController.text.trim().isEmpty
                  ? null
                  : _birthPlaceController.text.trim(),
            );
            break;
          case 'spouse':
            treeProv.addSpouse(
              memberId: widget.parentId!,
              firstName: firstName,
              lastName: lastName,
              gender: _gender,
              dateOfBirth: _dateOfBirth,
            );
            break;
        }
      } else {
        // Standalone member
        treeProv.addMember(
          firstName: firstName,
          lastName: lastName,
          gender: _gender,
          middleName: _middleNameController.text.trim().isEmpty
              ? null
              : _middleNameController.text.trim(),
          maidenName: _maidenNameController.text.trim().isEmpty
              ? null
              : _maidenNameController.text.trim(),
          dateOfBirth: _dateOfBirth,
          dateOfDeath: _dateOfDeath,
          birthPlace: _birthPlaceController.text.trim().isEmpty
              ? null
              : _birthPlaceController.text.trim(),
          bio: _bioController.text.trim().isEmpty
              ? null
              : _bioController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
          email: _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
        );
      }

      if (context.mounted) context.go('/tree');
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  String get _title {
    switch (widget.relationship) {
      case 'child':
        return 'Add Child';
      case 'parent':
        return 'Add Parent';
      case 'spouse':
        return 'Add Spouse';
      default:
        return 'Add Family Member';
    }
  }

  @override
  Widget build(BuildContext context) {
    final treeProv = context.read<TreeProvider>();
    final relatedMember = widget.parentId != null
        ? treeProv.getMember(widget.parentId!)
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (relatedMember != null) ...[
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Adding ${widget.relationship} for ${relatedMember.fullName}',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Gender selection
                  Text('Gender',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  SegmentedButton<Gender>(
                    segments: const [
                      ButtonSegment(
                        value: Gender.male,
                        label: Text('Male'),
                        icon: Icon(Icons.male),
                      ),
                      ButtonSegment(
                        value: Gender.female,
                        label: Text('Female'),
                        icon: Icon(Icons.female),
                      ),
                      ButtonSegment(
                        value: Gender.other,
                        label: Text('Other'),
                        icon: Icon(Icons.person),
                      ),
                    ],
                    selected: {_gender},
                    onSelectionChanged: (set) =>
                        setState(() => _gender = set.first),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _firstNameController,
                    decoration: const InputDecoration(
                      labelText: 'First Name *',
                      prefixIcon: Icon(Icons.person_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'First name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _middleNameController,
                    decoration: const InputDecoration(
                      labelText: 'Middle Name',
                      prefixIcon: Icon(Icons.person_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _lastNameController,
                    decoration: const InputDecoration(
                      labelText: 'Last Name *',
                      prefixIcon: Icon(Icons.person_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Last name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  if (_gender == Gender.female) ...[
                    TextFormField(
                      controller: _maidenNameController,
                      decoration: const InputDecoration(
                        labelText: 'Maiden Name',
                        prefixIcon: Icon(Icons.person_outlined),
                      ),
                      textCapitalization: TextCapitalization.words,
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Date of Birth
                  InkWell(
                    onTap: () => _pickDate(isBirth: true),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth',
                        prefixIcon: Icon(Icons.cake_outlined),
                      ),
                      child: Text(
                        _dateOfBirth != null
                            ? '${_dateOfBirth!.day}/${_dateOfBirth!.month}/${_dateOfBirth!.year}'
                            : 'Tap to select',
                        style: TextStyle(
                          color: _dateOfBirth != null ? null : Colors.grey[500],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Date of Death (optional)
                  InkWell(
                    onTap: () => _pickDate(isBirth: false),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date of Death (if deceased)',
                        prefixIcon: Icon(Icons.event_outlined),
                      ),
                      child: Text(
                        _dateOfDeath != null
                            ? '${_dateOfDeath!.day}/${_dateOfDeath!.month}/${_dateOfDeath!.year}'
                            : 'Tap to select (leave empty if alive)',
                        style: TextStyle(
                          color:
                              _dateOfDeath != null ? null : Colors.grey[500],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _birthPlaceController,
                    decoration: const InputDecoration(
                      labelText: 'Birth Place',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _bioController,
                    decoration: const InputDecoration(
                      labelText: 'Bio / Notes',
                      prefixIcon: Icon(Icons.info_outlined),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),

                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: Text('Save ${widget.relationship ?? 'Member'}'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.go('/tree'),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
