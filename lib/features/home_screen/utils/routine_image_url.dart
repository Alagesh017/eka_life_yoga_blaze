import '../../../app/core/config/env_config.dart';
import '../model/yoga_routine.dart';

String resolveRoutineImageUrl(YogaRoutine routine) {
  final direct = routine.imageUrl?.trim();
  if (direct != null && direct.isNotEmpty) return direct;

  final path = routine.imagePath?.trim();
  if (path == null || path.isEmpty) return '';
  if (path.startsWith('http://') || path.startsWith('https://')) return path;

  final base = EnvConfig.imageBaseUrl.trim();
  if (base.isEmpty) return path;

  final fileName = path.contains('/') ? path.split('/').last : path;
  final containerRoot = base.replaceAll(RegExp(r'/Vfit_Yoga_Images/?$'), '');
  return '$containerRoot/routines/$fileName';
}