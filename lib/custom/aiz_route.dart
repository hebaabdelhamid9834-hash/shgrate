import 'package:active_ecommerce_cms_demo_app/data_model/address_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/otp.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/select_address.dart';
import 'package:active_ecommerce_cms_demo_app/screens/profile.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AIZRoute {
  static final otpRoute = Otp(
    title: "تحقق من حسابك",
  );

  static Future<T?> push<T extends Object?>(BuildContext context, Widget route) {
    if (_isMailVerifiedRoute(route)) {
      return Navigator.push(context, MaterialPageRoute(builder: (context) => otpRoute));
    }
    return Navigator.push(context, MaterialPageRoute(builder: (context) => route));
  }

  static Future<T?> slideLeft<T extends Object?>(BuildContext context, Widget route) {
    if (_isMailVerifiedRoute(route)) {
      return Navigator.push(context, _leftTransition<T>(otpRoute));
    }

    return Navigator.push(context, _leftTransition<T>(route));
  }

  static Future<T?> slideRight<T extends Object?>(BuildContext context, Widget route) {
    if (_isMailVerifiedRoute(route)) {
      return Navigator.push(context, _rightTransition<T>(otpRoute));
    }
    return Navigator.push(context, _rightTransition<T>(route));
  }

  static Route<T> _leftTransition<T extends Object?>(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final isRtl = app_language_rtl.$ ?? true;
        final begin = !isRtl ? const Offset(-1.0, 0.0) : const Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeOutCubic;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }

  static Route<T> _rightTransition<T extends Object?>(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final isRtl = app_language_rtl.$ ?? true;
        final begin = !isRtl ? const Offset(1.0, 0.0) : const Offset(-1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeOutCubic;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }

  static CustomTransitionPage<void> rightTransition(
    Widget page, {
    LocalKey? key,
    String? name,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      name: name,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      child: page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final isRtl = app_language_rtl.$ ?? true;
        final begin = !isRtl ? const Offset(1.0, 0.0) : const Offset(-1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.easeOutCubic;

        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }

  static bool _isMailVerifiedRoute(Widget widget) {
    bool mailVerifiedRoute = false;
    mailVerifiedRoute = <Type>[SelectAddress, Address, Profile].any((element) => widget.runtimeType == element);
    if (is_logged_in.$ && mailVerifiedRoute && SystemConfig.systemUser != null) {
      return !(SystemConfig.systemUser!.emailVerified ?? true);
    }
    return false;
  }
}
