import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/string_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/digital_product/digital_products.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/purchased_digital_product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class PurchasedDigitalProducts extends StatefulWidget {
  const PurchasedDigitalProducts({super.key});

  @override
  _PurchasedDigitalProductsState createState() =>
      _PurchasedDigitalProductsState();
}

class _PurchasedDigitalProductsState extends State<PurchasedDigitalProducts>
    with SafeSetStateMixin<PurchasedDigitalProducts> {
  final ScrollController _mainScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  bool _dataFetch = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _showSearchBar = false;
  String _searchKey = '';
  String? _errorMessage;

  final List<dynamic> _digitalProducts = [];
  int page = 1;
  int _totalData = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
    _mainScrollController.addListener(() {
      if (!_mainScrollController.hasClients) return;
      final pos = _mainScrollController.position;
      if (pos.pixels >= pos.maxScrollExtent - 200) {
        if (_dataFetch && !_isLoadingMore && _hasMore) {
          page++;
          fetchData(isLoadMore: true);
        }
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
    setState(() {
      _dataFetch = false;
      _isLoadingMore = false;
      _hasMore = true;
      _errorMessage = null;
      _digitalProducts.clear();
      page = 1;
      _totalData = 0;
    });
  }

  Future<void> fetchData({bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      var digitalProductRes =
          await OrderRepository().getPurchasedDigitalProducts(page: page);
      if (!mounted) return;

      final List<dynamic> items = digitalProductRes.data ?? [];
      final int total = digitalProductRes.meta?.total ?? items.length;
      final int lastPage = digitalProductRes.meta?.lastPage ?? page;

      setState(() {
        _digitalProducts.addAll(items);
        _totalData = total > 0 ? total : _digitalProducts.length;
        _dataFetch = true;
        _isLoadingMore = false;
        _errorMessage = null;
        if (items.isEmpty ||
            page >= lastPage ||
            (_totalData > 0 && _digitalProducts.length >= _totalData)) {
          _hasMore = false;
        }
      });
    } catch (e) {
      debugPrint('Failed to load purchased digital products: $e');
      if (!mounted) return;
      setState(() {
        _dataFetch = true;
        _isLoadingMore = false;
        if (isLoadMore && page > 1) page--;
        if (_digitalProducts.isEmpty) {
          _errorMessage = AppLocalizations.of(context).network_error;
        }
      });
    }
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchData();
  }

  bool? shouldProductBoxBeVisible(dynamic productName, String searchKey) {
    if (searchKey.trim().isEmpty) return true;
    return StringHelper().stringContains(
      (productName ?? '').toString(),
      searchKey.trim(),
    );
  }

  List<dynamic> get _filteredProducts {
    if (_searchKey.trim().isEmpty) return _digitalProducts;
    return _digitalProducts
        .where((p) => shouldProductBoxBeVisible(p.name, _searchKey) == true)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context, isRtl),
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: MyTheme.white,
            onRefresh: _onPageRefresh,
            child: body(isRtl),
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context, bool isRtl) {
    final local = AppLocalizations.of(context);
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      toolbarHeight: 54,
      leading: UsefulElements.backButton(context),
      title: _showSearchBar
          ? Container(
              height: 40,
              decoration: BoxDecoration(
                color: MyTheme.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MyTheme.light_grey),
              ),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  setState(() {
                    _searchKey = value;
                  });
                },
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText:
                      isRtl ? 'ابحث في التنزيلات...' : 'Search downloads...',
                  hintStyle: const TextStyle(
                    color: MyTheme.grey_153,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  suffixIcon: _searchKey.isNotEmpty
                      ? IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.clear_rounded,
                            size: 18,
                            color: MyTheme.font_grey,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchKey = '';
                            });
                          },
                        )
                      : null,
                ),
              ),
            )
          : Row(
              children: [
                Flexible(
                  child: Text(
                    local.downloads_ucf,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      color: MyTheme.dark_font_grey,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_dataFetch && _totalData > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color.withValues(alpha: 0.12),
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
      actions: [
        IconButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            setState(() {
              _showSearchBar = !_showSearchBar;
              if (!_showSearchBar) {
                _searchController.clear();
                _searchKey = '';
              }
            });
          },
          icon: Icon(
            _showSearchBar ? Icons.close_rounded : Icons.search_rounded,
            color: MyTheme.dark_font_grey,
            size: 22,
          ),
        ),
        const SizedBox(width: 4),
      ],
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget body(bool isRtl) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final local = LangText(context).local;

    if (!_dataFetch) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: ShimmerHelper().buildProductGridShimmer(),
      );
    }

    if (_errorMessage != null && _digitalProducts.isEmpty) {
      return _buildStateCard(
        icon: Icons.wifi_off_rounded,
        iconColor: MyTheme.brick_red,
        title: _errorMessage!,
        buttonLabel: isRtl ? 'إعادة المحاولة' : 'Try Again',
        buttonIcon: Icons.refresh_rounded,
        onTap: _onPageRefresh,
      );
    }

    final visibleProducts = _filteredProducts;
    if (visibleProducts.isEmpty) {
      return _buildStateCard(
        icon: Icons.download_for_offline_outlined,
        iconColor: MyTheme.accent_color,
        title: _searchKey.trim().isNotEmpty
            ? (isRtl ? 'لا توجد نتائج مطابقة للبحث' : 'No matching downloads')
            : local.no_data_is_available,
        buttonLabel: _searchKey.trim().isNotEmpty
            ? (isRtl ? 'مسح البحث' : 'Clear search')
            : local.digital_product_ucf,
        buttonIcon: _searchKey.trim().isNotEmpty
            ? Icons.clear_rounded
            : Icons.cloud_download_outlined,
        onTap: () {
          if (_searchKey.trim().isNotEmpty) {
            _searchController.clear();
            setState(() => _searchKey = '');
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DigitalProducts()),
            );
          }
        },
      );
    }

    return CustomScrollView(
      controller: _mainScrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            _isLoadingMore ? 12 : bottomPad + 24,
          ),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childCount: visibleProducts.length,
            itemBuilder: (context, index) {
              final item = visibleProducts[index];
              return PurchasedDigitalProductCard(
                id: item.id,
                image: item.thumbnailImage,
                name: item.name,
              );
            },
          ),
        ),
        if (_isLoadingMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad + 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        MyTheme.accent_color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    local.loading_more_items_ucf,
                    style: const TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String buttonLabel,
    required IconData buttonIcon,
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
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 46,
                child: Material(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onTap();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(buttonIcon, color: MyTheme.white, size: 18),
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
