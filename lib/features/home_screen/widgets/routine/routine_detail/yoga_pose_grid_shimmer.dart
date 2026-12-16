import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../view/helpers/home_screen_theme.dart';
import 'yoga_pose_grid_layout.dart';

/// Skeleton grid for today's yoga poses (refresh / initial yoga load only).
class YogaPoseGridShimmer extends StatelessWidget {
  const YogaPoseGridShimmer({
    super.key,
    this.itemCount = 4,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: HomeScreenTheme.shimmerBase(context),
      highlightColor: HomeScreenTheme.shimmerHighlight(context),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: YogaPoseGridLayout.gridDelegate(context),
        itemCount: itemCount,
        itemBuilder: (_, __) => const _ShimmerPoseCard(),
      ),
    );
  }
}

class YogaPoseGridShimmerSliver extends StatelessWidget {
  const YogaPoseGridShimmerSliver({
    super.key,
    required this.itemCount,
  });

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        YogaPoseGridLayout.horizontalPadding,
        YogaPoseGridLayout.gridTopGap,
        YogaPoseGridLayout.horizontalPadding,
        0,
      ),
      sliver: SliverToBoxAdapter(
        child: YogaPoseGridShimmer(itemCount: itemCount),
      ),
    );
  }
}

class _ShimmerPoseCard extends StatelessWidget {
  const _ShimmerPoseCard();

  static const _bone = Colors.white;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: HomeScreenTheme.cardSurface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HomeScreenTheme.border(context).withValues(alpha: 0.35),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _bone,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: _bone,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 56,
                      decoration: BoxDecoration(
                        color: _bone,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: _bone,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                height: 10,
                width: 28,
                decoration: BoxDecoration(
                  color: _bone,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
          const Spacer(),
          Align(
            alignment: Alignment.bottomRight,
            child: Container(
              height: 26,
              width: 52,
              decoration: BoxDecoration(
                color: _bone,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}