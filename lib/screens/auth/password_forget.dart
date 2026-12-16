import 'package:active_ecommerce_cms_demo_app/custom/intl_phone_input.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/password_otp.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/auth_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';

class PasswordForget extends StatefulWidget {
  const PasswordForget({super.key});

  @override
  _PasswordForgetState createState() => _PasswordForgetState();
}

class _PasswordForgetState extends State<PasswordForget>
    with SafeSetStateMixin<PasswordForget> {
  String _send_code_by = "phone"; // phone or email
  // Shgarde's default market is Kuwait.
  String initialCountry = 'KW';
  String? _phone = "";
  String? _country_code = "+965";
  bool _isSubmitting = false;

  var countries_code = <String?>[];

  // controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetch_country();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneNumberController.dispose();
    super.dispose();
  }

  Future<void> onPressSendCode() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final local = AppLocalizations.of(context);

    if (_send_code_by == 'email' && email.isEmpty) {
      ToastComponent.showDialog(local.enter_email);
      return;
    } else if (_send_code_by == 'phone' &&
        (_phone == null || _phone!.trim().isEmpty)) {
      ToastComponent.showDialog(local.enter_phone_number);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    Loading.show(context);

    try {
      final targetContact = _send_code_by == 'email' ? email : _phone;
      var passwordForgetResponse =
          await AuthRepository().getPasswordForgetResponse(
        targetContact,
        _send_code_by,
        countryCode: _send_code_by == 'phone' ? _country_code : "",
      );
      Loading.close();

      if (!mounted) return;

      if (passwordForgetResponse.result == false) {
        ToastComponent.showDialog(passwordForgetResponse.message ?? '');
      } else {
        if (passwordForgetResponse.message != null) {
          ToastComponent.showDialog(passwordForgetResponse.message!);
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PasswordOtp(
              verify_by: _send_code_by,
              email_or_code: targetContact,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Password forget error: $e');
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
  Widget build(BuildContext context) {
    final local = AppLocalizations.of(context);
    return AuthScreen.buildScreen(
      context,
      local.forget_password_ucf,
      buildBody(context),
    );
  }

  Widget buildBody(BuildContext context) {
    final local = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lock-reset icon badge + clear guidance
        Center(
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              color: MyTheme.accent_color,
              size: 30,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // RTL-safe Phone / Email segmented toggle
        AuthScreen.buildSegmentedToggle(
          firstLabel: local.phone_ucf,
          firstIcon: Icons.phone_android_rounded,
          isFirstSelected: _send_code_by == "phone",
          onFirstTap: () {
            if (_send_code_by != "phone") {
              setState(() => _send_code_by = "phone");
            }
          },
          secondLabel: local.email_ucf,
          secondIcon: Icons.email_outlined,
          onSecondTap: () {
            if (_send_code_by != "email") {
              setState(() => _send_code_by = "email");
            }
          },
        ),
        const SizedBox(height: 18),

        // Field label
        AuthScreen.buildFieldLabel(
          _send_code_by == "email" ? local.email_ucf : local.phone_ucf,
        ),

        if (_send_code_by == "email")
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => onPressSendCode(),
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
              keyboardAction: TextInputAction.done,
              onFieldSubmitted: (_) => onPressSendCode(),
              inputDecoration: AuthScreen.buildPhoneInputDecoration(
                hintText: "5XXX XXXX",
              ),
              onSaved: (PhoneNumber number) {},
            ),
          ),

        const SizedBox(height: 24),

        // Primary Send Code CTA
        AuthScreen.buildPrimaryButton(
          label: LangText(context).local.send_to_ucf,
          isLoading: _isSubmitting,
          onPressed: onPressSendCode,
        ),
      ],
    );
  }
}
