import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../styles/themes/app_colors.dart';
import 'daily_activity_share_card.dart';

const String _kAndroidAppDownloadLink =
    'https://play.google.com/store/apps/details?id=com.dce.educer&pcampaignid=web_share';
const String _kIosAppDownloadLink =
    'https://apps.apple.com/in/app/educer/id6742685074';

class _SharePreviewController extends GetxController {
  final GlobalKey cardKey = GlobalKey();
  final RxBool sharing = false.obs;
}

class SharePreviewBottomSheet extends StatelessWidget {
  final String userName;
  final int steps;
  final int stepGoal;
  final double calories;
  final double distanceKm;
  final int activeMinutes;
  final int yogaDone;
  final int yogaTotal;
  late final _SharePreviewController _ctrl;

  SharePreviewBottomSheet({
    super.key,
    required this.userName,
    required this.steps,
    required this.stepGoal,
    required this.calories,
    required this.distanceKm,
    required this.activeMinutes,
    required this.yogaDone,
    required this.yogaTotal,
  }) {
    _ctrl = Get.isRegistered<_SharePreviewController>()
        ? Get.find<_SharePreviewController>()
        : Get.put(_SharePreviewController());
  }

  static Future<void> show(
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
    return showModalBottomSheet(
      context: context,
      sheetAnimationStyle: AnimationStyle.noAnimation,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (_) => SharePreviewBottomSheet(
        userName: userName,
        steps: steps,
        stepGoal: stepGoal,
        calories: calories,
        distanceKm: distanceKm,
        activeMinutes: activeMinutes,
        yogaDone: yogaDone,
        yogaTotal: yogaTotal,
      ),
    );
  }

  Future<void> _share() async {
    if (_ctrl.sharing.value) return;
    _ctrl.sharing.value = true;

    try {
      // Capture the visible card as image
      final boundary =
          _ctrl.cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

        if (byteData != null) {
          final bytes = byteData.buffer.asUint8List();
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/educer_activity.png');
          await file.writeAsBytes(bytes);

          if (Get.context?.mounted ?? false) Navigator.of(Get.context!).pop();

          await Share.shareXFiles(
            [XFile(file.path)],
            text: _buildShareText(),
            subject: 'My Daily Activity on Eka Life Yoga',
          );
          return;
        }
      }

      // Fallback: text only
      if (Get.context?.mounted ?? false) Navigator.of(Get.context!).pop();
      await Share.share(
        _buildShareText(),
        subject: 'My Daily Activity on Eka Life Yoga',
      );
    } catch (_) {
      _ctrl.sharing.value = false;
    }
  }

  String _buildShareText() {
    final now = DateTime.now();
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
        '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
    final pct = ((steps / stepGoal) * 100)
        .clamp(0, 100)
        .toStringAsFixed(0);
    final yogaLine =
        yogaTotal > 0 ? '\n🧘 Yoga: $yogaDone of $yogaTotal poses' : '';
    final greeting =
        userName.isNotEmpty ? 'Hey! $userName here 👋\n\n' : '';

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

  String _fmt(int n) {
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

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.92, end: 1.0),
      builder: (context, value, child) => Transform.scale(
        scale: value,
        alignment: Alignment.bottomCenter,
        child: child,
      ),
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          constraints: BoxConstraints(maxHeight: screenH * 0.86),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F8F8),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 28,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHandle(),
                const SizedBox(height: 10),
                _buildHeader(),
                const SizedBox(height: 10),
                _buildCardPreview(),
                const SizedBox(height: 8),
                _buildHashtagRow(),
                const SizedBox(height: 10),
                _buildShareButton(),
                const SizedBox(height: 4),
                _buildCancelButton(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.tealStart, AppColors.tealEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.ios_share_rounded,
              color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Share Your Activity',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.deepTeal,
              ),
            ),
            Text(
              'Preview before posting',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.grey600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCardPreview() {
    return RepaintBoundary(
      key: _ctrl.cardKey,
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
    );
  }

  Widget _buildHashtagRow() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.grey300),
      ),
      child: Row(
        children: [
          const Icon(Icons.tag_rounded, color: AppColors.teal600, size: 14),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '#EkaLifeYoga  #DailyFitness  #StepChallenge  #YogaLife',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.grey600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return Obx(
      () {
        final sharing = _ctrl.sharing.value;
        return GestureDetector(
          onTap: sharing ? null : _share,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              gradient: sharing
                  ? const LinearGradient(
                      colors: [AppColors.teal700, AppColors.teal700])
                  : const LinearGradient(
                      colors: [
                        AppColors.tealStart,
                        AppColors.tealMid,
                        AppColors.tealEnd
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.tealStart.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Center(
              child: sharing
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Preparing…',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.share_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          'Post to Social Media',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCancelButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: SizedBox(
        width: double.infinity,
        height: 44,
        child: Center(
          child: Text(
            'Cancel',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.grey600,
            ),
          ),
        ),
      ),
    );
  }
}
