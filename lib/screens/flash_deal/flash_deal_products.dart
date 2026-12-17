import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/flash_deal_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/product_mini_response.dart'
    as product_mini;
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/flash_deal_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card_black.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_countdown_timer/index.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shimmer/shimmer.dart';

class FlashDealProducts extends StatefulWidget {
  const FlashDealProducts({super.key, required this.slug});
  final String? slug;

  @override
  FlashDealProductsState createState() => FlashDealProductsState();
}

class FlashDealProductsState extends State<FlashDealProducts>
    with SafeSetStateMixin<FlashDealProducts> {
  static const int _pageLimit = 20;

  CountdownTimerController? countdownTimerController;
  final List<product_mini.Product> _products = [];
  final ScrollController _scrollController = ScrollController();

  int _currentPage = 0;
  int _lastPage = 1;
  bool _isLoading = false;
  bool _hasError = false;
  bool _isInfoLoading = true;

  FlashDealResponseDatum? flashDealInfo;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _fetchInfo();
    _fetchPage(1);
  }

  @override
  void dispose() {
    countdownTimerController?.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchInfo() async {
    setState(() {
      _isInfoLoading = true;
    });

    try {
      final res = await FlashDealRepository().getFlashDealInfo(widget.slug);
      if (!mounted) return;

      final info =
          res.flashDeals?.isNotEmpty == true ? res.flashDeals!.first : null;
      countdownTimerController?.dispose();
      countdownTimerController = null;

      if (info != null) {
        flashDealInfo = info;
        if (info.date != null) {
          countdownTimerController = CountdownTimerController(
            endTime: info.date! * 1000,
            onEnd: () {},
          );
        }
      }
    } catch (_) {
      // Products remain usable even if optional deal banner fails.
    }

    if (mounted) {
      setState(() {
        _isInfoLoading = false;
      });
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _isLoading) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 250 &&
        _currentPage < _lastPage) {
      _fetchPage(_currentPage + 1);
    }
  }

  Future<void> _fetchPage(int page) async {
    if (_isLoading || page > _lastPage) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final response = await ProductRepository().getFlashDealProducts(
        dealId: widget.slug,
        page: page,
        limit: _pageLimit,
      );

      if (!mounted) return;

      final nextProducts = response.products ?? const <product_mini.Product>[];
      setState(() {
        if (page == 1) _products.clear();
        _products.addAll(nextProducts);
        _currentPage = response.meta?.currentPage ?? page;
        _lastPage = response.meta?.lastPage ??
            (nextProducts.length < _pageLimit ? page : page + 1);
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _onRefresh() async {
    _currentPage = 0;
    _lastPage = 1;
    await Future.wait([
      _fetchInfo(),
      _fetchPage(1),
    ]);
  }

  bool _hasValidUrl(String? url) {
    final trimmed = (url ?? '').trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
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
        body: _buildProductList(context, local),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, AppLocalizations local) {
    final titleText = (flashDealInfo?.title ?? '').trim().isNotEmpty
        ? flashDealInfo!.title!.trim()
        : local.flash_deals_ucf;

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
              titleText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isLoading && _products.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_products.length}',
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

  Widget _buildProductList(BuildContext context, AppLocalizations local) {
    final bool initialLoading = _isLoading && _products.isEmpty && !_hasError;

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          if (_isInfoLoading || flashDealInfo != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: _isInfoLoading
                    ? _buildHeaderShimmer()
                    : _buildDealHeaderCard(local),
              ),
            ),
          if (initialLoading)
            SliverToBoxAdapter(
              child: ShimmerHelper().buildProductGridShimmer(item_count: 6),
            )
          else if (_products.isEmpty && _hasError)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildStateCard(
                icon: Icons.wifi_off_rounded,
                iconColor: MyTheme.brick_red,
                iconBg: MyTheme.brick_red.withValues(alpha: 0.10),
                title: _isArabic
                    ? 'تعذر تحميل منتجات العرض'
                    : 'Unable to load deal products',
                subtitle: _isArabic
                    ? 'تحقق من الاتصال بالإنترنت ثم حاول مرة أخرى.'
                    : 'Please check your connection and try again.',
                actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
                onAction: () => _fetchPage(1),
              ),
            )
          else if (_products.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildStateCard(
                icon: Icons.inventory_2_outlined,
                iconColor: MyTheme.accent_color,
                iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
                title: local.no_product_is_available,
                subtitle: _isArabic
                    ? 'لا توجد منتجات متاحة في هذا العرض حالياً.'
                    : 'No products are currently available in this deal.',
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
              sliver: SliverMasonryGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childCount: _products.length,
                itemBuilder: (context, index) => _buildProductCard(index),
              ),
            ),
            if (_isLoading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 28),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: MyTheme.accent_color,
                      ),
                    ),
                  ),
                ),
              ),
            if (_hasError)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: Center(
                    child: TextButton(
                      onPressed: () => _fetchPage(_currentPage + 1),
                      style: TextButton.styleFrom(
                        foregroundColor: MyTheme.accent_color,
                        minimumSize: const Size(44, 44),
                      ),
                      child: Text(
                        local.load_more_ucf,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: MyTheme.accent_color,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildProductCard(int index) {
    final product = _products[index];
    return ProductCardBlack(
      id: product.id,
      slug: product.slug ?? '',
      image: product.thumbnail_image,
      name: product.name,
      main_price: product.main_price,
      stroked_price: product.stroked_price,
      has_discount: product.has_discount ?? false,
      discount: product.discount,
      is_wholesale: product.isWholesale,
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 100),
      child: Center(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: iconColor),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: MyTheme.font_grey,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MyTheme.accent_color,
                      foregroundColor: MyTheme.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.white,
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

  Widget _buildHeaderShimmer() {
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
          children: [
            Container(height: 160, width: double.infinity, color: MyTheme.white),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  4,
                  (_) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: MyTheme.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDealHeaderCard(AppLocalizations local) {
    final banner = flashDealInfo?.banner;
    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (_hasValidUrl(banner))
            SizedBox(
              height: 165,
              width: double.infinity,
              child: FadeInImage.assetNetwork(
                placeholder: 'assets/placeholder_rectangle.png',
                image: banner!.trim(),
                fit: BoxFit.cover,
                imageErrorBuilder: (_, __, ___) => Image.asset(
                  'assets/placeholder_rectangle.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          if (countdownTimerController != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: CountdownTimer(
                controller: countdownTimerController,
                widgetBuilder: (_, CurrentRemainingTime? time) {
                  if (time == null) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.timer_off_outlined,
                          size: 16,
                          color: MyTheme.brick_red,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          local.ended_ucf,
                          style: const TextStyle(
                            color: MyTheme.brick_red,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    );
                  }
                  return _buildTimerRow(time);
                },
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

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.bolt_rounded, size: 22, color: MyTheme.golden),
        const SizedBox(width: 8),
        Directionality(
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
              const SizedBox(width: 10),
              _buildTimerUnit(
                value: hours,
                max: 24,
                label: _isArabic ? 'ساعة' : 'Hrs',
              ),
              const SizedBox(width: 10),
              _buildTimerUnit(
                value: mins,
                max: 60,
                label: _isArabic ? 'دقيقة' : 'Min',
              ),
              const SizedBox(width: 10),
              _buildTimerUnit(
                value: secs,
                max: 60,
                label: _isArabic ? 'ثانية' : 'Sec',
              ),
            ],
          ),
        ),
      ],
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
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress,
                backgroundColor: MyTheme.brick_red.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MyTheme.brick_red,
                ),
                strokeWidth: 3.2,
                strokeCap: StrokeCap.round,
              ),
              Text(
                formatted,
                style: const TextStyle(
                  color: MyTheme.brick_red,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: MyTheme.grey_153,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
