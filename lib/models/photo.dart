class Photo {
  final String id;
  final String treeId;
  final String uploadedByUserId;
  String url; // local path or network url
  String? caption;
  DateTime uploadedAt;
  List<PhotoTag> tags;

  Photo({
    required this.id,
    required this.treeId,
    required this.uploadedByUserId,
    required this.url,
    this.caption,
    required this.uploadedAt,
    List<PhotoTag>? tags,
  }) : tags = tags ?? [];

  Map<String, dynamic> toJson() => {
    'id': id,
    'treeId': treeId,
    'uploadedByUserId': uploadedByUserId,
    'url': url,
    'caption': caption,
    'uploadedAt': uploadedAt.toIso8601String(),
    'tags': tags.map((t) => t.toJson()).toList(),
  };

  factory Photo.fromJson(Map<String, dynamic> json) => Photo(
    id: json['id'],
    treeId: json['treeId'],
    uploadedByUserId: json['uploadedByUserId'],
    url: json['url'],
    caption: json['caption'],
    uploadedAt: DateTime.parse(json['uploadedAt']),
    tags: (json['tags'] as List?)
        ?.map((t) => PhotoTag.fromJson(t))
        .toList() ??
        [],
  );
}

class PhotoTag {
  final String memberId;
  final String memberName;

  PhotoTag({required this.memberId, required this.memberName});

  Map<String, dynamic> toJson() => {
    'memberId': memberId,
    'memberName': memberName,
  };

  factory PhotoTag.fromJson(Map<String, dynamic> json) => PhotoTag(
    memberId: json['memberId'],
    memberName: json['memberName'],
  );
}
