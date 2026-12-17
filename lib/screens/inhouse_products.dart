import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class InhouseProducts extends StatefulWidget {
  const InhouseProducts({super.key});

  @override
  State<InhouseProducts> createState() => _InhouseProductsState();
}

class _InhouseProductsState extends State<InhouseProducts>
    with SafeSetStateMixin<InhouseProducts> {
  final ScrollController _scrollController = ScrollController();

  final List<dynamic> _inhouseProductList = [];
  bool _isInitial = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  bool _hasMore = true;
  int _page = 1;
  int _totalData = 0;

  Future<void> fetchData({bool isLoadMore = false}) async {
    if (isLoadMore && (_isLoadingMore || !_hasMore)) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final productResponse = await ProductRepository().getInHouseProducts(
        page: _page,
      );
      if (!mounted) return;

      final fetched = productResponse.products ?? <dynamic>[];
      final total = productResponse.meta?.total ??
          (_inhouseProductList.length + fetched.length);

      setState(() {
        if (_page == 1) {
          _inhouseProductList
            ..clear()
            ..addAll(fetched);
        } else {
          _inhouseProductList.addAll(fetched);
        }
        _totalData = total;
        _isInitial = false;
        _isLoadingMore = false;
        _hasError = false;
        _hasMore = fetched.isNotEmpty && _inhouseProductList.length < _totalData;
      });
    } catch (e) {
      debugPrint('Failed to load inhouse products: $e');
      if (!mounted) return;
      if (isLoadMore && _page > 1) {
        _page--;
      }
      setState(() {
        _isInitial = false;
        _isLoadingMore = false;
        if (_inhouseProductList.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  void reset() {
    _inhouseProductList.clear();
    _isInitial = true;
    _isLoadingMore = false;
    _hasError = false;
    _hasMore = true;
    _totalData = 0;
    _page = 1;
    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    await fetchData();
  }

  @override
  void initState() {
    super.initState();
    fetchData();

    _scrollController.addListener(() {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 180 &&
          !_isLoadingMore &&
          !_isInitial &&
          _hasMore) {
        _page++;
        fetchData(isLoadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: MyTheme.white,
          onRefresh: _onRefresh,
          child: buildInhouseProductList(context),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      titleSpacing: 0,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_rounded,
          color: MyTheme.dark_font_grey,
        ),
        onPressed: () => UsefulElements.safePop(context),
      ),
      title: Text(
        LangText(context).local.in_house_products_ucf,
        style: TextStyle(
          fontSize: 17,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        if (!_isInitial && _totalData > 0)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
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
            ),
          ),
      ],
    );
  }

  Widget buildInhouseProductList(BuildContext context) {
    if (_isInitial && _inhouseProductList.isEmpty) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8),
        child: ShimmerHelper().buildProductGridShimmer(),
      );
    }

    if (_hasError && _inhouseProductList.isEmpty) {
      return _buildErrorState(context);
    }

    if (_inhouseProductList.isEmpty) {
      return _buildEmptyState(context);
    }

    return CustomScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          sliver: SliverToBoxAdapter(
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              itemCount: _inhouseProductList.length,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final item = _inhouseProductList[index];
                return ProductCard(
                  id: item.id,
                  slug: item.slug,
                  image: item.thumbnail_image,
                  name: item.name,
                  main_price: item.main_price,
                  stroked_price: item.stroked_price,
                  has_discount: item.has_discount,
                  discount: item.discount,
                  is_wholesale: item.isWholesale,
                );
              },
            ),
          ),
        ),
        if (_isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            ),
          )
        else if (!_hasMore && _inhouseProductList.length >= 6)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: Text(
                  AppLocalizations.of(context).no_more_products_ucf,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: MyTheme.font_grey,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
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
                child: const Icon(
                  Icons.storefront_outlined,
                  size: 30,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).no_data_is_available,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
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
                  color: MyTheme.brick_red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 30,
                  color: MyTheme.brick_red,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).network_error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: MyTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isRtl ? 'إعادة المحاولة' : 'Retry',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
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
