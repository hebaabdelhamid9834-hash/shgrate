import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/notification/widgets/image_show.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationListCard extends StatefulWidget {
  final String? id;
  final String? type;
  final int? orderId;
  final String? orderCode;
  final String? status;
  final String? notificationText;
  final dynamic link;
  final String? dateTime;
  final String? image;
  final bool? isChecked;
  final bool selectionMode;
  final Function(String, bool) onSelect;
  final VoidCallback? onLongPress;

  const NotificationListCard({
    super.key,
    this.id,
    this.isChecked,
    this.type,
    this.orderId,
    this.orderCode,
    this.status,
    this.notificationText,
    this.link = '',
    this.dateTime,
    this.selectionMode = false,
    required this.onSelect,
    this.onLongPress,
    this.image,
  });

  @override
  State<NotificationListCard> createState() => _NotificationListCardState();
}

class _NotificationListCardState extends State<NotificationListCard> {
  bool get _hasActionLink {
    if (widget.type == "App\\Notifications\\OrderNotification") {
      return widget.orderId != null;
    }
    final rawLink = (widget.link ?? '').toString().trim();
    return rawLink.isNotEmpty;
  }

  Future<void> _onTap(BuildContext context) async {
    HapticFeedback.selectionClick();

    if (widget.selectionMode) {
      if (widget.id != null) {
        widget.onSelect(widget.id!, !(widget.isChecked ?? false));
      }
      return;
    }

    if (widget.type == "App\\Notifications\\CustomNotification") {
      final String rawLink = (widget.link ?? '').toString().trim();
      if (rawLink.isEmpty) return;

      if (rawLink.contains(AppConfig.DOMAIN_PATH)) {
        final String tail = rawLink.split(AppConfig.DOMAIN_PATH).last.trim();
        if (tail.isEmpty) return;
        final String path = tail.startsWith('/') ? tail : '/$tail';
        try {
          GoRouter.of(context).push(path);
        } catch (_) {
          // Ignore unknown internal routes gracefully.
        }
        return;
      }

      if (rawLink.startsWith('/')) {
        try {
          GoRouter.of(context).push(rawLink);
        } catch (_) {}
        return;
      }

      final Uri? uri = Uri.tryParse(rawLink);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (_) {}
      }
      return;
    }

    if (widget.type == "App\\Notifications\\OrderNotification" &&
        widget.orderId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OrderDetails(id: widget.orderId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool checked = widget.isChecked ?? false;
    final bool showImage = notificationShowType.$ != 'only_text';
    final bool isCustom =
        widget.type == "App\\Notifications\\CustomNotification";
    final bool isOrder = widget.type == "App\\Notifications\\OrderNotification";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _onTap(context),
          onLongPress: widget.onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: checked
                  ? MyTheme.accent_color.withValues(alpha: 0.05)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: checked ? MyTheme.accent_color : MyTheme.light_grey,
                width: checked ? 1.4 : 1.0,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.selectionMode) ...[
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Checkbox(
                      activeColor: MyTheme.accent_color,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      value: checked,
                      onChanged: (value) {
                        HapticFeedback.selectionClick();
                        if (widget.id != null) {
                          widget.onSelect(widget.id!, value ?? false);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (showImage) ...[
                  ImageShow(
                    notificationShowType: notificationShowType.$,
                    image: widget.image ?? "",
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isCustom)
                        Text(
                          (widget.notificationText ?? '').trim(),
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      if (isOrder)
                        RichText(
                          text: TextSpan(
                            text: "${LangText(context).local.your_order} ",
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                            ),
                            children: <TextSpan>[
                              TextSpan(
                                text: widget.orderCode ?? '',
                                style: const TextStyle(
                                  color: MyTheme.accent_color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text:
                                    " ${LangText(context).local.has_been} ${widget.status ?? ''}",
                              ),
                            ],
                          ),
                        ),
                      if (!isCustom && !isOrder)
                        Text(
                          (widget.notificationText ?? '').trim(),
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      if ((widget.dateTime ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 13,
                              color: MyTheme.medium_grey,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                widget.dateTime!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: MyTheme.font_grey,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (!widget.selectionMode && _hasActionLink) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: MyTheme.accent_color.withValues(alpha: 0.75),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
