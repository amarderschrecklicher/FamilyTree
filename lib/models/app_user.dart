class AppUser {
  final String id;
  String displayName;
  String email;
  String? phone;
  String? profilePhotoUrl;
  DateTime? dateOfBirth;
  String? bio;
  final DateTime createdAt;

  // The member node this user has claimed
  String? claimedMemberId;
  // The tree this user belongs to
  String? treeId;

  AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    this.phone,
    this.profilePhotoUrl,
    this.dateOfBirth,
    this.bio,
    required this.createdAt,
    this.claimedMemberId,
    this.treeId,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'email': email,
    'phone': phone,
    'profilePhotoUrl': profilePhotoUrl,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'bio': bio,
    'createdAt': createdAt.toIso8601String(),
    'claimedMemberId': claimedMemberId,
    'treeId': treeId,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'],
    displayName: json['displayName'],
    email: json['email'],
    phone: json['phone'],
    profilePhotoUrl: json['profilePhotoUrl'],
    dateOfBirth: json['dateOfBirth'] != null
        ? DateTime.parse(json['dateOfBirth'])
        : null,
    bio: json['bio'],
    createdAt: DateTime.parse(json['createdAt']),
    claimedMemberId: json['claimedMemberId'],
    treeId: json['treeId'],
  );
}
