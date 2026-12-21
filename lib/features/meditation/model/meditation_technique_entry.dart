import 'package:flutter/material.dart';

import '../view/generic_breathing_screen.dart';

class MeditationTechniqueEntry {
  final String featureKey;
  final String title;
  final String subtitle;
  final String description;
  final Color color;
  final String thumbnailPath;
  final BreathingConfig config;

  const MeditationTechniqueEntry({
    required this.featureKey,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.color,
    required this.thumbnailPath,
    required this.config,
  });
}