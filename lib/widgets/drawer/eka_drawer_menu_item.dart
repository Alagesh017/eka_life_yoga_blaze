import 'package:flutter/material.dart';

class EkaDrawerMenuItem {
  const EkaDrawerMenuItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? badge;
}

class EkaDrawerSection {
  const EkaDrawerSection({
    required this.title,
    required this.items,
  });

  final String title;
  final List<EkaDrawerMenuItem> items;
}