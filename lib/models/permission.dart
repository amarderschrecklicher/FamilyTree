/// Permission levels for tree collaboration
enum PermissionRole { viewer, editor, admin }

class TreePermission {
  final String id;
  final String treeId;
  final String userId;
  PermissionRole role;

  /// How many ancestor levels this user can edit (0 = none, -1 = unlimited)
  /// Typically 1 for normal members
  int editLevelsUp;

  /// How many descendant levels this user can edit (0 = none, -1 = unlimited)
  /// Typically -1 (unlimited) for normal members
  int editLevelsDown;

  /// The member node this permission is anchored to
  /// (edits are relative to this node)
  String? anchorMemberId;

  TreePermission({
    required this.id,
    required this.treeId,
    required this.userId,
    this.role = PermissionRole.viewer,
    this.editLevelsUp = 1,
    this.editLevelsDown = -1, // unlimited
    this.anchorMemberId,
  });

  bool get canEdit =>
      role == PermissionRole.editor || role == PermissionRole.admin;
  bool get canManagePermissions => role == PermissionRole.admin;
  bool get hasUnlimitedUp => editLevelsUp == -1;
  bool get hasUnlimitedDown => editLevelsDown == -1;

  Map<String, dynamic> toJson() => {
    'id': id,
    'treeId': treeId,
    'userId': userId,
    'role': role.name,
    'editLevelsUp': editLevelsUp,
    'editLevelsDown': editLevelsDown,
    'anchorMemberId': anchorMemberId,
  };

  factory TreePermission.fromJson(Map<String, dynamic> json) =>
      TreePermission(
        id: json['id'],
        treeId: json['treeId'],
        userId: json['userId'],
        role: PermissionRole.values.byName(json['role']),
        editLevelsUp: json['editLevelsUp'] ?? 1,
        editLevelsDown: json['editLevelsDown'] ?? -1,
        anchorMemberId: json['anchorMemberId'],
      );
}
