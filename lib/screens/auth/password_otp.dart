import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/auth_ui.dart';
import 'package:flip_card/flip_card.dart';
import 'package:flip_card/flip_card_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PasswordOtp extends StatefulWidget {
  const PasswordOtp({super.key, this.verify_by = "email", this.email_or_code});
  final String verify_by;
  final String? email_or_code;

  @override
  _PasswordOtpState createState() => _PasswordOtpState();
}

class _PasswordOtpState extends State<PasswordOtp>
    with SafeSetStateMixin<PasswordOtp> {
  // controllers
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController =
      TextEditingController();

  bool _resetPasswordSuccess = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  bool _isResending = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  final FlipCardController cardController = FlipCardController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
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

  Future<void> onPressConfirm() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final code = _codeController.text.trim();
    final password = _passwordController.text;
    final passwordConfirm = _passwordConfirmController.text;
    final local = AppLocalizations.of(context);

    if (code.isEmpty) {
      ToastComponent.showDialog(local.enter_the_code);
      return;
    } else if (password.isEmpty) {
      ToastComponent.showDialog(local.enter_password);
      return;
    } else if (passwordConfirm.isEmpty) {
      ToastComponent.showDialog(local.confirm_your_password);
      return;
    } else if (password.length < 6) {
      ToastComponent.showDialog(local.password_must_contain_at_least_6_characters);
      return;
    } else if (password != passwordConfirm) {
      ToastComponent.showDialog(local.passwords_do_not_match);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    Loading.show(context);

    try {
      var passwordConfirmResponse = await AuthRepository()
          .getPasswordConfirmResponse(code, password);
      Loading.close();

      if (!mounted) return;

      if (passwordConfirmResponse.result == false) {
        ToastComponent.showDialog(passwordConfirmResponse.message ?? '');
      } else {
        if (passwordConfirmResponse.message != null) {
          ToastComponent.showDialog(passwordConfirmResponse.message!);
        }
        setState(() {
          _resetPasswordSuccess = true;
        });
        cardController.toggleCard();
      }
    } catch (e) {
      debugPrint('Password OTP confirm error: $e');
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

  Future<void> onTapResend() async {
    if (_isResending || _resendSeconds > 0) return;

    setState(() {
      _isResending = true;
    });

    try {
      var passwordResendCodeResponse = await AuthRepository()
          .getPasswordResendCodeResponse(
        widget.email_or_code,
        widget.verify_by,
      );
      if (!mounted) return;
      if (passwordResendCodeResponse.message != null) {
        ToastComponent.showDialog(passwordResendCodeResponse.message!);
      }
      if (passwordResendCodeResponse.result == true) {
        _startResendCooldown();
      }
    } catch (e) {
      debugPrint('Password OTP resend error: $e');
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

  void gotoLoginScreen() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const Login()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final local = AppLocalizations.of(context);
    final headerText = _resetPasswordSuccess
        ? local.password_changed_ucf
        : local.enter_the_code_sent;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          gotoLoginScreen();
        }
      },
      child: AuthScreen.buildScreen(
        context,
        headerText,
        buildBody(context, widget.verify_by),
        onClose: gotoLoginScreen,
      ),
    );
  }

  Widget buildBody(BuildContext context, String verifyBy) {
    final local = AppLocalizations.of(context);
    final canResend = !_isResending && _resendSeconds == 0;
    final contact = (widget.email_or_code ?? '').trim();

    return FlipCard(
      flipOnTouch: false,
      controller: cardController,
      direction: FlipDirection.HORIZONTAL,
      front: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informational notice banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MyTheme.accent_color.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      verifyBy == "email"
                          ? Icons.mark_email_read_outlined
                          : Icons.sms_outlined,
                      color: MyTheme.accent_color,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        verifyBy == "email"
                            ? local
                                .enter_the_verification_code_that_sent_to_your_email_recently
                            : local
                                .enter_the_verification_code_that_sent_to_your_phone_recently,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                if (contact.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: MyTheme.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: MyTheme.accent_color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        contact,
                        style: const TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Verification Code
          AuthScreen.buildFieldLabel(local.enter_the_code),
          TextField(
            controller: _codeController,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.next,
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
          const SizedBox(height: 16),

          // New Password
          AuthScreen.buildFieldLabel(local.password_ucf),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: AuthScreen.buildInputDecoration(
              hintText: "• • • • • • • •",
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                splashRadius: 20,
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: MyTheme.font_grey,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: MyTheme.font_grey,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  local.password_must_contain_at_least_6_characters,
                  style: const TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Confirm New Password
          AuthScreen.buildFieldLabel(local.retype_password_ucf),
          TextField(
            controller: _passwordConfirmController,
            obscureText: _obscureConfirmPassword,
            enableSuggestions: false,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onPressConfirm(),
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            decoration: AuthScreen.buildInputDecoration(
              hintText: "• • • • • • • •",
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                splashRadius: 20,
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: MyTheme.font_grey,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),

          // Confirm CTA
          AuthScreen.buildPrimaryButton(
            label: local.confirm_ucf,
            isLoading: _isSubmitting,
            onPressed: onPressConfirm,
          ),
          const SizedBox(height: 14),

          // Resend Code with 60s countdown
          Center(
            child: Material(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
          ),
        ],
      ),
      back: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: MyTheme.accent_color,
              size: 38,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            LangText(context).local.congratulations_ucf,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MyTheme.accent_color,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              LangText(context)
                  .local
                  .you_have_successfully_changed_your_password,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Image.asset(
            'assets/changed_password.png',
            height: 140,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 28),
          AuthScreen.buildPrimaryButton(
            label: local.back_to_Login_ucf,
            onPressed: gotoLoginScreen,
          ),
        ],
      ),
    );
  }
}
