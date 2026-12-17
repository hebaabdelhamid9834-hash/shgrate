import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/cart_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/select_address.dart';
import 'package:active_ecommerce_cms_demo_app/screens/guest_checkout_pages/guest_checkout_address.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/digital_product_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';

class CartProvider extends ChangeNotifier {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _mainScrollController = ScrollController();
  final Map<int, String> _productSlugCache = {};
  final Set<int> _deletingCartIds = {};
  int _mutationVersion = 0;
  List _shopList = [];
  CartResponse? _shopResponse;
  bool _isInitial = true;
  bool _isProcessing = false;
  bool _hasError = false;
  String? _errorMessage;
  int? _openingProductId;
  double _cartTotal = 0.00;
  String _cartTotalString = ". . .";

  GlobalKey<ScaffoldState> get scaffoldKey => _scaffoldKey;
  ScrollController get mainScrollController => _mainScrollController;
  List get shopList => _shopList;
  CartResponse? get shopResponse => _shopResponse;
  bool get isInitial => _isInitial;
  bool get isProcessing => _isProcessing;
  bool get hasError => _hasError;
  String? get errorMessage => _errorMessage;
  bool isOpeningProduct(int? productId) =>
      productId != null && _openingProductId == productId;
  double get cartTotal => _cartTotal;
  String get cartTotalString => _cartTotalString;

  void initState(BuildContext context) {
    fetchData(context);
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  // for checking cart item available or it is digital product.
  bool get isAnyItemOutOfStock {
    if (shopList.isEmpty) {
      return false;
    }
    return shopList.any(
      (seller) => seller.cartItems.any(
        (item) => (item.digital ?? 0) == 0 && (item.stock ?? 0) == 0,
      ),
    );
  }

  String _formatAmount(String? raw) {
    final String value = raw ?? "0.00";
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  Future<void> fetchData(BuildContext context) async {
    getCartCount(context);
    _hasError = false;
    _errorMessage = null;
    try {
      CartResponse cartResponseList =
          await CartRepository().getCartResponseList(user_id.$);

      if (cartResponseList.data != null && cartResponseList.data!.isNotEmpty) {
        _shopList = cartResponseList.data!;
        _shopResponse = cartResponseList;
        getSetCartTotal();
      } else {
        _shopList = [];
        _shopResponse = cartResponseList;
        _cartTotal = 0.0;
        final String? rawTotal = cartResponseList.grandTotal;
        _cartTotalString = (rawTotal != null && rawTotal.trim().isNotEmpty)
            ? _formatAmount(rawTotal)
            : "${SystemConfig.systemCurrency?.symbol ?? ''}0.00";
      }
    } catch (e) {
      debugPrint("CartProvider.fetchData error: $e");
      _hasError = true;
      _errorMessage = e.toString();
      _shopList = [];
      _cartTotal = 0.0;
      _cartTotalString = "${SystemConfig.systemCurrency?.symbol ?? ''}0.00";
    } finally {
      _isInitial = false;
      notifyListeners();
    }
  }

  void getCartCount(BuildContext context) {
    Provider.of<CartCounter>(context, listen: false).getCount();
  }

  void getSetCartTotal() {
    _cartTotalString = _formatAmount(_shopResponse?.grandTotal);
    notifyListeners();
  }

  void onQuantityIncrease(
    BuildContext context,
    int sellerIndex,
    int itemIndex,
  ) {
    if (_isProcessing) return;
    final item = _shopList[sellerIndex].cartItems[itemIndex];
    final int currentQty = item.quantity ?? 1;
    final int upper = item.upperLimit ?? 999;

    if (currentQty < upper) {
      final int previousQty = currentQty;
      _mutationVersion++;
      item.quantity = currentQty + 1;
      notifyListeners();
      process(
        context,
        mode: "update",
        onFailure: () {
          item.quantity = previousQty;
          notifyListeners();
        },
      );
    } else {
      ToastComponent.showDialog(
        "${AppLocalizations.of(context).cannot_order_more_than} $upper ${AppLocalizations.of(context).items_of_this_all_lower}",
        gravity: ToastGravity.CENTER,
        duration: Toast.LENGTH_LONG,
      );
    }
  }

  void onQuantityDecrease(
    BuildContext context,
    int sellerIndex,
    int itemIndex,
  ) {
    if (_isProcessing) return;
    final item = _shopList[sellerIndex].cartItems[itemIndex];
    final int currentQty = item.quantity ?? 1;
    final int lower = item.lowerLimit ?? 1;

    if (currentQty > lower) {
      final int previousQty = currentQty;
      _mutationVersion++;
      item.quantity = currentQty - 1;
      notifyListeners();
      process(
        context,
        mode: "update",
        onFailure: () {
          item.quantity = previousQty;
          notifyListeners();
        },
      );
    } else {
      ToastComponent.showDialog(
        app_language_rtl.$ == true
            ? "الحد الأدنى للطلب هو $lower"
            : "Minimum order quantity is $lower",
      );
    }
  }

  void onPressDelete(BuildContext context, String cartId) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection:
            app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          contentPadding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xffE62E04).withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xffE62E04),
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                AppLocalizations.of(context).are_you_sure_to_remove_this_item,
                textAlign: TextAlign.center,
                maxLines: 3,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).pop();
                      },
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: Text(
                            AppLocalizations.of(context).cancel_ucf,
                            style: TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: const Color(0xffE62E04),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).pop();
                        confirmDelete(context, cartId);
                      },
                      child: SizedBox(
                        height: 44,
                        child: Center(
                          child: Text(
                            AppLocalizations.of(context).confirm_ucf,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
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
  }

  double? _parsePriceNumber(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'[0-9][0-9,]*(?:\.[0-9]+)?').firstMatch(raw);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', ''));
  }

  String _replacePriceAmount(String? template, double newAmount) {
    final double clamped = newAmount < 0 ? 0.0 : newAmount;
    if (template != null && template.trim().isNotEmpty) {
      final match = RegExp(r'[0-9][0-9,]*(?:\.[0-9]+)?').firstMatch(template);
      if (match != null) {
        final String matched = match.group(0)!;
        final int dotIndex = matched.indexOf('.');
        final int decimals =
            dotIndex == -1 ? 0 : (matched.length - dotIndex - 1);
        final String formattedNum = clamped.toStringAsFixed(decimals);
        return template.replaceRange(match.start, match.end, formattedNum);
      }
    }
    return "${SystemConfig.systemCurrency?.symbol ?? ''}${clamped.toStringAsFixed(2)}";
  }

  int _totalCartItemsCount() {
    int count = 0;
    for (final shop in _shopList) {
      final items = shop.cartItems;
      if (items is List) {
        count += items.length;
      }
    }
    return count;
  }

  Future<void> _syncCartSilently(
    BuildContext context,
    int expectedVersion,
  ) async {
    if (expectedVersion != _mutationVersion || _deletingCartIds.isNotEmpty) {
      return;
    }
    try {
      final CartResponse cartResponseList =
          await CartRepository().getCartResponseList(user_id.$);
      if (expectedVersion != _mutationVersion || _deletingCartIds.isNotEmpty) {
        return;
      }
      if (cartResponseList.data != null && cartResponseList.data!.isNotEmpty) {
        _shopList = cartResponseList.data!;
        _shopResponse = cartResponseList;
        _cartTotalString = _formatAmount(_shopResponse?.grandTotal);
      } else {
        _shopList = [];
        _shopResponse = cartResponseList;
        _cartTotal = 0.0;
        final String? rawTotal = cartResponseList.grandTotal;
        _cartTotalString = (rawTotal != null && rawTotal.trim().isNotEmpty)
            ? _formatAmount(rawTotal)
            : "${SystemConfig.systemCurrency?.symbol ?? ''}0.00";
      }
      _hasError = false;
      _errorMessage = null;
      _isInitial = false;
      notifyListeners();
      if (context.mounted) {
        getCartCount(context);
      }
    } catch (e) {
      debugPrint("CartProvider._syncCartSilently error: $e");
    }
  }

  Future<void> confirmDelete(BuildContext context, String cartId) async {
    final int? parsedCartId = int.tryParse(cartId);
    if (parsedCartId == null || _deletingCartIds.contains(parsedCartId)) {
      return;
    }

    int? removedSellerIndex;
    int? removedItemIndex;
    dynamic removedShop;
    dynamic removedItem;
    String? previousSellerSubTotal;
    final String? previousGrandTotal = _shopResponse?.grandTotal;
    final String previousCartTotalString = _cartTotalString;
    final double previousCartTotal = _cartTotal;
    final CartCounter? cartCounter = context.mounted
        ? Provider.of<CartCounter>(context, listen: false)
        : null;
    final int? previousBadgeCount = cartCounter?.cartCounter;

    for (int s = 0; s < _shopList.length; s++) {
      final items = _shopList[s].cartItems;
      if (items is! List) continue;
      final int idx = items.indexWhere((item) => item.id == parsedCartId);
      if (idx != -1) {
        removedSellerIndex = s;
        removedItemIndex = idx;
        removedShop = _shopList[s];
        removedItem = items[idx];
        previousSellerSubTotal = _shopList[s].subTotal;
        break;
      }
    }

    _deletingCartIds.add(parsedCartId);
    final int currentVersion = ++_mutationVersion;

    // Optimistically remove item and recalculate totals immediately without page reload.
    if (removedSellerIndex != null && removedItemIndex != null) {
      final double itemPrice = _parsePriceNumber(removedItem.price) ?? 0.0;
      final double itemTax = _parsePriceNumber(removedItem.tax) ?? 0.0;
      final double delta = itemPrice + itemTax;

      final List items = _shopList[removedSellerIndex].cartItems;
      items.removeAt(removedItemIndex);

      if (items.isEmpty) {
        _shopList.removeAt(removedSellerIndex);
      } else {
        final double? prevSub = _parsePriceNumber(previousSellerSubTotal);
        if (prevSub != null) {
          _shopList[removedSellerIndex].subTotal = _replacePriceAmount(
            previousSellerSubTotal,
            prevSub - delta,
          );
        }
      }

      if (_shopList.isEmpty) {
        _cartTotal = 0.0;
        final String zeroFormatted =
            _replacePriceAmount(previousCartTotalString, 0.0);
        _cartTotalString = zeroFormatted;
        if (_shopResponse != null) {
          _shopResponse!.grandTotal =
              _replacePriceAmount(previousGrandTotal, 0.0);
        }
      } else {
        final double? prevGrand = _parsePriceNumber(
          previousGrandTotal ?? previousCartTotalString,
        );
        if (prevGrand != null) {
          final double nextGrand =
              (prevGrand - delta).clamp(0.0, double.infinity);
          if (_shopResponse != null && previousGrandTotal != null) {
            _shopResponse!.grandTotal =
                _replacePriceAmount(previousGrandTotal, nextGrand);
            _cartTotalString = _formatAmount(_shopResponse!.grandTotal);
          } else {
            _cartTotalString =
                _replacePriceAmount(previousCartTotalString, nextGrand);
          }
        }
      }

      cartCounter?.setCount(_totalCartItemsCount());
      notifyListeners();
    }

    void rollbackOptimisticDelete() {
      if (removedSellerIndex == null || removedItemIndex == null) return;
      final int existingShopIndex = _shopList.indexOf(removedShop);
      if (existingShopIndex == -1) {
        final int insertShopAt =
            removedSellerIndex.clamp(0, _shopList.length);
        final List items = removedShop.cartItems;
        if (!items.any((item) => item.id == parsedCartId)) {
          items.insert(0, removedItem);
        }
        removedShop.subTotal = previousSellerSubTotal;
        _shopList.insert(insertShopAt, removedShop);
      } else {
        final List items = _shopList[existingShopIndex].cartItems;
        final int insertAt = removedItemIndex.clamp(0, items.length);
        if (!items.any((item) => item.id == parsedCartId)) {
          items.insert(insertAt, removedItem);
        }
        if (currentVersion == _mutationVersion) {
          _shopList[existingShopIndex].subTotal = previousSellerSubTotal;
        }
      }
      if (currentVersion == _mutationVersion) {
        if (_shopResponse != null) {
          _shopResponse!.grandTotal = previousGrandTotal;
        }
        _cartTotal = previousCartTotal;
        _cartTotalString = previousCartTotalString;
        if (previousBadgeCount != null) {
          cartCounter?.setCount(previousBadgeCount);
        }
      } else {
        cartCounter?.setCount(_totalCartItemsCount());
      }
      notifyListeners();
    }

    try {
      final cartDeleteResponse = await CartRepository().getCartDeleteResponse(
        parsedCartId,
      );

      if (cartDeleteResponse.result == true) {
        ToastComponent.showDialog(cartDeleteResponse.message);
        _deletingCartIds.remove(parsedCartId);
        if (_deletingCartIds.isEmpty && context.mounted) {
          await _syncCartSilently(context, _mutationVersion);
        }
      } else {
        _deletingCartIds.remove(parsedCartId);
        rollbackOptimisticDelete();
        ToastComponent.showDialog(cartDeleteResponse.message);
      }
    } catch (_) {
      _deletingCartIds.remove(parsedCartId);
      rollbackOptimisticDelete();
      ToastComponent.showDialog(
        app_language_rtl.$ == true
            ? "تعذر حذف المنتج، حاول مرة أخرى"
            : "Could not remove item, please try again",
      );
    }
  }

  void onPressUpdate(BuildContext context) {
    process(context, mode: "update");
  }

  void onPressProceedToShipping(BuildContext context) {
    if (_isProcessing) return;
    process(context, mode: "proceed_to_shipping");
  }

  Future<void> process(
    BuildContext context, {
    required String mode,
    VoidCallback? onFailure,
  }) async {
    if (_isProcessing) return;

    var cartIds = [];
    var cartQuantities = [];
    if (_shopList.isNotEmpty) {
      for (var shop in _shopList) {
        if (shop.cartItems != null && shop.cartItems.length > 0) {
          for (var cartItem in shop.cartItems) {
            cartIds.add(cartItem.id);
            cartQuantities.add(cartItem.quantity);
          }
        }
      }
    }

    if (cartIds.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).cart_is_empty);
      return;
    }

    _isProcessing = true;
    notifyListeners();

    try {
      var cartIdsString = cartIds.join(',').toString();
      var cartQuantitiesString = cartQuantities.join(',').toString();

      var cartProcessResponse = await CartRepository().getCartProcessResponse(
        cartIdsString,
        cartQuantitiesString,
      );

      if (!context.mounted) return;

      if (cartProcessResponse.result == false) {
        onFailure?.call();
        ToastComponent.showDialog(cartProcessResponse.message);
      } else {
        if (mode == "update") {
          await fetchData(context);
        } else if (mode == "proceed_to_shipping") {
          if (guest_checkout_status.$ && !is_logged_in.$) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) {
                  return GuestCheckoutAddress();
                },
              ),
            ).then((value) {
              if (context.mounted) {
                onPopped(context, value);
              }
            });
          } else {
            AIZRoute.push(context, SelectAddress()).then((value) {
              if (context.mounted) {
                onPopped(context, value);
              }
            });
          }
        }
      }
    } catch (_) {
      onFailure?.call();
      ToastComponent.showDialog(
        app_language_rtl.$ == true
            ? "حدث خطأ أثناء تحديث السلة"
            : "Failed to update cart",
      );
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  void reset() {
    _mutationVersion++;
    _shopList.clear();
    _isInitial = true;
    _hasError = false;
    _errorMessage = null;
    _cartTotal = 0.00;
    _cartTotalString = ". . .";
    notifyListeners();
  }

  Future<void> onRefresh(BuildContext context) async {
    reset();
    await fetchData(context);
  }

  String? _extractSlugFromLink(String? link) {
    final trimmed = (link ?? '').trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final segments = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (segments.isEmpty) return null;
    return segments.last;
  }

  Future<void> openProductDetails(
    BuildContext context,
    dynamic cartItem,
  ) async {
    final int? productId = cartItem.productId;
    if (productId == null || _openingProductId != null) return;

    String? slug = _productSlugCache[productId];
    if (slug == null || slug.isEmpty) {
      _openingProductId = productId;
      notifyListeners();

      try {
        final response =
            await ProductRepository().getDigitalProductDetails(id: productId);
        if (response.detailed_products?.isNotEmpty == true) {
          slug = _extractSlugFromLink(response.detailed_products!.first.link);
          if (slug != null && slug.isNotEmpty) {
            _productSlugCache[productId] = slug;
          }
        }
      } catch (e) {
        debugPrint("CartProvider.openProductDetails error: $e");
      } finally {
        _openingProductId = null;
        notifyListeners();
      }
    }

    if (!context.mounted) return;
    if (slug == null || slug.isEmpty) {
      ToastComponent.showDialog(
        app_language_rtl.$ == true
            ? "تعذر فتح تفاصيل المنتج، حاول مرة أخرى"
            : "Could not open product details, please try again",
      );
      return;
    }

    final Widget destination;
    if ((cartItem.auctionProduct ?? 0) == 1) {
      destination = AuctionProductsDetails(slug: slug);
    } else if ((cartItem.digital ?? 0) == 1) {
      destination = DigitalProductDetails(slug: slug);
    } else {
      destination = ProductDetails(slug: slug);
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => destination),
    ).then((_) {
      if (context.mounted) {
        fetchData(context);
      }
    });
  }

  void onPopped(BuildContext context, dynamic value) {
    reset();
    fetchData(context);
  }
}
