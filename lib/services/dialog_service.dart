import 'package:flutter/material.dart';
import 'package:goalify/widgets/error_dialog.dart';

class DialogService {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static void showErrorDialog(String title, String content, VoidCallback onRetry) {
    if (navigatorKey.currentContext != null) {
      showDialog(
        context: navigatorKey.currentContext!,
        builder: (context) => ErrorDialog(
          title: title,
          content: content,
          onRetry: onRetry,
        ),
      );
    }
  }
}
