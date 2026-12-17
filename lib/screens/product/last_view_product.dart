import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/product_mini_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card_black.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';

class LastViewProduct extends StatefulWidget {
  const LastViewProduct({super.key});

  @override
  State<LastViewProduct> createState() => _LastViewProductState();
}

class _LastViewProductState extends State<LastViewProduct>
    with SafeSetStateMixin<LastViewProduct> {
  final List<Product> _lastViewProducts = [];
  bool _isLoading = true;
  bool _hasError = false;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final response = await ProductRepository().lastViewProduct();
      if (!mounted) return;
      setState(() {
        _lastViewProducts
          ..clear()
          ..addAll(response.products ?? const <Product>[]);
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

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context, local),
        body: _buildBody(context),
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
              local.last_view_product_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isLoading && _lastViewProducts.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_lastViewProducts.length}',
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

  Widget _buildBody(BuildContext context) {
    if (_isLoading && _lastViewProducts.isEmpty) {
      return ShimmerHelper().buildProductGridShimmer(item_count: 6);
    }

    if (_hasError && _lastViewProducts.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _fetchData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.wifi_off_rounded,
            iconColor: MyTheme.brick_red,
            iconBg: MyTheme.brick_red.withValues(alpha: 0.10),
            title: _isArabic
                ? 'تعذر تحميل سجل المشاهدات'
                : 'Unable to load recently viewed',
            subtitle: _isArabic
                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
                : 'Please check your connection and try again.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: _fetchData,
          ),
        ),
      );
    }

    if (_lastViewProducts.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _fetchData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.history_rounded,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: LangText(context).local.no_data_is_available,
            subtitle: _isArabic
                ? 'المنتجات التي تتصفحها مؤخراً ستظهر هنا للعودة إليها بسهولة.'
                : 'Products you browse will appear here for quick access.',
            actionLabel: _isArabic ? 'تصفح المنتجات' : 'Browse Products',
            onAction: _goToHome,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _fetchData,
      child: MasonryGridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        itemCount: _lastViewProducts.length,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemBuilder: (context, index) {
          final product = _lastViewProducts[index];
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
        },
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
}
