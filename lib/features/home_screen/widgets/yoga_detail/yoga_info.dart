import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controller/yoga_detail_controller.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import 'section_header.dart';

class YogaInfo extends StatelessWidget {
  final String? controllerTag;
  final bool showTitle;

  const YogaInfo({
    super.key,
    this.controllerTag,
    this.showTitle = true,
  });

  static String _coerceText(dynamic v) {
    if (v == null) return '';
    if (v is String) return v.trim();
    if (v is List) {
      return v.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).join('\n');
    }
    return v.toString().trim();
  }

  /// Benefits live in `description` in `yoga_main` (see DB). Also accept aliases / casing.
  static String _benefitsRaw(Map<String, dynamic> data) {
    const preferred = ['description', 'benefits', 'benefit', 'summary'];
    for (final key in preferred) {
      final s = _coerceText(data[key]);
      if (s.isNotEmpty) return s;
    }
    for (final e in data.entries) {
      if (e.key.toLowerCase() == 'description') {
        final s = _coerceText(e.value);
        if (s.isNotEmpty) return s;
      }
    }
    return '';
  }

  /// Split on common bullet characters (DB/UI may use • · ∙ etc., not only U+2022).
  static final RegExp _bulletSplit = RegExp(
    r'\s*[\u2022\u2023\u2043\u2219\u00B7\u25E6\u25AA•·]\s*',
  );

  List<String> _benefitLines(String description) {
    final trimmed = description.trim();
    if (trimmed.isEmpty) return [];

    final hasBulletChar = _bulletSplit.hasMatch(trimmed) ||
        trimmed.contains('•') ||
        trimmed.contains('\u2022');

    var parts = trimmed
        .split(_bulletSplit)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // Plain prose without bullets: one paragraph or newline-separated lines
    if (parts.length == 1 && !hasBulletChar) {
      parts = trimmed
          .split(RegExp(r'[\r\n]+'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    if (parts.isEmpty) return [trimmed];
    return parts;
  }

  List<Widget> _buildBenefitItems(BuildContext context, String description) {
    final items = _benefitLines(description);
    final checkColor = HomeScreenTheme.isDark(context)
        ? AppColors.teal400
        : AppColors.teal700;

    return items.map((item) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Icon(
                Icons.check_circle,
                size: 18,
                color: checkColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.trim(),
                style: GoogleFonts.openSans(
                  fontSize: 15,
                  color: HomeScreenTheme.bodyText(context),
                  height: 1.5,
                ),
                textAlign: TextAlign.left,
                softWrap: true,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  YogaDetailController? _tryController() {
    final tag = controllerTag;
    if (tag != null && tag.isNotEmpty) {
      if (!Get.isRegistered<YogaDetailController>(tag: tag)) {
        return null;
      }
      return Get.find<YogaDetailController>(tag: tag);
    }
    if (!Get.isRegistered<YogaDetailController>()) {
      return null;
    }
    return Get.find<YogaDetailController>();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final ctrl = _tryController();
      if (ctrl == null) return const SizedBox.shrink();
      final data = ctrl.yogaData.value;
      if (data == null) return const SizedBox.shrink();

      final benefitText = _benefitsRaw(data);

      return Column(
        children: [
          if (showTitle) ...[
            const SizedBox(height: 8),
            Text(
              data['title'] ?? '',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: HomeScreenTheme.headingText(context),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Benefits / description card
          Card(
            color: HomeScreenTheme.cardSurface(context),
            elevation: 0,
            shadowColor: HomeScreenTheme.cardShadow(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: HomeScreenTheme.border(context)),
            ),
            child: Column(
              children: [
                const SectionHeader(icon: Icons.spa, title: "Benefits"),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: benefitText.isEmpty
                        ? [
                            Text(
                              'Benefits are not available for this pose in the catalog yet.',
                              style: GoogleFonts.openSans(
                                fontSize: 14,
                                color: HomeScreenTheme.mutedText(context),
                                height: 1.5,
                              ),
                            ),
                          ]
                        : _buildBenefitItems(context, benefitText),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      );
    });
  }
}
