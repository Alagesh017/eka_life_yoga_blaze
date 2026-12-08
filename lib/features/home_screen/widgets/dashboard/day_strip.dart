import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/services.dart';
import '../../../../styles/themes/app_colors.dart';
import '../../view/helpers/home_screen_theme.dart';
import '../../controller/home_controller.dart';

class DayStrip extends StatelessWidget {
  DayStrip({super.key});

  static const int _cardsPerPage = 4;
  static const double _tileHeight = 80.0;
  static const double _cardGap = 6.0;
  static const Color _dotActive = Color(0xFFE91E8C);
  static const Color _dotInactive = Color(0xFFD1D5DB);
  /// Aligns with [WeeklyStatsDashboard] / greeting card side inset.
  static const double _sectionHorizontalMargin = 16.0;
  final _DayStripController _controller =
      Get.isRegistered<_DayStripController>(tag: 'day-strip')
          ? Get.find<_DayStripController>(tag: 'day-strip')
          : Get.put(_DayStripController(), tag: 'day-strip', permanent: false);

  // Asset paths for ISO weekdays: 1=Mon .. 7=Sun
  static const Map<int, String> _dayAssetPaths = {
    1: 'assets/mon.png',
    2: 'assets/tue.png',
    3: 'assets/wed.png',
    4: 'assets/thu.png',
    5: 'assets/fri.png',
    6: 'assets/sat.png',
    7: 'assets/sun.png',
  };

  // Normalize labels: replace NBSP with ASCII space and collapse whitespace
  String _norm(String s) {
    final withoutNbsp = s.replaceAll('\u00A0', ' ');
    return withoutNbsp.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  int _pageForIndex(int index) => index ~/ _cardsPerPage;

  void _goToDayIndex(int index, {bool animated = true}) {
    final page = _pageForIndex(index);
    if (!_controller.pageController.hasClients) return;
    if (animated) {
      _controller.pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _controller.pageController.jumpToPage(page);
    }
    _controller.currentPage.value = page;
  }

  void _precacheDayImages(BuildContext context) {
    for (final path in _dayAssetPaths.values) {
      precacheImage(AssetImage(path), context);
    }
  }

  int _hashDays(List<Map<String, dynamic>> days) {
    int h = 0;
    for (final d in days) {
      final rawId = d['id'];
      final id = rawId is int ? rawId : int.tryParse('$rawId') ?? -1;
      h = 31 * h + id;
    }
    return h;
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.imagesPrecahced.value) {
      _precacheDayImages(context);
      _controller.imagesPrecahced.value = true;
    }

    final c = HomeController.to;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Obx(() {
      // Updated reads from controller.state
      final selectedId = c.state.selectedDay.value;
      final days = c.preferredDays;

      _controller.currentPage.value;
      final daysHash = _hashDays(days);
      if (daysHash != _controller.lastDaysHash.value) {
        _controller.lastDaysHash.value = daysHash;
        _controller.didInitialScroll.value = false;
      }

      if (!_controller.didInitialScroll.value &&
          days.isNotEmpty &&
          selectedId != 0) {
        final selIndex = days.indexWhere((d) {
          final rawId = d['id'];
          final id = rawId is int ? rawId : int.tryParse('$rawId') ?? -1;
          return id == selectedId;
        });
        if (selIndex >= 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _goToDayIndex(selIndex, animated: false);
            _controller.didInitialScroll.value = true;
          });
        } else {
          _controller.didInitialScroll.value = true;
        }
      }

      if (_controller.lastSelected.value != selectedId &&
          days.isNotEmpty &&
          selectedId != 0) {
        _controller.lastSelected.value = selectedId;
        final idx = days.indexWhere((d) {
          final rawId = d['id'];
          final id = rawId is int ? rawId : int.tryParse('$rawId') ?? -1;
          return id == selectedId;
        });
        if (idx >= 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _goToDayIndex(idx, animated: true);
          });
        }
      }

      if (c.state.isLoading.value) {
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _sectionHorizontalMargin,
          ),
          child: SizedBox(
            height: _tileHeight + 22,
            child: Row(
              children: List.generate(
                _cardsPerPage,
                (i) => Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: i == 0 ? 0 : _cardGap / 2,
                      right: i == _cardsPerPage - 1 ? 0 : _cardGap / 2,
                    ),
                    child: const _SkeletonTile(height: _tileHeight),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      if (days.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _sectionHorizontalMargin,
          ),
          child: Text(
            'No days selected. Tap Edit days to choose your schedule.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        );
      }

      final pageCount = (days.length / _cardsPerPage).ceil().clamp(1, 99);
      if (_controller.currentPage.value >= pageCount) {
        _controller.currentPage.value = pageCount - 1;
      }

      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _sectionHorizontalMargin,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: _tileHeight,
              child: PageView.builder(
                controller: _controller.pageController,
                allowImplicitScrolling: false,
                onPageChanged: (p) => _controller.currentPage.value = p,
                itemCount: pageCount,
                itemBuilder: (context, page) {
                  return Row(
                    children: List.generate(_cardsPerPage, (slot) {
                      final index = page * _cardsPerPage + slot;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: slot == 0 ? 0 : _cardGap / 2,
                            right: slot == _cardsPerPage - 1 ? 0 : _cardGap / 2,
                          ),
                          child: index >= days.length
                              ? const SizedBox.shrink()
                              : _buildDayTile(
                                  context,
                                  c,
                                  days[index],
                                  index,
                                  scheme,
                                ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _PageDots(
              count: pageCount,
              index: _controller.currentPage.value.clamp(0, pageCount - 1),
              activeColor: _dotActive,
              inactiveColor: _dotInactive,
            ),
          ],
        ),
      );
    });
  }

  Widget _buildDayTile(
    BuildContext context,
    HomeController c,
    Map<String, dynamic> day,
    int index,
    ColorScheme scheme,
  ) {
    final selectedId = c.state.selectedDay.value;
    final rawId = day['id'];
    final id = rawId is int ? rawId : int.tryParse('$rawId') ?? -1;
    final isSelected = selectedId == id;
    final short = _norm('${day['short_name'] ?? ''}');
    final name = _norm('${day['day_name'] ?? ''}');
    final isToday = DateTime.now().weekday == id;
    final radius = BorderRadius.circular(14.0);
    final assetPath = _dayAssetPaths[id];
    final isDark = HomeScreenTheme.isDark(context);
    final selectedLabelColor =
        isDark ? AppColors.black90 : AppColors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: _tileHeight,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: isSelected ? scheme.primary : scheme.surface,
        border: Border.all(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () {
            HapticFeedback.selectionClick();
            c.selectDay(id);
            _goToDayIndex(index, animated: true);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: isSelected
                          ? AppColors.white
                          : scheme.surfaceContainerHighest,
                      child: assetPath != null
                          ? ClipOval(
                              child: Image.asset(
                                assetPath,
                                width: 32,
                                height: 32,
                                fit: BoxFit.cover,
                              ),
                            )
                          : _InitialsFallback(
                              short: short,
                              isSelected: isSelected,
                              isDark: isDark,
                            ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected
                            ? selectedLabelColor
                            : scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              if (isToday)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.black90 : AppColors.white)
                          : _dotActive,
                      shape: BoxShape.circle,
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

class _InitialsFallback extends StatelessWidget {
  final String short;
  final bool isSelected;
  final bool isDark;
  const _InitialsFallback({
    required this.short,
    required this.isSelected,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selectedFg =
        isDark ? AppColors.black90 : AppColors.white;
    return Text(
      short,
      style: TextStyle(
        color: isSelected ? selectedFg : scheme.onSurface,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.count,
    required this.index,
    required this.activeColor,
    required this.inactiveColor,
  });

  final int count;
  final int index;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == index;
        return Container(
          width: 7,
          height: 7,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? activeColor : inactiveColor,
          ),
        );
      }),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  final double height;

  const _SkeletonTile({required this.height});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18.0),
        gradient: LinearGradient(
          colors: [
            scheme.surface,
            scheme.surfaceContainerHighest.withValues(alpha: 0.65),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40.0,
              height: 40.0,
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 6.0),
            Container(
              width: 56.0,
              height: 10.0,
              decoration: BoxDecoration(
                color: AppColors.whiteFDFDFD,
                borderRadius: BorderRadius.circular(4.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayStripController extends GetxController {
  final PageController pageController = PageController();
  final RxInt currentPage = 0.obs;
  final RxBool didInitialScroll = false.obs;
  final RxInt lastDaysHash = 0.obs;
  final RxInt lastSelected = (-1).obs;
  final RxBool imagesPrecahced = false.obs;

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
