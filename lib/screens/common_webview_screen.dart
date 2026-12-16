import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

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

class _CommonWebviewScreenState extends State<CommonWebviewScreen> with SafeSetStateMixin<CommonWebviewScreen>{
  final WebViewController _webViewController = WebViewController();
  bool _isLoading = true;
  int _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    webView();
  }

  void webView() {
    final rawUrl = widget.url.trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || !uri.hasScheme) {
      setState(() => _isLoading = false);
      return;
    }

    _webViewController
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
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
              _loadingProgress = 0;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _loadingProgress = 100;
            });
            if (widget.hideWhatsApp) {
              _hideWhatsAppFromPage();
            }
          },
          onWebResourceError: (_) {
            if (!mounted) return;
            setState(() => _isLoading = false);
          },
        ),
      );

    if (widget.isVideo) {
      _loadVideo(rawUrl, uri);
    } else {
      _webViewController.loadRequest(uri);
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
      html, body { height: 100%; margin: 0; background: #000; }
      body { display: flex; align-items: center; justify-content: center; }
      video { width: 100%; max-height: 100%; background: #000; }
    </style>
  </head>
  <body>
    <video controls playsinline preload="metadata" src="$escapedUrl"></video>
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
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: buildAppBar(context),
        body: buildBody(),
      ),
    );
  }

  Widget buildBody() {
    if (widget.url.trim().isEmpty) {
      return const Center(child: Text('Unable to open this page.'));
    }

    return Stack(
      children: [
        WebViewWidget(controller: _webViewController),
        if (_isLoading)
          Align(
            alignment: Alignment.topCenter,
            child: LinearProgressIndicator(
              value: _loadingProgress > 0 && _loadingProgress < 100 ? _loadingProgress / 100 : null,
              minHeight: 2,
              backgroundColor: Colors.transparent,
              color: MyTheme.accent_color,
            ),
          ),
      ],
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      centerTitle: true,
      surfaceTintColor: Colors.white,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => UsefulElements.safePop(context),
        ),
      ),
      title: Text(
        widget.page_name,
        style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }
}
