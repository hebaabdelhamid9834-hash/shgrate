import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/middlewares/group_middleware.dart';
import 'package:active_ecommerce_cms_demo_app/middlewares/middleware.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/aiz_api_response.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiRequest {
  static const List<String> _homeEndpoints = [
    '/sliders',
    '/banners-one',
    '/banners-two',
    '/flash-deals-banners',
    '/categories/featured',
    '/products/featured',
    '/products/best-seller',
    '/products/search',
    '/products/todays-deal',
    '/flash-deals',
    '/filter/brands',
    '/filter/categories',
    '/brands',
    '/shops',
    '/offers/shorts',
    '/seller/top',
  ];

  static Future<http.Response> get({required String url, Map<String, String>? headers, Middleware? middleware, GroupMiddleware? groupMiddleWare}) async {
    Uri uri = Uri.parse(url);
    Map<String, String>? headerMap = commonHeader;
    headerMap.addAll(currencyHeader);
    if (headers != null) {
      headerMap.addAll(headers);
    }
    var response = await http.get(uri, headers: headerMap);
    _printHomeResponse(uri, response);
    return AIZApiResponse.check(response, middleware: middleware, groupMiddleWare: groupMiddleWare);
  }

  static void _printHomeResponse(Uri uri, http.Response response) {
    if (!kDebugMode || !_homeEndpoints.any(uri.path.endsWith)) return;

    debugPrint('========== HOME API RESPONSE ==========', wrapWidth: 120);
    debugPrint('URL: ${uri.toString()}', wrapWidth: 120);
    debugPrint('STATUS: ${response.statusCode}', wrapWidth: 120);
    debugPrint('BODY: ${response.body}', wrapWidth: 120);
    debugPrint('========================================', wrapWidth: 120);
  }

  static Future<http.Response> post({required String url, Map<String, String>? headers, required String body, Middleware? middleware, GroupMiddleware? groupMiddleWare}) async {
    Uri uri = Uri.parse(url);
    Map<String, String>? headerMap = commonHeader;
    headerMap.addAll(currencyHeader);
    if (headers != null) {
      headerMap.addAll(headers);
    }
    var response = await http.post(uri, headers: headerMap, body: body);
    return AIZApiResponse.check(response, middleware: middleware, groupMiddleWare: groupMiddleWare);
  }

  static Future<http.Response> delete({required String url, Map<String, String>? headers, Middleware? middleware, GroupMiddleware? groupMiddleWare}) async {
    Uri uri = Uri.parse(url);
    Map<String, String>? headerMap = commonHeader;
    headerMap.addAll(currencyHeader);
    if (headers != null) {
      headerMap.addAll(headers);
    }
    var response = await http.delete(uri, headers: headerMap);
    return AIZApiResponse.check(response, middleware: middleware, groupMiddleWare: groupMiddleWare);
  }
}
