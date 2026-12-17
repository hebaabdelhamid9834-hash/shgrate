import 'package:active_ecommerce_cms_demo_app/custom/cart_seller_item_list_widget.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class Cart extends StatefulWidget {
  const Cart({
    super.key,
    this.has_bottomnav,
    this.from_navigation = false,
    this.counter,
  });

  final bool? has_bottomnav;
  final bool from_navigation;
  final CartCounter? counter;

  @override
  _CartState createState() => _CartState();
}

class _CartState extends State<Cart> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      cartProvider.reset();
      cartProvider.initState(context);
    });
  }

  void _syncWhatsAppOffset(double targetOffset) {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value ==
        targetOffset) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = targetOffset;
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
    super.dispose();
  }

  String _formatSubTotal(String? rawSubTotal) {
    final String value = rawSubTotal ?? "";
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  int _totalItemCount(CartProvider cartProvider) {
    int count = 0;
    for (final shop in cartProvider.shopList) {
      if (shop.cartItems != null) {
        count += (shop.cartItems as List).length;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasBottomNav = widget.has_bottomnav ?? false;
    final bool isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;

    return Consumer<CartProvider>(
      builder: (context, cartProvider, _) {
        final int itemCount = _totalItemCount(cartProvider);
        final double targetWhatsAppOffset =
            (isCurrentRoute && cartProvider.shopList.isNotEmpty)
                ? (hasBottomNav
                    ? (cartProvider.isAnyItemOutOfStock ? 128.0 : 82.0)
                    : (cartProvider.isAnyItemOutOfStock ? 42.0 : 0.0))
                : 0.0;
        _syncWhatsAppOffset(targetWhatsAppOffset);

        return Directionality(
          textDirection:
              app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: MyTheme.mainColor,
            appBar: buildAppBar(context, itemCount),
            body: SafeArea(
              bottom: false,
              child: Stack(
                children: [
                  RefreshIndicator(
                    color: MyTheme.accent_color,
                    backgroundColor: Colors.white,
                    onRefresh: () => cartProvider.onRefresh(context),
                    displacement: 0,
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      slivers: [
                        SliverList(
                          delegate: SliverChildListDelegate([
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: buildCartSellerList(cartProvider, context),
                            ),
                            SizedBox(
                              height: cartProvider.shopList.isEmpty
                                  ? (hasBottomNav ? 120 : 40)
                                  : (hasBottomNav
                                      ? (cartProvider.isAnyItemOutOfStock
                                          ? 265
                                          : 220)
                                      : (cartProvider.isAnyItemOutOfStock
                                          ? 175
                                          : 130)),
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: buildBottomContainer(cartProvider, hasBottomNav),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildBottomContainer(CartProvider cartProvider, bool hasBottomNav) {
    if (cartProvider.shopList.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool canProceed = cartProvider.shopList.isNotEmpty &&
        !cartProvider.isAnyItemOutOfStock &&
        !cartProvider.isProcessing;
    final double dockPadding = MediaQuery.paddingOf(context).bottom;
    final double floatingBottomPadding =
        dockPadding > 0 ? dockPadding + 12 : 96;

    final Widget summaryContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (cartProvider.isAnyItemOutOfStock) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xffE62E04).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: Color(0xffE62E04),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app_language_rtl.$ == true
                        ? "يرجى إزالة المنتجات غير المتوفرة للمتابعة"
                        : "Remove out-of-stock items to proceed",
                    style: const TextStyle(
                      color: Color(0xffE62E04),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).total_amount_ucf,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cartProvider.cartTotalString,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: canProceed ? MyTheme.accent_color : Colors.grey,
                  borderRadius: BorderRadius.circular(14.0),
                  boxShadow: canProceed
                      ? [
                          BoxShadow(
                            color: MyTheme.accent_color.withOpacity(0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14.0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14.0),
                    onTap: canProceed
                        ? () {
                            HapticFeedback.lightImpact();
                            cartProvider.onPressProceedToShipping(context);
                          }
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: cartProvider.isProcessing
                            ? const [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                ),
                              ]
                            : [
                                Flexible(
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .proceed_to_shipping_ucf,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 15,
                                  ),
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (hasBottomNav) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          floatingBottomPadding,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.14, 1.0],
            colors: [
              MyTheme.mainColor.withOpacity(0.0),
              MyTheme.mainColor.withOpacity(0.96),
              MyTheme.mainColor,
            ],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MyTheme.light_grey, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: summaryContent,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(
          top: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: summaryContent,
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context, int itemCount) {
    final bool showBackButton =
        !(widget.has_bottomnav ?? false) && !widget.from_navigation;

    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      automaticallyImplyLeading: false,
      leading: showBackButton ? UsefulElements.backButton(context) : null,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.of(context).shopping_cart_ucf,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (itemCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                "$itemCount",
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
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: MyTheme.light_grey,
          height: 1.0,
        ),
      ),
      elevation: 0.0,
    );
  }

  Widget buildCartSellerList(CartProvider cartProvider, BuildContext context) {
    if (cartProvider.isInitial && cartProvider.shopList.isEmpty) {
      return Column(
        children: List.generate(
          4,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ShimmerHelper().buildBasicShimmer(height: 112.0),
          ),
        ),
      );
    } else if (cartProvider.shopList.isNotEmpty) {
      return ListView.separated(
        separatorBuilder: (context, index) => const SizedBox(height: 18),
        itemCount: cartProvider.shopList.length,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          final shop = cartProvider.shopList[index];
          return Column(
            key: ValueKey(shop.ownerId ?? shop.name ?? index),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MyTheme.light_grey, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 18,
                      color: MyTheme.accent_color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        shop.name ?? "",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: MyTheme.accent_color.withOpacity(0.09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _formatSubTotal(shop.subTotal),
                        style: const TextStyle(
                          color: MyTheme.accent_color,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              CartSellerItemListWidget(
                sellerIndex: index,
                cartProvider: cartProvider,
                context: context,
              ),
            ],
          );
        },
      );
    } else if (!cartProvider.isInitial && cartProvider.hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 72),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xffE62E04).withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: Color(0xffE62E04),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                app_language_rtl.$ == true
                    ? "تعذر تحميل سلة المشتريات"
                    : "Unable to load your cart",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                app_language_rtl.$ == true
                    ? "حدث خطأ من الخادم أثناء جلب المنتجات. يرجى المحاولة مرة أخرى."
                    : "A server error occurred while loading your items. Please try again.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Material(
                color: MyTheme.accent_color,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    cartProvider.onRefresh(context);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 11,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.refresh_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          app_language_rtl.$ == true
                              ? "إعادة المحاولة"
                              : "Try Again",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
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
      );
    } else if (!cartProvider.isInitial && cartProvider.shopList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 72),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.accent_color.withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.shopping_cart_outlined,
                  size: 36,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).cart_is_empty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return const Center(child: CircularProgressIndicator());
    }
  }
}
