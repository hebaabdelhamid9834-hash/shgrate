import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/quantity_input.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/product_details_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/color_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/chat_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/wishlist_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/brand_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/chat/chat.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_reviews.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/widgets/product_slider_image_widget.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/widgets/tappable_icon_widget.dart';
import 'package:active_ecommerce_cms_demo_app/screens/seller_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/video_description_screen.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/mini_product_card.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/top_selling_products_card.dart';
import 'package:badges/badges.dart' as badges;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class ProductDetails extends StatefulWidget {
  String slug;

  ProductDetails({super.key, required this.slug});

  @override
  _ProductDetailsState createState() => _ProductDetailsState();
}

class _ProductDetailsState extends State<ProductDetails>
    with TickerProviderStateMixin, SafeSetStateMixin<ProductDetails> {
  bool _showCopied = false;
  Timer? _copyTimer;
  String? _appbarPriceString = ". . .";
  int _currentImage = 0;
  final ScrollController _mainScrollController = ScrollController(
    initialScrollOffset: 0.0,
  );
  final ScrollController _colorScrollController = ScrollController();
  final ScrollController _variantScrollController = ScrollController();
  final ScrollController _imageScrollController = ScrollController();
  TextEditingController sellerChatTitleController = TextEditingController();
  TextEditingController sellerChatMessageController = TextEditingController();

  double _scrollPosition = 0.0;

  Animation? _colorTween;
  late AnimationController _ColorAnimationController;
  late WebViewController controller;
  double webViewHeight = 130.0;

  final CarouselSliderController _carouselController = CarouselSliderController();
  BuildContext? loadingcontext;

  //init values

  bool _isInWishList = false;
  var _productDetailsFetched = false;
  DetailedProduct? _productDetails;
  final _productImageList = [];
  final _colorList = [];
  int _selectedColorIndex = 0;
  final _selectedChoices = [];
  var _choiceString = "";
  String? _variant = "";
  String? _totalPrice = "...";
  var _singlePrice;
  var _singlePriceString;
  int? _quantity = 1;
  int? _stock = 0;
  var _stock_txt;

  double opacity = 0;

  final List<dynamic> _relatedProducts = [];
  bool _relatedProductInit = false;
  final List<dynamic> _topProducts = [];
  bool _topProductInit = false;
  bool _viewContentTracked = false;

  @override
  void initState() {
    quantityText.text = "${_quantity ?? 0}";
    // Ensure Android webview implementation is selected on Android
    // try {
    //   WebViewPlatform.instance = AndroidWebViewPlatform();
    // } catch (_) {}
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(false);
    _ColorAnimationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 0),
    );

    _colorTween = ColorTween(
      begin: Colors.transparent,
      end: Colors.white,
    ).animate(_ColorAnimationController);

    _mainScrollController.addListener(() {
      if (!mounted || !_mainScrollController.hasClients) return;
      _scrollPosition = _mainScrollController.position.pixels;

      if (_mainScrollController.position.userScrollDirection == ScrollDirection.forward) {
        if (100 > _scrollPosition && _scrollPosition > 1) {
          opacity = _scrollPosition / 100;
        }
      }

      if (_mainScrollController.position.userScrollDirection == ScrollDirection.reverse) {
        if (100 > _scrollPosition && _scrollPosition > 1) {
          opacity = _scrollPosition / 100;

          if (100 > _scrollPosition) {
            opacity = 1;
          }
        }
      }

      setState(() {});
    });
    fetchAll();
    super.initState();
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    _mainScrollController.dispose();
    _variantScrollController.dispose();
    _imageScrollController.dispose();
    _colorScrollController.dispose();
    _ColorAnimationController.dispose();
    sellerChatTitleController.dispose();
    sellerChatMessageController.dispose();
    quantityText.dispose();
    super.dispose();
  }

  void fetchAll() {
    fetchProductDetails();
    if (is_logged_in.$ == true) {
      fetchWishListCheckInfo();
    }
    fetchRelatedProducts();
    fetchTopProducts();
  }

  Future<void> fetchProductDetails() async {
    var productDetailsResponse = await ProductRepository().getProductDetails(
      slug: widget.slug,
      userId: user_id.$,
    );
    if (!mounted) return;

    if (productDetailsResponse.detailed_products!.isNotEmpty) {
      _productDetails = productDetailsResponse.detailed_products![0];
      sellerChatTitleController.text = productDetailsResponse.detailed_products![0].name!;
    }

    setProductDetailValues();

    if (!_viewContentTracked && _productDetails != null) {
      _viewContentTracked = true;
      await AnalyticsTrackerService.instance.logViewContent(
        contentId: _productDetails!.id?.toString() ?? widget.slug,
        contentName: _productDetails!.name ?? widget.slug,
        price: double.tryParse(_productDetails!.calculable_price.toString()) ?? 0,
      );
      if (!mounted) return;
    }

    setState(() {});
  }

  Future<void> fetchRelatedProducts() async {
    var relatedProductResponse = await ProductRepository().getFrequentlyBoughProducts(slug: widget.slug);
    if (!mounted) return;
    _relatedProducts.addAll(relatedProductResponse.products!);
    _relatedProductInit = true;

    setState(() {});
  }

  Future<void> fetchTopProducts() async {
    var topProductResponse = await ProductRepository().getTopFromThisSellerProducts(slug: widget.slug);
    if (!mounted) return;
    _topProducts.addAll(topProductResponse.products!);
    _topProductInit = true;
  }

  void setProductDetailValues() {
    if (_productDetails != null) {
      controller.loadHtmlString(makeHtml(_productDetails!.description!));
      _appbarPriceString = _productDetails!.price_high_low;
      _singlePrice = _productDetails!.calculable_price;
      _singlePriceString = _productDetails!.main_price;
      // fetchVariantPrice();
      _stock = _productDetails!.current_stock;
      for (var photo in _productDetails!.photos!) {
        _productImageList.add(photo.path);
      }

      for (var choice_opiton in _productDetails!.choice_options!) {
        _selectedChoices.add(choice_opiton.options![0]);
      }
      for (var color in _productDetails!.colors!) {
        _colorList.add(color);
      }
      setChoiceString();
      fetchAndSetVariantWiseInfo(change_appbar_string: true);
      _productDetailsFetched = true;

      setState(() {});
    }
  }

  void setChoiceString() {
    _choiceString = _selectedChoices.join(",").toString();
    print(_choiceString);
    setState(() {});
  }

  // fetchWishListCheckInfo() async {
  //   var wishListCheckResponse =
  //       await WishListRepository().isProductInUserWishList(
  //     product_slug: widget.slug,
  //   );

  //   //print("p&u:" + widget.slug.toString() + " | " + _user_id.toString());
  //   _isInWishList = wishListCheckResponse.is_in_wishlist;
  //   setState(() {});
  // }

  Future<void> fetchWishListCheckInfo() async {
    var wishListCheckResponse = await WishListRepository().isProductInUserWishList(product_slug: widget.slug);
    if (!mounted) return;

    if (wishListCheckResponse.is_in_wishlist != null) {
      _isInWishList = wishListCheckResponse.is_in_wishlist!;
    } else {
      _isInWishList = false; // or handle this case differently
    }

    setState(() {});
  }

  Future<void> addToWishList() async {
    var wishListCheckResponse = await WishListRepository().add(
      product_slug: widget.slug,
    );
    if (!mounted) return;

    //print("p&u:" + widget.slug.toString() + " | " + _user_id.toString());
    _isInWishList = wishListCheckResponse.is_in_wishlist;
    setState(() {});
  }

  Future<void> removeFromWishList() async {
    var wishListCheckResponse = await WishListRepository().remove(
      product_slug: widget.slug,
    );
    if (!mounted) return;

    //print("p&u:" + widget.slug.toString() + " | " + _user_id.toString());
    _isInWishList = wishListCheckResponse.is_in_wishlist;
    setState(() {});
  }

  void onWishTap() {
    if (is_logged_in.$ == false) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).you_need_to_log_in,
      );
      return;
    }

    if (_isInWishList) {
      _isInWishList = false;
      setState(() {});
      removeFromWishList();
    } else {
      _isInWishList = true;
      setState(() {});
      addToWishList();
    }
  }

  void setQuantity(quantity) {
    quantityText.text = "${quantity ?? 0}";
  }

  Future<void> fetchAndSetVariantWiseInfo({bool change_appbar_string = true}) async {
    var colorString = _colorList.isNotEmpty ? _colorList[_selectedColorIndex].toString().replaceAll("#", "") : "";

    var variantResponse = await ProductRepository().getVariantWiseInfo(
      slug: widget.slug,
      color: colorString,
      variants: _choiceString,
      qty: _quantity,
    );
    if (!mounted || _productDetails == null) return;
    _stock = variantResponse.variantData!.stock;
    _stock_txt = variantResponse.variantData!.stockTxt;
    if (_quantity! > _stock!) {
      _quantity = _stock;
    }

    _variant = variantResponse.variantData!.variant;
    _totalPrice = variantResponse.variantData!.price;

    int pindex = 0;
    _productDetails!.photos?.forEach((photo) {
      if (photo.variant == _variant && variantResponse.variantData!.image != "") {
        _currentImage = pindex;
        _carouselController.jumpToPage(pindex);
      }
      pindex++;
    });
    setQuantity(_quantity);
    setState(() {});
  }

  void reset() {
    restProductDetailValues();
    _currentImage = 0;
    _productImageList.clear();
    _colorList.clear();
    _selectedChoices.clear();
    _relatedProducts.clear();
    _topProducts.clear();
    _choiceString = "";
    _variant = "";
    _selectedColorIndex = 0;
    _quantity = 1;
    _productDetailsFetched = false;
    _isInWishList = false;
    sellerChatTitleController.clear();
    setState(() {});
  }

  void restProductDetailValues() {
    _appbarPriceString = " . . .";
    _productDetails = null;
    _productImageList.clear();
    _currentImage = 0;
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    reset();
    fetchAll();
  }

  void _onVariantChange(choiceOptionsIndex, value) {
    _selectedChoices[choiceOptionsIndex] = value;
    setChoiceString();
    setState(() {});
    fetchAndSetVariantWiseInfo();
  }

  void _onColorChange(index) {
    _selectedColorIndex = index;
    setState(() {});
    fetchAndSetVariantWiseInfo();
  }

  void onPressAddToCart(BuildContext context) {
    addToCart(mode: "add_to_cart", context: context);
  }

  void onPressBuyNow(BuildContext context) {
    addToCart(mode: "buy_now", context: context);
  }

  Future<void> addToCart({mode, BuildContext? context}) async {
    if (_productDetails == null) {
      if (context != null) {
        ToastComponent.showDialog(AppLocalizations.of(context).product_details_not_loaded_yet);
      }
      return;
    }

    // if (is_logged_in.$ == false) {
    //   // ToastComponent.showDialog(AppLocalizations.of(context).common_login_warning, context,
    //   //     gravity: Toast.center, duration: Toast.lengthLong);
    //   //Navigator.push(context, MaterialPageRoute(builder: (context) => Login()));
    //   context?.go("/users/login");
    //   return;
    // }

    if (!guest_checkout_status.$) {
      if (is_logged_in.$ == false) {
        context?.go("/users/login");
        return;
      }
    }

    var cartAddResponse = await CartRepository().getCartAddResponse(
      _productDetails!.id,
      _variant,
      user_id.$,
      _quantity,
    );

    temp_user_id.$ = cartAddResponse.tempUserId;
    temp_user_id.save();

    if (cartAddResponse.result == false) {
      ToastComponent.showDialog(cartAddResponse.message);
      return;
    } else {
      await AnalyticsTrackerService.instance.logAddToCart(
        contentId: _productDetails!.id?.toString() ?? widget.slug,
        contentName: _productDetails!.name ?? widget.slug,
        price: (double.tryParse(_singlePrice.toString()) ?? 0) * (_quantity ?? 1),
        quantity: _quantity ?? 1,
      );
      if (context == null || !context.mounted) return;
      Provider.of<CartCounter>(context, listen: false).getCount();

      if (mode == "add_to_cart") {
        AppSnackBar.cart(
          AppLocalizations.of(context).added_to_cart,
          context: context,
          actionLabel: AppLocalizations.of(context).show_cart_all_capital,
          onAction: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) {
                  return Cart(has_bottomnav: false);
                },
              ),
            ).then((value) {
              onPopped(value);
            });
          },
        );
        reset();
        fetchAll();
      } else if (mode == 'buy_now') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return Cart(has_bottomnav: false);
            },
          ),
        ).then((value) {
          onPopped(value);
        });
      }
    }
  }

  Future<void> onPopped(value) async {
    if (!mounted) return;
    reset();
    fetchAll();
  }

  void onCopyTap(StateSetter dialogSetState, BuildContext dialogContext) {
    if (!mounted || !dialogContext.mounted) return;
    dialogSetState(() {
      _showCopied = true;
    });
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted || !dialogContext.mounted) return;
      dialogSetState(() {
        _showCopied = false;
      });
    });
  }

  Future onPressShare(context) {
    return showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, StateSetter setState) {
            return Directionality(
              textDirection:
                  app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
              child: AlertDialog(
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                insetPadding: const EdgeInsets.symmetric(horizontal: 20),
                contentPadding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                content: SizedBox(
                  width: 360,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Btn.minWidthFixHeight(
                          minWidth: double.infinity,
                          height: 44,
                          color: const Color.fromRGBO(253, 253, 253, 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                            side: BorderSide(
                              color: MyTheme.textfield_grey,
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.copy_rounded,
                                size: 17,
                                color: MyTheme.dark_font_grey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppLocalizations.of(context).copy_product_link_ucf,
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          onPressed: () {
                            onCopyTap(setState, dialogContext);
                            Clipboard.setData(
                              ClipboardData(text: _productDetails!.link ?? ""),
                            ).then((_) {
                              if (!context.mounted) return;
                              AppSnackBar.success(
                                "تم نسخ الرابط",
                                context: context,
                                icon: Icons.link_rounded,
                                duration: const Duration(seconds: 2),
                              );
                            });
                          },
                        ),
                        if (_showCopied)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context).copied_ucf,
                                style: TextStyle(
                                  color: MyTheme.accent_color,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Btn.minWidthFixHeight(
                          minWidth: double.infinity,
                          height: 44,
                          color: MyTheme.accent_color,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.share_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                AppLocalizations.of(context).share_options_ucf,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          onPressed: () {
                            Share.share(_productDetails!.link!);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  Btn.minWidthFixHeight(
                    minWidth: double.infinity,
                    height: 44,
                    color: MyTheme.mainColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                      LangText(context).local.close_all_capital,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      UsefulElements.safePop(dialogContext);
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future onTapSellerChat() {
    return showDialog(
      context: context,
      builder: (BuildContext dialogContext) => Directionality(
        textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      AppLocalizations.of(context).title_ucf,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: SizedBox(
                      height: 44,
                      child: TextField(
                        controller: sellerChatTitleController,
                        autofocus: false,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: MyTheme.dark_font_grey,
                        ),
                        decoration: InputDecoration(
                          hintText: AppLocalizations.of(context).enter_title_ucf,
                          hintStyle: TextStyle(
                            fontSize: 13.0,
                            color: MyTheme.textfield_grey,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: MyTheme.textfield_grey,
                              width: 1.0,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: MyTheme.accent_color,
                              width: 1.2,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      "${AppLocalizations.of(context).message_ucf} *",
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: SizedBox(
                      height: 90,
                      child: TextField(
                        controller: sellerChatMessageController,
                        autofocus: false,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: MyTheme.dark_font_grey,
                        ),
                        decoration: InputDecoration(
                          hintText: AppLocalizations.of(
                            context,
                          ).enter_message_ucf,
                          hintStyle: TextStyle(
                            fontSize: 13.0,
                            color: MyTheme.textfield_grey,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: MyTheme.textfield_grey,
                              width: 1.0,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color: MyTheme.accent_color,
                              width: 1.2,
                            ),
                            borderRadius: const BorderRadius.all(
                              Radius.circular(10.0),
                            ),
                          ),
                          contentPadding: const EdgeInsets.all(12.0),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: Btn.minWidthFixHeight(
                    minWidth: 75,
                    height: 44,
                    color: MyTheme.mainColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                      AppLocalizations.of(context).close_all_capital,
                      style: TextStyle(
                        color: MyTheme.font_grey,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: () {
                      UsefulElements.safePop(dialogContext);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Btn.minWidthFixHeight(
                    minWidth: 75,
                    height: 44,
                    color: MyTheme.accent_color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                    child: Text(
                      AppLocalizations.of(context).send_all_capital,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      UsefulElements.safePop(dialogContext);
                      onPressSendMessage();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void loading() {
    showDialog(
      context: context,
      builder: (context) {
        loadingcontext = context;
        return AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 10),
              Text(AppLocalizations.of(context).please_wait_ucf),
            ],
          ),
        );
      },
    );
  }

  void showLoginWarning() {
    return ToastComponent.showDialog(
      AppLocalizations.of(context).you_need_to_log_in,
    );
  }

  Future<void> onPressSendMessage() async {
    if (!is_logged_in.$) {
      showLoginWarning();
      return;
    }
    var title = sellerChatTitleController.text.toString();
    var message = sellerChatMessageController.text.toString();

    if (title == "" || message == "") {
      ToastComponent.showDialog(
        AppLocalizations.of(context).title_or_message_empty_warning,
      );
      return;
    }

    loading();

    final dynamic conversationCreateResponse;
    try {
      conversationCreateResponse = await ChatRepository().getCreateConversationResponse(
        product_id: _productDetails!.id,
        title: title,
        message: message,
      );
    } finally {
      final dialogCtx = loadingcontext;
      loadingcontext = null;
      if (dialogCtx != null) {
        UsefulElements.safePop(dialogCtx);
      }
    }

    if (!mounted) return;

    if (conversationCreateResponse.result == false) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).could_not_create_conversation,
      );
      return;
    }

    sellerChatTitleController.clear();
    sellerChatMessageController.clear();
    setState(() {});

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          return Chat(
            conversation_id: conversationCreateResponse.conversation_id,
            messenger_name: conversationCreateResponse.shop_name,
            messenger_title: conversationCreateResponse.title,
            messenger_image: conversationCreateResponse.shop_logo,
          );
        },
      ),
    ).then((value) {
      onPopped(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        extendBody: true,
        backgroundColor: MyTheme.mainColor,
        bottomNavigationBar: buildBottomAppBar(context),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: <Widget>[
                SliverAppBar(
                  elevation: 0,
                  scrolledUnderElevation: 0.0,
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  pinned: true,
                  automaticallyImplyLeading: false,
                  expandedHeight: 395.0,
                  toolbarHeight: 58,
                  leadingWidth: 62,
                  titleSpacing: 0,
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: AnimatedOpacity(
                      opacity: _scrollPosition > 260 ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: Container(
                        height: 1,
                        color: MyTheme.light_grey,
                      ),
                    ),
                  ),
                  leading: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        UsefulElements.safePop(context);
                      },
                      child: TappableIconWidget(
                        icon: Icons.arrow_back_rounded,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                  ),
                  title: AnimatedOpacity(
                    opacity: _scrollPosition > 260 ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Text(
                        "${_productDetails != null ? _productDetails!.name : ''}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) {
                                return Cart(has_bottomnav: false);
                              },
                            ),
                          ).then((value) {
                            onPopped(value);
                          });
                        },
                        child: Consumer<CartCounter>(
                          builder: (context, cart, child) {
                            return badges.Badge(
                              showBadge: cart.cartCounter > 0,
                              position: badges.BadgePosition.topEnd(
                                top: -4,
                                end: -4,
                              ),
                              badgeStyle: badges.BadgeStyle(
                                shape: badges.BadgeShape.circle,
                                badgeColor: MyTheme.accent_color,
                                padding: const EdgeInsets.all(5),
                              ),
                              badgeAnimation: const badges.BadgeAnimation.slide(
                                toAnimate: true,
                              ),
                              stackFit: StackFit.loose,
                              badgeContent: Text(
                                "${cart.cartCounter}",
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              child: TappableIconWidget(
                                icon: Icons.shopping_cart_outlined,
                                color: MyTheme.dark_font_grey,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          onPressShare(context);
                        },
                        child: TappableIconWidget(
                          icon: Icons.share_outlined,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () {
                          onWishTap();
                        },
                        child: TappableIconWidget(
                          icon: _isInWishList
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: _isInWishList
                              ? const Color.fromRGBO(230, 46, 4, 1)
                              : MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: Container(
                      color: MyTheme.mainColor,
                      child: ProductSliderImageWidget(
                        productImageList: _productImageList,
                        currentImage: _currentImage,
                        carouselController: _carouselController,
                      ),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card 1: Hero Summary Card
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        padding: const EdgeInsets.all(18),
                        decoration: _cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _productDetails != null
                                ? Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (_productDetails!.brand != null &&
                                          _productDetails!.brand!.id! > 0)
                                        Flexible(child: buildBrandRow())
                                      else
                                        const SizedBox.shrink(),
                                      const SizedBox(width: 8),
                                      buildRatingAndWishButtonRow(),
                                    ],
                                  )
                                : ShimmerHelper().buildBasicShimmer(
                                    height: 26.0,
                                  ),
                            const SizedBox(height: 12),
                            _productDetails != null
                                ? Text(
                                    _productDetails!.name!,
                                    style: TextStyle(
                                      color: MyTheme.dark_font_grey,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 18.5,
                                      height: 1.45,
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  )
                                : ShimmerHelper().buildBasicShimmer(
                                    height: 44.0,
                                  ),
                            const SizedBox(height: 14),
                            _productDetails != null
                                ? Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: MyTheme.mainColor.withOpacity(0.65),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: buildMainPriceRow(),
                                  )
                                : ShimmerHelper().buildBasicShimmer(
                                    height: 52.0,
                                  ),
                            if (_productDetails != null &&
                                ((_productDetails!.estShippingTime != null &&
                                        _productDetails!.estShippingTime! > 0) ||
                                    club_point_addon_installed.$)) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (_productDetails!.estShippingTime !=
                                          null &&
                                      _productDetails!.estShippingTime! > 0)
                                    buildShippingTime(),
                                  if (club_point_addon_installed.$)
                                    buildClubPointRow(),
                                ],
                              ),
                            ] else if (_productDetails == null &&
                                club_point_addon_installed.$) ...[
                              const SizedBox(height: 12),
                              ShimmerHelper().buildBasicShimmer(height: 30.0),
                            ],
                          ],
                        ),
                      ),

                      // Card 2: Configuration & Purchase Card
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        padding: const EdgeInsets.all(16),
                        decoration: _cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _productDetails != null
                                ? (_productDetails!.choice_options!.isNotEmpty
                                    ? buildChoiceOptionList()
                                    : const SizedBox.shrink())
                                : buildVariantShimmers(),
                            _productDetails != null
                                ? (_colorList.isNotEmpty
                                    ? Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 14),
                                        child: buildColorRow(),
                                      )
                                    : const SizedBox.shrink())
                                : Padding(
                                    padding: const EdgeInsets.only(top: 10.0),
                                    child: ShimmerHelper()
                                        .buildBasicShimmer(height: 36.0),
                                  ),
                            Visibility(
                              visible: whole_sale_addon_installed.$,
                              child: _productDetails != null
                                  ? _productDetails!.wholesale!.isNotEmpty
                                      ? Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 14),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                color: MyTheme.light_grey,
                                                width: 1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child:
                                                buildWholeSaleQuantityPrice(),
                                          ),
                                        )
                                      : const SizedBox.shrink()
                                  : ShimmerHelper()
                                      .buildBasicShimmer(height: 30.0),
                            ),
                            _productDetails != null
                                ? buildQuantityRow()
                                : ShimmerHelper()
                                    .buildBasicShimmer(height: 46.0),
                            const SizedBox(height: 14),
                            _productDetails != null
                                ? buildTotalPriceRow()
                                : ShimmerHelper()
                                    .buildBasicShimmer(height: 48.0),
                          ],
                        ),
                      ),

                      // Card 3: Dedicated Seller Card
                      _productDetails != null
                          ? buildSellerRow(context)
                          : Container(
                              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              padding: const EdgeInsets.all(14),
                              decoration: _cardDecoration(),
                              child: ShimmerHelper()
                                  .buildBasicShimmer(height: 46.0),
                            ),
                    ],
                  ),
                ),

                ////////////////////////for description//////////////////
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card 4: Description Card
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        decoration: _cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                16.0,
                                16.0,
                                8.0,
                              ),
                              child: _buildSectionTitle(
                                AppLocalizations.of(context).description_ucf,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16.0,
                                0.0,
                                16.0,
                                14.0,
                              ),
                              child: _productDetails != null
                                  ? buildExpandableDescription()
                                  : Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8.0,
                                      ),
                                      child: ShimmerHelper().buildBasicShimmer(
                                        height: 90.0,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),

                      // Card 5: Media & Reviews Card
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        clipBehavior: Clip.antiAlias,
                        decoration: _cardDecoration(),
                        child: Column(
                          children: [
                            if (_productDetails?.downloads != null) ...[
                              _buildQuickActionTile(
                                icon: Icons.download_rounded,
                                iconColor: MyTheme.accent_color,
                                title: AppLocalizations.of(context).downloads_ucf,
                                onTap: () async {
                                  print(_productDetails?.downloads);
                                  var url = Uri.parse(
                                    _productDetails?.downloads ?? "",
                                  );
                                  print(url);
                                  launchUrl(
                                    url,
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                              ),
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: MyTheme.light_grey,
                              ),
                            ],
                            _buildQuickActionTile(
                              icon: Icons.play_circle_outline_rounded,
                              iconColor: MyTheme.accent_color,
                              title: AppLocalizations.of(context).video_ucf,
                              onTap: () {
                                if (_productDetails!.video_link == "") {
                                  ToastComponent.showDialog(
                                    AppLocalizations.of(context)
                                        .video_not_available,
                                  );
                                  return;
                                }

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) {
                                      return VideoDescription(
                                        url: _productDetails!.video_link,
                                      );
                                    },
                                  ),
                                ).then((value) {
                                  onPopped(value);
                                });
                              },
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: MyTheme.light_grey,
                            ),
                            _buildQuickActionTile(
                              icon: Icons.star_outline_rounded,
                              iconColor: MyTheme.golden,
                              title: AppLocalizations.of(context).reviews_ucf,
                              trailingBadge: _productDetails != null
                                  ? "★ ${_productDetails!.rating} · (${_productDetails!.rating_count})"
                                  : null,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) {
                                      return ProductReviews(
                                          id: _productDetails!.id);
                                    },
                                  ),
                                ).then((value) {
                                  onPopped(value);
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 22.0, 16.0, 4.0),
                      child: _buildSectionTitle(
                        AppLocalizations.of(context).products_you_may_also_like,
                      ),
                    ),
                    buildProductsMayLikeList(),
                  ]),
                ),

                //Top selling product
                SliverList(
                  delegate: SliverChildListDelegate([
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 18.0, 16.0, 0.0),
                      child: _buildSectionTitle(
                        AppLocalizations.of(context).top_selling_products_ucf,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 0.0),
                      child: buildTopSellingProductList(),
                    ),
                    const SizedBox(height: 118),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 18,
          spreadRadius: 0.0,
          offset: const Offset(0.0, 6.0),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: MyTheme.accent_color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? trailingBadge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailingBadge != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  trailingBadge,
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              Icons.chevron_right_rounded,
              color: MyTheme.font_grey,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSellerRow(BuildContext context) {
    final bool isAdminSeller = _productDetails!.added_by == "admin";
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          isAdminSeller
              ? Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: MyTheme.accent_color,
                    size: 22,
                  ),
                )
              : InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SellerDetails(
                          slug: _productDetails?.shop_slug ?? "",
                        ),
                      ),
                    );
                  },
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: MyTheme.light_grey,
                        width: 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11.0),
                      child: FadeInImage.assetNetwork(
                        placeholder: 'assets/placeholder.png',
                        image: _productDetails!.shop_logo!,
                        fit: BoxFit.cover,
                        imageErrorBuilder: (_, __, ___) => Image.asset(
                          'assets/placeholder.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: isAdminSeller
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SellerDetails(
                            slug: _productDetails?.shop_slug ?? "",
                          ),
                        ),
                      );
                    },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).seller_ucf,
                    style: TextStyle(
                      color: MyTheme.font_grey,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _productDetails!.shop_name!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Visibility(
            visible: conversation_system_status.$,
            child: Material(
              color: MyTheme.accent_color.withOpacity(0.1),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  if (is_logged_in == false) {
                    ToastComponent.showDialog(
                      LangText(context).local.you_need_to_log_in,
                    );
                    return;
                  }

                  onTapSellerChat();
                },
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Center(
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: MyTheme.accent_color,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTotalPriceRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xffFEF0D7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.receipt_long_rounded,
            size: 18,
            color: MyTheme.accent_color,
          ),
          const SizedBox(width: 8),
          Text(
            AppLocalizations.of(context).total_price_ucf,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            SystemConfig.systemCurrency != null
                ? _totalPrice.toString().replaceAll(
                      SystemConfig.systemCurrency!.code!,
                      SystemConfig.systemCurrency!.symbol!,
                    )
                : SystemConfig.systemCurrency!.symbol! + _totalPrice.toString(),
            style: const TextStyle(
              color: MyTheme.accent_color,
              fontSize: 19.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildQuantityRow() {
    final bool hasStockTxt =
        _stock_txt != null && _stock_txt.toString().trim().isNotEmpty;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context).quantity_ucf,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (hasStockTxt) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 13,
                        color: MyTheme.accent_color,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          "$_stock_txt",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          height: 44,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: MyTheme.mainColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              buildQuantityDownButton(),
              SizedBox(
                width: 46,
                child: Center(
                  child: QuantityInputField.show(
                    quantityText,
                    isDisable: _quantity == 0,
                    onSubmitted: () {
                      _quantity = int.parse(quantityText.text);
                      print(_quantity);
                      fetchAndSetVariantWiseInfo();
                    },
                  ),
                ),
              ),
              buildQuantityUpButton(),
            ],
          ),
        ),
      ],
    );
  }

  TextEditingController quantityText = TextEditingController(text: "0");

  Padding buildVariantShimmers() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 0.0, 8.0, 0.0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: [
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 30.0,
                    width: 60,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ListView buildChoiceOptionList() {
    return ListView.builder(
      itemCount: _productDetails!.choice_options!.length,
      scrollDirection: Axis.vertical,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: buildChoiceOpiton(_productDetails!.choice_options, index),
        );
      },
    );
  }

  Widget buildChoiceOpiton(choiceOptions, choiceOptionsIndex) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            choiceOptions[choiceOptionsIndex].title,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              choiceOptions[choiceOptionsIndex].options.length,
              (index) => buildChoiceItem(
                choiceOptions[choiceOptionsIndex].options[index],
                choiceOptionsIndex,
                index,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildChoiceItem(option, choiceOptionsIndex, index) {
    final bool isSelected = _selectedChoices[choiceOptionsIndex] == option;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        _onVariantChange(choiceOptionsIndex, option);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minWidth: 56, minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? MyTheme.accent_color : MyTheme.textfield_grey,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(12.0),
          color: isSelected
              ? MyTheme.accent_color.withOpacity(0.08)
              : MyTheme.white,
        ),
        child: Text(
          option,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? MyTheme.accent_color : MyTheme.dark_font_grey,
            fontSize: 13.0,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget buildColorRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).color_ucf,
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: Scrollbar(
            controller: _colorScrollController,
            child: ListView.separated(
              controller: _colorScrollController,
              separatorBuilder: (context, index) {
                return const SizedBox(width: 10);
              },
              itemCount: _colorList.length,
              scrollDirection: Axis.horizontal,
              itemBuilder: (context, index) {
                return Center(child: buildColorItem(index));
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget buildColorItem(index) {
    final bool isSelected = _selectedColorIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        _onColorChange(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? MyTheme.accent_color : Colors.transparent,
            width: 2,
          ),
        ),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ColorHelper.getColorFromColorCode(_colorList[index]),
            border: Border.all(
              color: Colors.black.withOpacity(0.12),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isSelected ? 0.18 : 0.08),
                blurRadius: isSelected ? 6 : 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: isSelected ? buildColorCheckerContainer() : const SizedBox.shrink(),
        ),
      ),
    );
  }

  Padding buildColorCheckerContainer() {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Image.asset(
        "assets/white_tick.png",
        width: 14,
        height: 14,
      ),
    );
  }

  Widget buildWholeSaleQuantityPrice() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: DeviceInfo(context).width! * 0.125,
        columns: [
          DataColumn(
            label: Text(
              LangText(context).local.min_qty_ucf,
              style: TextStyle(fontSize: 12.5, color: MyTheme.dark_grey, fontWeight: FontWeight.w600),
            ),
          ),
          DataColumn(
            label: Text(
              LangText(context).local.max_qty_ucf,
              style: TextStyle(fontSize: 12.5, color: MyTheme.dark_grey, fontWeight: FontWeight.w600),
            ),
          ),
          DataColumn(
            label: Text(
              LangText(context).local.unit_price_ucf,
              style: TextStyle(fontSize: 12.5, color: MyTheme.dark_grey, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        rows: List<DataRow>.generate(_productDetails!.wholesale!.length, (index) {
          return DataRow(
            cells: <DataCell>[
              DataCell(
                Text(
                  _productDetails!.wholesale![index].minQty.toString(),
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5,
                  ),
                ),
              ),
              DataCell(
                Text(
                  _productDetails!.wholesale![index].maxQty.toString(),
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5,
                  ),
                ),
              ),
              DataCell(
                Text(
                  convertPrice(
                    _productDetails!.wholesale![index].price.toString(),
                  ),
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget buildClubPointRow() {
    return IntrinsicWidth(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.0),
          color: const Color(0xffFFF4E8),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset("assets/clubpoint.png", width: 18, height: 12),
            const SizedBox(width: 6),
            Text(
              AppLocalizations.of(context).club_point_ucf,
              style: TextStyle(
                color: MyTheme.font_grey,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _productDetails!.earn_point.toString(),
              style: const TextStyle(
                color: Color(0xffF7941D),
                fontSize: 13.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMainPriceRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          SystemConfig.systemCurrency != null
              ? _singlePriceString.replaceAll(
                  SystemConfig.systemCurrency!.code,
                  SystemConfig.systemCurrency!.symbol,
                )
              : _singlePriceString,
          style: const TextStyle(
            color: Color(0xffE62E04),
            fontSize: 23.0,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          "/${_productDetails!.unit}",
          style: TextStyle(
            color: MyTheme.font_grey,
            fontSize: 13.0,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (_productDetails!.has_discount!)
          Text(
            SystemConfig.systemCurrency != null
                ? _productDetails!.stroked_price!.replaceAll(
                    SystemConfig.systemCurrency!.code!,
                    SystemConfig.systemCurrency!.symbol!,
                  )
                : _productDetails!.stroked_price!,
            style: const TextStyle(
              decoration: TextDecoration.lineThrough,
              color: Color(0xffA8AFB3),
              fontSize: 13.5,
              fontWeight: FontWeight.normal,
            ),
          ),
        if (_productDetails!.has_discount!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xffE62E04),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "${_productDetails!.discount}",
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  AppBar buildAppBar(double statusBarHeight, BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => UsefulElements.safePop(context),
        ),
      ),
      title: SizedBox(
        height: kToolbarHeight + statusBarHeight - (MediaQuery.of(context).viewPadding.top > 40 ? 32.0 : 16.0),
        //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
        child: SizedBox(
          width: 300,
          child: Padding(
            padding: const EdgeInsets.only(top: 22.0),
            child: Text(
              _appbarPriceString!,
              style: TextStyle(fontSize: 16, color: MyTheme.font_grey),
            ),
          ),
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
      actions: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 0.0, horizontal: 0.0),
          child: IconButton(
            icon: Icon(Icons.share_outlined, color: MyTheme.dark_grey),
            onPressed: () {
              onPressShare(context);
            },
          ),
        ),
      ],
    );
  }

  // MODIFIED: This method now checks the stock and displays the appropriate buttons.
  Widget buildBottomAppBar(BuildContext context) {
    final bool isOutOfStock =
        _productDetails != null && _stock != null && _stock! <= 0;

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
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: isOutOfStock
              ? Container(
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.0),
                    color: Colors.grey,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.remove_shopping_cart_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "نفدت الكمية",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Material(
                        color: MyTheme.accent_color,
                        borderRadius: BorderRadius.circular(14.0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14.0),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            onPressAddToCart(context);
                          },
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14.0),
                              boxShadow: [
                                BoxShadow(
                                  color: MyTheme.accent_color.withOpacity(0.3),
                                  blurRadius: 14,
                                  offset: const Offset(0.0, 6.0),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.add_shopping_cart_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    AppLocalizations.of(context)
                                        .add_to_cart_ucf,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Material(
                        color: MyTheme.golden,
                        borderRadius: BorderRadius.circular(14.0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14.0),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            onPressBuyNow(context);
                          },
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14.0),
                              boxShadow: [
                                BoxShadow(
                                  color: MyTheme.golden_shadow,
                                  blurRadius: 14,
                                  offset: const Offset(0.0, 6.0),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.flash_on_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    AppLocalizations.of(context).buy_now_ucf,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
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
      ),
    );
  }

  Widget buildRatingAndWishButtonRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xffFFF4E8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RatingBar(
            itemSize: 14.0,
            ignoreGestures: true,
            initialRating: double.parse(_productDetails!.rating.toString()),
            direction: Axis.horizontal,
            allowHalfRating: false,
            itemCount: 5,
            ratingWidget: RatingWidget(
              full: const Icon(Icons.star_rounded, color: Colors.amber),
              half: const Icon(Icons.star_half_rounded, color: Colors.amber),
              empty: const Icon(
                Icons.star_rounded,
                color: Color.fromRGBO(224, 224, 225, 1),
              ),
            ),
            itemPadding: const EdgeInsets.symmetric(horizontal: 0.5),
            onRatingUpdate: (rating) {
              //print(rating);
            },
          ),
          const SizedBox(width: 5),
          Text(
            "(${_productDetails!.rating_count})",
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildShippingTime() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 14,
            color: MyTheme.font_grey,
          ),
          const SizedBox(width: 5),
          Text(
            "${LangText(context).local.estimate_shipping_time_ucf} ${_productDetails!.estShippingTime} ${LangText(context).local.days_ucf}",
            style: TextStyle(
              color: MyTheme.font_grey,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildBrandRow() {
    return _productDetails!.brand!.id! > 0
        ? InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) {
                    return BrandProducts(slug: _productDetails!.brand!.slug!);
                  },
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    size: 14,
                    color: MyTheme.accent_color,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      _productDetails!.brand!.name!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MyTheme.accent_color,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: MyTheme.accent_color,
                  ),
                ],
              ),
            ),
          )
        : const SizedBox.shrink();
  }

  Widget buildExpandableDescription() {
    final bool isCollapsed = webViewHeight == 130.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: DeviceInfo(context).width,
          height: webViewHeight,
          child: WebViewWidget(controller: controller),
        ),
        const SizedBox(height: 10),
        Material(
          color: MyTheme.mainColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              if (webViewHeight == 130.0) {
                webViewHeight = double.parse(
                  (await controller.runJavaScriptReturningResult(
                    "document.getElementById('scaled-frame').clientHeight",
                  ))
                      .toString(),
                );
                print(webViewHeight);
              } else {
                webViewHeight = 130.0;
              }
              setState(() {});
            },
            child: SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isCollapsed
                        ? LangText(context).local.view_more
                        : LangText(context).local.less,
                    style: const TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isCollapsed
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    color: MyTheme.accent_color,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildTopSellingProductList() {
    if (_topProductInit == false && _topProducts.isEmpty) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: ShimmerHelper().buildBasicShimmer(height: 92.0),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: ShimmerHelper().buildBasicShimmer(height: 92.0),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10.0),
            child: ShimmerHelper().buildBasicShimmer(height: 92.0),
          ),
        ],
      );
    } else if (_topProducts.isNotEmpty) {
      return SingleChildScrollView(
        child: ListView.separated(
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemCount: _topProducts.length,
          scrollDirection: Axis.vertical,
          padding: const EdgeInsets.only(top: 12),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return TopSellingProductsCard(
              id: _topProducts[index].id,
              slug: _topProducts[index].slug,
              image: _topProducts[index].thumbnail_image,
              name: _topProducts[index].name,
              main_price: _topProducts[index].main_price,
              stroked_price: _topProducts[index].stroked_price,
              has_discount: _topProducts[index].has_discount,
            );
          },
        ),
      );
    } else {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 18, color: MyTheme.medium_grey),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                AppLocalizations.of(context)
                    .no_top_selling_products_from_this_seller,
                style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget buildProductsMayLikeList() {
    if (_relatedProductInit == false && _relatedProducts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: ShimmerHelper().buildBasicShimmer(height: 150.0),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ShimmerHelper().buildBasicShimmer(height: 150.0),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ShimmerHelper().buildBasicShimmer(height: 150.0),
            ),
          ],
        ),
      );
    } else if (_relatedProducts.isNotEmpty) {
      return SingleChildScrollView(
        child: SizedBox(
          height: 248,
          child: ListView.separated(
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: _relatedProducts.length,
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              return MiniProductCard(
                id: _relatedProducts[index].id,
                slug: _relatedProducts[index].slug,
                image: _relatedProducts[index].thumbnail_image,
                name: _relatedProducts[index].name,
                main_price: _relatedProducts[index].main_price,
                stroked_price: _relatedProducts[index].stroked_price,
                is_wholesale: _relatedProducts[index].isWholesale,
                discount: _relatedProducts[index].discount,
                has_discount: _relatedProducts[index].has_discount,
              );
            },
          ),
        ),
      );
    } else {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.widgets_outlined, size: 18, color: MyTheme.medium_grey),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                AppLocalizations.of(context).no_related_product,
                style: TextStyle(color: MyTheme.font_grey, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget buildQuantityUpButton() => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            if (_quantity! < _stock!) {
              _quantity = (_quantity!) + 1;
              setState(() {});
              fetchAndSetVariantWiseInfo();
            }
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                Icons.add_rounded,
                size: 18,
                color: MyTheme.dark_font_grey,
              ),
            ),
          ),
        ),
      );

  Widget buildQuantityDownButton() => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            if (_quantity! > 1) {
              _quantity = _quantity! - 1;
              setState(() {});
              fetchAndSetVariantWiseInfo();
            }
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Icon(
                Icons.remove_rounded,
                size: 18,
                color: MyTheme.dark_font_grey,
              ),
            ),
          ),
        ),
      );

  Row buildProductImageSection() {
    if (_productImageList.isEmpty) {
      return Row(
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 40.0,
                    width: 40.0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 40.0,
                    width: 40.0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 40.0,
                    width: 40.0,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: ShimmerHelper().buildBasicShimmer(
                    height: 40.0,
                    width: 40.0,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: ShimmerHelper().buildBasicShimmer(height: 190.0),
            ),
          ),
        ],
      );
    } else {
      return Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(
            height: 250,
            width: 64,
            child: Scrollbar(
              controller: _imageScrollController,
              thumbVisibility: false,
              thickness: 4.0,
              child: Padding(
                padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                child: ListView.builder(
                  itemCount: _productImageList.length,
                  scrollDirection: Axis.vertical,
                  shrinkWrap: true,
                  itemBuilder: (context, index) {
                    int itemIndex = index;
                    return GestureDetector(
                      onTap: () {
                        _currentImage = itemIndex;
                        print(_currentImage);
                        setState(() {});
                      },
                      child: Container(
                        width: 50,
                        height: 50,
                        margin: EdgeInsets.symmetric(
                          vertical: 4.0,
                          horizontal: 2.0,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _currentImage == itemIndex ? MyTheme.accent_color : Color.fromRGBO(112, 112, 112, .3),
                            width: _currentImage == itemIndex ? 2 : 1,
                          ),
                          //shape: BoxShape.rectangle,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child:
                              /*Image.asset(
                                        singleProduct.product_images[index])*/
                              FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: _productImageList[index],
                            fit: BoxFit.contain,
                            imageErrorBuilder: (_, __, ___) => Image.asset(
                              'assets/placeholder.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              openPhotoDialog(context, _productImageList[_currentImage]);
            },
            child: SizedBox(
              height: 250,
              width: MediaQuery.of(context).size.width - 96,
              child: Container(
                child: FadeInImage.assetNetwork(
                  placeholder: 'assets/placeholder_rectangle.png',
                  image: _productImageList[_currentImage],
                  fit: BoxFit.scaleDown,
                  imageErrorBuilder: (_, __, ___) => Image.asset(
                    'assets/placeholder_rectangle.png',
                    fit: BoxFit.scaleDown,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
  }

  Future openPhotoDialog(BuildContext context, path) => showDialog(
        context: context,
        builder: (BuildContext dialogContext) {
          return Dialog(
            child: Stack(
              children: [
                PhotoView(
                  enableRotation: true,
                  heroAttributes: const PhotoViewHeroAttributes(tag: "someTag"),
                  imageProvider: NetworkImage(path),
                  errorBuilder: (_, __, ___) => Center(
                    child: Image.asset(
                      'assets/placeholder_rectangle.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    decoration: ShapeDecoration(
                      color: MyTheme.medium_grey_50,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(25),
                          bottomRight: Radius.circular(25),
                          topRight: Radius.circular(25),
                          topLeft: Radius.circular(25),
                        ),
                      ),
                    ),
                    width: 40,
                    height: 40,
                    child: IconButton(
                      icon: Icon(Icons.clear, color: MyTheme.white),
                      onPressed: () {
                        UsefulElements.safePop(dialogContext);
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

  String makeHtml(String string) {
    final String dir = app_language_rtl.$ == true ? 'rtl' : 'ltr';
    final String align = app_language_rtl.$ == true ? 'right' : 'left';
    return """
<!DOCTYPE html>
<html>

<head>

<meta name="viewport" content="width=device-width, initial-scale=1.0">

    <link rel="stylesheet" href="${AppConfig.RAW_BASE_URL}/public/assets/css/vendors.css">
  <style>
  *, *::before, *::after {
    margin: 0 !important;
    padding: 0 !important;
    box-sizing: border-box !important;
    max-width: 100% !important;
  }
  html, body {
    width: 100% !important;
    overflow-x: hidden !important;
    background-color: #FFFFFF;
    color: #3E4447;
    font-family: -apple-system, BlinkMacSystemFont, sans-serif;
    font-size: 13.5px;
    line-height: 1.6;
  }
  #scaled-frame {
    width: 100% !important;
    direction: $dir;
    text-align: $align;
    padding: 4px 2px !important;
  }
  p, ul, ol {
    margin-bottom: 6px !important;
  }
  table {
    width: 100% !important;
    border-collapse: collapse;
    margin: 4px 0 !important;
  }
  th, td {
    padding: 6px 8px !important;
    border: 1px solid #E4E3E8;
    word-wrap: break-word;
    overflow-wrap: break-word;
  }
  img {
    max-width: 100% !important;
    height: auto !important;
  }
  </style>
</head>

<body id="main_id">
  <div id="scaled-frame">
$string
  </div>
</body>

</html>
""";
  }
}
