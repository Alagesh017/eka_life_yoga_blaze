import 'package:flutter/material.dart';

import '../../../widgets/buttons/profile_flow_dual_nav.dart';

class NextButton extends StatelessWidget {
  final Future<void> Function()? onNext;

  const NextButton({super.key, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return ProfileFlowDualNav(
      showBack: false,
      nextLabel: 'Next',
      onNext: onNext == null ? null : () => onNext!(),
    );
  }
}