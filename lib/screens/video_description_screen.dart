import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

class VideoDescription extends StatefulWidget {
  final String? url;

  const VideoDescription({super.key, this.url});

  @override
  _VideoDescriptionState createState() => _VideoDescriptionState();
}

class _VideoDescriptionState extends State<VideoDescription>
    with SafeSetStateMixin<VideoDescription> {
  final WebViewController _webViewController = WebViewController();
  bool _isLoading = true;
  int _loadingProgress = 0;
  bool _hasInvalidUrl = false;
  bool _hasLoadError = false;

  Uri? _validatedUri() {
    final raw = (widget.url ?? '').trim();
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme) return null;
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    return uri;
  }

  void _restorePortraitOrientation() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    webView();
  }

  @override
  void dispose() {
    // Always restore portrait orientation even if popped via gesture or code.
    _restorePortraitOrientation();
    super.dispose();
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
      ..setBackgroundColor(Colors.black)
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
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _loadingProgress = 100;
            });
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
      )
      ..loadRequest(uri);
  }

  Future<void> _reloadVideo() async {
    HapticFeedback.lightImpact();
    final uri = _validatedUri();
    if (uri == null) return;
    setState(() {
      _hasLoadError = false;
      _isLoading = true;
      _loadingProgress = 0;
    });
    await _webViewController.loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _restorePortraitOrientation();
        }
      },
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: buildBody(isRtl),
          ),
        ),
      ),
    );
  }

  Widget buildBody(bool isRtl) {
    return Stack(
      children: [
        if (_hasInvalidUrl)
          _buildErrorOverlay(
            icon: Icons.videocam_off_outlined,
            message: isRtl
                ? 'رابط الفيديو غير صالح.'
                : 'Invalid video link.',
            showRetry: false,
            isRtl: isRtl,
          )
        else if (_hasLoadError)
          _buildErrorOverlay(
            icon: Icons.wifi_off_rounded,
            message: isRtl
                ? 'تعذر تحميل الفيديو. تأكد من اتصالك بالإنترنت.'
                : 'Failed to load video. Please check your connection.',
            showRetry: true,
            isRtl: isRtl,
          )
        else
          WebViewWidget(controller: _webViewController),

        if (_isLoading && !_hasInvalidUrl && !_hasLoadError) ...[
          const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              valueColor: AlwaysStoppedAnimation<Color>(MyTheme.accent_color),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Align(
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
          ),
        ],

        // Clean SafeArea top controls
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGlassCircleButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _restorePortraitOrientation();
                    UsefulElements.safePop(context);
                  },
                ),
                if (!_hasInvalidUrl)
                  _buildGlassCircleButton(
                    icon: Icons.refresh_rounded,
                    onTap: _reloadVideo,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.52),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: MyTheme.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Icon(icon, color: MyTheme.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildErrorOverlay({
    required IconData icon,
    required String message,
    required bool showRetry,
    required bool isRtl,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MyTheme.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: MyTheme.white, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MyTheme.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            if (showRetry) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 42,
                child: Material(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _reloadVideo,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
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
    );
  }
}
