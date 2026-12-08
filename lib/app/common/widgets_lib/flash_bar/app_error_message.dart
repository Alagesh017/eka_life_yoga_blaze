import 'package:flutter/material.dart';

import '../../../../styles/themes/app_colors.dart';
import 'app_error_parser.dart';

enum ErrorType {
  customText,
  systemError,
  successText,
}

class AppErrorMessage extends StatelessWidget {
  final ErrorType type;
  final String errorMessage;
  final String code;

  const AppErrorMessage({
    super.key,
    required this.type,
    required this.errorMessage,
    required this.code,
  });

  @override
  Widget build(BuildContext context) {
    final errorParser = AppErrorParser(message: errorMessage);
    switch (type) {
      case ErrorType.customText:
      case ErrorType.successText:
        {
          return Text(
            errorMessage,
            style: const TextStyle(color: AppColors.white),
          );
        }
      case ErrorType.systemError:
        return RichText(
          key: const Key('System-Error-Content'),
          text: TextSpan(
            style: const TextStyle(color: AppColors.white),
            children: errorParser.parseErrorMessage(),
          ),
        );
    }
  }
}
