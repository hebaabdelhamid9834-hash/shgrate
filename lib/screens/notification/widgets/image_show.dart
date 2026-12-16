import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';

class ImageShow extends StatelessWidget {
  final String notificationShowType;
  final String image;

  const ImageShow({
    super.key,
    required this.notificationShowType,
    required this.image,
  });

  BorderRadius _resolveRadius() {
    if (notificationShowType == 'design_1') {
      return BorderRadius.circular(6);
    }
    if (notificationShowType == 'design_2') {
      return BorderRadius.circular(12);
    }
    if (notificationShowType == 'design_3') {
      return BorderRadius.circular(24);
    }
    return BorderRadius.circular(12);
  }

  @override
  Widget build(BuildContext context) {
    if (notificationShowType == 'only_text') {
      return const SizedBox.shrink();
    }

    final BorderRadius radius = _resolveRadius();
    final String cleanUrl = image.trim();

    if (cleanUrl.isEmpty) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: MyTheme.accent_color.withValues(alpha: 0.10),
          borderRadius: radius,
        ),
        child: const Icon(
          Icons.notifications_none_rounded,
          color: MyTheme.accent_color,
          size: 22,
        ),
      );
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: radius,
        border: Border.all(color: MyTheme.light_grey),
      ),
      clipBehavior: Clip.antiAlias,
      child: UsefulElements.roundImageWithPlaceholder(
        elevation: 0,
        borderWidth: 0,
        url: cleanUrl,
        width: 48.0,
        height: 48.0,
        fit: BoxFit.cover,
        borderRadius: radius,
      ),
    );
  }
}
