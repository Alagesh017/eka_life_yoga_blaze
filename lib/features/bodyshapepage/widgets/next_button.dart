import 'package:flutter/material.dart';

import '../../../widgets/buttons/profile_flow_dual_nav.dart';

class NextButton extends StatelessWidget {
  final Future<void> Function()? onNext;
  final Future<void> Function()? onSkip;

  const NextButton({
    super.key,
    required this.onNext,
    this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return ProfileFlowDualNav(
      showBack: false,
      showSkip: onSkip != null,
      skipLabel: 'Skip now',
      onSkip: onSkip == null ? null : () => onSkip!(),
      nextLabel: 'Next',
      onNext: onNext == null ? null : () => onNext!(),
    );
  }
}