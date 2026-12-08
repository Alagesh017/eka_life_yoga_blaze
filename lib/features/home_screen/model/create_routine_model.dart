class CreateYogaRoutine {
  final String name;
  final String description;
  final String createdBy;
  final String role;
  final String imagePath;
List<String> selectedPoses = [];

  CreateYogaRoutine({
    required this.name,
    required this.description,
    required this.createdBy,
    required this.role,
    required this.imagePath,
  });
 void setSelectedPoses(List<String> poses) {
    selectedPoses = poses;
  }
  // Convert CreateYogaRoutine to JSON
  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "description": description,
      "created_by": createdBy,
      "role": role,
      "image_path": imagePath,
    };
  }
}
