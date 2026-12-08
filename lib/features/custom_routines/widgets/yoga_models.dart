import 'package:flutter/material.dart';

import '../../../features/select_dates_page/modal/select_days_entity.dart';

class YogaCategory {
  final int id;
  final String name;
  YogaCategory({required this.id, required this.name});
  factory YogaCategory.fromJson(Map<String, dynamic> json) {
    return YogaCategory(
      id: json['category_id'] as int,
      name: json['category_name'] as String,
    );
  }
}

class YogaPose {
  final int id;
  final String title;
  final int categoryId;
  final String? imagePath;

  YogaPose({
    required this.id,
    required this.title,
    required this.categoryId,
    this.imagePath,
  });

  factory YogaPose.fromJson(Map<String, dynamic> json) {
    final rawYogaId = json['yoga_id'] ?? json['id'] ?? json['yogaId'];
    final rawCategoryId =
        json['category_id'] ?? json['categoryId'] ?? json['categoryID'];
    final rawImage = json['imagePath'] ?? json['image_path'] ?? json['image'];

    return YogaPose(
      id: int.parse(rawYogaId.toString()),
      title: json['title'] as String,
      categoryId: int.parse(rawCategoryId.toString()),
      imagePath: rawImage?.toString(),
    );
  }

  String? get imageUrl {
    final p = imagePath?.trim();
    if (p == null || p.isEmpty) return null;
    return 'https://vfitgymimages.blob.core.windows.net/assets-live/Vfit_Yoga_Images/$p';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YogaPose && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class DayPoseItem {
  DayPoseItem({
    required this.pose,
    int sets = 2,
    int seconds = 20,
  })  : setsCtrl = TextEditingController(text: sets.toString()),
        secsCtrl = TextEditingController(text: seconds.toString());

  final YogaPose pose;
  final TextEditingController setsCtrl;
  final TextEditingController secsCtrl;

  int get sets => int.tryParse(setsCtrl.text) ?? 0;
  int get seconds => int.tryParse(secsCtrl.text) ?? 0;

  Map<String, dynamic> toJson() => {
        "yoga_id": pose.id,
        "yoga_name": pose.title,
        "category_id": pose.categoryId,
        "sets": sets,
        "seconds": seconds,
      };
}

class DayPlan {
  DayPlan({required this.day});
  final SelectDaysEntity day;
  final List<DayPoseItem> items = [];
}
