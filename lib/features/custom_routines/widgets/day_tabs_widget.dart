import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../styles/themes/app_colors.dart';
import '../../select_dates_page/modal/select_days_entity.dart';
import '../helpers/custom_routine_theme.dart';

class DayTabsWidget extends StatelessWidget {
  const DayTabsWidget({
    super.key,
    required this.tabController,
    required this.daysOrder,
    required this.plans,
    required this.currentIndex,
    required this.onTabTapped,
    required this.onRemoveDay,
    required this.canScrollLeft,
    required this.canScrollRight,
    this.tabsKey,
    this.removeDayButtonKey,
  });

  final TabController tabController;
  final List<SelectDaysEntity> daysOrder;
  final Map<int, dynamic> plans;
  final int currentIndex;
  final void Function(int) onTabTapped;
  final void Function(SelectDaysEntity) onRemoveDay;
  final bool canScrollLeft;
  final bool canScrollRight;
  final GlobalKey? tabsKey;
  final GlobalKey? removeDayButtonKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) => false,
          child: Container(
            key: tabsKey,
            height: 56,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: CustomRoutineTheme.cardSurface(context),
              border: Border.all(
                color: CustomRoutineTheme.border(context),
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: CustomRoutineTheme.cardShadow(context),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              controller: tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: EdgeInsets.zero,
              onTap: onTabTapped,
              indicatorSize: TabBarIndicatorSize.tab,
              labelPadding: const EdgeInsets.symmetric(horizontal: 6),
              indicatorPadding: EdgeInsets.zero,
              indicator: BoxDecoration(
                color: CustomRoutineTheme.primaryTeal(context),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: CustomRoutineTheme.primaryTeal(context)
                        .withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: AppColors.white,
              unselectedLabelColor: CustomRoutineTheme.bodyText(context),
              dividerColor: AppColors.transparent,
              tabs: List.generate(daysOrder.length, (i) {
                final d = daysOrder[i];
                final cnt = plans[d.id]!.items.length;
                final isSelected = currentIndex == i;
                return Tab(
                  key: ValueKey('day-tab-${d.id}'),
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          d.dayName,
                          style: GoogleFonts.poppins(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 13.5,
                            letterSpacing: 0.2,
                            color: isSelected
                                ? AppColors.white
                                : CustomRoutineTheme.bodyText(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.white
                                : CustomRoutineTheme.elevatedSurface(context),
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? null
                                : Border.all(
                                    color: CustomRoutineTheme.border(context),
                                    width: 1,
                                  ),
                          ),
                          child: Text(
                            '$cnt',
                            style: GoogleFonts.poppins(
                              color:
                                  isSelected
                                      ? CustomRoutineTheme.primaryTeal(context)
                                      : CustomRoutineTheme.mutedText(context),
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        if (daysOrder.length > 1) const SizedBox(width: 6),
                        if (daysOrder.length > 1)
                          Tooltip(
                            message: 'Remove ${d.dayName}',
                            child: InkWell(
                              key: i == 0 ? removeDayButtonKey : null,
                              onTap: () => onRemoveDay(d),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.white.withValues(alpha: 0.2)
                                      : AppColors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? AppColors.white
                                      : CustomRoutineTheme.mutedText(context),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        // Left swipe indicator
        if (canScrollLeft)
          Positioned(
            left: 0,
            top: 20,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: canScrollLeft ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: CustomRoutineTheme.primaryTeal(context),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.chevron_left,
                      color: AppColors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Right swipe indicator
        if (canScrollRight)
          Positioned(
            right: 0,
            top: 20,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: canScrollRight ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: CustomRoutineTheme.primaryTeal(context),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.black.withValues(alpha: 0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.chevron_right,
                      color: AppColors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
