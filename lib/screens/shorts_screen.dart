import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/screens/common_webview_screen.dart';
import 'package:flutter/material.dart';

class ShortsScreen extends StatelessWidget {
  const ShortsScreen({super.key, this.url, this.isVideo = false});

  final String? url;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    return CommonWebviewScreen(
      url: url ?? '${AppConfig.RAW_BASE_URL}/offers',
      page_name: isRtl ? 'شورتس شقردي' : 'Shgarde Shorts',
      isVideo: isVideo,
      hideWhatsApp: true,
    );
  }
}
