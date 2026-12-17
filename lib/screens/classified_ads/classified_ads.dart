import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/string_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/classified_product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/classified_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class ClassifiedAds extends StatefulWidget {
  const ClassifiedAds({super.key});

  @override
  _ClassifiedAdsState createState() => _ClassifiedAdsState();
}

class _ClassifiedAdsState extends State<ClassifiedAds>
    with SafeSetStateMixin<ClassifiedAds> {
  final ScrollController _mainScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  bool _dataFetch = false;
  bool _hasError = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _isSearchOpen = false;
  String _searchQuery = '';

  final List<dynamic> _classifiedProducts = [];
  int page = 1;

  @override
  void initState() {
    super.initState();
    fetchData();

    _mainScrollController.addListener(() {
      if (!mounted || !_mainScrollController.hasClients) return;
      final position = _mainScrollController.position;
      if (position.pixels >= position.maxScrollExtent - 180 &&
          !_isLoadingMore &&
          _dataFetch &&
          _hasMore) {
        page++;
        fetchData(isLoadMore: true);
      }
    });
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void reset() {
    _dataFetch = false;
    _hasError = false;
    _isLoadingMore = false;
    _hasMore = true;
    page = 1;
    _classifiedProducts.clear();
    setState(() {});
  }

  Future<void> fetchData({bool isLoadMore = false}) async {
    if (isLoadMore && (_isLoadingMore || !_hasMore)) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final classifiedProductRes = await ClassifiedProductRepository()
          .getClassifiedProducts(page: page);
      if (!mounted) return;

      final fetched = classifiedProductRes.data ?? <dynamic>[];
      setState(() {
        if (page == 1) {
          _classifiedProducts
            ..clear()
            ..addAll(fetched);
        } else {
          _classifiedProducts.addAll(fetched);
        }
        _dataFetch = true;
        _hasError = false;
        _isLoadingMore = false;
        _hasMore = fetched.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Failed to load classified ads: $e');
      if (!mounted) return;
      if (isLoadMore && page > 1) {
        page--;
      }
      setState(() {
        _dataFetch = true;
        _isLoadingMore = false;
        if (_classifiedProducts.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchData();
  }

  bool? shouldProductBoxBeVisible(String productName, String searchKey) {
    if (searchKey.isEmpty) return true;
    return StringHelper().stringContains(productName, searchKey);
  }

  List<dynamic> get _filteredProducts {
    if (_searchQuery.isEmpty) return _classifiedProducts;
    return _classifiedProducts.where((item) {
      final name = (item.name ?? '').toString();
      return shouldProductBoxBeVisible(name, _searchQuery) ?? false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: Column(
          children: [
            if (_isSearchOpen) _buildSearchBar(context),
            Expanded(
              child: RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: MyTheme.white,
                onRefresh: _onPageRefresh,
                child: body(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: MyTheme.light_grey),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            const Icon(
              Icons.search_rounded,
              size: 20,
              color: MyTheme.accent_color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (value) {
                  setState(() => _searchQuery = value.trim());
                },
                style: TextStyle(
                  fontSize: 13.5,
                  color: MyTheme.dark_font_grey,
                ),
                decoration: InputDecoration.collapsed(
                  hintText: LangText(context).local.search_here_ucf,
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: MyTheme.font_grey,
                  ),
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: MyTheme.font_grey,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
          ],
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      leading: UsefulElements.backButton(context),
      title: Text(
        AppLocalizations.of(context).classified_ads_ucf,
        style: TextStyle(
          fontSize: 17,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            _isSearchOpen ? Icons.close_rounded : Icons.search_rounded,
            color: MyTheme.dark_font_grey,
          ),
          onPressed: () {
            setState(() {
              _isSearchOpen = !_isSearchOpen;
              if (!_isSearchOpen) {
                _searchController.clear();
                _searchQuery = '';
              }
            });
          },
        ),
        const SizedBox(width: 4),
      ],
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget body() {
    if (!_dataFetch) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8),
        child: ShimmerHelper().buildProductGridShimmer(),
      );
    }

    if (_hasError && _classifiedProducts.isEmpty) {
      return _buildErrorState(context);
    }

    final items = _filteredProducts;
    if (items.isEmpty) {
      return _buildEmptyState(context);
    }

    return CustomScrollView(
      controller: _mainScrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          sliver: SliverToBoxAdapter(
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              itemCount: items.length,
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final item = items[index];
                return ClassifiedAdsCard(
                  id: item.id,
                  slug: item.slug,
                  image: item.thumbnailImage,
                  name: item.name,
                  unit_price: item.unitPrice,
                  condition: item.condition,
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
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    final hasQuery = _searchQuery.isNotEmpty;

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
                  Icons.campaign_outlined,
                  size: 32,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                LangText(context).local.no_data_is_available,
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
                onPressed: hasQuery
                    ? () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      }
                    : _onPageRefresh,
                icon: Icon(
                  hasQuery ? Icons.clear_all_rounded : Icons.refresh_rounded,
                  size: 18,
                ),
                label: Text(
                  hasQuery
                      ? (isRtl ? 'مسح البحث' : 'Clear search')
                      : (isRtl ? 'تحديث' : 'Refresh'),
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
                onPressed: _onPageRefresh,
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
