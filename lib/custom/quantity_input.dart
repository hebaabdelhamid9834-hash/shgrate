import 'package:active_ecommerce_cms_demo_app/custom/only_number_formatter.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';

class QuantityInputField {
  static TextField show(TextEditingController controller,
      {required VoidCallback onSubmitted, bool isDisable = false}) {
    return TextField(
      controller: controller,
      textAlign: TextAlign.center,
      readOnly: isDisable,
      keyboardType: TextInputType.number,
      inputFormatters: [OnlyNumberFormatter()],
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: MyTheme.dark_font_grey,
      ),
      onSubmitted: (str) {
        onSubmitted();
      },
      decoration: const InputDecoration.collapsed(hintText: "0").copyWith(
        isDense: true,
      ),
    );
  }
}
