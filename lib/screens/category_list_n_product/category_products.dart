import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/category_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/category_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class CategoryProducts extends StatefulWidget {
  const CategoryProducts({super.key, required this.slug});
  final String slug;

  @override
  State<CategoryProducts> createState() => _CategoryProductsState();
}

class _CategoryProductsState extends State<CategoryProducts> with SafeSetStateMixin<CategoryProducts>{
  final ScrollController _scrollController = ScrollController();
  final ScrollController _xcrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  int _page = 1;
  int _totalData = 0;
  bool _isInitial = true;
  bool _isFetchingMore = false;
  bool _hasError = false;
  String _searchKey = '';
  Category? categoryInfo;
  bool _showSearchBar = false;
  final List<dynamic> _productList = [];
  final List<Category> _subCategoryList = [];

  @override
  void initState() {
    super.initState();
    getCategoryInfo();
    fetchAllData();

    _xcrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _xcrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _xcrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  void _onScroll() {
    if (!_xcrollController.hasClients) return;
    if (_isInitial || _isFetchingMore || _hasError) return;
    if (_totalData > 0 && _productList.length >= _totalData) return;

    final pos = _xcrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      setState(() {
        _page++;
        _isFetchingMore = true;
      });
      fetchData();
    }
  }

  Future<void> getSubCategory() async {
    try {
      final res =
          await CategoryRepository().getCategories(parent_id: widget.slug);
      if (!mounted) return;
      setState(() {
        _subCategoryList
          ..clear()
          ..addAll(res.categories ?? const <Category>[]);
      });
    } catch (_) {
      // Keep screen functional even if subcategories request fails.
    }
  }

  Future<void> getCategoryInfo() async {
    try {
      final res = await CategoryRepository().getCategoryInfo(widget.slug);
      if (!mounted) return;
      if (res.categories?.isNotEmpty ?? false) {
        setState(() {
          categoryInfo = res.categories!.first;
        });
      }
    } catch (_) {
      // Non-fatal; title falls back gracefully.
    }
  }

  Future<void> fetchData() async {
    final int requestedPage = _page;
    final String requestedKey = _searchKey;

    try {
      final productResponse = await ProductRepository().getCategoryProducts(
        id: widget.slug,
        page: requestedPage,
        name: requestedKey,
      );
      if (!mounted) return;
      if (requestedKey != _searchKey) return;

      final fetched = productResponse.products ?? const <dynamic>[];
      setState(() {
        if (requestedPage == 1) {
          _productList.clear();
        }
        _productList.addAll(fetched);
        _isInitial = false;
        _isFetchingMore = false;
        _hasError = false;
        _totalData = productResponse.meta?.total ?? _productList.length;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (requestedPage > 1 && _page == requestedPage) {
          _page--;
        }
        _isInitial = false;
        _isFetchingMore = false;
        if (_productList.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  Future<void> fetchAllData() async {
    await Future.wait([
      fetchData(),
      getSubCategory(),
    ]);
  }

  void _resetProductsOnly() {
    _productList.clear();
    _isInitial = true;
    _isFetchingMore = false;
    _hasError = false;
    _totalData = 0;
    _page = 1;
    setState(() {});
  }

  void _triggerSearch(String query, {bool immediate = false}) {
    _searchDebounce?.cancel();
    final trimmed = query.trim();
    if (immediate) {
      _searchKey = trimmed;
      _resetProductsOnly();
      fetchData();
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      if (_searchKey == trimmed) return;
      _searchKey = trimmed;
      _resetProductsOnly();
      fetchData();
    });
  }

  void _closeSearch() {
    _searchDebounce?.cancel();
    FocusScope.of(context).unfocus();
    final bool hadSearch =
        _searchKey.isNotEmpty || _searchController.text.isNotEmpty;
    _searchController.clear();
    setState(() {
      _showSearchBar = false;
      _searchKey = '';
    });
    if (hadSearch) {
      _resetProductsOnly();
      fetchData();
    }
  }

  Future<void> _onRefresh() async {
    _productList.clear();
    _isInitial = true;
    _isFetchingMore = false;
    _hasError = false;
    _totalData = 0;
    _page = 1;
    setState(() {});
    await fetchAllData();
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        body: Column(
          children: [
            _buildPinnedHeader(context, isRtl),
            Expanded(
              child: Stack(
                children: [
                  _buildProductList(context, isRtl),
                  _buildFloatingPaginationPill(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinnedHeader(BuildContext context, bool isRtl) {
    final String categoryName = (categoryInfo?.name ?? '').trim();
    final String searchHint = categoryName.isNotEmpty
        ? '${AppLocalizations.of(context).search_products_from} $categoryName'
        : AppLocalizations.of(context).search_product_here;

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        border: Border(
          bottom: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _showSearchBar
                      ? Row(
                          key: const ValueKey('search_bar'),
                          children: [
                            UsefulElements.backButton(context),
                            const SizedBox(width: 4),
                            Expanded(
                              child: SizedBox(
                                height: 40,
                                child: TextField(
                                  controller: _searchController,
                                  autofocus: true,
                                  textInputAction: TextInputAction.search,
                                  onChanged: (txt) => _triggerSearch(txt),
                                  onSubmitted: (txt) =>
                                      _triggerSearch(txt, immediate: true),
                                  style: TextStyle(
                                    color: MyTheme.dark_font_grey,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  decoration: InputDecoration(
                                    filled: true,
                                    fillColor: MyTheme.mainColor,
                                    isDense: true,
                                    hintText: searchHint,
                                    hintStyle: const TextStyle(
                                      fontSize: 13,
                                      color: MyTheme.grey_153,
                                    ),
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 19,
                                      color: MyTheme.font_grey,
                                    ),
                                    suffixIcon: IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: MyTheme.font_grey,
                                      ),
                                      onPressed: _closeSearch,
                                    ),
                                    contentPadding:
                                        const EdgeInsetsDirectional.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(
                                        color: MyTheme.light_grey,
                                        width: 1,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: const BorderSide(
                                        color: MyTheme.accent_color,
                                        width: 1.3,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        )
                      : Row(
                          key: const ValueKey('title_bar'),
                          children: [
                            UsefulElements.backButton(context),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      categoryName.isNotEmpty
                                          ? categoryName
                                          : AppLocalizations.of(context)
                                              .categories_ucf,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: MyTheme.dark_font_grey,
                                      ),
                                    ),
                                  ),
                                  if (!_isInitial && _totalData > 0) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: MyTheme.accent_color
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$_totalData',
                                        style: const TextStyle(
                                          color: MyTheme.accent_color,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: MyTheme.mainColor,
                              borderRadius: BorderRadius.circular(11),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(11),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _showSearchBar = true;
                                  });
                                },
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                    color: MyTheme.dark_font_grey,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ),
                ),
              ),
            ),
            if (_subCategoryList.isNotEmpty) _buildSubCategoryStrip(),
          ],
        ),
      ),
    );
  }

  Widget _buildSubCategoryStrip() {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 16, 10),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _subCategoryList.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final sub = _subCategoryList[index];
          return Material(
            color: MyTheme.mainColor,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CategoryProducts(slug: sub.slug ?? ''),
                  ),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MyTheme.light_grey, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      sub.name ?? '',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: MyTheme.accent_color,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductList(BuildContext context, bool isRtl) {
    if (_isInitial && _productList.isEmpty) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 10, bottom: 96),
        child: ShimmerHelper().buildProductGridShimmer(
          scontroller: _scrollController,
        ),
      );
    }

    if (_hasError && _productList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
          child: CheckoutStateCard(
            icon: Icons.wifi_off_rounded,
            title: AppLocalizations.of(context).network_error,
            isError: true,
            actionLabel: isRtl ? 'إعادة المحاولة' : 'Try Again',
            onAction: _onRefresh,
          ),
        ),
      );
    }

    if (_productList.isEmpty) {
      final bool hasSearch = _searchKey.isNotEmpty;
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
          child: CheckoutStateCard(
            icon: hasSearch
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
            title: AppLocalizations.of(context).no_data_is_available,
            actionLabel: hasSearch
                ? (isRtl ? 'مسح البحث' : 'Clear Search')
                : null,
            onAction: hasSearch ? _closeSearch : null,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      displacement: 12,
      onRefresh: _onRefresh,
      child: MasonryGridView.count(
        controller: _xcrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        itemCount: _productList.length,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemBuilder: (context, index) {
          final product = _productList[index];
          return Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MyTheme.light_grey, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.045),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ProductCard(
              id: product.id,
              slug: product.slug,
              image: product.thumbnail_image,
              name: product.name,
              main_price: product.main_price,
              stroked_price: product.stroked_price,
              discount: product.discount,
              is_wholesale: product.isWholesale,
              has_discount: product.has_discount,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFloatingPaginationPill(BuildContext context) {
    if (!_isFetchingMore) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: MyTheme.light_grey, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: MyTheme.accent_color,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  AppLocalizations.of(context).loading_more_products_ucf,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
