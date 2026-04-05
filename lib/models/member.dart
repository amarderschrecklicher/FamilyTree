enum Gender { male, female, other }

class Member {
  final String id;
  String firstName;
  String lastName;
  String? middleName;
  String? maidenName;
  Gender gender;
  DateTime? dateOfBirth;
  DateTime? dateOfDeath;
  String? birthPlace;
  String? bio;
  String? profilePhotoUrl;
  String? phone;
  String? email;

  // Relationships
  String? fatherId;
  String? motherId;
  String? spouseId;
  List<String> childrenIds;

  // The user account linked to this member (null if unclaimed)
  String? claimedByUserId;

  Member({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.middleName,
    this.maidenName,
    required this.gender,
    this.dateOfBirth,
    this.dateOfDeath,
    this.birthPlace,
    this.bio,
    this.profilePhotoUrl,
    this.phone,
    this.email,
    this.fatherId,
    this.motherId,
    this.spouseId,
    List<String>? childrenIds,
    this.claimedByUserId,
  }) : childrenIds = childrenIds ?? [];

  String get fullName {
    final parts = [firstName];
    if (middleName != null && middleName!.isNotEmpty) parts.add(middleName!);
    parts.add(lastName);
    return parts.join(' ');
  }

  bool get isAlive => dateOfDeath == null;
  bool get isClaimed => claimedByUserId != null;

  Member copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? middleName,
    String? maidenName,
    Gender? gender,
    DateTime? dateOfBirth,
    DateTime? dateOfDeath,
    String? birthPlace,
    String? bio,
    String? profilePhotoUrl,
    String? phone,
    String? email,
    String? fatherId,
    String? motherId,
    String? spouseId,
    List<String>? childrenIds,
    String? claimedByUserId,
  }) {
    return Member(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      middleName: middleName ?? this.middleName,
      maidenName: maidenName ?? this.maidenName,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      dateOfDeath: dateOfDeath ?? this.dateOfDeath,
      birthPlace: birthPlace ?? this.birthPlace,
      bio: bio ?? this.bio,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      fatherId: fatherId ?? this.fatherId,
      motherId: motherId ?? this.motherId,
      spouseId: spouseId ?? this.spouseId,
      childrenIds: childrenIds ?? List.from(this.childrenIds),
      claimedByUserId: claimedByUserId ?? this.claimedByUserId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'middleName': middleName,
    'maidenName': maidenName,
    'gender': gender.name,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'dateOfDeath': dateOfDeath?.toIso8601String(),
    'birthPlace': birthPlace,
    'bio': bio,
    'profilePhotoUrl': profilePhotoUrl,
    'phone': phone,
    'email': email,
    'fatherId': fatherId,
    'motherId': motherId,
    'spouseId': spouseId,
    'childrenIds': childrenIds,
    'claimedByUserId': claimedByUserId,
  };

  factory Member.fromJson(Map<String, dynamic> json) => Member(
    id: json['id'],
    firstName: json['firstName'],
    lastName: json['lastName'],
    middleName: json['middleName'],
    maidenName: json['maidenName'],
    gender: Gender.values.byName(json['gender']),
    dateOfBirth: json['dateOfBirth'] != null
        ? DateTime.parse(json['dateOfBirth'])
        : null,
    dateOfDeath: json['dateOfDeath'] != null
        ? DateTime.parse(json['dateOfDeath'])
        : null,
    birthPlace: json['birthPlace'],
    bio: json['bio'],
    profilePhotoUrl: json['profilePhotoUrl'],
    phone: json['phone'],
    email: json['email'],
    fatherId: json['fatherId'],
    motherId: json['motherId'],
    spouseId: json['spouseId'],
    childrenIds: (json['childrenIds'] as List?)?.cast<String>() ?? [],
    claimedByUserId: json['claimedByUserId'],
  );
}
