import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:one_context/one_context.dart';

/// Semantic visual variants for [AppSnackBar].
enum AppSnackBarType {
  success,
  error,
  warning,
  info,
  cart,
}

class _AppSnackBarStyle {
  const _AppSnackBarStyle({
    required this.accent,
    required this.icon,
    required this.actionBg,
  });

  final Color accent;
  final IconData icon;
  final Color actionBg;
}

/// Centralized, modern floating SnackBar builder and presenter for Shgarde.
class AppSnackBar {
  AppSnackBar._();

  static const _surfaceStart = Color(0xFF1E293B);
  static const _surfaceEnd = Color(0xFF0F172A);

  static const List<String> _errorKeywords = [
    'خطأ',
    'فشل',
    'لم يتم',
    'غير صحيح',
    'غير صالح',
    'مرفوض',
    'تعذر',
    'لا يمكن',
    'error',
    'fail',
    'failed',
    'invalid',
    'wrong',
    'denied',
    'unable',
    'exception',
    'not available',
    'unavailable',
  ];

  static const List<String> _warningKeywords = [
    'يرجى',
    'الرجاء',
    'لازم',
    'مطلوب',
    'فارغ',
    'فارغة',
    'نفد',
    'نفدت',
    'تحذير',
    'تنبيه',
    'أدخل',
    'اختر',
    'please',
    'required',
    'empty',
    'out of stock',
    'minimum',
    'maximum',
    'warning',
    'must',
    'login',
    'no link',
    'unknown link',
  ];

  static const List<String> _successKeywords = [
    'بنجاح',
    'تمت',
    'تم ',
    'تم نسخ',
    'تم النسخ',
    'أضيف',
    'تم الحفظ',
    'تم التحديث',
    'تم التحويل',
    'success',
    'successfully',
    'added',
    'copied',
    'saved',
    'updated',
    'completed',
    'converted',
    'verified',
  ];

  /// Default app-wide [SnackBarThemeData] for fallback Material snackbars.
  static SnackBarThemeData themeData() {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _surfaceStart,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      contentTextStyle: const TextStyle(
        color: Color(0xFFF8FAFC),
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        fontFamily: 'PublicSansSerif',
        fontFamilyFallback: ['NotoSans'],
      ),
      actionTextColor: const Color(0xFF38BDF8),
    );
  }

  /// Infers a semantic [AppSnackBarType] from a localized or raw message string.
  static AppSnackBarType inferType(String message) {
    final normalized = message.trim().toLowerCase();
    if (normalized.isEmpty) return AppSnackBarType.info;

    // Check error/negation phrases first so negated strings (e.g. "لم يتم الإضافة")
    // do not falsely classify as success.
    for (final keyword in _errorKeywords) {
      if (normalized.contains(keyword)) return AppSnackBarType.error;
    }
    for (final keyword in _warningKeywords) {
      if (normalized.contains(keyword)) return AppSnackBarType.warning;
    }
    for (final keyword in _successKeywords) {
      if (normalized.contains(keyword)) return AppSnackBarType.success;
    }
    return AppSnackBarType.info;
  }

  static _AppSnackBarStyle _styleFor(AppSnackBarType type) {
    switch (type) {
      case AppSnackBarType.success:
        return const _AppSnackBarStyle(
          accent: Color(0xFF22C55E),
          icon: Icons.check_circle_rounded,
          actionBg: Color(0xFF16A34A),
        );
      case AppSnackBarType.error:
        return const _AppSnackBarStyle(
          accent: Color(0xFFEF4444),
          icon: Icons.error_rounded,
          actionBg: Color(0xFFDC2626),
        );
      case AppSnackBarType.warning:
        return const _AppSnackBarStyle(
          accent: Color(0xFFF59E0B),
          icon: Icons.warning_amber_rounded,
          actionBg: Color(0xFFD97706),
        );
      case AppSnackBarType.info:
        return const _AppSnackBarStyle(
          accent: Color(0xFF38BDF8),
          icon: Icons.info_rounded,
          actionBg: MyTheme.accent_color,
        );
      case AppSnackBarType.cart:
        return const _AppSnackBarStyle(
          accent: Color(0xFF22C55E),
          icon: Icons.shopping_bag_rounded,
          actionBg: MyTheme.accent_color,
        );
    }
  }

  /// Builds a styled floating [SnackBar] widget ready for [ScaffoldMessenger].
  static SnackBar build({
    required String message,
    String? title,
    AppSnackBarType type = AppSnackBarType.info,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
    bool? showCloseIcon,
    bool showProgress = true,
    EdgeInsetsGeometry? margin,
    TextDirection? textDirection,
  }) {
    final style = _styleFor(type);
    return SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.down,
      margin: margin ?? const EdgeInsets.fromLTRB(16, 0, 16, 14),
      duration: duration,
      content: _AppSnackBarContent(
        message: message,
        title: title,
        style: style,
        icon: icon ?? style.icon,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        showCloseIcon: showCloseIcon ?? (actionLabel == null),
        showProgress: showProgress,
        textDirection: textDirection,
      ),
    );
  }

  /// Displays a floating [AppSnackBar], replacing any currently visible SnackBar.
  static void show(
    String message, {
    BuildContext? context,
    String? title,
    AppSnackBarType type = AppSnackBarType.info,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
    TextDirection? textDirection,
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;

    final resolvedContext = context ?? OneContext().context;
    if (resolvedContext == null) return;

    final messenger = ScaffoldMessenger.maybeOf(resolvedContext);
    if (messenger == null) return;

    if (enableHaptic) {
      if (type == AppSnackBarType.error || type == AppSnackBarType.warning) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }

    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(
      build(
        message: trimmed,
        title: title,
        type: type,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        showCloseIcon: showCloseIcon,
        showProgress: showProgress,
        margin: margin,
        textDirection: textDirection,
      ),
    );
  }

  /// Shows a success-styled floating SnackBar.
  static void success(
    String message, {
    BuildContext? context,
    String? title,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
  }) {
    show(
      message,
      context: context,
      title: title,
      type: AppSnackBarType.success,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: showCloseIcon,
      showProgress: showProgress,
      enableHaptic: enableHaptic,
      margin: margin,
    );
  }

  /// Shows an error-styled floating SnackBar.
  static void error(
    String message, {
    BuildContext? context,
    String? title,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
  }) {
    show(
      message,
      context: context,
      title: title,
      type: AppSnackBarType.error,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: showCloseIcon,
      showProgress: showProgress,
      enableHaptic: enableHaptic,
      margin: margin,
    );
  }

  /// Shows a warning-styled floating SnackBar.
  static void warning(
    String message, {
    BuildContext? context,
    String? title,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
  }) {
    show(
      message,
      context: context,
      title: title,
      type: AppSnackBarType.warning,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: showCloseIcon,
      showProgress: showProgress,
      enableHaptic: enableHaptic,
      margin: margin,
    );
  }

  /// Shows an info-styled floating SnackBar.
  static void info(
    String message, {
    BuildContext? context,
    String? title,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
  }) {
    show(
      message,
      context: context,
      title: title,
      type: AppSnackBarType.info,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: showCloseIcon,
      showProgress: showProgress,
      enableHaptic: enableHaptic,
      margin: margin,
    );
  }

  /// Shows a cart-styled floating SnackBar with an optional action button.
  static void cart(
    String message, {
    BuildContext? context,
    String? title,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
    bool? showCloseIcon,
    bool showProgress = true,
    bool enableHaptic = true,
    EdgeInsetsGeometry? margin,
  }) {
    show(
      message,
      context: context,
      title: title,
      type: AppSnackBarType.cart,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: showCloseIcon,
      showProgress: showProgress,
      enableHaptic: enableHaptic,
      margin: margin,
    );
  }
}

class _AppSnackBarContent extends StatelessWidget {
  const _AppSnackBarContent({
    required this.message,
    required this.style,
    required this.icon,
    required this.duration,
    required this.showCloseIcon,
    required this.showProgress,
    this.title,
    this.actionLabel,
    this.onAction,
    this.textDirection,
  });

  final String message;
  final String? title;
  final _AppSnackBarStyle style;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final bool showCloseIcon;
  final bool showProgress;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final resolvedDirection =
        textDirection ?? Directionality.maybeOf(context) ?? TextDirection.rtl;
    final hasAction = actionLabel != null && onAction != null;

    return Directionality(
      textDirection: resolvedDirection,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppSnackBar._surfaceStart,
              AppSnackBar._surfaceEnd,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: style.accent.withValues(alpha: 0.32),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.26),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: style.accent.withValues(alpha: 0.14),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.72, end: 1.0),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(11),
                          color: style.accent.withValues(alpha: 0.16),
                          border: Border.all(
                            color: style.accent.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          icon,
                          color: style.accent,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title != null && title!.trim().isNotEmpty) ...[
                            Text(
                              title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            message,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: title != null ? 12.5 : 13.5,
                              fontWeight: title != null
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                              color: title != null
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFFF8FAFC),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasAction) ...[
                      const SizedBox(width: 10),
                      Material(
                        color: style.actionBg,
                        borderRadius: BorderRadius.circular(10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            ScaffoldMessenger.maybeOf(context)
                                ?.hideCurrentSnackBar();
                            onAction!();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Text(
                              actionLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (showCloseIcon) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: Colors.white.withValues(alpha: 0.08),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            ScaffoldMessenger.maybeOf(context)
                                ?.hideCurrentSnackBar();
                          },
                          child: const SizedBox(
                            width: 28,
                            height: 28,
                            child: Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (showProgress)
                SizedBox(
                  height: 3,
                  width: double.infinity,
                  child: ColoredBox(
                    color: Colors.white.withValues(alpha: 0.08),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 1.0, end: 0.0),
                      duration: duration,
                      builder: (context, value, _) {
                        return FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: value.clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  style.accent.withValues(alpha: 0.7),
                                  style.accent,
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
