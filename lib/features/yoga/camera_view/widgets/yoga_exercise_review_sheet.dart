import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/common/utils/app_bottom_sheet.dart';
import '../../../../app/common/widgets_lib/flash_snack_bar/flash_snack_bar_show.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../../../widgets/app_loader/app_loading_dots.dart';
import '../controllers/feedback_suggestion_controller.dart';
import '../models/feedback_suggestion_models.dart';

void showYogaExerciseReviewSheet(BuildContext context, String exerciseTitle) {
  final ctrl = Get.find<FeedbackSuggestionsController>();
    final formKey = GlobalKey<FormState>();

    // Always start clean for a new entry
    ctrl.resetForm(); // clears rating, selection, other text, errors, submitting [web:158]

    // Ensure suggestions are ready
    if (ctrl.suggestions.isEmpty && !ctrl.loadingSuggestions.value) {
      Future.microtask(() => ctrl.loadSuggestions());
    }

    showAppModalBottomSheet(
      backgroundColor: AppColors.transparent,
      context: context,
      isScrollControlled: true, // keyboard-safe bottom sheet [web:130]
      builder: (context) {
        // Compact inline loader
        const inlineLoader = AppLoadingDots.compact();

        IconData suggestionIcon(String label) {
          final l = label.toLowerCase();
          if (l.contains('ui')) return Icons.design_services;
          if (l.contains('perf')) return Icons.speed;
          if (l.contains('content')) return Icons.text_snippet;
          if (l.contains('other')) return Icons.lightbulb;
          return Icons.label_outline;
        }

        Color suggestionColor(String label) {
          final l = label.toLowerCase();
          if (l.contains('ui')) return AppColors.grey600;
          if (l.contains('perf')) return AppColors.orange;
          if (l.contains('content')) return AppColors.blue;
          if (l.contains('other')) return AppColors.purple;
          return AppColors.teal800;
        }

        // Full-width, one-per-row tile
        Widget suggestionTile({
          required String label,
          required bool selected,
          required VoidCallback onTap,
          required IconData icon,
          required Color color,
        }) {
          return Semantics(
            button: true,
            selected: selected,
            label: label,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: selected
                      ? color.withValues(alpha: 0.06)
                      : AppColors.grey100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: selected ? color : AppColors.grey300, width: 1.2),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon,
                        size: 18, color: selected ? color : AppColors.teal800),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        label,
                        softWrap: true,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? color : AppColors.grey600,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        Future<void> onSubmit() async {
          final err = ctrl.validateRating();
          if (err != null) {
            FlashSnackbar.show(
              context,
              message: err,
              messageType: MessageType.warning,
              duration: 3,
            ); // GetX snackbar; no local Scaffold needed [web:160][web:660]
            return;
          }

          final ok =
              await ctrl.submitYogaReviewMain(exerciseTitle: exerciseTitle);

          if (!context.mounted) return;

          if (ok) {
            FlashSnackbar.show(
              context,
              message: 'Thanks for your feedback!',
              messageType: MessageType.success,
              duration: 2,
            ); // Non-blocking success popup [web:160][web:660]

            Navigator.of(context)
                .pop(); // close bottom sheet after popup [web:130]
          } else {
            FlashSnackbar.show(
              context,
              message: ctrl.errorMessage.value ?? 'Submit failed',
              messageType: MessageType.error,
              duration: 3,
            ); // Keep sheet open for retry [web:660]
          }
        }

        return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SingleChildScrollView(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.white.withValues(alpha: 0.95),
                          AppColors.white.withValues(alpha: 0.88),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.black12,
                          blurRadius: 10,
                          spreadRadius: 5,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
                          Row(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Container(
                                    height: 4,
                                    width: 40,
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                      color: AppColors.grey300,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close',
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close,
                                    color: AppColors.grey600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.center,
                            child: Text(
                              'Add Review',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: AppColors.teal800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Rating
                          const Padding(
                            padding: EdgeInsets.only(left: 2),
                            child: Text(
                              'Rate your experience:',
                              style: TextStyle(
                                  fontSize: 18, color: AppColors.grey600),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Obx(() {
                            final sel = ctrl.selectedRating
                                .value; // reactive GetX [web:158]
                            return Wrap(
                              alignment: WrapAlignment.start,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                ChoiceChip(
                                  label: const Text('Best'),
                                  avatar: const Icon(Icons.emoji_events,
                                      size: 18, color: AppColors.green),
                                  selected: sel == RatingOption.best,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.best),
                                  selectedColor:
                                      AppColors.green.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.best
                                        ? AppColors.green
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.best
                                        ? AppColors.green
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                                ChoiceChip(
                                  label: const Text('Better'),
                                  avatar: const Icon(Icons.trending_up,
                                      size: 18, color: AppColors.purple),
                                  selected: sel == RatingOption.better,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.better),
                                  selectedColor:
                                      AppColors.purple.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.better
                                        ? AppColors.purple
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.better
                                        ? AppColors.purple
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                                ChoiceChip(
                                  label: const Text('Good'),
                                  avatar: const Icon(Icons.thumb_up,
                                      size: 18, color: AppColors.teal800),
                                  selected: sel == RatingOption.good,
                                  onSelected: (_) =>
                                      ctrl.selectRating(RatingOption.good),
                                  selectedColor:
                                      AppColors.teal800.withValues(alpha: 0.14),
                                  labelStyle: TextStyle(
                                    color: sel == RatingOption.good
                                        ? AppColors.teal800
                                        : AppColors.grey600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: BorderSide(
                                    color: sel == RatingOption.good
                                        ? AppColors.teal800
                                        : AppColors.grey300,
                                    width: 1.2,
                                  ),
                                  backgroundColor: AppColors.grey100,
                                ),
                              ],
                            );
                          }),

                          const SizedBox(height: 24),

                          // Suggestions header + refresh
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(left: 2),
                                child: Text(
                                  'Suggestions (optional):',
                                  style: TextStyle(
                                      fontSize: 18, color: AppColors.grey600),
                                ),
                              ),
                              Obx(
                                () => IconButton(
                                  tooltip: 'Refresh',
                                  onPressed: ctrl.loadingSuggestions.value
                                      ? null
                                      : () => ctrl.loadSuggestions(),
                                  icon: ctrl.loadingSuggestions.value
                                      ? const AppLoadingDots.compact()
                                      : const Icon(Icons.refresh,
                                          color: AppColors.grey600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Obx(() {
                            final loading = ctrl
                                .loadingSuggestions.value; // reactive [web:158]
                            final items =
                                ctrl.suggestions; // reactive [web:158]
                            final selectedId = ctrl.selectedSuggestionId.value;

                            if (loading) {
                              return const Align(
                                  alignment: Alignment.centerLeft,
                                  child: inlineLoader);
                            }
                            if (items.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child:
                                    Text('No suggestions available right now'),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                final c = items[i];
                                final selected = selectedId == c.id;
                                final color = suggestionColor(c.label);
                                return suggestionTile(
                                  label: c.label,
                                  selected: selected,
                                  onTap: () => ctrl.selectSuggestion(c.id),
                                  icon: suggestionIcon(c.label),
                                  color: color,
                                );
                              },
                            );
                          }),

                          // Optional "Other" field
                          Obx(() {
                            final isOther = ctrl.selectedSuggestionId.value ==
                                kOtherChoice.id; // reactive [web:158]
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              switchInCurve: Curves.easeOut,
                              switchOutCurve: Curves.easeIn,
                              child: !isOther
                                  ? const SizedBox.shrink()
                                  : Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: TextFormField(
                                        maxLines: 3,
                                        textInputAction: TextInputAction.done,
                                        onChanged: (v) =>
                                            ctrl.suggestionOtherText.value = v,
                                        decoration: InputDecoration(
                                          labelText:
                                              'Describe your suggestion (optional)',
                                          alignLabelWithHint: true,
                                          filled: true,
                                          fillColor: AppColors.grey100,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: BorderSide.none,
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            borderSide: const BorderSide(
                                                color: AppColors.primaryColor,
                                                width: 2),
                                          ),
                                        ),
                                      ),
                                    ),
                            );
                          }),

                          const SizedBox(height: 24),

                          // Error banner
                          Obx(() {
                            final err =
                                ctrl.errorMessage.value; // reactive [web:158]
                            if (err == null) return const SizedBox.shrink();
                            return Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.red.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color:
                                        AppColors.red.withValues(alpha: 0.5)),
                              ),
                              child: Text(err,
                                  style: const TextStyle(color: AppColors.red)),
                            );
                          }),

                          // Submit
                          Align(
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: 220,
                              child: Obx(
                                () => ElevatedButton(
                                  onPressed: (ctrl.submitting.value ||
                                          ctrl.selectedRating.value == null)
                                      ? null
                                      : onSubmit,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 40, vertical: 15),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    backgroundColor: AppColors.primaryColor,
                                    foregroundColor: AppColors.white,
                                    elevation: 5,
                                  ),
                                  child: ctrl.submitting.value
                                      ? const AppLoadingDots.compact()
                                      : const Text('Submit',
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ),
                          ),
                        ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ).whenComplete(() {
      ctrl.resetForm();
    });
}
