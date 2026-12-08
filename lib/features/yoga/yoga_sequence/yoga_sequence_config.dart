/// Sequence yoga metadata from API / launch args (e.g. Surya Namaskaram).
class YogaSequenceConfig {
  const YogaSequenceConfig({
    required this.isSequence,
    this.totalSteps = 1,
    this.steps = const [],
    this.stepImages = const {},
  });

  final bool isSequence;
  final int totalSteps;
  final List<YogaSequenceStepMeta> steps;
  final Map<String, String> stepImages;

  factory YogaSequenceConfig.fromYogaMap(Map<String, dynamic>? data) {
    if (data == null) return const YogaSequenceConfig(isSequence: false);
    final isSeq = data['is_sequence'] == true ||
        data['is_sequence'] == 1 ||
        data['isSequence'] == true;
    if (!isSeq) return const YogaSequenceConfig(isSequence: false);

    final rawSteps = data['steps'];
    final steps = <YogaSequenceStepMeta>[];
    if (rawSteps is List) {
      for (var i = 0; i < rawSteps.length; i++) {
        final m = rawSteps[i];
        if (m is Map) {
          steps.add(YogaSequenceStepMeta.fromMap(Map<String, dynamic>.from(m), i));
        }
      }
    }

    final total = (data['total_steps'] as num?)?.toInt() ??
        (data['totalSteps'] as num?)?.toInt() ??
        steps.length;

    final imagesRaw = data['step_images'] ?? data['stepImages'];
    final stepImages = <String, String>{};
    if (imagesRaw is Map) {
      for (final e in imagesRaw.entries) {
        stepImages[e.key.toString()] = e.value.toString();
      }
    }

    return YogaSequenceConfig(
      isSequence: true,
      totalSteps: total > 0 ? total : steps.length,
      steps: steps,
      stepImages: stepImages,
    );
  }

  String? imageFileForStepIndex(int index) {
    final key = 'step_${index + 1}';
    final fromMap = stepImages[key];
    if (fromMap != null && fromMap.trim().isNotEmpty) return fromMap.trim();
    if (index >= 0 && index < steps.length) {
      final name = steps[index].imageFileName.trim();
      if (name.isNotEmpty) return name;
    }
    return null;
  }

  /// Full URL for pose reference image (never returns bare filenames for UI).
  String? imageUrlForStepIndex(int index, String imageBaseUrl) {
    final file = imageFileForStepIndex(index);
    if (file == null || file.isEmpty) return null;
    if (file.startsWith('http://') || file.startsWith('https://')) return file;
    final base = imageBaseUrl.endsWith('/') ? imageBaseUrl : '$imageBaseUrl/';
    return '$base${file.replaceFirst(RegExp(r'^/+'), '')}';
  }

  List<String> stepNameList() {
    if (steps.isEmpty) return const [];
    return List.generate(
      totalSteps > 0 ? totalSteps : steps.length,
      (i) => stepTitle(i),
    );
  }

  String stepTitle(int index) {
    if (index >= 0 && index < steps.length) {
      final t = steps[index].title.trim();
      if (t.isNotEmpty) return t;
    }
    return 'Step ${index + 1}';
  }
}

class YogaSequenceStepMeta {
  const YogaSequenceStepMeta({
    required this.stepNumber,
    required this.title,
    this.description = '',
    this.poseType = '',
    this.imageFileName = '',
  });

  final int stepNumber;
  final String title;
  final String description;
  final String poseType;
  final String imageFileName;

  factory YogaSequenceStepMeta.fromMap(Map<String, dynamic> m, int fallbackIndex) {
    return YogaSequenceStepMeta(
      stepNumber: (m['step_number'] as num?)?.toInt() ?? fallbackIndex + 1,
      title: (m['title'] ?? m['poseName'] ?? '').toString(),
      description: (m['description'] ?? '').toString(),
      poseType: (m['pose_type'] ?? m['poseType'] ?? '').toString(),
      imageFileName:
          (m['image_file_name'] ?? m['imageFileName'] ?? '').toString(),
    );
  }
}
