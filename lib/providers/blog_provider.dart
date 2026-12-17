import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/blog_mode.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class BlogProvider with ChangeNotifier {
  List<BlogModel> _blogs = [];
  bool _isLoading = false;
  bool _hasError = false;

  List<BlogModel> get blogs => _blogs;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  Future<void> fetchBlogs() async {
    _isLoading = true;
    _hasError = false;
    notifyListeners();

    try {
      final url = '${AppConfig.BASE_URL}/blog-list';
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'App-Language': app_language.$ ?? 'ar',
          'Authorization': 'Bearer ${access_token.$ ?? ''}',
          'System-Key': AppConfig.system_key,
        },
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final rawList = (decoded is Map && decoded['blogs'] is Map)
            ? decoded['blogs']['data']
            : null;
        final List<BlogModel> loadedBlogs = [];
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map<String, dynamic>) {
              loadedBlogs.add(BlogModel.fromJson(item));
            } else if (item is Map) {
              loadedBlogs.add(BlogModel.fromJson(Map<String, dynamic>.from(item)));
            }
          }
        }
        _blogs = loadedBlogs;
        _hasError = false;
      } else {
        _hasError = true;
      }
    } catch (_) {
      _hasError = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
