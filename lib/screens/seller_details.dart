import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/shop_details_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class SellerDetails extends StatefulWidget {
  final String slug;

  const SellerDetails({super.key, required this.slug});

  @override
  _SellerDetailsState createState() => _SellerDetailsState();
}

class _SellerDetailsState extends State<SellerDetails>
    with SafeSetStateMixin<SellerDetails> {
  final ScrollController _mainScrollController = ScrollController();

  // Shop & slider state
  int _current_slider = 0;
  final List<String> _carouselImageList = [];
  bool _carouselInit = false;
  Shop? _shopDetails;
  bool _isShopLoading = true;
  bool _shopLoadError = false;

  // Follow state
  bool? _isThisSellerFollowed;
  bool _isTogglingFollow = false;

  // Store sections
  final List<dynamic> _newArrivalProducts = [];
  bool _newArrivalProductInit = false;
  final List<dynamic> _topProducts = [];
  bool _topProductInit = false;
  final List<dynamic> _featuredProducts = [];
  bool _featuredProductInit = false;

  // All products pagination
  final List<dynamic> _allProductList = [];
  bool _isInitialAllProduct = true;
  bool _isLoadingMoreAllProducts = false;
  bool _hasMoreAllProducts = true;
  int _totalAllProducts = 0;
  int _page = 1;

  int tabOptionIndex = 0;

  bool _hasValidImageUrl(String? url) {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty) return false;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return false;
    }
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    if (normalized.endsWith('/public')) return false;
    return Uri.tryParse(trimmed) != null;
  }

  double _parseRating(dynamic value) {
    if (value == null) return 0.0;
    return double.tryParse(value.toString()) ?? 0.0;
  }

  @override
  void initState() {
    super.initState();
    fetchAll();

    _mainScrollController.addListener(() {
      if (!_mainScrollController.hasClients) return;
      final position = _mainScrollController.position;
      if (position.pixels >= position.maxScrollExtent - 200) {
        if (tabOptionIndex == 2 &&
            _shopDetails != null &&
            !_isInitialAllProduct &&
            !_isLoadingMoreAllProducts &&
            _hasMoreAllProducts) {
          _page++;
          fetchAllProductData(isLoadMore: true);
        }
      }
    });
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  Future<void> addFollow(int? id) async {
    final targetId = id ?? _shopDetails?.id;
    if (targetId == null || _isTogglingFollow) return;

    setState(() {
      _isTogglingFollow = true;
    });

    try {
      var shopResponse = await ShopRepository().followedAdd(targetId);
      if (!mounted) return;
      setState(() {
        _isThisSellerFollowed = shopResponse.result;
      });
      ToastComponent.showDialog(shopResponse.message);
    } catch (e) {
      debugPrint('Failed to follow seller: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTogglingFollow = false;
        });
      }
    }
  }

  Future<void> removedFollow(int? id) async {
    final targetId = id ?? _shopDetails?.id;
    if (targetId == null || _isTogglingFollow) return;

    setState(() {
      _isTogglingFollow = true;
    });

    try {
      var shopResponse = await ShopRepository().followedRemove(targetId);
      if (!mounted) return;
      if (shopResponse.result) {
        setState(() {
          _isThisSellerFollowed = false;
        });
      }
      ToastComponent.showDialog(shopResponse.message);
    } catch (e) {
      debugPrint('Failed to unfollow seller: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTogglingFollow = false;
        });
      }
    }
  }

  Future<void> checkFollowed() async {
    if (!is_logged_in.$ || _shopDetails?.id == null) {
      if (!mounted) return;
      setState(() {
        _isThisSellerFollowed = false;
      });
      return;
    }

    try {
      var shopResponse = await ShopRepository().followedCheck(
        _shopDetails!.id!,
      );
      if (!mounted) return;
      setState(() {
        _isThisSellerFollowed = shopResponse.result;
      });
    } catch (e) {
      debugPrint('Failed to check follow state: $e');
      if (mounted) {
        setState(() {
          _isThisSellerFollowed = false;
        });
      }
    }
  }

  Future<void> fetchAllProductData({bool isLoadMore = false}) async {
    final shopId = _shopDetails?.id;
    if (shopId == null) return;

    if (isLoadMore) {
      setState(() {
        _isLoadingMoreAllProducts = true;
      });
    }

    try {
      var productResponse = await ProductRepository().getShopProducts(
        id: shopId,
        page: _page,
      );
      if (!mounted) return;
      final items = productResponse.products ?? [];
      final total = productResponse.meta?.total ?? _totalAllProducts;
      setState(() {
        _allProductList.addAll(items);
        _totalAllProducts = total > 0 ? total : _allProductList.length;
        _isInitialAllProduct = false;
        _isLoadingMoreAllProducts = false;
        if (items.isEmpty ||
            (total > 0 && _allProductList.length >= total)) {
          _hasMoreAllProducts = false;
        }
      });
    } catch (e) {
      debugPrint('Failed to fetch shop products: $e');
      if (mounted) {
        setState(() {
          _isInitialAllProduct = false;
          _isLoadingMoreAllProducts = false;
          if (isLoadMore && _page > 1) _page--;
        });
      }
    }
  }

  Future<void> fetchAll() async {
    await fetchShopDetails();
  }

  Future<void> fetchOthers() async {
    await Future.wait([
      checkFollowed(),
      fetchNewArrivalProducts(),
      fetchTopProducts(),
      fetchFeaturedProducts(),
      fetchAllProductData(),
    ]);
  }

  Future<void> fetchShopDetails() async {
    try {
      var shopDetailsResponse = await ShopRepository().getShopInfo(widget.slug);
      if (!mounted) return;

      final shop = shopDetailsResponse.shop;
      if (shop != null) {
        final validSliders = (shop.sliders ?? [])
            .where((url) => _hasValidImageUrl(url))
            .map((url) => url.trim())
            .toList();
        setState(() {
          _shopDetails = shop;
          _isShopLoading = false;
          _shopLoadError = false;
          _carouselImageList
            ..clear()
            ..addAll(validSliders);
          _carouselInit = true;
        });
        await fetchOthers();
      } else {
        setState(() {
          _isShopLoading = false;
          _shopLoadError = true;
          _carouselInit = true;
        });
      }
    } catch (e) {
      debugPrint('Failed to load shop info: $e');
      if (mounted) {
        setState(() {
          _isShopLoading = false;
          _shopLoadError = true;
          _carouselInit = true;
        });
      }
    }
  }

  Future<void> fetchNewArrivalProducts() async {
    try {
      var response = await ShopRepository().getNewFromThisSellerProducts(
        id: _shopDetails?.id,
      );
      if (!mounted) return;
      setState(() {
        _newArrivalProducts.addAll(response.products ?? []);
        _newArrivalProductInit = true;
      });
    } catch (e) {
      debugPrint('Failed to fetch new arrival products: $e');
      if (mounted) {
        setState(() {
          _newArrivalProductInit = true;
        });
      }
    }
  }

  Future<void> fetchTopProducts() async {
    try {
      var response = await ShopRepository().getTopFromThisSellerProducts(
        id: _shopDetails?.id,
      );
      if (!mounted) return;
      setState(() {
        _topProducts.addAll(response.products ?? []);
        _topProductInit = true;
      });
    } catch (e) {
      debugPrint('Failed to fetch top seller products: $e');
      if (mounted) {
        setState(() {
          _topProductInit = true;
        });
      }
    }
  }

  Future<void> fetchFeaturedProducts() async {
    try {
      var response = await ShopRepository().getfeaturedFromThisSellerProducts(
        id: _shopDetails?.id,
      );
      if (!mounted) return;
      setState(() {
        _featuredProducts.addAll(response.products ?? []);
        _featuredProductInit = true;
      });
    } catch (e) {
      debugPrint('Failed to fetch featured seller products: $e');
      if (mounted) {
        setState(() {
          _featuredProductInit = true;
        });
      }
    }
  }

  void reset() {
    setState(() {
      _shopDetails = null;
      _isShopLoading = true;
      _shopLoadError = false;
      _carouselImageList.clear();
      _carouselInit = false;
      _current_slider = 0;

      _newArrivalProducts.clear();
      _newArrivalProductInit = false;
      _topProducts.clear();
      _topProductInit = false;
      _featuredProducts.clear();
      _featuredProductInit = false;

      _allProductList.clear();
      _isInitialAllProduct = true;
      _isLoadingMoreAllProducts = false;
      _hasMoreAllProducts = true;
      _totalAllProducts = 0;
      _page = 1;

      _isThisSellerFollowed = null;
      _isTogglingFollow = false;
    });
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchAll();
  }

  Future<void> _handleFollowTap() async {
    HapticFeedback.lightImpact();
    if (!is_logged_in.$) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const Login()),
      );
      if (mounted && is_logged_in.$) {
        await checkFollowed();
      }
      return;
    }

    if (_isTogglingFollow || _shopDetails?.id == null) return;

    if (_isThisSellerFollowed == true) {
      await removedFollow(_shopDetails!.id);
    } else {
      await addFollow(_shopDetails!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: MyTheme.white,
          onRefresh: _onPageRefresh,
          child: _shopLoadError && _shopDetails == null
              ? _buildShopErrorState(context)
              : CustomScrollView(
                  controller: _mainScrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: bottomPad + 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            buildCarouselSlider(context),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                14.0,
                                16.0,
                                0.0,
                              ),
                              child: _isShopLoading && _shopDetails == null
                                  ? buildShopDetailsShimmer()
                                  : buildShopDetails(),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                14.0,
                                16.0,
                                0.0,
                              ),
                              child: _isShopLoading && _shopDetails == null
                                  ? buildTabOptionShimmer(context)
                                  : buildTabOption(context),
                            ),
                            buildTabBarBody(context),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildShopErrorState(BuildContext context) {
    final local = AppLocalizations.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 80),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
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
                decoration: BoxDecoration(
                  color: MyTheme.brick_red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.store_mall_directory_outlined,
                  color: MyTheme.brick_red,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                local.network_error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 44,
                child: Material(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _onPageRefresh,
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
                            (app_language_rtl.$ ?? true)
                                ? 'إعادة المحاولة'
                                : 'Try Again',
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

  Widget buildTabBarBody(BuildContext context) {
    if (tabOptionIndex == 1) {
      return _shopDetails != null
          ? buildTopSelling(context)
          : Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ShimmerHelper().buildProductGridShimmer(),
            );
    }
    if (tabOptionIndex == 2) {
      return _shopDetails != null
          ? buildAllProducts(context)
          : Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ShimmerHelper().buildProductGridShimmer(),
            );
    }

    return _shopDetails != null
        ? buildStoreHome(context)
        : buildStoreHomeShimmer(context);
  }

  Widget _buildSectionHeader({
    required String title,
    int? count,
    String? actionLabel,
    VoidCallback? onActionTap,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 20.0, 16.0, 12.0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (count != null && count > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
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
          if (actionLabel != null && onActionTap != null)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onActionTap();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyProductsCard(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        decoration: BoxDecoration(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MyTheme.light_grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: MyTheme.accent_color,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTopSelling(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: AppLocalizations.of(context).top_selling_products_ucf,
          count: _topProductInit ? _topProducts.length : null,
        ),
        buildTopSellingProducts(),
      ],
    );
  }

  Widget buildAllProducts(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: AppLocalizations.of(context).all_products_ucf,
          count: !_isInitialAllProduct
              ? (_totalAllProducts > 0
                  ? _totalAllProducts
                  : _allProductList.length)
              : null,
        ),
        buildAllProductList(),
      ],
    );
  }

  Widget buildStoreHome(BuildContext context) {
    final local = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_featuredProductInit)
          buildFeaturedProductsShimmerSection()
        else if (_featuredProducts.isNotEmpty)
          buildFeaturedProductsSection(),
        _buildSectionHeader(
          title: local.new_arrivals_products_ucf,
          count: _newArrivalProductInit ? _newArrivalProducts.length : null,
          actionLabel: local.all_products_ucf,
          onActionTap: () {
            setState(() {
              tabOptionIndex = 2;
            });
          },
        ),
        buildNewArrivalProducts(context),
      ],
    );
  }

  Widget buildStoreHomeShimmer(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildFeaturedProductsShimmerSection(),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16.0, 20.0, 16.0, 10.0),
          child: ShimmerHelper().buildBasicShimmer(
            height: 18.0,
            width: 130.0,
            radius: 6.0,
          ),
        ),
        ShimmerHelper().buildProductGridShimmer(),
      ],
    );
  }

  Widget buildFeaturedProductsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          title: LangText(context).local.featured_products_ucf,
          count: _featuredProducts.length,
        ),
        SizedBox(
          height: 274,
          width: double.infinity,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            itemBuilder: (context, index) {
              final product = _featuredProducts[index];
              return SizedBox(
                width: 160,
                child: FeaturedProductCard(
                  id: product.id,
                  slug: product.slug ?? '',
                  image: product.thumbnail_image,
                  name: product.name,
                  main_price: product.main_price,
                  stroked_price: product.stroked_price,
                  has_discount: product.has_discount ?? false,
                  discount: product.discount,
                  is_wholesale: product.isWholesale ?? false,
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemCount: _featuredProducts.length,
          ),
        ),
      ],
    );
  }

  Widget buildFeaturedProductsShimmerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16.0, 20.0, 16.0, 12.0),
          child: ShimmerHelper().buildBasicShimmer(
            height: 18.0,
            width: 120.0,
            radius: 6.0,
          ),
        ),
        SizedBox(
          height: 230,
          width: double.infinity,
          child: ListView.separated(
            itemCount: 4,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemBuilder: (context, index) {
              return SizedBox(
                width: 158,
                child: ShimmerHelper().buildBasicShimmer(
                  height: 224.0,
                  width: 158.0,
                  radius: 16.0,
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 12),
          ),
        ),
      ],
    );
  }

  Widget buildTabOption(BuildContext context) {
    final local = LangText(context).local;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: buildTabOptionItem(context, 0, local.store_home_ucf),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: buildTabOptionItem(context, 1, local.top_selling_ucf),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: buildTabOptionItem(context, 2, local.all_products_ucf),
          ),
        ],
      ),
    );
  }

  Widget buildTabOptionShimmer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Row(
        children: List.generate(3, (index) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: index == 0 ? 0 : 4),
              child: ShimmerHelper().buildBasicShimmer(
                height: 38.0,
                radius: 10.0,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget buildTabOptionItem(BuildContext context, int index, String text) {
    final isSelected = tabOptionIndex == index;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          if (tabOptionIndex == index) return;
          HapticFeedback.selectionClick();
          setState(() {
            tabOptionIndex = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? MyTheme.accent_color : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: MyTheme.accent_color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: isSelected ? MyTheme.white : MyTheme.dark_font_grey,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildCarouselSlider(BuildContext context) {
    if (_isShopLoading && !_carouselInit) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: ShimmerHelper().buildBasicShimmer(
          height: 172.0,
          radius: 18.0,
        ),
      );
    }

    if (_carouselImageList.isEmpty) {
      return const SizedBox.shrink();
    }

    final hasMultiple = _carouselImageList.length > 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              CarouselSlider(
                options: CarouselOptions(
                  height: 176,
                  viewportFraction: 1.0,
                  initialPage: 0,
                  enableInfiniteScroll: hasMultiple,
                  autoPlay: hasMultiple,
                  autoPlayInterval: const Duration(seconds: 5),
                  autoPlayAnimationDuration: const Duration(milliseconds: 650),
                  autoPlayCurve: Curves.easeOutCubic,
                  onPageChanged: (index, reason) {
                    setState(() {
                      _current_slider = index;
                    });
                  },
                ),
                items: _carouselImageList.map((imageUrl) {
                  return SizedBox(
                    height: 176,
                    width: double.infinity,
                    child: FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder_rectangle.png',
                      image: imageUrl,
                      fit: BoxFit.cover,
                      imageErrorBuilder: (_, __, ___) => Image.asset(
                        'assets/placeholder_rectangle.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (hasMultiple)
                Positioned(
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_carouselImageList.length, (idx) {
                        final isActive = _current_slider == idx;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: isActive ? 16.0 : 6.0,
                          height: 6.0,
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: isActive
                                ? MyTheme.white
                                : MyTheme.white.withValues(alpha: 0.5),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductMasonryGrid(List<dynamic> products) {
    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      itemCount: products.length,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final product = products[index];
        return FeaturedProductCard(
          id: product.id,
          slug: product.slug ?? '',
          image: product.thumbnail_image,
          name: product.name,
          main_price: product.main_price,
          stroked_price: product.stroked_price,
          has_discount: product.has_discount ?? false,
          discount: product.discount,
          is_wholesale: product.isWholesale ?? false,
        );
      },
    );
  }

  Widget buildTopSellingProducts() {
    if (!_topProductInit) {
      return ShimmerHelper().buildProductGridShimmer();
    }
    if (_topProducts.isEmpty) {
      return _buildEmptyProductsCard(
        AppLocalizations.of(context).no_top_selling_products_from_this_seller,
      );
    }
    return _buildProductMasonryGrid(_topProducts);
  }

  Widget buildNewArrivalProducts(BuildContext context) {
    if (!_newArrivalProductInit) {
      return ShimmerHelper().buildProductGridShimmer();
    }
    if (_newArrivalProducts.isEmpty) {
      return _buildEmptyProductsCard(
        AppLocalizations.of(context).no_new_arrivals,
      );
    }
    return _buildProductMasonryGrid(_newArrivalProducts);
  }

  Widget buildAllProductList() {
    if (_isInitialAllProduct) {
      return ShimmerHelper().buildProductGridShimmer();
    }
    if (_allProductList.isEmpty) {
      return _buildEmptyProductsCard(
        AppLocalizations.of(context).no_product_is_available,
      );
    }
    return Column(
      children: [
        _buildProductMasonryGrid(_allProductList),
        if (_isLoadingMoreAllProducts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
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
                  LangText(context).local.loading_more_products_ucf,
                  style: const TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      scrolledUnderElevation: 0.0,
      toolbarHeight: 54,
      leading: UsefulElements.backButton(context),
      title: buildAppbarShopTitle(),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildShopDetails() {
    final local = LangText(context).local;
    final logoUrl = _shopDetails?.logo;
    final address = (_shopDetails?.address ?? '').trim();
    final rating = _parseRating(_shopDetails?.rating);
    final isFollowed = _isThisSellerFollowed == true;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // Store Logo with contain fit so brand wordmark is never cropped
          Container(
            width: 68,
            height: 68,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: MyTheme.mainColor.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: MyTheme.light_grey),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: _hasValidImageUrl(logoUrl)
                  ? FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder.png',
                      image: logoUrl!.trim(),
                      fit: BoxFit.contain,
                      imageErrorBuilder: (_, __, ___) => Image.asset(
                        'assets/placeholder.png',
                        fit: BoxFit.contain,
                      ),
                    )
                  : Image.asset(
                      'assets/placeholder.png',
                      fit: BoxFit.contain,
                    ),
            ),
          ),
          const SizedBox(width: 12),

          // Name, Rating, Address
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _shopDetails?.name ?? '',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                buildRatingWithCountRow(rating),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13.5,
                        color: MyTheme.font_grey,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          address,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Follow / Followed pill CTA
          Material(
            color: isFollowed
                ? MyTheme.green.withValues(alpha: 0.12)
                : MyTheme.accent_color,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _isTogglingFollow ? null : _handleFollowTap,
              child: Container(
                height: 38,
                constraints: const BoxConstraints(minWidth: 94),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isFollowed ? MyTheme.green : MyTheme.accent_color,
                    width: 1.2,
                  ),
                ),
                child: _isTogglingFollow
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isFollowed ? MyTheme.green : MyTheme.white,
                          ),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isFollowed
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                            size: 16,
                            color: isFollowed ? MyTheme.green : MyTheme.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isFollowed ? local.followed_ucf : local.follow_ucf,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isFollowed ? MyTheme.green : MyTheme.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildShopDetailsShimmer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          ShimmerHelper().buildBasicShimmer(
            height: 68.0,
            width: 68.0,
            radius: 14.0,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerHelper().buildBasicShimmer(
                  height: 15.0,
                  width: 130.0,
                  radius: 6.0,
                ),
                const SizedBox(height: 8),
                ShimmerHelper().buildBasicShimmer(
                  height: 13.0,
                  width: 90.0,
                  radius: 6.0,
                ),
                const SizedBox(height: 8),
                ShimmerHelper().buildBasicShimmer(
                  height: 12.0,
                  width: 75.0,
                  radius: 6.0,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ShimmerHelper().buildBasicShimmer(
            height: 38.0,
            width: 92.0,
            radius: 12.0,
          ),
        ],
      ),
    );
  }

  Widget buildAppbarShopTitle() {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 16),
      child: Text(
        _shopDetails?.name ?? AppLocalizations.of(context).seller_ucf,
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: TextStyle(
          color: MyTheme.dark_font_grey,
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildRatingWithCountRow(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingBar(
          itemSize: 14.5,
          ignoreGestures: true,
          initialRating: rating,
          direction: Axis.horizontal,
          allowHalfRating: true,
          itemCount: 5,
          ratingWidget: RatingWidget(
            full: const Icon(Icons.star_rounded, color: Colors.amber),
            half: const Icon(Icons.star_half_rounded, color: Colors.amber),
            empty: const Icon(
              Icons.star_rounded,
              color: Color.fromRGBO(224, 224, 225, 1),
            ),
          ),
          onRatingUpdate: (_) {},
        ),
        if (rating > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: MyTheme.amber,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              rating.toStringAsFixed(1),
              style: TextStyle(
                color: MyTheme.golden,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Product card used inside SellerDetails (signature preserved for compatibility)
class FeaturedProductCard extends StatefulWidget {
  final dynamic identifier;
  final int? id;
  final String slug;
  final String? image;
  final String? name;
  final String? main_price;
  final String? stroked_price;
  final bool has_discount;
  final bool? isWholesale;
  final String? discount;

  const FeaturedProductCard({
    super.key,
    this.identifier,
    required this.slug,
    this.id,
    this.image,
    this.name,
    this.main_price,
    this.stroked_price,
    this.has_discount = false,
    bool? isWholesale,
    this.discount,
    bool? is_wholesale,
  }) : isWholesale = isWholesale ?? is_wholesale ?? false;

  @override
  _FeaturedProductCardState createState() => _FeaturedProductCardState();
}

class _FeaturedProductCardState extends State<FeaturedProductCard>
    with SafeSetStateMixin<FeaturedProductCard> {
  bool _hasValidImageUrl(String? url) {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty) return false;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return false;
    }
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    if (normalized.endsWith('/public')) return false;
    return Uri.tryParse(trimmed) != null;
  }

  String _formatPrice(String? rawPrice) {
    if (rawPrice == null || rawPrice.isEmpty) return '';
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return rawPrice.replaceAll(currency.code!, currency.symbol!);
    }
    return rawPrice;
  }

  @override
  Widget build(BuildContext context) {
    final formattedMainPrice = _formatPrice(widget.main_price);
    final formattedStrokedPrice = _formatPrice(widget.stroked_price);
    final showDiscountBadge =
        widget.has_discount && (widget.discount ?? '').trim().isNotEmpty;
    final showWholesaleBadge =
        whole_sale_addon_installed.$ && (widget.isWholesale ?? false);

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) {
                  return widget.identifier == 'auction'
                      ? AuctionProductsDetails(slug: widget.slug)
                      : ProductDetails(slug: widget.slug);
                },
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: MyTheme.mainColor.withValues(alpha: 0.45),
                      child: _hasValidImageUrl(widget.image)
                          ? FadeInImage.assetNetwork(
                              placeholder: 'assets/placeholder.png',
                              image: widget.image!.trim(),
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
                    if (showDiscountBadge)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xffe62e04),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            widget.discount!.trim(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: MyTheme.white,
                              fontWeight: FontWeight.w700,
                            ),
                            softWrap: false,
                          ),
                        ),
                      ),
                    if (showWholesaleBadge)
                      PositionedDirectional(
                        bottom: 8,
                        start: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: MyTheme.dark_font_grey.withValues(
                              alpha: 0.85,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            LangText(context).local.Wholesale,
                            style: const TextStyle(
                              fontSize: 10,
                              color: MyTheme.white,
                              fontWeight: FontWeight.w700,
                            ),
                            softWrap: false,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 34,
                      child: Text(
                        widget.name ?? '',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 12.5,
                          height: 1.32,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formattedMainPrice,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: const TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (widget.has_discount &&
                        formattedStrokedPrice.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        formattedStrokedPrice,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          decoration: TextDecoration.lineThrough,
                          color: MyTheme.medium_grey,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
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
  }
}
