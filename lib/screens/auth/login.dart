import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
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
import 'package:active_ecommerce_cms_demo_app/screens/auth/otp.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/password_forget.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/registration.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/auth_ui.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  _LoginState createState() => _LoginState();
}

class _LoginState extends State<Login> with SafeSetStateMixin<Login> {
  String _login_by = "email"; // phone or email
  // Shgarde primarily serves Kuwait. Keep the phone selector aligned with
  // the backend's default country instead of falling back to the package's
  // first/US country when no value has been entered yet.
  String initialCountry = 'KW';

  String? _phone = "";
  String? _country_code = "+965";
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  var countries_code = <String?>[];

  // controllers
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Future<void> _trackLogin(dynamic user, String method) async {
    final id = user?.id?.toString() ?? '';
    if (id.isEmpty) return;
    await AnalyticsTrackerService.instance.identify(
      userId: id,
      name: user.name,
      phone: user.phone,
      email: user.email,
    );
    await AnalyticsTrackerService.instance.logLogin(method: method);
  }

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
    _phoneNumberController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> onPressedLogin(BuildContext ctx) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_login_by == 'email' && email.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_email);
      return;
    } else if (_login_by == 'phone' && (_phone == null || _phone!.trim().isEmpty)) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).enter_phone_number,
      );
      return;
    } else if (password.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_password);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    Loading.show(context);

    try {
      var loginResponse = await AuthRepository().getLoginResponse(
        _login_by == 'email' ? email : _phone,
        password,
        _login_by,
        countryCode: _login_by == 'phone' ? _country_code : "",
      );

      Loading.close();

      if (loginResponse.result == false) {
        final msg = loginResponse.message;
        if (msg is List) {
          ToastComponent.showDialog(msg.join("\n"));
          return;
        }
        ToastComponent.showDialog(msg?.toString() ?? '');
        return;
      }

      // Clear guest temp_user_id ONLY after login succeeds so a failed attempt
      // never wipes the guest shopping cart.
      temp_user_id.$ = "";
      temp_user_id.save();

      if (loginResponse.message != null) {
        ToastComponent.showDialog(loginResponse.message.toString());
      }

      AuthHelper().setUserData(loginResponse);
      await _trackLogin(loginResponse.user, _login_by);

      // Push notification token sync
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
          if (fcmToken != null && fcmToken.isNotEmpty && is_logged_in.$) {
            await ProfileRepository().getDeviceTokenUpdateResponse(fcmToken);
          }
        } catch (e) {
          debugPrint('FCM setup skipped: $e');
        }
      }

      if (!mounted) return;

      // Redirect preserving existing verification behavior
      if (loginResponse.user?.emailVerified == true) {
        context.push("/");
      } else {
        if ((mail_verification_status.$ && _login_by == "email") ||
            (mail_verification_status.$ && _login_by == "phone")) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Otp(),
            ),
          );
        } else {
          context.push("/");
        }
      }
    } catch (e) {
      debugPrint('Login request error: $e');
      if (mounted) {
        ToastComponent.showDialog(
          AppLocalizations.of(context).network_error,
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

  Future<void> onPressedFacebookLogin() async {
    try {
      final facebookLogin = await FacebookAuth.instance.login(
        loginBehavior: LoginBehavior.webOnly,
      );

      if (facebookLogin.status == LoginStatus.success) {
        final userData = await FacebookAuth.instance.getUserData();
        var loginResponse = await AuthRepository().getSocialLoginResponse(
          "facebook",
          userData['name'].toString(),
          userData['email'].toString(),
          userData['id'].toString(),
          access_token: facebookLogin.accessToken!.tokenString,
        );
        if (loginResponse.result == false) {
          ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
        } else {
          ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
          temp_user_id.$ = "";
          temp_user_id.save();
          AuthHelper().setUserData(loginResponse);
          await _trackLogin(loginResponse.user, "facebook");
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Main()),
          );
          FacebookAuth.instance.logOut();
        }
      } else {
        debugPrint("Facebook auth failed: ${facebookLogin.status}");
      }
    } on Exception catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> onPressedGoogleLogin() async {
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      ToastComponent.showDialog(
        "تسجيل الدخول باستخدام Google غير مدعوم على هذا الجهاز",
      );
      return;
    }

    StreamSubscription? sub;
    final completer = Completer<GoogleSignInAccount?>();

    try {
      sub = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          sub?.cancel();
          if (!completer.isCompleted) completer.complete(event.user);
        }
      }, onError: (e) {
        if (!completer.isCompleted) completer.completeError(e);
      });

      await GoogleSignIn.instance.authenticate();

      final GoogleSignInAccount? googleUser = await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          sub?.cancel();
          return null;
        },
      );

      if (googleUser == null) {
        ToastComponent.showDialog(
          "تم إلغاء تسجيل الدخول باستخدام Google أو انتهت المهلة",
        );
        return;
      }

      final googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      final tokenPreview = idToken != null && idToken.length > 15
          ? '${idToken.substring(0, 15)}...'
          : (idToken ?? '');
      debugPrint("Google ID Token received: $tokenPreview");

      var loginResponse = await AuthRepository().getSocialLoginResponse(
        "google",
        googleUser.displayName,
        googleUser.email,
        googleUser.id,
        access_token: idToken,
      );

      if (loginResponse.result == false) {
        ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
      } else {
        ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
        temp_user_id.$ = "";
        temp_user_id.save();
        AuthHelper().setUserData(loginResponse);
        await _trackLogin(loginResponse.user, "google");

        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => Main()),
        );
      }

      await GoogleSignIn.instance.disconnect();
    } on Exception catch (e) {
      debugPrint("Google login error: $e");
      ToastComponent.showDialog("فشل تسجيل الدخول باستخدام Google: $e");
    } finally {
      await sub?.cancel();
    }
  }

  String generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  /// Returns the sha256 hash of [input] in hex notation.
  String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> signInWithApple() async {
    final rawNonce = generateNonce();
    final nonce = sha256ofString(rawNonce);

    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      var loginResponse = await AuthRepository().getSocialLoginResponse(
        "apple",
        appleCredential.givenName,
        appleCredential.email,
        appleCredential.userIdentifier,
        access_token: appleCredential.identityToken,
      );

      if (loginResponse.result == false) {
        ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
      } else {
        ToastComponent.showDialog(loginResponse.message?.toString() ?? '');
        temp_user_id.$ = "";
        temp_user_id.save();
        AuthHelper().setUserData(loginResponse);
        await _trackLogin(loginResponse.user, "apple");
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => Main()),
        );
      }
    } on Exception catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = AppLocalizations.of(context);
    return AuthScreen.buildScreen(
      context,
      "${local.login_to} ${AppConfig.app_name}",
      buildBody(context),
      subtitle: local.login_to_your_account_all_lower,
    );
  }

  Widget buildBody(BuildContext context) {
    final local = AppLocalizations.of(context);
    final hasOtherSocial = allow_google_login.$ || allow_facebook_login.$;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // RTL-safe segmented login mode switcher
        AuthScreen.buildSegmentedToggle(
          firstLabel: local.email_ucf,
          firstIcon: Icons.email_outlined,
          isFirstSelected: _login_by == "email",
          onFirstTap: () {
            if (_login_by != "email") {
              setState(() => _login_by = "email");
            }
          },
          secondLabel: local.login_screen_phone,
          secondIcon: Icons.phone_android_rounded,
          onSecondTap: () {
            if (_login_by != "phone") {
              setState(() => _login_by = "phone");
            }
          },
        ),
        const SizedBox(height: 18),

        // Email or Phone input
        AuthScreen.buildFieldLabel(
          _login_by == "email" ? local.email_ucf : local.login_screen_phone,
        ),
        if (_login_by == "email")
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
              hintText: "johndoe@example.com",
              prefixIcon: Icons.email_outlined,
            ),
          )
        else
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

        const SizedBox(height: 16),

        // Password input with visibility toggle
        AuthScreen.buildFieldLabel(local.password_ucf),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          enableSuggestions: false,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => onPressedLogin(context),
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

        // Forgot Password action
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PasswordForget(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Text(
                  local.login_screen_forgot_password,
                  style: const TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        // Primary Login button
        AuthScreen.buildPrimaryButton(
          label: local.login_screen_log_in,
          isLoading: _isSubmitting,
          onPressed: () => onPressedLogin(context),
        ),

        const SizedBox(height: 18),

        // Or create new account
        AuthScreen.buildDividerWithText(local.login_screen_or_create_new_account),

        const SizedBox(height: 14),

        // Secondary Sign Up CTA
        AuthScreen.buildSecondaryButton(
          label: local.login_screen_sign_up,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const Registration(),
              ),
            );
          },
        ),

        // Apple Sign-In on iOS
        if (Platform.isIOS) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: SignInWithAppleButton(
              height: 48,
              borderRadius: const BorderRadius.all(Radius.circular(14)),
              text: local.sign_in_with_apple,
              onPressed: () async {
                signInWithApple();
              },
            ),
          ),
        ],

        // Social logins (Google & Facebook; dead Twitter button hidden)
        if (hasOtherSocial) ...[
          const SizedBox(height: 18),
          AuthScreen.buildDividerWithText(local.login_screen_login_with),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (allow_google_login.$)
                _buildSocialButton(
                  assetPath: "assets/google_logo.png",
                  onTap: onPressedGoogleLogin,
                ),
              if (allow_google_login.$ && allow_facebook_login.$)
                const SizedBox(width: 14),
              if (allow_facebook_login.$)
                _buildSocialButton(
                  assetPath: "assets/facebook_logo.png",
                  onTap: onPressedFacebookLogin,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSocialButton({
    required String assetPath,
    required VoidCallback onTap,
  }) {
    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MyTheme.light_grey, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Image.asset(assetPath, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
