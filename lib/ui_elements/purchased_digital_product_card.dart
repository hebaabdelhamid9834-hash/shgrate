import 'dart:io';
import 'dart:isolate';
import 'dart:ui';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class PurchasedDigitalProductCard extends StatefulWidget {
  final int? id;
  final String? image;
  final String? name;

  const PurchasedDigitalProductCard({
    super.key,
    this.id,
    this.image,
    this.name,
  });

  @override
  _PurchasedDigitalProductCardState createState() =>
      _PurchasedDigitalProductCardState();
}

class _PurchasedDigitalProductCardState
    extends State<PurchasedDigitalProductCard>
    with SafeSetStateMixin<PurchasedDigitalProductCard> {
  final ReceivePort _port = ReceivePort();
  bool _isDownloading = false;
  String? _activeTaskId;

  bool _hasValidImageUrl(String? url) {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty) return false;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return false;
    }
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    if (normalized.endsWith('/public')) return false;
    return Uri.tryParse(trimmed) != null;
  }

  @pragma('vm:entry-point')
  static void downloadCallback(String id, int status, int progress) {
    final SendPort? send =
        IsolateNameServer.lookupPortByName('downloader_send_port');
    send?.send([id, status, progress]);
  }

  @override
  void initState() {
    super.initState();
    IsolateNameServer.removePortNameMapping('downloader_send_port');
    IsolateNameServer.registerPortWithName(
      _port.sendPort,
      'downloader_send_port',
    );
    _port.listen((dynamic data) {
      if (!mounted || data is! List || data.length < 3) return;
      final taskId = data[0]?.toString();
      final progress = data[2] is int ? data[2] as int : 0;
      if (_activeTaskId != null && taskId != _activeTaskId) return;

      if (progress >= 100) {
        setState(() {
          _isDownloading = false;
          _activeTaskId = null;
        });
        final isRtl = app_language_rtl.$ ?? true;
        ToastComponent.showDialog(
          isRtl
              ? 'تم تنزيل الملف بنجاح'
              : 'File has downloaded successfully.',
        );
      } else {
        setState(() {});
      }
    });
    FlutterDownloader.registerCallback(downloadCallback);
  }

  @override
  void dispose() {
    IsolateNameServer.removePortNameMapping('downloader_send_port');
    _port.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              color: MyTheme.mainColor.withValues(alpha: 0.45),
              child: _hasValidImageUrl(widget.image)
                  ? FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder.png',
                      image: widget.image!.trim(),
                      fit: BoxFit.cover,
                      imageErrorBuilder: (_, __, ___) => Image.asset(
                        'assets/placeholder.png',
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      'assets/placeholder.png',
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 34,
                  child: Text(
                    widget.name ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 12.5,
                      height: 1.32,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: Material(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _isDownloading ? null : requestDownload,
                      child: Center(
                        child: _isDownloading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    MyTheme.white,
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.download_rounded,
                                    color: MyTheme.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isRtl ? 'تنزيل' : 'Download',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: MyTheme.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> requestDownload() async {
    if (widget.id == null || _isDownloading) return;

    HapticFeedback.lightImpact();
    setState(() {
      _isDownloading = true;
    });

    try {
      final folder = await createFolder();
      final taskId = await FlutterDownloader.enqueue(
        url: '${AppConfig.BASE_URL}/purchased-products/download/${widget.id}',
        saveInPublicStorage: false,
        savedDir: folder,
        showNotification: true,
        headers: {
          "Authorization": "Bearer ${access_token.$}",
          "System-Key": AppConfig.system_key,
        },
      );
      if (mounted) {
        setState(() {
          _activeTaskId = taskId;
        });
      }
    } catch (e) {
      debugPrint("Download error: $e");
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    }
  }

  Future<String> createFolder() async {
    final dirPath = Platform.isIOS
        ? (await getApplicationDocumentsDirectory()).path
        : "/storage/emulated/0/Download/";

    final dir = Directory(dirPath);

    if (!Platform.isIOS) {
      final status = await Permission.storage.status;
      if (!status.isGranted) {
        await Permission.storage.request();
      }
    }
    if (await dir.exists()) {
      return dir.path;
    } else {
      await dir.create(recursive: true);
      return dir.path;
    }
  }
}
