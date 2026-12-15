import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class WhatsAppFloatingButton extends StatelessWidget {
  const WhatsAppFloatingButton({super.key});

  Future<void> _openWhatsApp(BuildContext context) async {
    await AnalyticsTrackerService.instance.logContact();
    final whatsappUri = Uri.https('wa.me', '/${AppConfig.WHATSAPP_NUMBER}');

    try {
      final opened = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('WhatsApp is not available on this device.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('Unable to open WhatsApp.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return PositionedDirectional(
      end: 16,
      bottom: 76 + bottomInset,
      child: Semantics(
        button: true,
        label: 'Contact Shgarde on WhatsApp',
        child: Tooltip(
          message: 'WhatsApp',
          child: Material(
            color: const Color(0xff25D366),
            shape: const CircleBorder(),
            elevation: 6,
            shadowColor: Colors.black.withValues(alpha: 0.25),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _openWhatsApp(context),
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Center(
                  child: FaIcon(
                    FontAwesomeIcons.whatsapp,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
