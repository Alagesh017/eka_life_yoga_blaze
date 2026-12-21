import 'package:flutter/material.dart';

class MeditationProgram {
  const MeditationProgram({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.baseColor,
    required this.accentColor,
    required this.icon,
    required this.featureKeys,
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final Color baseColor;
  final Color accentColor;
  final IconData icon;
  final List<String> featureKeys;

  int get sessionCount => featureKeys.length;
}

/// Four explore cards — techniques may appear in more than one program.
abstract final class MeditationPrograms {
  static const focusFlow = MeditationProgram(
    id: 'focus_flow',
    title: 'Focus & Flow',
    subtitle: 'Clarity · steady mind',
    description: 'Rhythmic breath work to sharpen attention and ease mental noise.',
    baseColor: Color(0xFF1A2F4A),
    accentColor: Color(0xFF6CB4F5),
    icon: Icons.adjust_rounded,
    featureKeys: [
      'box_breathing',
      'alternate_nostril_breathing',
      'bumblebee_breath',
    ],
  );

  static const deepSleep = MeditationProgram(
    id: 'deep_sleep',
    title: 'Deep Sleep & Rest',
    subtitle: 'Unwind · restore',
    description: 'Slow, calming patterns that help your body settle for deeper rest.',
    baseColor: Color(0xFF2A2348),
    accentColor: Color(0xFF9B7EDE),
    icon: Icons.nightlight_round,
    featureKeys: [
      '4_7_8_breathing',
      'deep_belly_breathing',
      'pursed_lip_breathing',
    ],
  );

  static const emotionalBalance = MeditationProgram(
    id: 'emotional_balance',
    title: 'Emotional Balance',
    subtitle: 'Ground · release',
    description: 'Gentle techniques to steady mood and reconnect with your breath.',
    baseColor: Color(0xFF2C3442),
    accentColor: Color(0xFFE8A87C),
    icon: Icons.favorite_rounded,
    featureKeys: [
      'deep_belly_breathing',
      'alternate_nostril_breathing',
      'lions_breath',
      'balloon_breathing',
    ],
  );

  static const ambientSoundscapes = MeditationProgram(
    id: 'ambient_soundscapes',
    title: 'Ambient Soundscapes',
    subtitle: 'Sound · sensation',
    description: 'Hum, tone, and playful breath — immersive calm for body and ears.',
    baseColor: Color(0xFF123D3C),
    accentColor: Color(0xFF5AD4C8),
    icon: Icons.music_note_rounded,
    featureKeys: [
      'bumblebee_breath',
      'balloon_breathing',
      'lions_breath',
      'box_breathing',
    ],
  );

  static const List<MeditationProgram> all = [
    focusFlow,
    deepSleep,
    emotionalBalance,
    ambientSoundscapes,
  ];
}