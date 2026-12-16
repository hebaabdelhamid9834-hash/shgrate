import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:flutter/material.dart';

// Toast without relying on platform channels.
// Uses AppSnackBar for consistent, modern floating notifications.
class ToastComponent {
  static void showDialog(
    String msg, {
    dynamic duration,
    dynamic gravity,
    AppSnackBarType? type,
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final Duration resolvedDuration;
    if (duration is Duration) {
      resolvedDuration = duration;
    } else if (duration is int && duration > 0) {
      resolvedDuration = Duration(seconds: duration);
    } else {
      resolvedDuration = const Duration(seconds: 3);
    }

    AppSnackBar.show(
      msg,
      type: type ?? AppSnackBar.inferType(msg),
      title: title,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: resolvedDuration,
    );
  }
}
