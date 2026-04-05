import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/photo.dart';

class PhotoProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  final Map<String, Photo> _photos = {};

  List<Photo> getPhotosForTree(String treeId) {
    return _photos.values.where((p) => p.treeId == treeId).toList()
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
  }

  List<Photo> getPhotosForMember(String memberId) {
    return _photos.values
        .where((p) => p.tags.any((t) => t.memberId == memberId))
        .toList()
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
  }

  Photo addPhoto({
    required String treeId,
    required String uploadedByUserId,
    required String url,
    String? caption,
    List<PhotoTag>? tags,
  }) {
    final photo = Photo(
      id: _uuid.v4(),
      treeId: treeId,
      uploadedByUserId: uploadedByUserId,
      url: url,
      caption: caption,
      uploadedAt: DateTime.now(),
      tags: tags,
    );
    _photos[photo.id] = photo;
    notifyListeners();
    return photo;
  }

  void addTagToPhoto(String photoId, PhotoTag tag) {
    final photo = _photos[photoId];
    if (photo == null) return;
    if (!photo.tags.any((t) => t.memberId == tag.memberId)) {
      photo.tags.add(tag);
      notifyListeners();
    }
  }

  void removeTagFromPhoto(String photoId, String memberId) {
    final photo = _photos[photoId];
    if (photo == null) return;
    photo.tags.removeWhere((t) => t.memberId == memberId);
    notifyListeners();
  }

  void deletePhoto(String photoId) {
    _photos.remove(photoId);
    notifyListeners();
  }

  void updateCaption(String photoId, String caption) {
    final photo = _photos[photoId];
    if (photo == null) return;
    photo.caption = caption;
    notifyListeners();
  }

  Photo? getPhoto(String id) => _photos[id];
}
