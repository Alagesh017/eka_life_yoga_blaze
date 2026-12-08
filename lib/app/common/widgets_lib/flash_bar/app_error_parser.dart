import 'package:flutter/material.dart';

import '../../constants/error_messages.dart';

class AppErrorParser {
  late final String message;

  AppErrorParser({required String message}) {
    this.message = message.isEmpty ? ErrorMessages.systemError : message;
  }

  List<InlineSpan> parseErrorMessage() {
    return [
      TextSpan(text: message),
      const TextSpan(text: '.'),
    ];
  }
}
