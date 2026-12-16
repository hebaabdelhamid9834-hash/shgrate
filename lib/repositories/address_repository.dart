import 'dart:async';
import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_add_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_delete_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_make_default_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_update_in_cart_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_update_location_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/address_update_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/city_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/country_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/shipping_cost_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/state_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/middlewares/banned_user.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/api-request.dart';

class AddressRepository {
  Future<dynamic> getAddressList() async {
    String url = ("${AppConfig.BASE_URL}/user/shipping/address");
    final response = await ApiRequest.get(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!,
      },
    );
    print("dhdhdhdhdhdhdhd ${response.body}");
    return addressResponseFromJson(response.body);
  }



  Future<dynamic> getHomeDeliveryAddress() async {
    String url = ("${AppConfig.BASE_URL}/get-home-delivery-address");
    final response = await ApiRequest.get(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!,
        },
        middleware: BannedUser());
    return addressResponseFromJson(response.body);
  }

  Future<dynamic> getAddressAddResponse(
      {required String address,
      required int? country_id,
      required int? state_id,
      required int? city_id,
      required String postal_code,
      required String phone}) async {
    var postBody = jsonEncode({
      "user_id": "${user_id.$}",
      "address": address,
      "country_id": "$country_id",
      "state_id": "$state_id",
      "city_id": "$city_id",

      "postal_code": postal_code,
      "phone": phone
    });

    String url = ("${AppConfig.BASE_URL}/user/shipping/create");
    final response = await ApiRequest.post(
      url: url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!
      },
      body: postBody,
      middleware: BannedUser(),
    );
    print("shipping adress createeeee...${response.body}");
    return addressAddResponseFromJson(response.body);
  }

  Future<dynamic> getAddressUpdateResponse(
      {required int? id,
      required String address,
      required int? country_id,
      required int? state_id,

      required int? city_id,
      required String postal_code,
      required String phone}) async {
    var postBody = jsonEncode({
      "id": "$id",
      "user_id": "${user_id.$}",
      "address": address,
      "country_id": "$country_id",

      "state_id": "$state_id",
      "city_id": "$city_id",
      "postal_code": postal_code,
      "phone": phone
    });

    String url = ("${AppConfig.BASE_URL}/user/shipping/update");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        body: postBody,
        middleware: BannedUser());
    return addressUpdateResponseFromJson(response.body);
  }

  Future<dynamic> getAddressUpdateLocationResponse(
    int? id,
    double? latitude,
    double? longitude,
  ) async {
    var postBody = jsonEncode({
      "id": "$id",
      "user_id": "${user_id.$}",
      "latitude": "$latitude",
      "longitude": "$longitude"
    });

    String url = ("${AppConfig.BASE_URL}/user/shipping/update-location");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        body: postBody,
        middleware: BannedUser());
    return addressUpdateLocationResponseFromJson(response.body);
  }

  Future<dynamic> getAddressMakeDefaultResponse(
    int? id,
  ) async {
    var postBody = jsonEncode({
      "id": "$id",
    });

    String url = ("${AppConfig.BASE_URL}/user/shipping/make_default");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}"
        },
        body: postBody,
        middleware: BannedUser());
    return addressMakeDefaultResponseFromJson(response.body);
  }

  Future<dynamic> getAddressDeleteResponse(
    int? id,
  ) async {
    String url = ("${AppConfig.BASE_URL}/user/shipping/delete/$id");
    final response = await ApiRequest.get(
        url: url,
        headers: {
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        middleware: BannedUser());

    return addressDeleteResponseFromJson(response.body);
  }



  Future<dynamic> getCityListByState({state_id = 0, name = ""}) async {
    String url = ("${AppConfig.BASE_URL}/cities-by-state/$state_id?name=$name");
    final response = await ApiRequest.get(url: url, middleware: BannedUser());
    return cityResponseFromJson(response.body);
  }

  Future<dynamic> getStateListByCountry({country_id = 0, name = ""}) async {
    String url =
        ("${AppConfig.BASE_URL}/states-by-country/$country_id?name=$name");
    final response = await ApiRequest.get(url: url, middleware: BannedUser());
    return myStateResponseFromJson(response.body);
  }

  Future<CountryResponse> getCountryList({name = ""}) async {
    String url = ("${AppConfig.BASE_URL}/countries?name=$name");
    final response = await ApiRequest.get(url: url, middleware: BannedUser());
    print("qqqwwwwwwwww${response.body}");
    return countryResponseFromJson(response.body);

  }

  Future<ShippingCostResponse> getShippingCostResponse({shipping_type = ""}) async {
    String postBody;

    final String url = "${AppConfig.BASE_URL}/shipping_cost";
    if (guest_checkout_status.$ && !is_logged_in.$) {
      postBody = jsonEncode(
          {"temp_user_id": temp_user_id.$, "seller_list": shipping_type});
    } else {
      postBody =
          jsonEncode({"user_id": user_id.$, "seller_list": shipping_type});
    }

    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final response = await ApiRequest.post(
          url: url,
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer ${access_token.$}",
            "App-Language": app_language.$ ?? 'ar',
          },
          body: postBody,
          middleware: BannedUser(),
        ).timeout(const Duration(seconds: 20));

        if (response.statusCode >= 200 && response.statusCode < 300) {
          debugPrint('cost respond-------$shipping_type');
          return shippingCostResponseFromJson(response.body);
        }

        debugPrint(
            'Shipping cost HTTP ${response.statusCode}: ${response.body}');
      } catch (e) {
        debugPrint(
            'Shipping cost request failed (attempt ${attempt + 1}): $e');
        if (attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 600));
          continue;
        }
      }
      break;
    }

    return ShippingCostResponse(
      result: false,
      value: 0.0,
      value_string: "0.0",
    );
  }

  Future<dynamic> getAddressUpdateInCartResponse(
      {int? address_id = 0, int pickup_point_id = 0}) async {
    var postBody = jsonEncode({
      "address_id": "$address_id",
      "pickup_point_id": "$pickup_point_id",
      "user_id": "${user_id.$}"
    });

    String url = ("${AppConfig.BASE_URL}/update-address-in-cart");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        body: postBody,
        middleware: BannedUser());
    print('shippingggggg....${response.body}');
    return addressUpdateInCartResponseFromJson(response.body);
  }

  Future<dynamic> getShippingTypeUpdateInCartResponse(
      {required int shipping_id, shipping_type = "home_delivery"}) async {
    var postBody = jsonEncode({
      "shipping_id": "$shipping_id",
      "shipping_type": "$shipping_type",
    });

    String url = ("${AppConfig.BASE_URL}/update-shipping-type-in-cart");

    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!
        },
        body: postBody,
        middleware: BannedUser());

    return addressUpdateInCartResponseFromJson(response.body);
  }
}
