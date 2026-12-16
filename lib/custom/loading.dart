import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:flutter/material.dart';

class Loading {
  static BuildContext? _context;

  static show(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        Loading._context = context;
        return AlertDialog(
            content: Row(
          children: [
            CircularProgressIndicator(),
            const SizedBox(
              width: 10,
            ),
            Text(LangText(context).local.please_wait_ucf),
          ],
        ));
      },
    );
  }

  static close() {
    final ctx = Loading._context;
    Loading._context = null;
    if (ctx != null && ctx.mounted) {
      final navigator = Navigator.maybeOf(ctx);
      if (navigator != null && navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  static Widget bottomLoading(bool value) {
    return value
        ? Container(
            alignment: Alignment.center,
            child: SizedBox(
                height: 20, width: 20, child: CircularProgressIndicator()),
          )
        : SizedBox(
            height: 5,
            width: 5,
          );
  }
}
