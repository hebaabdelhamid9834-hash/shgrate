import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter/material.dart';

class HomeSearchBox extends StatelessWidget {
  final BuildContext? context;
  const HomeSearchBox({super.key, this.context});

  @override
  Widget build(BuildContext context) {
    final hintText = AppLocalizations.of(context).search_in_a_gmlah;
    return Semantics(
      button: true,
      label: hintText,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xffE4E3E8),
          boxShadow: [
            BoxShadow(
              color: const Color.fromARGB(255, 63, 63, 63).withValues(alpha: .06),
              blurRadius: 8,
              spreadRadius: 0,
              offset: const Offset(0.0, 2.0),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/search.png',
                height: 18,
                width: 18,
                color: const Color(0xff7B7980),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hintText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xff7B7980),
                    fontWeight: FontWeight.w400,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
