class YogaPose {
  final int id;
  final int categoryId;
  final String title;
  final String description;
  final String imagePath;
  final double? metValue;
  final String? videoPath;
  final bool isAvailable;

  YogaPose({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.imagePath,
    required this.metValue,
    required this.videoPath,
    this.isAvailable = true,
  });

  // Safe int parse helper
  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  static double? _asDoubleNullable(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse('$v');
  }

  static String _asString(dynamic v) =>
      v is String ? v : (v == null ? '' : '$v');

  factory YogaPose.fromJson(Map<String, dynamic> json) {
    // Accept multiple possible keys from the API
    final id = _asInt(json['id'] ?? json['pose_id'] ?? json['yoga_id']);
    final categoryId = _asInt(json['category_id'] ?? json['cat_id']);
    final title = _asString(json['title'] ?? json['name']);
    final description = _asString(json['description'] ?? json['desc']);
    final imagePath = _asString(json['imagePath'] ??
        json['image_path'] ??
        json['image_url'] ??
        json['image']);
    final metValue = _asDoubleNullable(json['met_value'] ?? json['met']);
    final videoPath = json['videoPath'] as String? ??
        json['video_path'] as String? ??
        json['video_url'] as String?;
    final isAvailable = json['is_available'] as bool? ?? true;

    return YogaPose(
      id: id,
      categoryId: categoryId,
      title: title,
      description: description,
      imagePath: imagePath,
      metValue: metValue,
      videoPath: videoPath,
      isAvailable: isAvailable,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category_id': categoryId,
      'title': title,
      'description': description,
      'image_path': imagePath,
      'met_value': metValue,
      'video_path': videoPath,
    };
  }
}
