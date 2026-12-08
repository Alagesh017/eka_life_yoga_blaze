// lib/views/exercise_detail_page.dart

// ignore_for_file: use_key_in_widget_constructors

import 'package:flutter/material.dart';
import '../model/exercise_model.dart';

class ExerciseDetailPage extends StatelessWidget {
  final Exercise exercise;

  const ExerciseDetailPage({required this.exercise});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(exercise.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.network(exercise.imagePath),
            const SizedBox(height: 20),
            Text(
              exercise.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
