import 'package:flutter/material.dart';

import 'package:active_ecommerce_cms_demo_app/my_theme.dart';

class TappableIconWidget extends StatelessWidget {
  final dynamic icon;
  final dynamic color;
  final double size;
  final double iconSize;

  const TappableIconWidget({
    super.key,
    this.icon,
    this.color,
    this.size = 40.0,
    this.iconSize = 19.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.92),
        border: Border.all(
          color: MyTheme.light_grey,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      width: size,
      height: size,
      child: Center(
        child: Icon(
          icon,
          color: color,
          size: iconSize,
        ),
      ),
    );
  }
}
