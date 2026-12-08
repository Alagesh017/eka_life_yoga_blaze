import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'daily_activity_share_card.dart';

const String _kAndroidAppDownloadLink =
    'https://play.google.com/store/apps/details?id=com.dce.educer&pcampaignid=web_share';
const String _kIosAppDownloadLink =
    'https://apps.apple.com/in/app/educer/id6742685074';

class ActivityShareHelper {
  static final GlobalKey _cardKey = GlobalKey();

  static Future<void> shareActivityAsImage({
    required BuildContext context,
    required String userName,
    required int steps,
    required int stepGoal,
    required double calories,
    required double distanceKm,
    required int activeMinutes,
    required int yogaDone,
    required int yogaTotal,
  }) async {
    final overlayEntry = _showCardOverlay(
      context,
      userName: userName,
      steps: steps,
      stepGoal: stepGoal,
      calories: calories,
      distanceKm: distanceKm,
      activeMinutes: activeMinutes,
      yogaDone: yogaDone,
      yogaTotal: yogaTotal,
    );

    await Future.delayed(const Duration(milliseconds: 400));

    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        overlayEntry.remove();
        _shareTextOnly(
          steps: steps,
          stepGoal: stepGoal,
          calories: calories,
          yogaDone: yogaDone,
          yogaTotal: yogaTotal,
          userName: userName,
        );
        return;
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        overlayEntry.remove();
        return;
      }

      final bytes = byteData.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/educer_activity.png');
      await file.writeAsBytes(bytes);

      overlayEntry.remove();

      final now = DateTime.now();
      final text = _buildShareText(
        userName: userName,
        steps: steps,
        stepGoal: stepGoal,
        calories: calories,
        yogaDone: yogaDone,
        yogaTotal: yogaTotal,
        date: now,
      );

      await Share.shareXFiles(
        [XFile(file.path)],
        text: text,
        subject: 'My Daily Activity on Eka Life Yoga',
      );
    } catch (_) {
      overlayEntry.remove();
      _shareTextOnly(
        steps: steps,
        stepGoal: stepGoal,
        calories: calories,
        yogaDone: yogaDone,
        yogaTotal: yogaTotal,
        userName: userName,
      );
    }
  }

  static OverlayEntry _showCardOverlay(
    BuildContext context, {
    required String userName,
    required int steps,
    required int stepGoal,
    required double calories,
    required double distanceKm,
    required int activeMinutes,
    required int yogaDone,
    required int yogaTotal,
  }) {
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -2000,
        top: -2000,
        child: Material(
          type: MaterialType.transparency,
          child: RepaintBoundary(
            key: _cardKey,
            child: DailyActivityShareCard(
              userName: userName,
              steps: steps,
              stepGoal: stepGoal,
              calories: calories,
              distanceKm: distanceKm,
              activeMinutes: activeMinutes,
              yogaDone: yogaDone,
              yogaTotal: yogaTotal,
              date: DateTime.now(),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(entry);
    return entry;
  }

  static void _shareTextOnly({
    required String userName,
    required int steps,
    required int stepGoal,
    required double calories,
    required int yogaDone,
    required int yogaTotal,
  }) {
    final text = _buildShareText(
      userName: userName,
      steps: steps,
      stepGoal: stepGoal,
      calories: calories,
      yogaDone: yogaDone,
      yogaTotal: yogaTotal,
      date: DateTime.now(),
    );
    Share.share(text, subject: 'My Daily Activity on Eka Life Yoga');
  }

  static String _buildShareText({
    required String userName,
    required int steps,
    required int stepGoal,
    required double calories,
    required int yogaDone,
    required int yogaTotal,
    required DateTime date,
  }) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final dateStr =
        '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
    final pct = ((steps / stepGoal) * 100).clamp(0, 100).toStringAsFixed(0);
    final yogaLine =
        yogaTotal > 0 ? '\n🧘 Yoga: $yogaDone of $yogaTotal poses' : '';
    final greeting = userName.isNotEmpty ? 'Hey! $userName here 👋\n\n' : '';

    return '$greeting🏃 My Daily Activity — $dateStr\n'
        '━━━━━━━━━━━━━━━━━━━\n'
        '🚶 Steps: ${_fmt(steps)} / ${_fmt(stepGoal)} ($pct%)\n'
        '🔥 Calories burned: ${calories.toStringAsFixed(0)} kcal$yogaLine\n\n'
        '💪 Stay active every day!\n\n'
        '📱 Download Eka Life Yoga:\n'
        'Android: $_kAndroidAppDownloadLink\n'
        'iOS: $_kIosAppDownloadLink\n\n'
        '#EkaLifeYoga #DailyFitness #StepChallenge #YogaLife #HealthyLiving';
  }

  static String _fmt(int n) {
    if (n >= 1000) {
      final s = n.toString();
      final rem = s.length % 3;
      final buf = StringBuffer();
      for (var i = 0; i < s.length; i++) {
        if (i > 0 && (i - rem) % 3 == 0) buf.write(',');
        buf.write(s[i]);
      }
      return buf.toString();
    }
    return n.toString();
  }
}
