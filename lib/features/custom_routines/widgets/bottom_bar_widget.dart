import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../features/home_screen/view/helpers/home_screen_theme.dart';
import '../../../styles/themes/app_button_theme.dart';
import '../../../styles/themes/app_colors.dart';
import '../helpers/custom_routine_theme.dart';

class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.totalSelected,
    required this.onPreview,
    required this.onCreate,
    required this.isEdit,
    this.previewButtonKey,
    this.saveButtonKey,
  });

  final int totalSelected;
  final VoidCallback onPreview;
  final VoidCallback? onCreate;
  final bool isEdit;
  final GlobalKey? previewButtonKey;
  final GlobalKey? saveButtonKey;

  @override
  Widget build(BuildContext context) {
    final bool hasSelection = totalSelected > 0;
    return SafeArea(
      child: Semantics(
        container: true,
        label: 'Routine actions',
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: HomeScreenTheme.appBarSolidFill(context)
                .withValues(alpha: 0.92),
            boxShadow: [
              BoxShadow(
                color: CustomRoutineTheme.cardShadow(context),
                blurRadius: 20,
                offset: const Offset(0, -6),
              ),
            ],
            border: Border(
              top: BorderSide(
                color: CustomRoutineTheme.border(context),
                width: 1.0,
              ),
            ),
          ),
          child: Row(
            children: [
              // Preview button
              Expanded(
                child: FilledButton.tonal(
                  key: previewButtonKey,
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    onPreview();
                  },
                  style: AppButtonTheme.tonalActionStyle(
                    Theme.of(context).brightness,
                  ).copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(vertical: 16),
                    ),
                    side: WidgetStatePropertyAll(
                      BorderSide(color: CustomRoutineTheme.border(context)),
                    ),
                    shape: const WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                  ),
                  child: Text(
                    'Preview',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppButtonTheme.actionTonalOnFill(
                        Theme.of(context).brightness,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Create/Update Routine button with count
              Expanded(
                flex: 2,
                child: FilledButton(
                  key: saveButtonKey,
                  onPressed: onCreate == null
                      ? null
                      : () {
                          HapticFeedback.heavyImpact();
                          onCreate!();
                        },
                  style: AppButtonTheme.filledActionStyle(
                    Theme.of(context).brightness,
                  ).copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    ),
                    shape: const WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(16)),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, color: AppColors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          hasSelection
                              ? (isEdit
                                  ? 'Update Routine ($totalSelected)'
                                  : 'Create Routine ($totalSelected)')
                              : (isEdit ? 'Update Routine' : 'Create Routine'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
