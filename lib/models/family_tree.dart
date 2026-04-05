class FamilyTree {
  final String id;
  String name;
  String? description;
  final String ownerId; // user who created the tree
  final DateTime createdAt;
  List<String> memberIds;

  FamilyTree({
    required this.id,
    required this.name,
    this.description,
    required this.ownerId,
    required this.createdAt,
    List<String>? memberIds,
  }) : memberIds = memberIds ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'ownerId': ownerId,
    'createdAt': createdAt.toIso8601String(),
    'memberIds': memberIds,
  };

  factory FamilyTree.fromJson(Map<String, dynamic> json) => FamilyTree(
    id: json['id'],
    name: json['name'],
    description: json['description'],
    ownerId: json['ownerId'],
    createdAt: DateTime.parse(json['createdAt']),
    memberIds: (json['memberIds'] as List?)?.cast<String>() ?? [],
  );
}
