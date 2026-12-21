import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../app/core/config/product_ui_config.dart';
import '../../../../../app/core/config/yoga_test_mode.dart';
import '../../../../../styles/themes/app_colors.dart';
import '../../../view/helpers/home_screen_theme.dart';
import '../../../view/helpers/routine_today_progress_helper.dart';
import 'yoga_pose_grid_layout.dart';

typedef TodayYogaProgressResolver = PoseDayProgressSummary Function(
  Map<String, dynamic> pose,
);

/// Header + search field; results float in a full-width overlay below the field.
class TodayYogaHubSearchStrip extends StatefulWidget {
  const TodayYogaHubSearchStrip({
    super.key,
    required this.yogas,
    required this.progressFor,
    required this.isTestUser,
    required this.onPoseAction,
  });

  final List<Map<String, dynamic>> yogas;
  final TodayYogaProgressResolver progressFor;
  final bool isTestUser;
  final void Function(Map<String, dynamic> yoga) onPoseAction;

  @override
  State<TodayYogaHubSearchStrip> createState() => TodayYogaHubSearchStripState();
}

class TodayYogaHubSearchStripState extends State<TodayYogaHubSearchStrip> {
  final _searchAnchorKey = GlobalKey();
  final _queryCtrl = TextEditingController();
  final _focusNode = FocusNode();
  OverlayEntry? _overlayEntry;
  bool _closingPanel = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
    _queryCtrl.addListener(_onQueryChanged);
  }

  void _onFocusChanged() {
    if (_closingPanel) return;
    setState(() {});
    if (_focusNode.hasFocus) {
      _showOverlay();
    } else {
      _hideOverlay();
    }
  }

  void _onQueryChanged() {
    _overlayEntry?.markNeedsBuild();
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant TodayYogaHubSearchStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_overlayEntry != null) {
      _overlayEntry!.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _hideOverlay();
    _queryCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _query => _queryCtrl.text;

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.yogas;
    return widget.yogas.where((y) {
      final name = RoutineTodayProgressHelper.poseDisplayName(y).toLowerCase();
      final category =
          (y['category_name'] ?? y['category'] ?? '').toString().toLowerCase();
      return name.contains(q) || category.contains(q);
    }).toList();
  }

  bool get isPanelOpen => _overlayEntry != null || _focusNode.hasFocus;

  /// Closes the search panel; returns true when something was open.
  bool closeIfOpen() {
    if (!isPanelOpen) return false;
    _closePanel();
    return true;
  }

  void _closePanel() {
    _closingPanel = true;
    _hideOverlay();
    _focusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _closingPanel = false;
        setState(() {});
      }
    });
    if (mounted) setState(() {});
  }

  void _showOverlay() {
    if (!mounted) return;
    _hideOverlay();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_focusNode.hasFocus) return;
      final overlay = Overlay.maybeOf(context, rootOverlay: true);
      if (overlay == null) return;

      _overlayEntry = OverlayEntry(
        builder: (ctx) => Positioned.fill(
          child: _SearchResultsOverlay(
            searchAnchorKey: _searchAnchorKey,
            results: _filtered,
            query: _query,
            progressFor: widget.progressFor,
            isTestUser: widget.isTestUser,
            onDismiss: _closePanel,
            onPoseAction: (yoga) {
              _closePanel();
              widget.onPoseAction(yoga);
            },
          ),
        ),
      );
      overlay.insert(_overlayEntry!);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _overlayEntry?.markNeedsBuild();
      });
    });
  }

  void _hideOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final muted = HomeScreenTheme.mutedText(context);
    final border = HomeScreenTheme.isDark(context)
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.grey200;
    final focused = _focusNode.hasFocus;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        8,
        YogaPoseGridLayout.horizontalPadding,
        4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Yoga Hub • Practice & Flow',
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
              color: HomeScreenTheme.bodyText(context),
            ),
          ),
          const SizedBox(height: 10),
          Material(
            key: _searchAnchorKey,
            color: HomeScreenTheme.cardSurface(context),
            elevation: focused ? 2 : 0,
            shadowColor: Colors.black.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: focused
                    ? HomeScreenTheme.detailPrimary(context)
                    : border,
                width: focused ? 1.2 : 1,
              ),
            ),
            child: TextField(
              controller: _queryCtrl,
              focusNode: _focusNode,
              onTap: _showOverlay,
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: HomeScreenTheme.bodyText(context),
                ),
                decoration: InputDecoration(
                  hintText: 'Search practices, routines, poses…',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                  prefixIcon:
                      Icon(Icons.search_rounded, size: 22, color: muted),
                  suffixIcon: focused || _query.isNotEmpty
                      ? IconButton(
                          tooltip: 'Close search',
                          icon:
                              Icon(Icons.close_rounded, size: 20, color: muted),
                          onPressed: () {
                            _queryCtrl.clear();
                            _closePanel();
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 12,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchResultsOverlay extends StatelessWidget {
  static const double _gapBelowSearch = 14;
  static const double _panelRadius = 20;

  const _SearchResultsOverlay({
    required this.searchAnchorKey,
    required this.results,
    required this.query,
    required this.progressFor,
    required this.isTestUser,
    required this.onDismiss,
    required this.onPoseAction,
  });

  final GlobalKey searchAnchorKey;
  final List<Map<String, dynamic>> results;
  final String query;
  final TodayYogaProgressResolver progressFor;
  final bool isTestUser;
  final VoidCallback onDismiss;
  final void Function(Map<String, dynamic> yoga) onPoseAction;

  @override
  Widget build(BuildContext context) {
    final sideInset = YogaPoseGridLayout.horizontalPadding;
    final screenH = MediaQuery.sizeOf(context).height;
    final maxPanelH = screenH * 0.42;
    final border = HomeScreenTheme.isDark(context)
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.grey200;
    final muted = HomeScreenTheme.mutedText(context);

    final anchorCtx = searchAnchorKey.currentContext;
    final box = anchorCtx?.findRenderObject() as RenderBox?;
    double? panelTop;
    if (box != null && box.hasSize) {
      final anchorBottom =
          box.localToGlobal(Offset(0, box.size.height)).dy;
      panelTop = anchorBottom + _gapBelowSearch;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ModalBarrier(
          color: Colors.black.withValues(alpha: 0.28),
          dismissible: true,
          onDismiss: onDismiss,
        ),
        if (panelTop != null)
          Positioned(
            left: sideInset,
            right: sideInset,
            top: panelTop,
            height: maxPanelH,
            child: GestureDetector(
              onTap: () {},
              behavior: HitTestBehavior.opaque,
              child: Material(
            color: HomeScreenTheme.cardSurface(context),
            elevation: 18,
            shadowColor: Colors.black.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(_panelRadius),
            clipBehavior: Clip.antiAlias,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_panelRadius),
                border: Border.all(color: border, width: 1.1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SearchOverlayHeader(onClose: onDismiss),
                  Expanded(
                    child: results.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                query.trim().isEmpty
                                    ? 'No poses scheduled for today.'
                                    : 'No poses match your search.',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                            itemCount: results.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: HomeScreenTheme.isDark(context)
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : AppColors.grey200,
                            ),
                            itemBuilder: (context, index) {
                              final yoga = results[index];
                              final progress = progressFor(yoga);
                              final imageUrl =
                                  (yoga['image_url'] as String?) ??
                                      (yoga['yoga_detail']?['image_url']
                                          as String?);
                              return _SearchResultRow(
                                yoga: yoga,
                                imageUrl: imageUrl,
                                progress: progress,
                                isTestUser: isTestUser,
                                onAction: () => onPoseAction(yoga),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchOverlayHeader extends StatelessWidget {
  const _SearchOverlayHeader({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final border = HomeScreenTheme.isDark(context)
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.grey200;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 20,
            color: HomeScreenTheme.detailPrimary(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Search poses',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: HomeScreenTheme.headingText(context),
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            tooltip: 'Close',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.close_rounded,
              size: 22,
              color: HomeScreenTheme.mutedText(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({
    required this.yoga,
    required this.imageUrl,
    required this.progress,
    required this.isTestUser,
    required this.onAction,
  });

  final Map<String, dynamic> yoga;
  final String? imageUrl;
  final PoseDayProgressSummary progress;
  final bool isTestUser;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final name = RoutineTodayProgressHelper.poseDisplayName(yoga);
    final percent = progress.isFullyDone
        ? 100
        : progress.timePercent.round().clamp(0, 100);
    final status = _statusLabel(progress, isTestUser);
    final statusColor = _statusColor(context, progress, isTestUser);
    final accent = HomeScreenTheme.detailPrimary(context);
    final available = YogaTestMode.enabled ||
        ProductUiConfig.planGatedContentAvailable(
          yoga['is_available'] as bool? ??
              yoga['yoga_detail']?['is_available'] as bool? ??
              true,
        );

    final action = _actionSpec(progress, isTestUser, available);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 56,
              height: 56,
              child: _SearchPoseThumb(imageUrl: imageUrl, accent: accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: HomeScreenTheme.bodyText(context),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        status,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$percent%',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: HomeScreenTheme.mutedText(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _SmallActionButton(
            label: action.label,
            enabled: action.enabled,
            onPressed: action.enabled ? onAction : null,
          ),
        ],
      ),
    );
  }

  static String _statusLabel(PoseDayProgressSummary p, bool isTestUser) {
    if (isTestUser) return 'Start';
    if (p.isFullyDone) return 'Complete';
    if (p.partialContinueExhausted) return 'Incomplete';
    if (p.hasAnyProgress) return 'Incomplete';
    return 'Not started';
  }

  static Color _statusColor(
    BuildContext context,
    PoseDayProgressSummary p,
    bool isTestUser,
  ) {
    if (isTestUser) return HomeScreenTheme.detailPrimary(context);
    if (p.isFullyDone) return AppColors.green600;
    if (p.partialContinueExhausted) return AppColors.orange;
    if (p.hasAnyProgress) return AppColors.orange;
    return HomeScreenTheme.mutedText(context);
  }

  static _ActionSpec _actionSpec(
    PoseDayProgressSummary p,
    bool isTestUser,
    bool available,
  ) {
    final envTest = YogaTestMode.enabled;
    if (!available && !envTest) {
      return const _ActionSpec(label: 'Locked', enabled: false);
    }
    if (isTestUser || envTest) {
      if (p.isFullyDone) {
        return const _ActionSpec(label: 'Redo', enabled: true);
      }
      if (p.partialContinueExhausted || p.hasAnyProgress) {
        return const _ActionSpec(label: 'Continue', enabled: true);
      }
      return const _ActionSpec(label: 'Start', enabled: true);
    }
    if (p.isFullyDone) {
      return const _ActionSpec(label: 'Done', enabled: false);
    }
    if (p.partialContinueExhausted) {
      return const _ActionSpec(label: 'Done', enabled: false);
    }
    if (p.hasAnyProgress) {
      return const _ActionSpec(label: 'Continue', enabled: true);
    }
    return const _ActionSpec(label: 'Start', enabled: true);
  }
}

class _SearchPoseThumb extends StatelessWidget {
  const _SearchPoseThumb({required this.imageUrl, required this.accent});

  final String? imageUrl;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return ColoredBox(
        color: HomeScreenTheme.accentSurface(context),
        child: Icon(Icons.self_improvement, color: accent, size: 28),
      );
    }
    return Image.network(
      imageUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => ColoredBox(
        color: HomeScreenTheme.accentSurface(context),
        child: Icon(Icons.self_improvement, color: accent, size: 28),
      ),
    );
  }
}

class _ActionSpec {
  const _ActionSpec({required this.label, required this.enabled});
  final String label;
  final bool enabled;
}

class _SmallActionButton extends StatelessWidget {
  const _SmallActionButton({
    required this.label,
    required this.enabled,
    this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = HomeScreenTheme.detailPrimary(context);
    final bg = enabled
        ? accent
        : (HomeScreenTheme.isDark(context)
            ? Colors.white.withValues(alpha: 0.08)
            : AppColors.grey200);
    final fg = enabled
        ? Colors.white
        : HomeScreenTheme.mutedText(context).withValues(alpha: 0.85);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}