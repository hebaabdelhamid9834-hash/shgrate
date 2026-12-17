import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/flash_deal_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/flash_deal_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/flash_deal/flash_deal_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_countdown_timer/index.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class FlashDealList extends StatefulWidget {
  const FlashDealList({super.key});

  @override
  _FlashDealListState createState() => _FlashDealListState();
}

class _FlashDealListState extends State<FlashDealList>
    with SafeSetStateMixin<FlashDealList> {
  final List<FlashDealResponseDatum> _flashDeals = [];
  final List<CountdownTimerController?> _timerControllers = [];

  bool _isLoading = true;
  bool _hasError = false;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchFlashDeals();
  }

  @override
  void dispose() {
    _disposeTimerControllers();
    super.dispose();
  }

  void _disposeTimerControllers() {
    for (final controller in _timerControllers) {
      controller?.dispose();
    }
    _timerControllers.clear();
  }

  Future<void> _fetchFlashDeals() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final response = await FlashDealRepository().getFlashDeals();
      if (!mounted) return;

      final deals = response.flashDeals ?? <FlashDealResponseDatum>[];
      _disposeTimerControllers();
      for (final deal in deals) {
        if (deal.date != null) {
          final endTime = deal.date! * 1000;
          _timerControllers.add(
            CountdownTimerController(endTime: endTime, onEnd: () {}),
          );
        } else {
          _timerControllers.add(null);
        }
      }

      setState(() {
        _flashDeals
          ..clear()
          ..addAll(deals);
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _goToHome() {
    HapticFeedback.lightImpact();
    Main.requestTab(0);
    final router = GoRouter.maybeOf(context);
    if (router != null &&
        router.routerDelegate.currentConfiguration.uri.path != '/') {
      router.go('/');
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator != null && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
  }

  String _formatPrice(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (SystemConfig.systemCurrency?.code != null &&
        SystemConfig.systemCurrency?.symbol != null) {
      return convertPrice(value);
    }
    return value;
  }

  bool _hasValidUrl(String? url) {
    final trimmed = (url ?? '').trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  void _openDeal(FlashDealResponseDatum deal, CurrentRemainingTime? time) {
    HapticFeedback.lightImpact();
    if (time == null) {
      AppSnackBar.warning(
        AppLocalizations.of(context).flash_deal_has_ended,
        context: context,
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlashDealProducts(slug: deal.slug),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context, local),
        body: _buildBody(context, local, isRtl),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, AppLocalizations local) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              local.flash_deals_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isLoading && _flashDeals.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_flashDeals.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations local,
    bool isRtl,
  ) {
    if (_isLoading && _flashDeals.isEmpty) {
      return _buildShimmerList();
    }

    if (_hasError && _flashDeals.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _fetchFlashDeals,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.wifi_off_rounded,
            iconColor: MyTheme.brick_red,
            iconBg: MyTheme.brick_red.withValues(alpha: 0.10),
            title: local.network_error,
            subtitle: _isArabic
                ? 'تعذر تحميل العروض السريعة، تحقق من الاتصال وحاول مجدداً.'
                : 'Could not load flash deals. Check your connection and retry.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: _fetchFlashDeals,
          ),
        ),
      );
    }

    if (_flashDeals.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _fetchFlashDeals,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.bolt_rounded,
            iconColor: MyTheme.golden,
            iconBg: MyTheme.golden.withValues(alpha: 0.14),
            title: _isArabic
                ? 'لا توجد عروض سريعة حالياً'
                : 'No active flash deals right now',
            subtitle: _isArabic
                ? 'تابعنا باستمرار لاكتشاف أقوى الخصومات المؤقتة فور إطلاقها.'
                : 'Check back soon for new limited-time offers.',
            actionLabel: _isArabic ? 'تصفح المنتجات' : 'Browse Products',
            onAction: _goToHome,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _fetchFlashDeals,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 105),
        itemCount: _flashDeals.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) =>
            _buildFlashDealCard(context, local, index, isRtl),
      ),
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 34, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: MyTheme.font_grey,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.accent_color,
                foregroundColor: MyTheme.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, __) {
        return Container(
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MyTheme.light_grey),
          ),
          clipBehavior: Clip.antiAlias,
          child: Shimmer.fromColors(
            baseColor: MyTheme.shimmer_base,
            highlightColor: MyTheme.shimmer_highlighted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 160,
                  width: double.infinity,
                  color: MyTheme.white,
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: List.generate(
                          4,
                          (i) => Padding(
                            padding: const EdgeInsetsDirectional.only(end: 10),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: MyTheme.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: List.generate(
                          2,
                          (i) => Expanded(
                            child: Container(
                              height: 54,
                              margin: EdgeInsetsDirectional.only(
                                end: i == 0 ? 10 : 0,
                              ),
                              decoration: BoxDecoration(
                                color: MyTheme.white,
                                borderRadius: BorderRadius.circular(10),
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
          ),
        );
      },
    );
  }

  Widget _buildFlashDealCard(
    BuildContext context,
    AppLocalizations local,
    int index,
    bool isRtl,
  ) {
    final deal = _flashDeals[index];
    final controller =
        index < _timerControllers.length ? _timerControllers[index] : null;
    final previewProducts = deal.products?.products ?? const <Product>[];

    return CountdownTimer(
      controller: controller,
      widgetBuilder: (_, CurrentRemainingTime? time) {
        return Material(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openDeal(deal, time),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MyTheme.light_grey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 168,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _hasValidUrl(deal.banner)
                            ? FadeInImage.assetNetwork(
                                placeholder: 'assets/placeholder_rectangle.png',
                                image: deal.banner!.trim(),
                                fit: BoxFit.cover,
                                imageErrorBuilder: (_, __, ___) => Image.asset(
                                  'assets/placeholder_rectangle.png',
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                'assets/placeholder_rectangle.png',
                                fit: BoxFit.cover,
                              ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.58),
                              ],
                              stops: const [0.45, 1.0],
                            ),
                          ),
                        ),
                        if ((deal.title ?? '').trim().isNotEmpty)
                          PositionedDirectional(
                            start: 14,
                            end: 14,
                            bottom: 12,
                            child: Text(
                              deal.title!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: MyTheme.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: time == null
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MyTheme.brick_red
                                            .withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.timer_off_outlined,
                                            size: 15,
                                            color: MyTheme.brick_red,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            local.ended_ucf,
                                            style: const TextStyle(
                                              color: MyTheme.brick_red,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : _buildTimerRow(time),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: MyTheme.accent_color.withValues(
                                alpha: 0.10,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _openDeal(deal, time),
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 38,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        LangText(context).local.shop_more_ucf,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: MyTheme.accent_color,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        isRtl
                                            ? Icons.chevron_left_rounded
                                            : Icons.chevron_right_rounded,
                                        size: 16,
                                        color: MyTheme.accent_color,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (previewProducts.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 58,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: previewProducts.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (_, productIndex) {
                                final item = previewProducts[productIndex];
                                return _buildPreviewProductChip(item);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPreviewProductChip(Product item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 44,
              height: 44,
              child: _hasValidUrl(item.image)
                  ? FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder.png',
                      image: item.image!.trim(),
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
          const SizedBox(width: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              _formatPrice(item.price),
              style: const TextStyle(
                fontSize: 13,
                color: MyTheme.accent_color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerRow(CurrentRemainingTime time) {
    final days = time.days ?? 0;
    final hours = time.hours ?? 0;
    final mins = time.min ?? 0;
    final secs = time.sec ?? 0;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTimerUnit(
            value: days,
            max: 365,
            label: _isArabic ? 'يوم' : 'Days',
            padLength: days > 99 ? 3 : 2,
          ),
          const SizedBox(width: 6),
          _buildTimerUnit(
            value: hours,
            max: 24,
            label: _isArabic ? 'ساعة' : 'Hrs',
          ),
          const SizedBox(width: 6),
          _buildTimerUnit(
            value: mins,
            max: 60,
            label: _isArabic ? 'دقيقة' : 'Min',
          ),
          const SizedBox(width: 6),
          _buildTimerUnit(
            value: secs,
            max: 60,
            label: _isArabic ? 'ثانية' : 'Sec',
          ),
        ],
      ),
    );
  }

  Widget _buildTimerUnit({
    required int value,
    required int max,
    required String label,
    int padLength = 2,
  }) {
    final progress = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    final formatted = value.toString().padLeft(padLength, '0');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 34,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress,
                backgroundColor: MyTheme.brick_red.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MyTheme.brick_red,
                ),
                strokeWidth: 3.0,
                strokeCap: StrokeCap.round,
              ),
              Text(
                formatted,
                style: const TextStyle(
                  color: MyTheme.brick_red,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: MyTheme.grey_153,
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
