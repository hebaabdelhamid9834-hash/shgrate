import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CommonWebviewScreen extends StatefulWidget {
  const CommonWebviewScreen({
    super.key,
    this.url = "",
    this.page_name = "",
    this.isVideo = false,
    this.hideWhatsApp = false,
  });

  final String url;
  final String page_name;
  final bool isVideo;
  final bool hideWhatsApp;

  @override
  _CommonWebviewScreenState createState() => _CommonWebviewScreenState();
}

class _CommonWebviewScreenState extends State<CommonWebviewScreen>
    with SafeSetStateMixin<CommonWebviewScreen> {
  final WebViewController _webViewController = WebViewController();
  bool _isLoading = true;
  int _loadingProgress = 0;
  bool _hasInvalidUrl = false;
  bool _hasLoadError = false;
  bool _canGoBack = false;

  Uri? _validatedUri() {
    final rawUrl = widget.url.trim();
    if (rawUrl.isEmpty) return null;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !uri.hasScheme) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri;
  }

  @override
  void initState() {
    super.initState();
    webView();
  }

  void webView() {
    final uri = _validatedUri();
    if (uri == null) {
      setState(() {
        _hasInvalidUrl = true;
        _isLoading = false;
      });
      return;
    }

    _webViewController
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.isVideo ? Colors.black : MyTheme.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() {
              _loadingProgress = progress;
              _isLoading = progress < 100;
            });
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _hasLoadError = false;
              _loadingProgress = 0;
            });
          },
          onPageFinished: (_) async {
            if (!mounted) return;
            final canBack = await _webViewController.canGoBack();
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _loadingProgress = 100;
              _canGoBack = canBack;
            });
            if (widget.hideWhatsApp) {
              _hideWhatsAppFromPage();
            }
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame ?? true) {
              setState(() {
                _isLoading = false;
                _hasLoadError = true;
              });
            }
          },
        ),
      );

    _loadInitialContent(uri);
  }

  Future<void> _loadInitialContent(Uri uri) {
    if (widget.isVideo) {
      return _loadVideo(widget.url.trim(), uri);
    }
    return _webViewController.loadRequest(uri);
  }

  Future<void> _reloadPage() async {
    HapticFeedback.lightImpact();
    final uri = _validatedUri();
    if (uri == null) return;
    final wasError = _hasLoadError;
    setState(() {
      _hasLoadError = false;
      _isLoading = true;
      _loadingProgress = 0;
    });
    if (wasError || widget.isVideo) {
      await _loadInitialContent(uri);
    } else {
      await _webViewController.reload();
    }
  }

  Future<void> _handleBackNavigation() async {
    HapticFeedback.lightImpact();
    if (!_hasInvalidUrl && !_hasLoadError) {
      final canBack = await _webViewController.canGoBack();
      if (canBack) {
        await _webViewController.goBack();
        final stillCanBack = await _webViewController.canGoBack();
        if (mounted) {
          setState(() {
            _canGoBack = stillCanBack;
          });
        }
        return;
      }
    }
    if (mounted) {
      UsefulElements.safePop(context);
    }
  }

  Future<void> _hideWhatsAppFromPage() async {
    try {
      await _webViewController.runJavaScript(r'''
        (() => {
          const selectors = [
            'a[href*="wa.me"]',
            'a[href*="whatsapp"]',
            '[class*="whatsapp"]',
            '[id*="whatsapp"]',
            '[class*="WhatsApp"]',
            '[id*="WhatsApp"]',
          ];

          const hideWhatsApp = () => {
            document.querySelectorAll(selectors.join(',')).forEach((element) => {
              const target = element.closest('a, button, [role="button"]') || element;
              target.style.setProperty('display', 'none', 'important');
              target.setAttribute('aria-hidden', 'true');
            });
          };

          hideWhatsApp();
          if (document.body) {
            new MutationObserver(hideWhatsApp).observe(document.body, {
              childList: true,
              subtree: true,
            });
          }
        })();
      ''');
    } catch (_) {
      // The page can navigate away before JavaScript is injected.
    }
  }

  Future<void> _loadVideo(String url, Uri uri) {
    final escapedUrl = const HtmlEscape(HtmlEscapeMode.attribute).convert(url);
    final html = '''
<!doctype html>
<html>
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <style>
      html, body { height: 100%; margin: 0; padding: 0; background: #000; overflow: hidden; }
      body { display: flex; align-items: center; justify-content: center; }
      video { width: 100%; max-height: 100%; background: #000; outline: none; }
    </style>
  </head>
  <body>
    <video controls playsinline autoplay preload="metadata" src="$escapedUrl"></video>
  </body>
</html>
''';
    return _webViewController.loadHtmlString(
      html,
      baseUrl: uri.hasAuthority ? uri.origin : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    final isVideoMode = widget.isVideo && !_hasInvalidUrl && !_hasLoadError;

    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackNavigation();
        }
      },
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: isVideoMode
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: isVideoMode ? Colors.black : MyTheme.mainColor,
            appBar: buildAppBar(context, isVideoMode: isVideoMode),
            body: buildBody(isRtl: isRtl, isVideoMode: isVideoMode),
          ),
        ),
      ),
    );
  }

  Widget buildBody({required bool isRtl, required bool isVideoMode}) {
    if (_hasInvalidUrl) {
      return _buildErrorState(
        icon: Icons.link_off_rounded,
        title: isRtl ? 'الرابط غير صالح' : 'Invalid page link',
        subtitle: isRtl
            ? 'تعذر فتح هذه الصفحة حالياً.'
            : 'Unable to open this page right now.',
        showRetry: false,
        isRtl: isRtl,
      );
    }

    if (_hasLoadError) {
      return _buildErrorState(
        icon: Icons.wifi_off_rounded,
        title: isRtl ? 'تعذر تحميل الصفحة' : 'Failed to load page',
        subtitle: isRtl
            ? 'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.'
            : 'Please check your internet connection and try again.',
        showRetry: true,
        isRtl: isRtl,
      );
    }

    return Stack(
      children: [
        WebViewWidget(controller: _webViewController),
        if (_isLoading && isVideoMode)
          const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(MyTheme.accent_color),
            ),
          ),
        if (_isLoading)
          Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(
              value: _loadingProgress > 0 && _loadingProgress < 100
                  ? _loadingProgress / 100
                  : null,
              minHeight: 3,
              backgroundColor: Colors.transparent,
              color: MyTheme.accent_color,
            ),
          ),
      ],
    );
  }

  Widget _buildErrorState({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool showRetry,
    required bool isRtl,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: MyTheme.light_grey),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: MyTheme.accent_color,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              if (showRetry) ...[
                const SizedBox(height: 22),
                SizedBox(
                  height: 46,
                  child: Material(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: _reloadPage,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.refresh_rounded,
                              color: MyTheme.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isRtl ? 'إعادة المحاولة' : 'Try Again',
                              style: const TextStyle(
                                color: MyTheme.white,
                                fontSize: 13.5,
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
            ],
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context, {required bool isVideoMode}) {
    final fgColor = isVideoMode ? MyTheme.white : MyTheme.dark_font_grey;
    final bgColor = isVideoMode ? Colors.black : MyTheme.white;

    return AppBar(
      backgroundColor: bgColor,
      surfaceTintColor: bgColor,
      scrolledUnderElevation: 0.0,
      centerTitle: true,
      toolbarHeight: 54,
      elevation: 0.0,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_rounded,
          color: fgColor,
          size: 22,
        ),
        onPressed: _handleBackNavigation,
      ),
      title: Text(
        widget.page_name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16,
          color: fgColor,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        if (!_hasInvalidUrl)
          IconButton(
            tooltip: (app_language_rtl.$ ?? true) ? 'تحديث' : 'Reload',
            onPressed: _reloadPage,
            icon: Icon(
              Icons.refresh_rounded,
              color: fgColor,
              size: 21,
            ),
          ),
        if (_canGoBack)
          IconButton(
            tooltip: (app_language_rtl.$ ?? true) ? 'إغلاق' : 'Close',
            onPressed: () {
              HapticFeedback.lightImpact();
              UsefulElements.safePop(context);
            },
            icon: Icon(
              Icons.close_rounded,
              color: fgColor,
              size: 21,
            ),
          ),
      ],
      bottom: isVideoMode
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(
                height: 1,
                thickness: 1,
                color: MyTheme.light_grey,
              ),
            ),
    );
  }
}
