import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../helpers/custom_routine_theme.dart';
import 'yoga_models.dart';

class PreviewDialogWidget extends StatelessWidget {
  const PreviewDialogWidget({
    super.key,
    required this.daysOrder,
    required this.plans,
    required this.scrollController,
  });

  final List<SelectDaysEntity> daysOrder;
  final Map<int, DayPlan> plans;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          controller: scrollController,
          children: daysOrder.map((d) {
            final p = plans[d.id]!;
            if (p.items.isEmpty) return const SizedBox.shrink();
            return Card(
              elevation: 0,
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.grey200),
              ),
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.dayName,
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: CustomRoutineTheme.headingText(context))),
                    const SizedBox(height: 6),
                    ...p.items.map((it) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _PreviewThumb(imageUrl: it.pose.imageUrl),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  it.pose.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.lato(
                                    color: CustomRoutineTheme.bodyText(context),
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.teal100,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${it.sets} x ${it.seconds}s',
                                  style: GoogleFonts.poppins(
                                      color: CustomRoutineTheme.headingText(context),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _PreviewThumb extends StatelessWidget {
  const _PreviewThumb({required this.imageUrl});
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(10);
    const double w = 48, h = 48;

    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: border,
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.image,
          color: CustomRoutineTheme.primaryTeal(context),
          size: 18,
        ),
      );
    }

    return ClipRRect(
      borderRadius: border,
      child: Image.network(
        imageUrl!,
        width: w,
        height: h,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            color: AppColors.grey100,
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: CustomRoutineTheme.primaryTeal(context),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stack) {
          return Container(
            width: w,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: border,
            ),
            child: const Icon(Icons.broken_image_outlined,
                color: AppColors.grey, size: 18),
          );
        },
      ),
    );
  }
}
