import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/family_tree.dart';
import '../models/member.dart';
import '../models/permission.dart';

class TreeProvider extends ChangeNotifier {
  final _uuid = const Uuid();

  final Map<String, FamilyTree> _trees = {};
  final Map<String, Member> _members = {};
  final List<TreePermission> _permissions = [];

  FamilyTree? _currentTree;
  String? _focusedMemberId;

  // View depth controls
  int _ancestorDepth = 2; // how many generations up to show
  int _descendantDepth = 2; // how many generations down to show
  static const int unlimitedDepth = -1;

  // Getters
  FamilyTree? get currentTree => _currentTree;
  String? get focusedMemberId => _focusedMemberId;
  int get ancestorDepth => _ancestorDepth;
  int get descendantDepth => _descendantDepth;
  List<FamilyTree> get userTrees => _trees.values.toList();

  Member? get focusedMember =>
      _focusedMemberId != null ? _members[_focusedMemberId] : null;

  List<Member> get allMembers =>
      _currentTree != null
          ? _currentTree!.memberIds
              .map((id) => _members[id])
              .whereType<Member>()
              .toList()
          : [];

  Member? getMember(String id) => _members[id];

  // ── Tree management ──

  FamilyTree createTree(String name, String ownerId, {String? description}) {
    final tree = FamilyTree(
      id: _uuid.v4(),
      name: name,
      ownerId: ownerId,
      description: description,
      createdAt: DateTime.now(),
    );
    _trees[tree.id] = tree;

    // Owner gets admin permission
    _permissions.add(TreePermission(
      id: _uuid.v4(),
      treeId: tree.id,
      userId: ownerId,
      role: PermissionRole.admin,
      editLevelsUp: -1,
      editLevelsDown: -1,
    ));

    _currentTree = tree;
    notifyListeners();
    return tree;
  }

  void selectTree(String treeId) {
    _currentTree = _trees[treeId];
    _focusedMemberId = null;
    notifyListeners();
  }

  List<FamilyTree> getTreesForUser(String userId) {
    final ownedTrees =
        _trees.values.where((t) => t.ownerId == userId).toList();
    final permittedTreeIds = _permissions
        .where((p) => p.userId == userId)
        .map((p) => p.treeId)
        .toSet();
    final permittedTrees = _trees.values
        .where((t) => permittedTreeIds.contains(t.id) && t.ownerId != userId)
        .toList();
    return [...ownedTrees, ...permittedTrees];
  }

  // ── Member management ──

  Member addMember({
    required String firstName,
    required String lastName,
    required Gender gender,
    String? middleName,
    String? maidenName,
    DateTime? dateOfBirth,
    DateTime? dateOfDeath,
    String? birthPlace,
    String? bio,
    String? phone,
    String? email,
    String? fatherId,
    String? motherId,
    String? spouseId,
  }) {
    if (_currentTree == null) throw StateError('No tree selected');

    final member = Member(
      id: _uuid.v4(),
      firstName: firstName,
      lastName: lastName,
      middleName: middleName,
      maidenName: maidenName,
      gender: gender,
      dateOfBirth: dateOfBirth,
      dateOfDeath: dateOfDeath,
      birthPlace: birthPlace,
      bio: bio,
      phone: phone,
      email: email,
      fatherId: fatherId,
      motherId: motherId,
      spouseId: spouseId,
    );

    _members[member.id] = member;
    _currentTree!.memberIds.add(member.id);

    // Update parent's children list
    if (fatherId != null && _members.containsKey(fatherId)) {
      _members[fatherId]!.childrenIds.add(member.id);
    }
    if (motherId != null && _members.containsKey(motherId)) {
      _members[motherId]!.childrenIds.add(member.id);
    }
    // Update spouse
    if (spouseId != null && _members.containsKey(spouseId)) {
      _members[spouseId]!.spouseId = member.id;
    }

    notifyListeners();
    return member;
  }

  void updateMember(Member updated) {
    _members[updated.id] = updated;
    notifyListeners();
  }

  void removeMember(String memberId) {
    final member = _members[memberId];
    if (member == null) return;

    // Clean up references
    if (member.fatherId != null) {
      _members[member.fatherId]?.childrenIds.remove(memberId);
    }
    if (member.motherId != null) {
      _members[member.motherId]?.childrenIds.remove(memberId);
    }
    if (member.spouseId != null) {
      _members[member.spouseId]?.spouseId = null;
    }

    _members.remove(memberId);
    _currentTree?.memberIds.remove(memberId);

    if (_focusedMemberId == memberId) _focusedMemberId = null;
    notifyListeners();
  }

  // ── Adding relatives ──

  Member addChild({
    required String parentId,
    required String firstName,
    required String lastName,
    required Gender gender,
    DateTime? dateOfBirth,
    String? birthPlace,
  }) {
    final parent = _members[parentId];
    if (parent == null) throw ArgumentError('Parent not found');

    String? fatherId;
    String? motherId;
    if (parent.gender == Gender.male) {
      fatherId = parentId;
      motherId = parent.spouseId;
    } else {
      motherId = parentId;
      fatherId = parent.spouseId;
    }

    return addMember(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      dateOfBirth: dateOfBirth,
      birthPlace: birthPlace,
      fatherId: fatherId,
      motherId: motherId,
    );
  }

  Member addParent({
    required String childId,
    required String firstName,
    required String lastName,
    required Gender gender,
    DateTime? dateOfBirth,
    String? birthPlace,
  }) {
    final child = _members[childId];
    if (child == null) throw ArgumentError('Child not found');

    final parent = addMember(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      dateOfBirth: dateOfBirth,
      birthPlace: birthPlace,
    );

    if (gender == Gender.male) {
      child.fatherId = parent.id;
      // If child already has a mother, make them spouses
      if (child.motherId != null) {
        parent.spouseId = child.motherId;
        _members[child.motherId]?.spouseId = parent.id;
      }
    } else {
      child.motherId = parent.id;
      if (child.fatherId != null) {
        parent.spouseId = child.fatherId;
        _members[child.fatherId]?.spouseId = parent.id;
      }
    }

    parent.childrenIds.add(childId);
    notifyListeners();
    return parent;
  }

  Member addSpouse({
    required String memberId,
    required String firstName,
    required String lastName,
    required Gender gender,
    DateTime? dateOfBirth,
  }) {
    final member = _members[memberId];
    if (member == null) throw ArgumentError('Member not found');

    final spouse = addMember(
      firstName: firstName,
      lastName: lastName,
      gender: gender,
      dateOfBirth: dateOfBirth,
      spouseId: memberId,
    );

    member.spouseId = spouse.id;
    notifyListeners();
    return spouse;
  }

  // ── Focus & view depth ──

  void setFocusedMember(String? memberId) {
    _focusedMemberId = memberId;
    notifyListeners();
  }

  void setAncestorDepth(int depth) {
    _ancestorDepth = depth;
    notifyListeners();
  }

  void setDescendantDepth(int depth) {
    _descendantDepth = depth;
    notifyListeners();
  }

  /// Get ancestors up to [maxDepth] levels. -1 = unlimited.
  List<Member> getAncestors(String memberId, int maxDepth) {
    final result = <Member>[];
    _collectAncestors(memberId, maxDepth, 0, result);
    return result;
  }

  void _collectAncestors(
      String memberId, int maxDepth, int current, List<Member> result) {
    if (maxDepth != -1 && current >= maxDepth) return;
    final member = _members[memberId];
    if (member == null) return;

    if (member.fatherId != null && _members.containsKey(member.fatherId)) {
      result.add(_members[member.fatherId]!);
      _collectAncestors(member.fatherId!, maxDepth, current + 1, result);
    }
    if (member.motherId != null && _members.containsKey(member.motherId)) {
      result.add(_members[member.motherId]!);
      _collectAncestors(member.motherId!, maxDepth, current + 1, result);
    }
  }

  /// Get descendants up to [maxDepth] levels. -1 = unlimited.
  List<Member> getDescendants(String memberId, int maxDepth) {
    final result = <Member>[];
    _collectDescendants(memberId, maxDepth, 0, result);
    return result;
  }

  void _collectDescendants(
      String memberId, int maxDepth, int current, List<Member> result) {
    if (maxDepth != -1 && current >= maxDepth) return;
    final member = _members[memberId];
    if (member == null) return;

    for (final childId in member.childrenIds) {
      if (_members.containsKey(childId)) {
        result.add(_members[childId]!);
        _collectDescendants(childId, maxDepth, current + 1, result);
      }
    }
  }

  /// Get the visible subset of members based on focus and depth settings
  List<Member> getVisibleMembers() {
    if (_currentTree == null) return [];
    if (_focusedMemberId == null) return allMembers;

    final focused = _members[_focusedMemberId];
    if (focused == null) return allMembers;

    final visible = <String>{_focusedMemberId!};

    // Add spouse
    if (focused.spouseId != null) visible.add(focused.spouseId!);

    // Ancestors
    final ancestors = getAncestors(_focusedMemberId!, _ancestorDepth);
    for (final a in ancestors) {
      visible.add(a.id);
      if (a.spouseId != null) visible.add(a.spouseId!);
    }

    // Descendants
    final descendants = getDescendants(_focusedMemberId!, _descendantDepth);
    for (final d in descendants) {
      visible.add(d.id);
      if (d.spouseId != null) visible.add(d.spouseId!);
    }

    return visible
        .map((id) => _members[id])
        .whereType<Member>()
        .toList();
  }

  // ── Member claiming ──

  bool claimMember(String memberId, String userId) {
    final member = _members[memberId];
    if (member == null) return false;
    if (member.claimedByUserId != null) return false;
    member.claimedByUserId = userId;
    notifyListeners();
    return true;
  }

  // ── Permissions ──

  List<TreePermission> getPermissionsForTree(String treeId) {
    return _permissions.where((p) => p.treeId == treeId).toList();
  }

  TreePermission? getPermissionForUser(String treeId, String userId) {
    try {
      return _permissions
          .firstWhere((p) => p.treeId == treeId && p.userId == userId);
    } catch (_) {
      return null;
    }
  }

  TreePermission addPermission({
    required String treeId,
    required String userId,
    PermissionRole role = PermissionRole.editor,
    int editLevelsUp = 1,
    int editLevelsDown = -1,
    String? anchorMemberId,
  }) {
    final perm = TreePermission(
      id: _uuid.v4(),
      treeId: treeId,
      userId: userId,
      role: role,
      editLevelsUp: editLevelsUp,
      editLevelsDown: editLevelsDown,
      anchorMemberId: anchorMemberId,
    );
    _permissions.add(perm);
    notifyListeners();
    return perm;
  }

  void updatePermission(TreePermission updated) {
    final idx = _permissions.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      _permissions[idx] = updated;
      notifyListeners();
    }
  }

  void removePermission(String permissionId) {
    _permissions.removeWhere((p) => p.id == permissionId);
    notifyListeners();
  }

  /// Check if a user can edit a specific member
  bool canUserEditMember(String userId, String memberId) {
    if (_currentTree == null) return false;
    if (_currentTree!.ownerId == userId) return true;

    final perm = getPermissionForUser(_currentTree!.id, userId);
    if (perm == null || !perm.canEdit) return false;
    if (perm.anchorMemberId == null) return true;

    // Check if member is within the allowed edit range
    final anchor = perm.anchorMemberId!;
    if (memberId == anchor) return true;

    // Check ancestors within editLevelsUp
    if (perm.editLevelsUp != 0) {
      final ancestors = getAncestors(anchor, perm.editLevelsUp);
      if (ancestors.any((a) => a.id == memberId)) return true;
    }

    // Check descendants within editLevelsDown
    if (perm.editLevelsDown != 0) {
      final descendants = getDescendants(anchor, perm.editLevelsDown);
      if (descendants.any((d) => d.id == memberId)) return true;
    }

    return false;
  }

  // ── Demo data ──

  void loadDemoData(String ownerId) {
    createTree('My Family', ownerId, description: 'Demo family tree');

    final grandpa = addMember(
      firstName: 'Ahmad', lastName: 'Family',
      gender: Gender.male, dateOfBirth: DateTime(1940, 3, 15),
    );
    final grandma = addMember(
      firstName: 'Fatima', lastName: 'Family',
      gender: Gender.female, dateOfBirth: DateTime(1943, 7, 22),
      spouseId: grandpa.id,
    );
    grandpa.spouseId = grandma.id;

    final father = addMember(
      firstName: 'Omar', lastName: 'Family',
      gender: Gender.male, dateOfBirth: DateTime(1965, 1, 10),
      fatherId: grandpa.id, motherId: grandma.id,
    );
    grandpa.childrenIds.add(father.id);
    grandma.childrenIds.add(father.id);

    final mother = addMember(
      firstName: 'Layla', lastName: 'Family',
      gender: Gender.female, dateOfBirth: DateTime(1968, 5, 20),
      spouseId: father.id,
    );
    father.spouseId = mother.id;

    final uncle = addMember(
      firstName: 'Hassan', lastName: 'Family',
      gender: Gender.male, dateOfBirth: DateTime(1970, 9, 5),
      fatherId: grandpa.id, motherId: grandma.id,
    );
    grandpa.childrenIds.add(uncle.id);
    grandma.childrenIds.add(uncle.id);

    final self = addMember(
      firstName: 'Amar', lastName: 'Family',
      gender: Gender.male, dateOfBirth: DateTime(1990, 6, 15),
      fatherId: father.id, motherId: mother.id,
    );
    father.childrenIds.add(self.id);
    mother.childrenIds.add(self.id);

    final sibling = addMember(
      firstName: 'Sara', lastName: 'Family',
      gender: Gender.female, dateOfBirth: DateTime(1993, 11, 30),
      fatherId: father.id, motherId: mother.id,
    );
    father.childrenIds.add(sibling.id);
    mother.childrenIds.add(sibling.id);

    _focusedMemberId = self.id;
    notifyListeners();
  }
}
