import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/shop_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/shop_square_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TopSellers extends StatefulWidget {
  const TopSellers({super.key});

  @override
  State<TopSellers> createState() => _TopSellersState();
}

class _TopSellersState extends State<TopSellers>
    with SafeSetStateMixin<TopSellers> {
  final ScrollController _scrollController = ScrollController();
  List<Shop> topSellers = [];
  bool isInit = false;
  bool _isLoading = false;
  String? _errorMessage;

  double _parseRating(dynamic value) {
    if (value == null) return 0.0;
    return double.tryParse(value.toString()) ?? 0.0;
  }

  Future<void> getTopSellers() async {
    if (_isLoading) return;
    _isLoading = true;
    try {
      final response = await ShopRepository().topSellers();

      if (!mounted) return;
      setState(() {
        isInit = true;
        _errorMessage = null;
        topSellers
          ..clear()
          ..addAll(response.shops ?? []);
      });
    } catch (error, stackTrace) {
      debugPrint('TOP SELLERS PAGE ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;
      setState(() {
        isInit = true;
        _errorMessage = 'تعذر تحميل البائعين الأكثر مبيعًا';
      });
    } finally {
      _isLoading = false;
    }
  }

  void clearAll() {
    setState(() {
      isInit = false;
      _errorMessage = null;
      topSellers.clear();
    });
  }

  Future<void> onRefresh() async {
    clearAll();
    await getTopSellers();
  }

  @override
  void initState() {
    super.initState();
    getTopSellers();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: MyTheme.white,
          onRefresh: onRefresh,
          child: buildTopSellerList(context),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              LangText(context).local.top_sellers_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (isInit && topSellers.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${topSellers.length}',
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      toolbarHeight: 54,
      titleSpacing: 0,
    );
  }

  Widget buildTopSellerList(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    if (!isInit) {
      return GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.72,
          crossAxisCount: 2,
        ),
        itemCount: 6,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: MyTheme.light_grey),
            ),
            child: ShimmerHelper().buildBasicShimmer(radius: 16.0),
          );
        },
      );
    }

    if (_errorMessage != null) {
      return _buildStateCard(
        icon: Icons.wifi_off_rounded,
        iconColor: MyTheme.brick_red,
        title: _errorMessage!,
        buttonLabel:
            (app_language_rtl.$ ?? true) ? 'إعادة المحاولة' : 'Try Again',
        onTap: onRefresh,
      );
    }

    if (topSellers.isEmpty) {
      return _buildStateCard(
        icon: Icons.storefront_outlined,
        iconColor: MyTheme.accent_color,
        title: 'لا توجد متاجر أو بائعون في قائمة الأكثر مبيعًا حاليًا',
        buttonLabel:
            (app_language_rtl.$ ?? true) ? 'تحديث' : 'Refresh',
        onTap: onRefresh,
      );
    }

    return GridView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      itemCount: topSellers.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.7,
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad + 24),
      itemBuilder: (context, index) {
        final shop = topSellers[index];
        return ShopSquareCard(
          id: shop.id,
          shopSlug: shop.slug ?? '',
          image: shop.logo,
          name: shop.name,
          stars: _parseRating(shop.rating),
        );
      },
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 72),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: MyTheme.light_grey),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 32),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 44,
                child: Material(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onTap();
                    },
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
                            buttonLabel,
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
          ),
        ),
      ],
    );
  }
}
