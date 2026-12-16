import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class WhatsAppFloatingButton extends StatelessWidget {
  const WhatsAppFloatingButton({super.key});

  /// Tracks when the splash screen finishes so the button never overlaps splash.
  static final ValueNotifier<bool> splashFinishedNotifier =
      ValueNotifier<bool>(SystemConfig.isShownSplashScreed);

  /// Tracks route names pushed via Navigator.push / GoRouter.
  static final ValueNotifier<String?> activeRouteNameNotifier =
      ValueNotifier<String?>(null);

  /// Allows screens with tall bottom bars (such as Cart) to shift the button up smoothly.
  static final ValueNotifier<double> extraBottomOffsetNotifier =
      ValueNotifier<double>(0.0);

  static bool shouldHideForRoute(String? path) {
    if (path == null || path.isEmpty) return false;
    return path == '/users/login' ||
        path == '/users/registration' ||
        path == '/shorts' ||
        path == '/offers' ||
        path.startsWith('/users/login') ||
        path.startsWith('/users/registration') ||
        path.startsWith('/shorts') ||
        path.startsWith('/offers');
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    await AnalyticsTrackerService.instance.logContact();
    final whatsappUri = Uri.https('wa.me', '/${AppConfig.WHATSAPP_NUMBER}');

    try {
      final opened = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && context.mounted) {
        AppSnackBar.error(
          'WhatsApp is not available on this device.',
          context: context,
        );
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.error(
          'Unable to open WhatsApp.',
          context: context,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Hide while the software keyboard is open so inputs/forms are never obscured.
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      return const SizedBox.shrink();
    }

    return Semantics(
      button: true,
      label: 'Contact Shgarde on WhatsApp',
      child: Tooltip(
        message: 'WhatsApp',
        child: Material(
          color: const Color(0xff25D366),
          shape: const CircleBorder(
            side: BorderSide(
              color: Colors.white,
              width: 2.5,
            ),
          ),
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openWhatsApp(context),
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: FaIcon(
                  FontAwesomeIcons.whatsapp,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
