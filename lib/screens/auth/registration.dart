import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/google_recaptcha.dart';
import 'package:active_ecommerce_cms_demo_app/custom/intl_phone_input.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/other_config.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/otp.dart';
import 'package:active_ecommerce_cms_demo_app/screens/common_webview_screen.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/auth_ui.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:validators/validators.dart';

class Registration extends StatefulWidget {
  const Registration({super.key});

  @override
  _RegistrationState createState() => _RegistrationState();
}

class _RegistrationState extends State<Registration>
    with SafeSetStateMixin<Registration> {
  final String _register_by = "phone"; // phone or email
  // Shgarde's default market is Kuwait.
  String initialCountry = 'KW';

  var countries_code = <String?>[];

  String? _phone = "";
  String? _country_code = "+965";

  bool _isAgree = false;
  bool _isCaptchaShowing = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String googleRecaptchaKey = "";

  // controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _passwordConfirmController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    fetch_country();
  }

  Future<void> fetch_country() async {
    try {
      var data = await AddressRepository().getCountryList();
      if (!mounted) return;

      final loaded = (data.countries ?? [])
          .map<String?>((country) => country.code)
          .where((code) => code != null && code.isNotEmpty)
          .toList();
      if (loaded.isNotEmpty) {
        setState(() {
          countries_code = loaded;
        });
      }
    } catch (e) {
      debugPrint('Failed to load country list: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> onPressSignUp() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final passwordConfirm = _passwordConfirmController.text;
    final local = AppLocalizations.of(context);

    if (name.isEmpty) {
      ToastComponent.showDialog(local.enter_your_name);
      return;
    } else if (_register_by == 'email' && (email.isEmpty || !isEmail(email))) {
      ToastComponent.showDialog(local.enter_email);
      return;
    } else if (_register_by == 'phone' &&
        (_phone == null || _phone!.trim().isEmpty)) {
      ToastComponent.showDialog(local.enter_phone_number);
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
      var signupResponse = await AuthRepository().getSignupResponse(
        name,
        _register_by == 'email' ? email : _phone,
        password,
        passwordConfirm,
        _register_by,
        googleRecaptchaKey,
        countryCode: _register_by == 'phone' ? _country_code : "",
      );

      Loading.close();

      if (signupResponse.result == false) {
        final rawMsg = signupResponse.message;
        String message;
        if (rawMsg is List) {
          message = rawMsg.map((e) => e.toString()).join("\n").trim();
        } else {
          message = (rawMsg?.toString() ?? '').trim();
        }
        if (mounted && message.isNotEmpty) {
          AppSnackBar.error(
            message,
            context: context,
            duration: const Duration(seconds: 4),
          );
        }
        return;
      }

      if (signupResponse.message != null) {
        ToastComponent.showDialog(signupResponse.message.toString());
      }
      AuthHelper().setUserData(signupResponse);
      await AnalyticsTrackerService.instance.identify(
        userId: signupResponse.user?.id?.toString() ?? '',
        name: name,
        phone: _register_by == 'phone' ? _phone : null,
        email: _register_by == 'email' ? email : null,
      );
      await AnalyticsTrackerService.instance.logRegistration(
        method: _register_by,
      );

      // Push notification token sync (null-safe and guarded against simulator/service errors)
      if (OtherConfig.USE_PUSH_NOTIFICATION) {
        try {
          final FirebaseMessaging fcm = FirebaseMessaging.instance;
          await fcm.requestPermission(
            alert: true,
            announcement: false,
            badge: true,
            carPlay: false,
            criticalAlert: false,
            provisional: false,
            sound: true,
          );

          final String? fcmToken = await fcm.getToken();
          if (fcmToken != null &&
              fcmToken.isNotEmpty &&
              is_logged_in.$ == true) {
            await ProfileRepository().getDeviceTokenUpdateResponse(fcmToken);
          }
        } catch (e) {
          debugPrint('FCM setup skipped during signup: $e');
        }
      }

      if (!mounted) return;

      if ((mail_verification_status.$ && _register_by == "email") ||
          _register_by == "phone") {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Otp(),
          ),
        );
      } else {
        context.go("/");
      }
    } catch (e) {
      debugPrint('Signup request error: $e');
      if (mounted) {
        AppSnackBar.error(
          AppLocalizations.of(context).network_error,
          context: context,
        );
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

  @override
  Widget build(BuildContext context) {
    final local = AppLocalizations.of(context);
    return AuthScreen.buildScreen(
      context,
      "${local.join_ucf} ${AppConfig.app_name}",
      buildBody(context),
    );
  }

  Widget buildBody(BuildContext context) {
    final local = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name
        AuthScreen.buildFieldLabel(local.name_ucf),
        TextField(
          controller: _nameController,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: AuthScreen.buildInputDecoration(
            hintText: local.enter_your_name,
            prefixIcon: Icons.person_outline_rounded,
          ),
        ),
        const SizedBox(height: 14),

        // Email
        AuthScreen.buildFieldLabel(local.email_ucf),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          decoration: AuthScreen.buildInputDecoration(
            hintText: local.enter_email,
            prefixIcon: Icons.email_outlined,
          ),
        ),
        const SizedBox(height: 14),

        // Phone (Kuwait default +965)
        AuthScreen.buildFieldLabel(local.phone_ucf),
        AuthScreen.buildPhoneFieldContainer(
          child: CustomInternationalPhoneNumberInput(
            countries: countries_code,
            onInputChanged: (PhoneNumber number) {
              setState(() {
                _phone = number.phoneNumber;
                _country_code = number.dialCode;
              });
            },
            onInputValidated: (bool value) {},
            selectorConfig: const SelectorConfig(
              selectorType: PhoneInputSelectorType.DROPDOWN,
              showFlags: true,
              trailingSpace: false,
            ),
            ignoreBlank: false,
            autoValidateMode: AutovalidateMode.disabled,
            selectorTextStyle: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
            textStyle: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            initialValue: PhoneNumber(
              isoCode: initialCountry,
              dialCode: _country_code,
            ),
            textFieldController: _phoneNumberController,
            formatInput: true,
            keyboardType: TextInputType.phone,
            keyboardAction: TextInputAction.next,
            inputDecoration: AuthScreen.buildPhoneInputDecoration(
              hintText: "5XXX XXXX",
            ),
            onSaved: (PhoneNumber number) {},
          ),
        ),
        const SizedBox(height: 14),

        // Password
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

        // Confirm Password
        AuthScreen.buildFieldLabel(local.retype_password_ucf),
        TextField(
          controller: _passwordConfirmController,
          obscureText: _obscureConfirmPassword,
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_isAgree) onPressSignUp();
          },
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

        // Google Recaptcha (preserved when enabled)
        if (google_recaptcha.$) ...[
          const SizedBox(height: 14),
          Center(
            child: SizedBox(
              height: _isCaptchaShowing ? 350 : 50,
              width: 300,
              child: Captcha(
                (keyValue) {
                  googleRecaptchaKey = keyValue;
                  setState(() {});
                },
                handleCaptcha: (data) {
                  if (_isCaptchaShowing != data) {
                    _isCaptchaShowing = data;
                    setState(() {});
                  }
                },
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Terms & Privacy Policy consent box
        InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _isAgree = !_isAgree;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isAgree
                    ? MyTheme.accent_color.withValues(alpha: 0.45)
                    : MyTheme.light_grey,
                width: 1.1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeColor: MyTheme.accent_color,
                    side: const BorderSide(
                      color: MyTheme.font_grey,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    value: _isAgree,
                    onChanged: (newValue) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _isAgree = newValue ?? false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                      children: [
                        TextSpan(text: local.i_agree_to_the_ucf),
                        TextSpan(
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CommonWebviewScreen(
                                    page_name: "Terms Conditions",
                                    url:
                                        "${AppConfig.RAW_BASE_URL}/mobile-page/terms",
                                  ),
                                ),
                              );
                            },
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontWeight: FontWeight.w600,
                          ),
                          text: " ${local.terms_conditions_ucf}",
                        ),
                        TextSpan(text: " ${local.and_ucf}"),
                        TextSpan(
                          recognizer: TapGestureRecognizer()
                            ..onTap = () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CommonWebviewScreen(
                                    page_name: "Privacy Policy",
                                    url:
                                        "${AppConfig.RAW_BASE_URL}/mobile-page/privacy-policy",
                                  ),
                                ),
                              );
                            },
                          text: " ${local.privacy_policy_ucf}",
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Primary Sign Up CTA
        AuthScreen.buildPrimaryButton(
          label: local.sign_up_ucf,
          isLoading: _isSubmitting,
          onPressed: _isAgree ? onPressSignUp : null,
        ),

        const SizedBox(height: 18),

        // Already have an account -> Login
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              local.already_have_an_account,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const Login()),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    local.log_in,
                    style: const TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
