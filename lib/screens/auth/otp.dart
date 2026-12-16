import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/main.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/auth_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class Otp extends StatefulWidget {
  final String? title;
  const Otp({super.key, this.title});

  @override
  _OtpState createState() => _OtpState();
}

class _OtpState extends State<Otp> {
  final TextEditingController _verificationCodeController =
      TextEditingController();

  bool _isSubmitting = false;
  bool _isResending = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _verificationCodeController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() {
      _resendSeconds = 60;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() {
          _resendSeconds = 0;
        });
      } else {
        setState(() {
          _resendSeconds--;
        });
      }
    });
  }

  Future<void> onTapResend() async {
    if (_isResending || _resendSeconds > 0) return;

    setState(() {
      _isResending = true;
    });

    try {
      var resendCodeResponse = await AuthRepository().getResendCodeResponse();
      if (!mounted) return;
      if (resendCodeResponse.message != null) {
        ToastComponent.showDialog(resendCodeResponse.message!);
      }
      if (resendCodeResponse.result == true) {
        _startResendCooldown();
      }
    } catch (e) {
      debugPrint('OTP resend error: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  Future<void> onPressConfirm() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final code = _verificationCodeController.text.trim();
    if (code.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).enter_verification_code,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    Loading.show(context);

    try {
      var confirmCodeResponse = await AuthRepository().getConfirmCodeResponse(
        code,
      );
      Loading.close();

      if (!mounted) return;

      if (!(confirmCodeResponse.result)) {
        ToastComponent.showDialog(confirmCodeResponse.message);
      } else {
        ToastComponent.showDialog(confirmCodeResponse.message);
        if (SystemConfig.systemUser != null) {
          SystemConfig.systemUser!.emailVerified = true;
        }
        context.go("/");
      }
    } catch (e) {
      debugPrint('OTP confirm error: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      Loading.close();
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void onTapLogout(BuildContext context) {
    try {
      AuthHelper().clearUserData();
      routes.push("/");
    } catch (e) {
      debugPrint('Error navigating to Main: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = AppLocalizations.of(context);
    final headerTitle = (widget.title != null && widget.title!.trim().isNotEmpty)
        ? widget.title!
        : local.enter_verification_code;

    return AuthScreen.buildScreen(
      context,
      headerTitle,
      buildBody(context),
    );
  }

  Widget buildBody(BuildContext context) {
    final local = AppLocalizations.of(context);
    final canResend = !_isResending && _resendSeconds == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Verification icon badge
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            color: MyTheme.accent_color,
            size: 30,
          ),
        ),
        const SizedBox(height: 14),

        Text(
          local.enter_verification_code,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),

        // Verification code input
        TextField(
          controller: _verificationCodeController,
          autofocus: false,
          textAlign: TextAlign.center,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onPressConfirm(),
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 4,
          ),
          decoration: AuthScreen.buildInputDecoration(
            hintText: "A X B 4 J H",
          ),
        ),
        const SizedBox(height: 22),

        // Primary Confirm CTA
        AuthScreen.buildPrimaryButton(
          label: local.confirm_ucf,
          isLoading: _isSubmitting,
          onPressed: onPressConfirm,
        ),
        const SizedBox(height: 16),

        // Resend code with 60s cooldown
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: canResend
                ? () {
                    HapticFeedback.lightImpact();
                    onTapResend();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isResending)
                    const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          MyTheme.accent_color,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.refresh_rounded,
                      size: 17,
                      color: canResend
                          ? MyTheme.accent_color
                          : MyTheme.font_grey,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    _resendSeconds > 0
                        ? "${local.resend_code_ucf} (${_resendSeconds}s)"
                        : local.resend_code_ucf,
                    style: TextStyle(
                      color: canResend
                          ? MyTheme.accent_color
                          : MyTheme.font_grey,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 14),
        Divider(color: MyTheme.light_grey, thickness: 1),
        const SizedBox(height: 8),

        // Logout action
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.lightImpact();
              onTapLogout(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    size: 17,
                    color: MyTheme.brick_red,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    local.logout_ucf,
                    style: const TextStyle(
                      color: MyTheme.brick_red,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
