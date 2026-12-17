import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/text_styles.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/classified_ads_details_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/classified_ads_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/brand_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/common_webview_screen.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/classified_product_mini_card.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:expandable/expandable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:photo_view/photo_view.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/classified_product_repository.dart';

class ClassifiedAdsDetails extends StatefulWidget {
  final String slug;

  const ClassifiedAdsDetails({super.key, required this.slug});

  @override
  _ClassifiedAdsDetailsState createState() => _ClassifiedAdsDetailsState();
}

class _ClassifiedAdsDetailsState extends State<ClassifiedAdsDetails>
    with TickerProviderStateMixin, SafeSetStateMixin<ClassifiedAdsDetails> {
  bool _showCopied = false;
  Timer? _copyTimer;
  bool showPhone = false;
  int _currentImage = 0;
  final ScrollController _mainScrollController = ScrollController(
    initialScrollOffset: 0.0,
  );

  final ScrollController _variantScrollController = ScrollController();
  final ScrollController _imageScrollController = ScrollController();

  double _scrollPosition = 0.0;

  late AnimationController _ColorAnimationController;

  final CarouselSliderController _carouselController = CarouselSliderController();

  //init values
  ClassifiedProductDetailsResponseDatum? _productDetails;

  final _productImageList = [];

  double opacity = 0;

  final List<ClassifiedAdsMiniData> _relatedProducts = [];
  bool _relatedProductInit = false;

  @override
  void dispose() {
    _copyTimer?.cancel();
    _mainScrollController.dispose();
    _variantScrollController.dispose();
    _imageScrollController.dispose();
    _ColorAnimationController.dispose();
    super.dispose();
  }

  Future<void> fetchAll() async {
    await Future.wait<void>([
      fetchProductDetails(),
      fetchRelatedProducts(),
    ]);
  }

  Future<void> fetchProductDetails() async {
    try {
      var productDetailsResponse = await ClassifiedProductRepository().getClassifiedProductsDetails(widget.slug);
      if (!mounted) return;

      final list = productDetailsResponse.data ?? [];
      if (list.isNotEmpty) {
        _productDetails = list.first;
        _productImageList.clear();
        for (var element in _productDetails?.photos?.data ?? const []) {
          if ((element.url ?? '').isNotEmpty) {
            _productImageList.add(element.url);
          }
        }
      }

      setState(() {});
    } catch (e) {
      debugPrint('Failed to load classified product details: $e');
    }
  }

  Future<void> fetchRelatedProducts() async {
    try {
      var relatedProductResponse = await ClassifiedProductRepository().getClassifiedOtherAds(slug: widget.slug);
      if (!mounted) return;

      _relatedProducts
        ..clear()
        ..addAll(relatedProductResponse.data ?? []);
      _relatedProductInit = true;

      setState(() {});
    } catch (e) {
      debugPrint('Failed to load related classified ads: $e');
      if (mounted) {
        setState(() => _relatedProductInit = true);
      }
    }
  }

  void reset() {
    _currentImage = 0;
    _productImageList.clear();
    _relatedProducts.clear();
    _relatedProductInit = false;
    _productDetails = null;
    setState(() {});
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchAll();
  }

  onCopyTap(StateSetter dialogSetState, BuildContext dialogContext) {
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

  onPressShare(context) {
    return showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, StateSetter setState) {
            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(horizontal: 10),
              contentPadding: EdgeInsets.only(
                top: 36.0,
                left: 36.0,
                right: 36.0,
                bottom: 2.0,
              ),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Btn.minWidthFixHeight(
                          minWidth: 75.0,
                          height: 26.0,
                          color: Color.fromRGBO(253, 253, 253, 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(color: Colors.black, width: 1.0),
                          ),
                          child: Text(
                            AppLocalizations.of(context).copy_product_link_ucf,
                            style: TextStyle(color: MyTheme.medium_grey),
                          ),
                          onPressed: () {
                            onCopyTap(setState, dialogContext);
                            final link = _productDetails?.link ?? '';
                            if (link.isNotEmpty) {
                              Clipboard.setData(ClipboardData(text: link)).then((_) {
                                if (!dialogContext.mounted) return;
                                AppSnackBar.success(
                                  "تم نسخ الرابط",
                                  context: dialogContext,
                                  icon: Icons.link_rounded,
                                  duration: const Duration(seconds: 2),
                                );
                              });
                            }
                          },
                        ),
                      ),
                      _showCopied
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Text(
                                AppLocalizations.of(context).copied_ucf,
                                style: TextStyle(
                                  color: MyTheme.medium_grey,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : Container(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Btn.minWidthFixHeight(
                          minWidth: 75.0,
                          height: 26.0,
                          color: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                            side: BorderSide(color: Colors.black, width: 1.0),
                          ),
                          child: Text(
                            AppLocalizations.of(context).share_options_ucf,
                            style: TextStyle(color: Colors.white),
                          ),
                          onPressed: () {
                            // print("share links ${_productDetails!.link}");
                            Share.share(_productDetails!.link!);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Padding(
                      padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                      child: Btn.minWidthFixHeight(
                        minWidth: 75,
                        height: 30,
                        color: Color.fromRGBO(253, 253, 253, 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                          side: BorderSide(
                            color: MyTheme.font_grey,
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          LangText(context).local.close_all_capital,
                          style: TextStyle(color: MyTheme.font_grey),
                        ),
                        onPressed: () {
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    _ColorAnimationController = AnimationController(
      vsync: this,
      duration: Duration(seconds: 0),
    );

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
      // print("opachity{} $_scrollPosition");

      setState(() {});
    });
    fetchAll();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        extendBody: true,
        backgroundColor: MyTheme.mainColor,
        body: RefreshIndicator(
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
                backgroundColor: Colors.white.withOpacity(opacity),
                pinned: true,
                automaticallyImplyLeading: false,
                title: Row(
                  children: [
                    Builder(
                      builder: (context) => InkWell(
                        onTap: () {
                          UsefulElements.safePop(context);
                        },
                        child: Container(
                          decoration: BoxDecorations.buildCircularButtonDecoration_1(),
                          width: 36,
                          height: 36,
                          child: Center(
                            child: Icon(
                              Icons.arrow_back,
                              color: MyTheme.dark_font_grey,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                    AnimatedOpacity(
                      opacity: _scrollPosition > 350 ? 1 : 0,
                      duration: Duration(milliseconds: 200),
                      child: SizedBox(
                        width: DeviceInfo(context).width! / 1.8,
                        child: Text(
                          "${_productDetails != null ? _productDetails!.name : ''}",
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Spacer(),
                    InkWell(
                      onTap: () {
                        onPressShare(context);
                      },
                      child: Container(
                        decoration: BoxDecorations.buildCircularButtonDecoration_1(),
                        width: 36,
                        height: 36,
                        child: Center(
                          child: Icon(
                            Icons.share_outlined,
                            color: MyTheme.dark_font_grey,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                  ],
                ),
                expandedHeight: 375.0,
                flexibleSpace: FlexibleSpaceBar(
                  background: buildProductSliderImageSection(),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  //padding: EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecorations.buildBoxDecoration_1(),
                  margin: EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 14, left: 14, right: 14),
                        child: _productDetails != null
                            ? Text(
                                _productDetails!.name!,
                                style: TextStyles.smallTitleTexStyle(),
                                maxLines: 2,
                              )
                            : ShimmerHelper().buildBasicShimmer(
                                height: 30.0,
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 14, left: 14, right: 14),
                        child: _productDetails != null
                            ? buildMainPriceRow()
                            : ShimmerHelper().buildBasicShimmer(
                                height: 30.0,
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 14, left: 14, right: 14),
                        child: _productDetails != null
                            ? buildBrandRow()
                            : ShimmerHelper().buildBasicShimmer(
                                height: 50.0,
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 14),
                        child: _productDetails != null
                            ? buildSellerRow(context)
                            : ShimmerHelper().buildBasicShimmer(
                                height: 50.0,
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: 14, left: 10, right: 14),
                        child: _productDetails != null
                            ? buildLocationContainer(context)
                            : ShimmerHelper().buildBasicShimmer(
                                height: 30.0,
                              ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          top: 14,
                          left: 10,
                          right: 14,
                          bottom: 20,
                        ),
                        child: _productDetails != null
                            ? buildContractContainer(context)
                            : ShimmerHelper().buildBasicShimmer(
                                height: 30.0,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      color: MyTheme.white,
                      margin: EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16.0,
                              20.0,
                              16.0,
                              0.0,
                            ),
                            child: Text(
                              AppLocalizations.of(context).description_ucf,
                              style: TextStyle(
                                color: MyTheme.dark_font_grey,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              8.0,
                              0.0,
                              8.0,
                              8.0,
                            ),
                            child: _productDetails != null
                                ? buildExpandableDescription()
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                      vertical: 8.0,
                                    ),
                                    child: ShimmerHelper().buildBasicShimmer(
                                      height: 60.0,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    divider(),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              return CommonWebviewScreen(
                                url: "${AppConfig.RAW_BASE_URL}/mobile-page/seller-policy",
                                page_name: AppLocalizations.of(
                                  context,
                                ).seller_policy_ucf,
                              );
                            },
                          ),
                        );
                      },
                      child: Container(
                        color: MyTheme.white,
                        height: 48,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            18.0,
                            14.0,
                            18.0,
                            14.0,
                          ),
                          child: Row(
                            children: [
                              Text(
                                AppLocalizations.of(context).seller_policy_ucf,
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Spacer(),
                              Image.asset(
                                "assets/arrow.png",
                                height: 11,
                                width: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    divider(),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              return CommonWebviewScreen(
                                url: "${AppConfig.RAW_BASE_URL}/mobile-page/return-policy",
                                page_name: AppLocalizations.of(
                                  context,
                                ).return_policy_ucf,
                              );
                            },
                          ),
                        );
                      },
                      child: Container(
                        color: MyTheme.white,
                        height: 48,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            18.0,
                            14.0,
                            18.0,
                            14.0,
                          ),
                          child: Row(
                            children: [
                              Text(
                                AppLocalizations.of(context).return_policy_ucf,
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Spacer(),
                              Image.asset(
                                "assets/arrow.png",
                                height: 11,
                                width: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    divider(),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              return CommonWebviewScreen(
                                url: "${AppConfig.RAW_BASE_URL}/mobile-page/support-policy",
                                page_name: AppLocalizations.of(
                                  context,
                                ).support_policy_ucf,
                              );
                            },
                          ),
                        );
                      },
                      child: Container(
                        color: MyTheme.white,
                        height: 48,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            18.0,
                            14.0,
                            18.0,
                            14.0,
                          ),
                          child: Row(
                            children: [
                              Text(
                                AppLocalizations.of(
                                  context,
                                ).support_policy_ucf,
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Spacer(),
                              Image.asset(
                                "assets/arrow.png",
                                height: 11,
                                width: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    divider(),
                  ],
                ),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18.0, 24.0, 18.0, 0.0),
                    child: Text(
                      "${AppLocalizations.of(context).other_ads_of_ucf} ${_productDetails != null ? _productDetails!.category! : ""}",
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    height: 240,
                    child: buildProductsMayLikeList(),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildLocationContainer(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const Icon(Icons.location_on_outlined, size: 22, color: MyTheme.accent_color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _productDetails?.location ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: MyTheme.dark_font_grey),
          ),
        ),
      ],
    );
  }

  Widget buildContractContainer(BuildContext context) {
    final phone = (_productDetails?.phone ?? '').trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        const Icon(Icons.phone_outlined, size: 22, color: MyTheme.accent_color),
        const SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: () {
              showPhone = !showPhone;
              setState(() {});
            },
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                showPhone ? (phone.isNotEmpty ? phone : '-') : "01XXXXXXXXX",
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ),
          ),
        ),
        Material(
          elevation: 2,
          color: MyTheme.accent_color,
          borderRadius: BorderRadius.circular(50),
          child: IconButton(
            onPressed: phone.isEmpty
                ? null
                : () async {
                    try {
                      final uri = Uri(scheme: 'tel', path: phone);
                      await launchUrl(uri);
                    } catch (e) {
                      debugPrint('Failed to launch tel URI: $e');
                    }
                  },
            icon: const Icon(Icons.phone_forwarded, color: MyTheme.white),
          ),
        ),
      ],
    );
  }

  Row buildMainPriceRow() {
    return Row(
      children: [
        Text(
          _productDetails!.unitPrice!,
          style: TextStyle(
            color: MyTheme.accent_color,
            fontSize: 16.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget buildSellerRow(BuildContext context) {
    //print("sl:" +  _productDetails.shop_logo);
    return Container(
      color: MyTheme.light_grey,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: MediaQuery.of(context).size.width * (.5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).seller_ucf,
                  style: TextStyle(color: Color.fromRGBO(153, 153, 153, 1)),
                ),
                Text(
                  _productDetails!.addedBy!,
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTotalPriceRow() {
    return Container(
      height: 40,
      color: MyTheme.amber,
      padding: EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          Container(
            child: Padding(
              padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
              child: SizedBox(
                width: 75,
                child: Text(
                  AppLocalizations.of(context).total_price_ucf,
                  style: TextStyle(
                    color: Color.fromRGBO(153, 153, 153, 1),
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5.0),
            child: Text(
              _productDetails!.unitPrice!,
              style: TextStyle(
                color: MyTheme.accent_color,
                fontSize: 16.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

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

  buildBrandRow() {
    return (_productDetails?.brand?.id ?? 0) > 0
        ? InkWell(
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
            child: Row(
              children: [
                Padding(
                  padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
                  child: SizedBox(
                    width: 75,
                    child: Text(
                      AppLocalizations.of(context).brand_ucf,
                      style: TextStyle(
                        color: Color.fromRGBO(153, 153, 153, 1),
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Text(
                    _productDetails!.brand!.name!,
                    style: TextStyle(
                      color: MyTheme.font_grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          )
        : Container();
  }

  ExpandableNotifier buildExpandableDescription() {
    return ExpandableNotifier(
      child: ScrollOnExpand(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expandable(
              collapsed: SizedBox(
                height: 50,
                child: Html(data: _productDetails!.description),
              ),
              expanded: Container(
                child: Html(data: _productDetails!.description),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Builder(
                  builder: (context) {
                    var controller = ExpandableController.of(context)!;
                    return Btn.basic(
                      child: Text(
                        !controller.expanded ? AppLocalizations.of(context).view_more : AppLocalizations.of(context).show_less_ucf,
                        style: TextStyle(
                          color: MyTheme.font_grey,
                          fontSize: 11,
                        ),
                      ),
                      onPressed: () {
                        controller.toggle();
                      },
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProductsMayLikeList() {
    if (_relatedProductInit == false && _relatedProducts.isEmpty) {
      return Row(
        children: [
          Padding(
            padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
            child: ShimmerHelper().buildBasicShimmer(
              height: 120.0,
              width: (MediaQuery.of(context).size.width - 32) / 3,
            ),
          ),
          Padding(
            padding: app_language_rtl.$! ? EdgeInsets.only(left: 8.0) : EdgeInsets.only(right: 8.0),
            child: ShimmerHelper().buildBasicShimmer(
              height: 120.0,
              width: (MediaQuery.of(context).size.width - 32) / 3,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 0.0),
            child: ShimmerHelper().buildBasicShimmer(
              height: 120.0,
              width: (MediaQuery.of(context).size.width - 32) / 3,
            ),
          ),
        ],
      );
    } else if (_relatedProductInit && _relatedProducts.isNotEmpty) {
      return SizedBox(
        height: 248,
        child: ListView.separated(
          separatorBuilder: (context, index) => SizedBox(width: 16),
          padding: const EdgeInsets.all(16),
          itemCount: _relatedProducts.length,
          scrollDirection: Axis.horizontal,
          itemBuilder: (context, index) {
            return ClassifiedMiniProductCard(
              id: _relatedProducts[index].id,
              slug: _relatedProducts[index].slug ?? '',
              image: _relatedProducts[index].thumbnailImage,
              name: _relatedProducts[index].name,
              unit_price: _relatedProducts[index].unitPrice,
              condition: _relatedProducts[index].condition,
            );
          },
        ),
      );
    } else {
      return SizedBox(
        height: 100,
        child: Center(
          child: Text(
            AppLocalizations.of(context).no_related_product,
            style: TextStyle(color: MyTheme.font_grey),
          ),
        ),
      );
    }
  }

  openPhotoDialog(BuildContext context, path) => showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            child: Container(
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
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  buildProductImageSection() {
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

              // isAlwaysShown: false,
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

  Widget buildProductSliderImageSection() {
    if (_productImageList.isEmpty) {
      return ShimmerHelper().buildBasicShimmer(height: 190.0);
    } else {
      return CarouselSlider(
        carouselController: _carouselController,
        options: CarouselOptions(
          aspectRatio: 355 / 375,
          viewportFraction: 1,
          initialPage: 0,
          autoPlay: true,
          autoPlayInterval: Duration(seconds: 5),
          autoPlayAnimationDuration: Duration(milliseconds: 1000),
          autoPlayCurve: Curves.easeInExpo,
          enlargeCenterPage: false,
          scrollDirection: Axis.horizontal,
          onPageChanged: (index, reason) {
            print(index);
            setState(() {
              _currentImage = index;
            });
          },
        ),
        items: _productImageList.map((i) {
          return Builder(
            builder: (BuildContext context) {
              return Container(
                child: Stack(
                  children: <Widget>[
                    InkWell(
                      onTap: () {
                        openPhotoDialog(
                          context,
                          _productImageList[_currentImage],
                        );
                      },
                      child: SizedBox(
                        height: double.infinity,
                        width: double.infinity,
                        child: FadeInImage.assetNetwork(
                          placeholder: 'assets/placeholder_rectangle.png',
                          image: i,
                          fit: BoxFit.fitHeight,
                          imageErrorBuilder: (_, __, ___) => Image.asset(
                            'assets/placeholder_rectangle.png',
                            fit: BoxFit.fitHeight,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _productImageList.length,
                          (index) => Container(
                            width: 7.0,
                            height: 7.0,
                            margin: EdgeInsets.symmetric(
                              vertical: 10.0,
                              horizontal: 4.0,
                            ),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _currentImage == index ? MyTheme.font_grey : Colors.grey.withOpacity(0.2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        }).toList(),
      );
    }
  }

  Widget divider() {
    return Container(color: MyTheme.light_grey, height: 5);
  }
}
