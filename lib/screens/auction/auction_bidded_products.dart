import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/auction_bidded_products.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auction_products_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:flutter/material.dart';

class AuctionBiddedProducts extends StatefulWidget {
  const AuctionBiddedProducts({super.key});

  @override
  State<AuctionBiddedProducts> createState() => _AuctionBiddedProductsState();
}

class _AuctionBiddedProductsState extends State<AuctionBiddedProducts>
    with SafeSetStateMixin<AuctionBiddedProducts> {
  final ScrollController _scrollController = ScrollController();

  bool _isDataFetch = false;
  bool _hasError = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  int? _addingProductId;
  List<AuctionBiddedProduct> _biddedList = [];

  bool _hasValidImageUrl(String? url) {
    if (url == null) return false;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<void> resetAll() async {
    cleanAll();
    await fetchAll();
  }

  void cleanAll() {
    _isDataFetch = false;
    _hasError = false;
    _isLoadingMore = false;
    _hasMore = true;
    _biddedList = [];
    _page = 1;
    setState(() {});
  }

  Future<void> getBiddedList({bool isLoadMore = false}) async {
    if (isLoadMore && (_isLoadingMore || !_hasMore)) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final biddedResponse = await AuctionProductsRepository()
          .getAuctionBiddedProducts(page: _page);
      if (!mounted) return;

      final fetched = biddedResponse.data ?? <AuctionBiddedProduct>[];
      setState(() {
        if (_page == 1) {
          _biddedList = List<AuctionBiddedProduct>.from(fetched);
        } else {
          _biddedList.addAll(fetched);
        }
        _isLoadingMore = false;
        _isDataFetch = true;
        _hasError = false;
        _hasMore = fetched.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Failed to load auction bidded products: $e');
      if (!mounted) return;
      if (isLoadMore && _page > 1) {
        _page--;
      }
      setState(() {
        _isLoadingMore = false;
        _isDataFetch = true;
        if (_biddedList.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  void scrollControllerPosition() {
    _scrollController.addListener(() {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 180 &&
          !_isLoadingMore &&
          _isDataFetch &&
          _hasMore) {
        _page++;
        getBiddedList(isLoadMore: true);
      }
    });
  }

  Future<void> fetchAll() async {
    await getBiddedList();
  }

  Future<void> addToCart(int? id) async {
    if (id == null || _addingProductId != null) return;
    setState(() => _addingProductId = id);

    try {
      final cartAddResponse = await CartRepository().getCartAddResponse(
        id,
        "",
        user_id.$,
        1,
      );
      if (!mounted) return;

      if (cartAddResponse.result == false) {
        ToastComponent.showDialog(cartAddResponse.message);
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Cart(has_bottomnav: false),
        ),
      );
      if (mounted) {
        await resetAll();
      }
    } catch (e) {
      debugPrint('Failed to add auction product to cart: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      if (mounted) {
        setState(() => _addingProductId = null);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    scrollControllerPosition();
    fetchAll();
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
          onRefresh: resetAll,
          child: _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (!_isDataFetch) {
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, __) => ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ShimmerHelper().buildBasicShimmer(
            height: 136.0,
            width: double.infinity,
          ),
        ),
      );
    }

    if (_hasError && _biddedList.isEmpty) {
      return _buildErrorState(context);
    }

    if (_biddedList.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: _biddedList.length + (_isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == _biddedList.length) {
          return moreProductLoading();
        }
        final item = _biddedList[index];
        return auctionProductItem(
          index: index,
          productId: item.id,
          name: item.name,
          imageUrl: item.thumbnailImage,
          myBid: item.myBid,
          highestBid: item.highestBid,
          endDate: item.auctionEndDate,
          action: item.action,
          isBuyable: item.isBuyable,
        );
      },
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
                  Icons.gavel_outlined,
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
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AuctionProducts(),
                    ),
                  );
                },
                icon: const Icon(Icons.gavel_rounded, size: 18),
                label: Text(
                  AppLocalizations.of(context).auction_product_screen_title,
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
                onPressed: resetAll,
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

  Widget auctionProductItem({
    int? index,
    int? productId,
    String? name,
    String? imageUrl,
    String? myBid,
    String? highestBid,
    String? endDate,
    String? action,
    bool? isBuyable,
  }) {
    final canBuy = isBuyable ?? false;
    final isAdding = productId != null && _addingProductId == productId;
    final safeMyBid = (myBid ?? '').isNotEmpty ? convertPrice(myBid!) : '-';
    final safeHighestBid =
        (highestBid ?? '').isNotEmpty ? convertPrice(highestBid!) : '-';

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 90,
              height: 112,
              color: MyTheme.mainColor,
              child: _hasValidImageUrl(imageUrl)
                  ? FadeInImage.assetNetwork(
                      placeholder: 'assets/placeholder.png',
                      image: imageUrl!.trim(),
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
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  AppLocalizations.of(context).auction_my_bid_ucf,
                  safeMyBid,
                  valueColor: MyTheme.dark_font_grey,
                ),
                const SizedBox(height: 4),
                _buildInfoRow(
                  AppLocalizations.of(context).auction_highest_bid_ucf,
                  safeHighestBid,
                  valueColor: MyTheme.accent_color,
                  isBold: true,
                ),
                const SizedBox(height: 4),
                _buildInfoRow(
                  AppLocalizations.of(context).auction_end_date_ucf,
                  endDate ?? '-',
                  valueColor: MyTheme.font_grey,
                ),
                if ((action ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: canBuy
                        ? SizedBox(
                            height: 34,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: MyTheme.accent_color,
                                foregroundColor: MyTheme.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed:
                                  isAdding ? null : () => addToCart(productId),
                              child: isAdding
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: MyTheme.white,
                                      ),
                                    )
                                  : Text(
                                      action!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  MyTheme.accent_color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              action!,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: MyTheme.accent_color,
                              ),
                            ),
                          ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    required Color valueColor,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: MyTheme.font_grey,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            color: valueColor,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget moreProductLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: MyTheme.accent_color,
          ),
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
        AppLocalizations.of(context).all_bidded_products,
        style: TextStyle(
          fontSize: 17,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }
}
