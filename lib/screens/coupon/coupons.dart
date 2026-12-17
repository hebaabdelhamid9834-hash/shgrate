import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/my_separator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/coupon_list_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/product_mini_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/coupon_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/coupon/coupon_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shimmer/shimmer.dart';

class Coupons extends StatefulWidget {
  const Coupons({super.key});

  @override
  State<Coupons> createState() => _CouponsState();
}

class _CouponsState extends State<Coupons> with SafeSetStateMixin<Coupons> {
  final ScrollController _scrollController = ScrollController();

  final List<CouponData> _couponsList = [];
  final Map<int, Future<ProductMiniResponse>> _productsFutureCache = {};

  bool _isInitial = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  int _page = 1;
  int _totalData = 0;
  int _requestToken = 0;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchData(resetList: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_isInitial || _isLoadingMore || _hasError) return;
    if (_couponsList.length >= _totalData) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 140) {
      _page++;
      _fetchData(resetList: false);
    }
  }

  LinearGradient _selectGradient(int index) {
    final mod = index % 3;
    if (mod == 0) {
      return MyTheme.buildLinearGradient1();
    } else if (mod == 1) {
      return MyTheme.buildLinearGradient2();
    }
    return MyTheme.buildLinearGradient3();
  }

  Future<void> _fetchData({required bool resetList}) async {
    final int token = resetList ? ++_requestToken : _requestToken;

    if (resetList) {
      _productsFutureCache.clear();
      setState(() {
        _couponsList.clear();
        _isInitial = true;
        _isLoadingMore = false;
        _hasError = false;
        _page = 1;
        _totalData = 0;
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final couponRes =
          await CouponRepository().getCouponResponseList(page: _page);
      if (!mounted || token != _requestToken) return;

      final incoming = couponRes.data ?? const <CouponData>[];
      setState(() {
        _couponsList.addAll(incoming);
        _totalData = couponRes.meta?.total ?? _couponsList.length;
        _isInitial = false;
        _isLoadingMore = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      if (resetList) {
        setState(() {
          _isInitial = false;
          _isLoadingMore = false;
          _hasError = true;
        });
      } else {
        if (_page > 1) _page--;
        setState(() {
          _isLoadingMore = false;
        });
        AppSnackBar.error(
          _isArabic
              ? 'تعذر تحميل المزيد من الكوبونات'
              : 'Could not load more coupons',
          context: context,
        );
      }
    }
  }

  Future<void> _onPageRefresh() async {
    await _fetchData(resetList: true);
  }

  Future<ProductMiniResponse> _getProductsFutureForCoupon(int couponId) {
    return _productsFutureCache.putIfAbsent(
      couponId,
      () => CouponRepository().getCouponProductList(id: couponId),
    );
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

  String _formatAmount(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (SystemConfig.systemCurrency?.code != null &&
        SystemConfig.systemCurrency?.symbol != null) {
      return convertPrice(value);
    }
    return value;
  }

  String? _formatExpiryDate(int? timestamp) {
    if (timestamp == null || timestamp <= 0) return null;
    try {
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (_) {
      return null;
    }
  }

  bool _hasValidUrl(String? url) {
    final trimmed = (url ?? '').trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  Future<void> _copyCode(String? code) async {
    final trimmed = (code ?? '').trim();
    if (trimmed.isEmpty) return;
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: trimmed));
    if (mounted) {
      AppSnackBar.success(
        LangText(context).local.copied_ucf,
        context: context,
      );
    }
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
              local.coupons_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isInitial && _totalData > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$_totalData',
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
    if (_isInitial && _couponsList.isEmpty) {
      return _buildShimmerList();
    }

    if (_hasError && _couponsList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onPageRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.wifi_off_rounded,
            iconColor: MyTheme.brick_red,
            iconBg: MyTheme.brick_red.withValues(alpha: 0.10),
            title: _isArabic
                ? 'تعذر تحميل الكوبونات'
                : 'Unable to load coupons',
            subtitle: _isArabic
                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
                : 'Please check your connection and try again.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: _onPageRefresh,
          ),
        ),
      );
    }

    if (_couponsList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onPageRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.confirmation_number_outlined,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: _isArabic
                ? 'لا توجد كوبونات متاحة حالياً'
                : 'No coupons available right now',
            subtitle: _isArabic
                ? 'عند توفر كوبونات خصم جديدة ستظهر هنا لنسخها واستخدامها عند الدفع.'
                : 'Discount coupons will appear here when available.',
            actionLabel: _isArabic ? 'تصفح المنتجات' : 'Browse Products',
            onAction: _goToHome,
          ),
        ),
      );
    }

    final bool showFooter =
        _isLoadingMore || (_couponsList.length >= _totalData && _totalData > 4);

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onPageRefresh,
      child: ListView.separated(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 105),
        itemCount: _couponsList.length + (showFooter ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          if (index == _couponsList.length) {
            return _buildListFooter(local);
          }
          return _buildCouponCard(context, local, _couponsList[index], index, isRtl);
        },
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (_, __) {
        return Container(
          height: 168,
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MyTheme.light_grey),
          ),
          padding: const EdgeInsets.all(18),
          child: Shimmer.fromColors(
            baseColor: MyTheme.shimmer_base,
            highlightColor: MyTheme.shimmer_highlighted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  width: 110,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 24,
                  width: 160,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      height: 36,
                      width: 110,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 36,
                      width: 100,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: iconColor),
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

  Widget _buildListFooter(AppLocalizations local) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: _isLoadingMore
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MyTheme.accent_color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    local.loading_coupons_ucf,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: MyTheme.font_grey,
                    ),
                  ),
                ],
              )
            : Text(
                local.no_more_coupons_ucf,
                style: const TextStyle(
                  fontSize: 12,
                  color: MyTheme.grey_153,
                ),
              ),
      ),
    );
  }

  Widget _buildCouponCard(
    BuildContext context,
    AppLocalizations local,
    CouponData coupon,
    int index,
    bool isRtl,
  ) {
    final String discountLabel = coupon.discountType == 'percent'
        ? '${coupon.discount ?? 0}% ${local.off}'
        : '${_formatAmount(coupon.discount?.toString())} ${local.off}';
    final String? expiry = _formatExpiryDate(coupon.endDate);
    final String minBuy = (coupon.couponDiscountDetails?.minBuy ?? '').trim();
    final String code = (coupon.code ?? '').trim();

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: _selectGradient(index),
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if ((coupon.shopName ?? '').trim().isNotEmpty)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              size: 13,
                              color: MyTheme.white,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                coupon.shopName!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MyTheme.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (expiry != null)
                    Text(
                      _isArabic ? 'حتى $expiry' : 'Until $expiry',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.90),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                discountLabel,
                style: const TextStyle(
                  color: MyTheme.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (minBuy.isNotEmpty && minBuy != '0') ...[
                const SizedBox(height: 4),
                Text(
                  _isArabic
                      ? 'الحد الأدنى للشراء: ${_formatAmount(minBuy)}'
                      : 'Min spend: ${_formatAmount(minBuy)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: MySeparator(color: Colors.white.withValues(alpha: 0.65)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _buildCouponProductsPreview(coupon, isRtl),
                  ),
                  const SizedBox(width: 10),
                  if (code.isNotEmpty)
                    Material(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () => _copyCode(code),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                code,
                                style: const TextStyle(
                                  color: MyTheme.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.copy_rounded,
                                color: MyTheme.white,
                                size: 15,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 28,
                  width: 14,
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(20),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                ),
                Container(
                  height: 28,
                  width: 14,
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCouponProductsPreview(CouponData coupon, bool isRtl) {
    final couponId = coupon.id;
    if (couponId == null) return const SizedBox.shrink();

    return FutureBuilder<ProductMiniResponse>(
      future: _getProductsFutureForCoupon(couponId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            snapshot.hasError ||
            !snapshot.hasData) {
          return const SizedBox(height: 36);
        }

        final products = snapshot.data?.products ?? const <Product>[];
        if (products.isEmpty) {
          return Text(
            _isArabic ? 'صالح على منتجات المتجر' : 'Applicable on store items',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.90),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          );
        }

        final visibleCount = products.length.clamp(0, 3);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CouponProducts(
                    code: coupon.code,
                    id: couponId,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  ...List.generate(visibleCount, (i) {
                    final thumb = products[i].thumbnail_image;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          height: 36,
                          width: 36,
                          color: Colors.white.withValues(alpha: 0.20),
                          child: _hasValidUrl(thumb)
                              ? FadeInImage.assetNetwork(
                                  placeholder: 'assets/placeholder.png',
                                  image: thumb!.trim(),
                                  fit: BoxFit.cover,
                                  imageErrorBuilder: (_, __, ___) =>
                                      Image.asset(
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
                    );
                  }),
                  Icon(
                    isRtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    size: 18,
                    color: MyTheme.white,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
