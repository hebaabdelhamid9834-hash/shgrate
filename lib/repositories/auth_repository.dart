import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/common_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/confirm_code_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/login_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/logout_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/password_confirm_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/password_forget_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/resend_code_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/api-request.dart';

class AuthRepository {
  String cleanInput(String? value) {
    if (value == null) return '';
    return value.trim().replaceAll(RegExp(r'[^a-zA-Z0-9@._+\-]'), '');
  }

  String normalizePhone(String? value, {String? countryCode}) {
    var phone = (value ?? '').trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (phone.isEmpty) return phone;

    if (phone.startsWith('00')) {
      phone = '+${phone.substring(2)}';
    }

    if (!phone.startsWith('+')) {
      final code = (countryCode ?? '').trim();
      if (code.isNotEmpty) {
        phone = '${code.startsWith('+') ? code : '+$code'}$phone';
      } else if (phone.length == 8) {
        phone = '+965$phone';
      } else {
        phone = '+$phone';
      }
    }

    return '+${phone.substring(1).replaceAll(RegExp(r'[^0-9]'), '')}';
  }

  Future<LoginResponse> getLoginResponse(
    String? email,
    String password,
    String loginBy, {
    String? countryCode,
  }) async {
    final cleanedInput = loginBy == 'phone' ? normalizePhone(email, countryCode: countryCode) : cleanInput(email);
    var postBody = jsonEncode({
      "phone": cleanedInput,
      if (loginBy == 'phone') "country_code": countryCode ?? "+965",
      "password": password,
      "identity_matrix": AppConfig.purchase_code,
      "login_by": loginBy,
      "temp_user_id": temp_user_id.$,
    });
    String url = ("${AppConfig.BASE_URL}/auth/login");
    final response = await ApiRequest.post(
      url: url,
      headers: {
        "Accept": "*/*",
        "Content-Type": "application/json",
        "App-Language": app_language.$!,
        "System-Key": AppConfig.system_key,
      },
      body: postBody,
    );
    return loginResponseFromJson(response.body);
  }

  Future<LoginResponse> getSocialLoginResponse(
    String socialProvider,
    String? name,
    String? email,
    String? provider, {
    access_token = "",
    secret_token = "",
  }) async {
    email = email == ("null") ? "" : email;

    var postBody = jsonEncode({"name": name, "email": email, "provider": "$provider", "social_provider": socialProvider, "access_token": "$access_token", "secret_token": "$secret_token"});

    String url = ("${AppConfig.BASE_URL}/auth/social-login");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody);
    return loginResponseFromJson(response.body);
  }

  Future<LogoutResponse> getLogoutResponse() async {
    String url = ("${AppConfig.BASE_URL}/auth/logout");
    final response = await ApiRequest.get(
      url: url,
      headers: {
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!,
      },
    );

    return logoutResponseFromJson(response.body);
  }

  Future<CommonResponse> getAccountDeleteResponse() async {
    String url = ("${AppConfig.BASE_URL}/auth/account-deletion");

    final response = await ApiRequest.get(
      url: url,
      headers: {
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!,
      },
    );
    return commonResponseFromJson(response.body);
  }

  Future<LoginResponse> getSignupResponse(
    String name,
    String? emailOrPhone,
    String password,
    String passowrdConfirmation,
    String registerBy,
    String capchaKey, {
    String? countryCode,
  }) async {
    final normalizedPhone = registerBy == 'phone' ? normalizePhone(emailOrPhone, countryCode: countryCode) : cleanInput(emailOrPhone);
    var postBody = jsonEncode({
      "name": name,
      "phone": normalizedPhone,
      "country_code": "$countryCode",
      "password": password,
      "password_confirmation": passowrdConfirmation,
      "register_by": registerBy,
      "g-recaptcha-response": capchaKey,
    });

    String url = ("${AppConfig.BASE_URL}/auth/signup");
    print("sign up");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody);
    return loginResponseFromJson(response.body);
  }

  Future<ResendCodeResponse> getResendCodeResponse() async {
    String url = ("${AppConfig.BASE_URL}/auth/resend_code");
    final response = await ApiRequest.get(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "App-Language": app_language.$!,
        "Authorization": "Bearer ${access_token.$}",
      },
    );
    return resendCodeResponseFromJson(response.body);
  }

  Future<ConfirmCodeResponse> getConfirmCodeResponse(String verificationCode) async {
    var postBody = jsonEncode({"verification_code": verificationCode});

    String url = ("${AppConfig.BASE_URL}/auth/confirm_code");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
          "Authorization": "Bearer ${access_token.$}",
        },
        body: postBody);

    return confirmCodeResponseFromJson(response.body);
  }

  Future<PasswordForgetResponse> getPasswordForgetResponse(
    String? emailOrPhone,
    String sendCodeBy, {
    String? countryCode,
  }) async {
    final cleanedInput = sendCodeBy == 'phone'
        ? normalizePhone(emailOrPhone, countryCode: countryCode)
        : cleanInput(emailOrPhone);

    var postBody = jsonEncode({
      "phone": cleanedInput,
      "send_code_by": sendCodeBy,
    });

    String url = ("${AppConfig.BASE_URL}/auth/password/forget_request");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody);

    return passwordForgetResponseFromJson(response.body);
  }

  Future<PasswordConfirmResponse> getPasswordConfirmResponse(String verificationCode, String password) async {
    var postBody = jsonEncode({"verification_code": verificationCode, "password": password});

    String url = ("${AppConfig.BASE_URL}/auth/password/confirm_reset");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody);

    return passwordConfirmResponseFromJson(response.body);
  }

  Future<ResendCodeResponse> getPasswordResendCodeResponse(String? emailOrCode, String verifyBy) async {
    var postBody = jsonEncode({"email_or_code": "$emailOrCode", "verify_by": verifyBy});

    String url = ("${AppConfig.BASE_URL}/auth/password/resend_code");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: postBody);

    return resendCodeResponseFromJson(response.body);
  }

  Future<LoginResponse> getUserByTokenResponse() async {
    var postBody = jsonEncode({"access_token": "${access_token.$}"});

    String url = ("${AppConfig.BASE_URL}/auth/info");
    if (access_token.$!.isNotEmpty) {
      final response = await ApiRequest.post(
          url: url,
          headers: {
            "Content-Type": "application/json",
            "App-Language": app_language.$!,
          },
          body: postBody);

      return loginResponseFromJson(response.body);
    }
    return LoginResponse();
  }
}
