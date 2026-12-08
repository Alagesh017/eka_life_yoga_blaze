// lib/models/exercise_model.dart

class Exercise {
  final String title;
  final String imagePath;
  final double metValue;

  Exercise({required this.title, required this.imagePath,required this.metValue});

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      title: json['title'],
      imagePath: json['imagePath'],
      metValue: json['metValue']
    );
  }
}
