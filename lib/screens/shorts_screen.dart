import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/screens/common_webview_screen.dart';
import 'package:flutter/material.dart';

class ShortsScreen extends StatelessWidget {
  const ShortsScreen({super.key, this.url, this.isVideo = false});

  final String? url;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    return CommonWebviewScreen(
      url: url ?? '${AppConfig.RAW_BASE_URL}/offers',
      page_name: 'Shgarde Shorts',
      isVideo: isVideo,
      hideWhatsApp: true,
    );
  }
}
