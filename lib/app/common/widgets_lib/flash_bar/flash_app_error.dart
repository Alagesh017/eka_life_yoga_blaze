import 'package:flash/flash.dart';
import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import '../texts/text_scale_clamp.dart';
import 'app_error_message.dart';

class FlashAppError extends StatelessWidget {
  final String message;
  final ErrorType errorType;
  final String code;
  final FlashController<dynamic> controller;

  const FlashAppError(this.message, this.errorType, this.code, this.controller,
      {super.key});

  @override
  Widget build(BuildContext context) {
    return _flashBar(
      children: [
        const Icon(Icons.error, color: AppColors.white),
        const SizedBox(width: 20),
        Flexible(
          child: AppErrorMessage(
            type: errorType,
            errorMessage: message,
            code: code,
          ),
        )
      ],
    );
  }

  Widget _flashBar({required List<Widget> children}) {
    return TextScaleClamp(
      child: FlashBar(
        controller: controller,
        content: Row(
          children: children,
        ),
      ),
    );
  }
}
