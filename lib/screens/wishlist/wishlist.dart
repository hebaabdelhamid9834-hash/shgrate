import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/wishlist_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wishlist/widgets/wishlist_grid_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:go_router/go_router.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Wishlist extends StatefulWidget {
  const Wishlist({super.key});

  @override
  _WishlistState createState() => _WishlistState();
}

class _WishlistState extends State<Wishlist> with SafeSetStateMixin<Wishlist>{
  final ScrollController _mainScrollController = ScrollController();
  bool _wishlistInit = true;
  String? _errorMessage;
  final List<dynamic> _wishlistItems = [];
  final Set<int> _removingIds = {};

  @override
  void initState() {
    super.initState();
    if (is_logged_in.$ == true) {
      fetchWishlistItems();
    } else {
      _wishlistInit = false;
    }
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  Future<void> fetchWishlistItems({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _wishlistInit = true;
        _errorMessage = null;
      });
    }

    try {
      final wishlistResponse = await WishListRepository().getUserWishlist();
      if (!mounted) return;
      final List<dynamic> fetched =
          (wishlistResponse.wishlist_items as List<dynamic>?) ?? [];
      setState(() {
        _wishlistItems
          ..clear()
          ..addAll(fetched);
        _wishlistInit = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _wishlistInit = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _onPageRefresh() async {
    if (is_logged_in.$ == true) {
      await fetchWishlistItems(showLoader: false);
    }
  }

  Future<void> _onPressRemove(int index) async {
    if (index < 0 || index >= _wishlistItems.length) return;
    final dynamic removedItem = _wishlistItems[index];
    final int? wishlistId = removedItem.id as int?;
    if (wishlistId == null || _removingIds.contains(wishlistId)) return;

    _removingIds.add(wishlistId);
    setState(() {
      _wishlistItems.removeAt(index);
    });

    try {
      final wishlistDeleteResponse =
          await WishListRepository().delete(wishlist_id: wishlistId);
      if (!mounted) return;

      if (wishlistDeleteResponse.result == true) {
        ToastComponent.showDialog(wishlistDeleteResponse.message ?? '');
      } else {
        setState(() {
          final insertAt = index.clamp(0, _wishlistItems.length);
          _wishlistItems.insert(insertAt, removedItem);
        });
        ToastComponent.showDialog(wishlistDeleteResponse.message ?? '');
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      setState(() {
        final insertAt = index.clamp(0, _wishlistItems.length);
        _wishlistItems.insert(insertAt, removedItem);
      });
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حذف المنتج من المفضلة، يرجى المحاولة مرة أخرى'
            : 'Unable to remove item from wishlist, please try again',
      );
    } finally {
      _removingIds.remove(wishlistId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            displacement: 16,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverList(
                  delegate: SliverChildListDelegate([buildWishlist()]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildWishlist() {
    final bool isRtl = app_language_rtl.$ ?? true;

    if (is_logged_in.$ == false) {
      return _buildStateView(
        icon: Icons.favorite_border_rounded,
        message: AppLocalizations.of(context).you_need_to_log_in,
        actionLabel: AppLocalizations.of(context).login_ucf,
        onAction: () => context.push("/users/login"),
      );
    }

    if (_wishlistInit && _wishlistItems.isEmpty) {
      return ShimmerHelper().buildProductGridShimmer(item_count: 6);
    }

    if (_errorMessage != null && _wishlistItems.isEmpty) {
      return _buildStateView(
        icon: Icons.wifi_off_rounded,
        message: isRtl
            ? 'تعذر تحميل قائمة الأمنيات، يرجى المحاولة مرة أخرى'
            : 'Unable to load wishlist, please try again',
        actionLabel: isRtl ? 'إعادة المحاولة' : 'Retry',
        onAction: () => fetchWishlistItems(showLoader: true),
      );
    }

    if (_wishlistItems.isNotEmpty) {
      return WishListGridView(
        wishlistItems: _wishlistItems,
        onRemoveItem: _onPressRemove,
        onProductReturn: () => fetchWishlistItems(showLoader: false),
      );
    }

    return _buildStateView(
      icon: Icons.favorite_border_rounded,
      message: AppLocalizations.of(context).no_item_is_available,
      actionLabel: isRtl ? 'تصفح المنتجات' : 'Browse Products',
      onAction: () {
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
      },
    );
  }

  Widget _buildStateView({
    required IconData icon,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 100),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MyTheme.light_grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: MyTheme.accent_color, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Material(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onAction();
                },
                child: Container(
                  constraints:
                      const BoxConstraints(minHeight: 44, minWidth: 160),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  alignment: Alignment.center,
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      elevation: 0.0,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              AppLocalizations.of(context).my_wishlist_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (_wishlistItems.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_wishlistItems.length}',
                style: const TextStyle(
                  fontSize: 12.5,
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
}
