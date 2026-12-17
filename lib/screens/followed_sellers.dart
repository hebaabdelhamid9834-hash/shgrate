import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/followed_sellers_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/filter.dart';
import 'package:active_ecommerce_cms_demo_app/screens/seller_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class FollowedSellers extends StatefulWidget {
  const FollowedSellers({super.key});

  @override
  State<FollowedSellers> createState() => _FollowedSellersState();
}

class _FollowedSellersState extends State<FollowedSellers>
    with SafeSetStateMixin<FollowedSellers> {
  List<SellerInfo> sellers = [];
  int page = 1;
  bool _isShopsInitial = false;
  bool _hasMoreData = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  final Set<int> _unfollowingIds = {};

  final ScrollController _scrollController = ScrollController();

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

  Future<void> fetchShopData({bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      var shopResponse = await ShopRepository().followedList(page: page);
      if (!mounted) return;

      final loaded = shopResponse.data ?? [];
      final lastPage = shopResponse.meta?.lastPage ?? page;

      setState(() {
        sellers.addAll(loaded);
        _isShopsInitial = true;
        _isLoadingMore = false;
        _errorMessage = null;
        if (loaded.isEmpty || page >= lastPage) {
          _hasMoreData = false;
        }
      });
    } catch (e) {
      debugPrint('Failed to load followed sellers: $e');
      if (!mounted) return;
      setState(() {
        _isShopsInitial = true;
        _isLoadingMore = false;
        if (isLoadMore && page > 1) page--;
        if (sellers.isEmpty) {
          _errorMessage = LangText(context).local.network_error;
        }
      });
    }
  }

  Future<void> _confirmAndUnfollow(SellerInfo sellerInfo) async {
    final shopId = sellerInfo.shopId;
    if (shopId == null || _unfollowingIds.contains(shopId)) return;

    final local = LangText(context).local;
    final isRtl = app_language_rtl.$ ?? true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: MyTheme.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: MyTheme.brick_red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: MyTheme.brick_red,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  local.unfollow_ucf,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            sellerInfo.shopName ?? '',
            style: const TextStyle(
              color: MyTheme.font_grey,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          actions: [
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(dialogContext).pop(false),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        child: Text(
                          local.cancel_ucf,
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Material(
                    color: MyTheme.brick_red,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        child: Text(
                          local.confirm_ucf,
                          style: const TextStyle(
                            color: MyTheme.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await removedFollow(shopId);
    }
  }

  Future<void> removedFollow(int? id) async {
    if (id == null || _unfollowingIds.contains(id)) return;

    setState(() {
      _unfollowingIds.add(id);
    });

    try {
      var shopResponse = await ShopRepository().followedRemove(id);
      if (!mounted) return;

      if (shopResponse.result) {
        setState(() {
          sellers.removeWhere((seller) => seller.shopId == id);
        });
      }
      ToastComponent.showDialog(shopResponse.message);
    } catch (e) {
      debugPrint('Failed to unfollow seller: $e');
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _unfollowingIds.remove(id);
        });
      }
    }
  }

  void clearData() {
    setState(() {
      sellers = [];
      page = 1;
      _isShopsInitial = false;
      _hasMoreData = true;
      _isLoadingMore = false;
      _errorMessage = null;
      _unfollowingIds.clear();
    });
  }

  Future<void> reset() async {
    clearData();
    return fetchShopData();
  }

  @override
  void initState() {
    super.initState();
    fetchShopData();

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 200) {
        if (_hasMoreData && !_isLoadingMore && _isShopsInitial) {
          page++;
          fetchShopData(isLoadMore: true);
        }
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
    final isRtl = app_language_rtl.$ ?? true;
    final local = LangText(context).local;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          backgroundColor: MyTheme.mainColor,
          scrolledUnderElevation: 0.0,
          elevation: 0.0,
          toolbarHeight: 54,
          titleSpacing: 0,
          leading: UsefulElements.backButton(context),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  local.followed_sellers_ucf,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_isShopsInitial && sellers.isNotEmpty) ...[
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
                    '${sellers.length}',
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
        ),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: MyTheme.white,
          onRefresh: reset,
          child: bodyContainer(),
        ),
      ),
    );
  }

  Widget bodyContainer() {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    if (!_isShopsInitial) {
      return buildShimmer();
    }

    if (_errorMessage != null && sellers.isEmpty) {
      return _buildErrorState();
    }

    if (sellers.isEmpty) {
      return _buildEmptyState();
    }

    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, _isLoadingMore ? 12 : bottomPad + 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.66,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => shopModel(sellers[index]),
              childCount: sellers.length,
            ),
          ),
        ),
        if (_isLoadingMore)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad + 24),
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
                    LangText(context).local.loading_more_shops_ucf,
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

  Widget _buildEmptyState() {
    final local = LangText(context).local;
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
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  color: MyTheme.accent_color,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                local.followed_sellers_ucf,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                local.no_shop_is_available,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: Material(
                  color: MyTheme.accent_color,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const Filter(selected_filter: "sellers"),
                        ),
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.explore_outlined,
                          color: MyTheme.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          local.browse_all_sellers_ucf,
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    final local = LangText(context).local;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 72),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(22),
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
                  Icons.wifi_off_rounded,
                  color: MyTheme.brick_red,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _errorMessage ?? local.network_error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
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
                    onTap: reset,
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

  Widget shopModel(SellerInfo sellerInfo) {
    final local = LangText(context).local;
    final rating = _parseRating(sellerInfo.shopRating);
    final isUnfollowing = _unfollowingIds.contains(sellerInfo.shopId);

    void openStore() {
      HapticFeedback.lightImpact();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SellerDetails(slug: sellerInfo.shopSlug ?? ''),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: openStore,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // Store Logo
                Container(
                  width: 78,
                  height: 78,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MyTheme.light_grey),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _hasValidImageUrl(sellerInfo.shopLogo)
                        ? FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: sellerInfo.shopLogo!.trim(),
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
                const SizedBox(height: 10),

                // Store Name
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        sellerInfo.shopName ?? '',
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 13.5,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RatingBar(
                            ignoreGestures: true,
                            initialRating: rating,
                            maxRating: 5,
                            allowHalfRating: true,
                            direction: Axis.horizontal,
                            itemSize: 13.5,
                            itemCount: 5,
                            ratingWidget: RatingWidget(
                              full: const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                              ),
                              half: const Icon(
                                Icons.star_half_rounded,
                                color: Colors.amber,
                              ),
                              empty: const Icon(
                                Icons.star_rounded,
                                color: Color.fromRGBO(224, 224, 225, 1),
                              ),
                            ),
                            onRatingUpdate: (_) {},
                          ),
                          if (rating > 0) ...[
                            const SizedBox(width: 4),
                            Text(
                              rating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: MyTheme.font_grey,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Visit Store CTA
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: Material(
                    color: MyTheme.accent_color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: openStore,
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: MyTheme.accent_color.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          local.visit_store_ucf,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: MyTheme.accent_color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Unfollow action with confirmation dialog
                SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: isUnfollowing
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              _confirmAndUnfollow(sellerInfo);
                            },
                      child: Center(
                        child: isUnfollowing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    MyTheme.brick_red,
                                  ),
                                ),
                              )
                            : Text(
                                local.unfollow_ucf,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MyTheme.brick_red,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildShimmer() {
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
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: ShimmerHelper().buildBasicShimmer(radius: 18.0),
        );
      },
    );
  }
}
