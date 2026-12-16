// // ignore_for_file: dead_code

// import 'dart:async';

// import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
// import 'package:active_ecommerce_cms_demo_app/presenter/unRead_notification_counter.dart';
// import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/address.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/blog_list_screen.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_ads.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/my_classified_ads.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/coupon/coupons.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/digital_product/digital_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/filter.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/product/last_view_product.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/product/top_selling_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/refund_request.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/wholesales_screen.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/wishlist/widgets/page_animation.dart';
// import 'package:badges/badges.dart' as badges;
// import 'package:flutter/material.dart';
// import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
// import 'package:go_router/go_router.dart';
// import 'package:one_context/one_context.dart';
// import 'package:provider/provider.dart';
// import 'package:route_transitions/route_transitions.dart';

// import '../custom/btn.dart';
// import '../repositories/auth_repository.dart';
// import 'auction/auction_bidded_products.dart';
// import 'auction/auction_purchase_history.dart';
// import 'change_language.dart';
// import 'chat/messenger_list.dart';
// import 'club_point.dart';
// import 'currency_change.dart';
// import 'digital_product/purchased_digital_produts.dart';

// import 'followed_sellers.dart';
// import 'notification/notification_list.dart';
// import 'orders/order_list.dart';
// import 'profile_edit.dart';
// import 'uploads/upload_file.dart';
// import 'wallet.dart';
// import 'wishlist/wishlist.dart';

// class Profile extends StatefulWidget {
//   Profile({Key? key, this.show_back_button = false}) : super(key: key);

//   bool show_back_button;

//   @override
//   _ProfileState createState() => _ProfileState();
// }

// class _ProfileState extends State<Profile> {
//   ScrollController _mainScrollController = ScrollController();
//   final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();

//   bool _auctionExpand = false;
//   int? _cartCounter = 0;
//   String _cartCounterString = "00";
//   int? _wishlistCounter = 0;
//   String _wishlistCounterString = "00";
//   int? _orderCounter = 0;
//   String _orderCounterString = "00";
//   late BuildContext loadingcontext;

//   @override
//   void initState() {
//     // TODO: implement initState
//     super.initState();

//     if (is_logged_in.$ == true) {
//       fetchAll();
//     }
//   }

//   void dispose() {
//     _mainScrollController.dispose();
//     super.dispose();
//   }

//   Future<void> _onPageRefresh() async {
//     reset();
//     fetchAll();
//   }

//   onPopped(value) async {
//     reset();
//     fetchAll();
//   }

//   fetchAll() {
//     fetchCounters();
//     getNotificationCount();
//   }

//   getNotificationCount() async {
//     Provider.of<UnReadNotificationCounter>(context, listen: false).getCount();
//   }

//   fetchCounters() async {
//     var profileCountersResponse =
//         await ProfileRepository().getProfileCountersResponse();

//     _cartCounter = profileCountersResponse.cart_item_count;
//     _wishlistCounter = profileCountersResponse.wishlist_item_count;
//     _orderCounter = profileCountersResponse.order_count;

//     _cartCounterString = counterText(
//       _cartCounter.toString(),
//       default_length: 2,
//     );
//     _wishlistCounterString = counterText(
//       _wishlistCounter.toString(),
//       default_length: 2,
//     );
//     _orderCounterString = counterText(
//       _orderCounter.toString(),
//       default_length: 2,
//     );

//     setState(() {});
//   }

//   deleteAccountReq() async {
//     loading();
//     var response = await AuthRepository().getAccountDeleteResponse();

//     if (response.result) {
//       AuthHelper().clearUserData();
//       Navigator.pop(loadingcontext);
//       context.go("/");
//     }
//     ToastComponent.showDialog(response.message);
//   }

//   String counterText(String txt, {default_length = 3}) {
//     var blank_zeros = default_length == 3 ? "000" : "00";
//     var leading_zeros = "";
//     if (default_length == 3 && txt.length == 1) {
//       leading_zeros = "00";
//     } else if (default_length == 3 && txt.length == 2) {
//       leading_zeros = "0";
//     } else if (default_length == 2 && txt.length == 1) {
//       leading_zeros = "0";
//     }

//     var newtxt = (txt == "" || txt == null.toString()) ? blank_zeros : txt;

//     // print(txt + " " + default_length.toString());
//     // print(newtxt);

//     if (default_length > txt.length) {
//       newtxt = leading_zeros + newtxt;
//     }
//     //print(newtxt);

//     return newtxt;
//   }

//   reset() {
//     _cartCounter = 0;
//     _cartCounterString = "00";
//     _wishlistCounter = 0;
//     _wishlistCounterString = "00";
//     _orderCounter = 0;
//     _orderCounterString = "00";
//     setState(() {});
//   }

//   List<int> listItem = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

//   onTapLogout(BuildContext context) async {
//     AuthHelper().clearUserData();
//     context.go("/");
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Directionality(
//       textDirection:
//           app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
//       child: buildView(context),
//     );
//   }

//   Widget buildView(context) {
//     return Container(
//       color: Colors.white,
//       height: DeviceInfo(context).height,
//       child: Stack(
//         children: [
//           Container(
//             height: DeviceInfo(context).height! / 1.6,
//             width: DeviceInfo(context).width,
//             color: MyTheme.accent_color,
//             alignment: Alignment.topRight,
//             child: Image.asset("assets/background_1.png"),
//           ),
//           Scaffold(
//             backgroundColor: Colors.transparent,
//             appBar: buildCustomAppBar(context),
//             body: buildBody(),
//           ),
//         ],
//       ),
//     );
//   }

//   RefreshIndicator buildBody() {
//     return RefreshIndicator(
//       color: MyTheme.accent_color,
//       backgroundColor: Colors.red,
//       onRefresh: _onPageRefresh,
//       displacement: 10,
//       child: buildBodyChildren(),
//     );
//   }

//   CustomScrollView buildBodyChildren() {
//     return CustomScrollView(
//       controller: _mainScrollController,
//       physics: const BouncingScrollPhysics(
//         parent: AlwaysScrollableScrollPhysics(),
//       ),
//       slivers: [
//         SliverList(
//           delegate: SliverChildListDelegate([
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildCountersRow(),
//             ),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildHorizontalSettings(),
//             ),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildSettingAndAddonsHorizontalMenu(),
//             ),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildBottomVerticalCardList(),
//             ),
//           ]),
//         ),
//       ],
//     );
//   }

//   PreferredSize buildCustomAppBar(context) {
//     return PreferredSize(
//       preferredSize: Size(DeviceInfo(context).width!, 80),
//       child: Container(
//         // color: Colors.green,
//         child: SafeArea(
//           child: Column(
//             children: [
//               Align(
//                 alignment: Alignment.topRight,
//                 child: Container(
//                   margin: EdgeInsets.only(right: 18),
//                   height: 30,
//                   child: InkWell(
//                     onTap: () {
//                       Navigator.pop(context);
//                     },
//                     child: Icon(Icons.close, color: MyTheme.white, size: 20),
//                   ),
//                 ),
//               ),

//               // Container(
//               //   margin: EdgeInsets.symmetric(vertical: 8),
//               //   width: DeviceInfo(context).width,height: 1,color: MyTheme.medium_grey_50,),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 18.0),
//                 child: buildAppbarSection(),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget buildBottomVerticalCardList() {
//     return Container(
//       margin: EdgeInsets.only(bottom: 120, top: 14),
//       padding: EdgeInsets.symmetric(horizontal: 22, vertical: 20),
//       decoration: BoxDecorations.buildBoxDecoration_1(),
//       child: Column(
//         children: [
//           if (false)
//             // ignore: dead_code
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/coupon.png",
//                   LangText(context).local.coupons_ucf,
//                   onPressed: () {},
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//                 buildBottomVerticalCardListItem(
//                   "assets/favoriteseller.png",
//                   LangText(context).local.favorite_seller_ucf,
//                   onPressed: () {},
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               buildBottomVerticalCardListItem(
//                 "assets/products.png",
//                 LangText(context).local.top_selling_products_ucf,
//                 onPressed: () {
//                   AIZRoute.push(context, TopSellingProducts());
//                 },
//               ),
//               Divider(thickness: 1, color: MyTheme.light_grey),
//             ],
//           ),
//           if (whole_sale_addon_installed.$)
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/wholesale.png",
//                   'Wholesale',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => WholesalesScreen(),
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               buildBottomVerticalCardListItem(
//                 "assets/blog.png",
//                 'Blog List',
//                 onPressed: () {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(builder: (context) => BlogListScreen()),
//                   );
//                 },
//               ),
//               Divider(thickness: 1, color: MyTheme.light_grey),
//             ],
//           ),

//           buildBottomVerticalCardListItem(
//             "assets/download.png",
//             LangText(context).local.all_digital_products_ucf,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return DigitalProducts();
//                   },
//                 ),
//               );
//             },
//           ),
//           Divider(thickness: 1, color: MyTheme.light_grey),

//           buildBottomVerticalCardListItem(
//             "assets/coupon.png",
//             LangText(context).local.coupons_ucf,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return Coupons();
//                   },
//                 ),
//               );
//             },
//           ),
//           Divider(thickness: 1, color: MyTheme.light_grey),

//           // this is addon
//           if (false)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/auction.png",
//                   LangText(context).local.on_auction_products_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return AuctionProducts();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (classified_product_status.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/my_clissified.png",
//                   'My Classified Ads',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return MyClassifiedAds();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           /////
//           if (classified_product_status.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/classified_product.png",
//                   'All Classified Ads',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return ClassifiedAds();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           if (last_viewed_product_status.$ && is_logged_in.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/last_view_product.png",
//                   LangText(context).local.last_view_product_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return LastViewProduct();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           // this is addon auction product
//           if (false)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/auction.png",
//                   LangText(context).local.on_auction_products_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return AuctionProducts();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (auction_addon_installed.$)
//             Column(
//               children: [
//                 Container(
//                   height:
//                       _auctionExpand
//                           ? is_logged_in.$
//                               ? 140
//                               : 77
//                           : 40,
//                   alignment: Alignment.topCenter,
//                   padding: const EdgeInsets.only(top: 10.0),
//                   child: InkWell(
//                     onTap: () {
//                       _auctionExpand = !_auctionExpand;
//                       setState(() {});
//                     },
//                     child: Column(
//                       children: [
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Row(
//                               children: [
//                                 Padding(
//                                   padding: const EdgeInsets.only(right: 24.0),
//                                   child: Image.asset(
//                                     "assets/auction.png",
//                                     height: 16,
//                                     width: 16,
//                                     color: MyTheme.dark_font_grey,
//                                   ),
//                                 ),
//                                 Text(
//                                   LangText(context).local.auction_ucf,
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: MyTheme.dark_font_grey,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             Icon(
//                               _auctionExpand
//                                   ? Icons.keyboard_arrow_down
//                                   : Icons.navigate_next_rounded,
//                               size: 20,
//                               color: MyTheme.dark_font_grey,
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 10),
//                         Visibility(
//                           visible: _auctionExpand,
//                           child: Container(
//                             padding: const EdgeInsets.only(left: 40),
//                             width: double.infinity,
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 GestureDetector(
//                                   onTap:
//                                       () => OneContext().push(
//                                         MaterialPageRoute(
//                                           builder: (_) => AuctionProducts(),
//                                         ),
//                                       ),
//                                   child: Row(
//                                     children: [
//                                       Text(
//                                         '-',
//                                         style: TextStyle(
//                                           color: MyTheme.dark_font_grey,
//                                         ),
//                                       ),
//                                       Text(
//                                         " ${LangText(context).local.on_auction_products_ucf}",
//                                         style: TextStyle(
//                                           fontSize: 12,
//                                           color: MyTheme.dark_font_grey,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                                 const SizedBox(height: 20),
//                                 if (is_logged_in.$)
//                                   Column(
//                                     children: [
//                                       GestureDetector(
//                                         onTap:
//                                             () => OneContext().push(
//                                               MaterialPageRoute(
//                                                 builder:
//                                                     (_) =>
//                                                         AuctionBiddedProducts(),
//                                               ),
//                                             ),
//                                         child: Row(
//                                           children: [
//                                             Text(
//                                               '-',
//                                               style: TextStyle(
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                             Text(
//                                               " ${LangText(context).local.bidded_products_ucf}",
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                       const SizedBox(height: 20),
//                                       GestureDetector(
//                                         onTap:
//                                             () => OneContext().push(
//                                               MaterialPageRoute(
//                                                 builder:
//                                                     (_) =>
//                                                         AuctionPurchaseHistory(),
//                                               ),
//                                             ),
//                                         child: Row(
//                                           children: [
//                                             Text(
//                                               '-',
//                                               style: TextStyle(
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                             Text(
//                                               " ${LangText(context).local.purchase_history_ucf}",
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (vendor_system.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/shop.png",
//                   LangText(context).local.browse_all_sellers_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return Filter(selected_filter: "sellers");
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           if (is_logged_in.$ && (vendor_system.$))
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/follow_seller.png",
//                   LangText(context).local.followed_sellers_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return FollowedSellers();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           if (is_logged_in.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/delete.png",
//                   LangText(context).local.delete_my_account,
//                   onPressed: () {
//                     deleteWarningDialog();
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),

//           // if (false)
//           //   buildBottomVerticalCardListItem(
//           //       "assets/blog.png", LangText(context).local.blogs_ucf,
//           //       onPressed: () {
//           //     Navigator.push(context,
//           //         MaterialPageRoute(builder: (context) => BlogListScreen()));
//           //   }),
//         ],
//       ),
//     );
//   }

//   Container buildBottomVerticalCardListItem(
//     String img,
//     String label, {
//     Function()? onPressed,
//     bool isDisable = false,
//   }) {
//     return Container(
//       height: 40,
//       child: TextButton(
//         onPressed: onPressed,
//         style: TextButton.styleFrom(
//           splashFactory: NoSplash.splashFactory,
//           alignment: Alignment.center,
//           padding: EdgeInsets.zero,
//         ),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             Padding(
//               padding: const EdgeInsets.only(right: 24.0),
//               child: Image.asset(
//                 img,
//                 height: 16,
//                 width: 16,
//                 color: isDisable ? MyTheme.grey_153 : MyTheme.dark_font_grey,
//               ),
//             ),
//             Text(
//               label,
//               style: TextStyle(
//                 fontSize: 12,
//                 color: isDisable ? MyTheme.grey_153 : MyTheme.dark_font_grey,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // This section show after counter section
//   // change Language, Edit Profile and Address section
//   Widget buildHorizontalSettings() {
//     return Container(
//       margin: EdgeInsets.only(top: 20),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           buildHorizontalSettingItem(
//             true,
//             "assets/language.png",
//             AppLocalizations.of(context).language_ucf,
//             () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return ChangeLanguage();
//                   },
//                 ),
//               );
//             },
//           ),
//           InkWell(
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return CurrencyChange();
//                   },
//                 ),
//               );
//             },
//             child: Column(
//               children: [
//                 Image.asset(
//                   "assets/currency.png",
//                   height: 16,
//                   width: 16,
//                   color: MyTheme.white,
//                 ),
//                 SizedBox(height: 5),
//                 Text(
//                   AppLocalizations.of(context).currency_ucf,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 10,
//                     color: MyTheme.white,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           buildHorizontalSettingItem(
//             is_logged_in.$,
//             "assets/edit.png",
//             AppLocalizations.of(context).edit_profile_ucf,
//             is_logged_in.$
//                 ? () {
//                   AIZRoute.push(context, ProfileEdit()).then((value) {
//                     //onPopped(value);
//                   });
//                 }
//                 : () => showLoginWarning(),
//           ),
//           buildHorizontalSettingItem(
//             is_logged_in.$,
//             "assets/location.png",
//             AppLocalizations.of(context).address_ucf,
//             is_logged_in.$
//                 ? () {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                       builder: (context) {
//                         return Address();
//                       },
//                     ),
//                   );
//                 }
//                 : () => showLoginWarning(),
//           ),
//         ],
//       ),
//     );
//   }

//   InkWell buildHorizontalSettingItem(
//     bool isLogin,
//     String img,
//     String text,
//     Function() onTap,
//   ) {
//     return InkWell(
//       onTap: onTap,
//       child: Column(
//         children: [
//           Image.asset(
//             img,
//             height: 16,
//             width: 16,
//             color: isLogin ? MyTheme.white : MyTheme.blue_grey,
//           ),
//           SizedBox(height: 5),
//           Text(
//             text,
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 10,
//               color: isLogin ? MyTheme.white : MyTheme.blue_grey,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   showLoginWarning() {
//     return ToastComponent.showDialog(
//       AppLocalizations.of(context).you_need_to_log_in,
//     );
//   }

//   deleteWarningDialog() {
//     return showDialog(
//       context: context,
//       builder:
//           (context) => AlertDialog(
//             title: Text(
//               LangText(context).local.delete_account_warning_title,
//               style: TextStyle(fontSize: 15, color: MyTheme.dark_font_grey),
//             ),
//             content: Text(
//               LangText(context).local.delete_account_warning_description,
//               style: TextStyle(fontSize: 13, color: MyTheme.dark_font_grey),
//             ),
//             actions: [
//               TextButton(
//                 onPressed: () {
//                   pop(context);
//                 },
//                 child: Text(LangText(context).local.no_ucf),
//               ),
//               TextButton(
//                 onPressed: () {
//                   pop(context);
//                   deleteAccountReq();
//                 },
//                 child: Text(LangText(context).local.yes_ucf),
//               ),
//             ],
//           ),
//     );
//   }

//   Widget buildSettingAndAddonsHorizontalMenu() {
//     return Container(
//       padding: EdgeInsets.symmetric(vertical: 2, horizontal: 25),
//       margin: EdgeInsets.only(top: 14),
//       width: DeviceInfo(context).width,
//       height: 208,
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(6),
//       ),
//       child: GridView(
//         scrollDirection: Axis.horizontal,
//         physics: const PageScrollPhysics(),
//         gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//           mainAxisSpacing: 50.0,
//           crossAxisSpacing: 0.0,
//           crossAxisCount: 3,
//         ),
//         shrinkWrap: true,
//         cacheExtent: 5.0,
//         children: [
//           if (wallet_system_status.$)
//             Container(
//               child: buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/wallet.png",
//                 AppLocalizations.of(context).my_wallet_ucf,
//                 () {
//                   Navigator.push(context, PageAnimation.fadeRoute(Wallet()));
//                 },
//               ),
//             ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/orders.png",
//             AppLocalizations.of(context).orders_ucf,
//             is_logged_in.$
//                 ? () {
//                   Navigator.push(context, PageAnimation.fadeRoute(OrderList()));
//                 }
//                 : () => null,
//           ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/heart.png",
//             AppLocalizations.of(context).my_wishlist_ucf,
//             is_logged_in.$
//                 ? () {
//                   Navigator.push(context, PageAnimation.fadeRoute(Wishlist()));
//                 }
//                 : () => null,
//           ),
//           if (club_point_addon_installed.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/points.png",
//               AppLocalizations.of(context).club_point_ucf,
//               is_logged_in.$
//                   ? () {
//                     Navigator.push(
//                       context,
//                       PageAnimation.fadeRoute(Clubpoint()),
//                     );
//                   }
//                   : () => null,
//             ),
//           Container(
//             child: badges.Badge(
//               position: badges.BadgePosition.topEnd(top: 8, end: 20),
//               badgeStyle: badges.BadgeStyle(
//                 shape: badges.BadgeShape.circle,
//                 badgeColor: MyTheme.accent_color,
//                 borderRadius: BorderRadius.circular(10),
//                 padding: EdgeInsets.all(5),
//               ),
//               badgeContent: Consumer<UnReadNotificationCounter>(
//                 builder: (context, notification, child) {
//                   return Text(
//                     "${notification.unReadNotificationCounter}",
//                     style: TextStyle(fontSize: 10, color: Colors.white),
//                   );
//                 },
//               ),
//               child: buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/notification.png",
//                 "Notifications",
//                 is_logged_in.$
//                     ? () {
//                       Navigator.push(
//                         context,
//                         PageAnimation.fadeRoute(NotificationList()),
//                       ).then((value) {
//                         onPopped(value);
//                       });
//                     }
//                     : () => null,
//               ),
//             ),
//           ),
//           if (refund_addon_installed.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/refund.png",
//               AppLocalizations.of(context).refund_requests_ucf,
//               is_logged_in.$
//                   ? () {
//                     Navigator.push(
//                       context,
//                       PageAnimation.fadeRoute(RefundRequest()),
//                     );
//                   }
//                   : () => null,
//             ),
//           if (conversation_system_status.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/messages.png",
//               AppLocalizations.of(context).messages_ucf,
//               is_logged_in.$
//                   ? () {
//                     Navigator.push(
//                       context,
//                       PageAnimation.fadeRoute(MessengerList()),
//                     );
//                   }
//                   : () => null,
//             ),
//           // if (auction_addon_installed.$)
//           if (false)
//             if (classified_product_status.$)
//               buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/classified_product.png",
//                 AppLocalizations.of(context).classified_products,
//                 is_logged_in.$
//                     ? () {
//                       Navigator.push(
//                         context,
//                         PageAnimation.fadeRoute(MyClassifiedAds()),
//                       );
//                     }
//                     : () => null,
//               ),

//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/download.png",
//             AppLocalizations.of(context).downloads_ucf,
//             is_logged_in.$
//                 ? () {
//                   Navigator.push(
//                     context,
//                     PageAnimation.fadeRoute(PurchasedDigitalProducts()),
//                   );
//                 }
//                 : () => null,
//           ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/upload.png",
//             "Upload file",
//             is_logged_in.$
//                 ? () {
//                   Navigator.push(
//                     context,
//                     PageAnimation.fadeRoute(UploadFile()),
//                   );
//                 }
//                 : () => null,
//           ),
//           // notification and badge contents
//         ],
//       ),
//     );
//   }

//   Container buildSettingAndAddonsHorizontalMenuItem(
//     String img,
//     String text,
//     Function() onTap,
//   ) {
//     return Container(
//       alignment: Alignment.center,
//       //color: Colors.red,
//       // width: DeviceInfo(context).width / 4,
//       child: InkWell(
//         onTap:
//             is_logged_in.$
//                 ? onTap
//                 : () {
//                   showLoginWarning();
//                 },
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Image.asset(
//               img,
//               width: 16,
//               height: 16,
//               color:
//                   is_logged_in.$
//                       ? MyTheme.dark_font_grey
//                       : MyTheme.medium_grey_50,
//             ),
//             SizedBox(height: 10),
//             Text(
//               text,
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               style: TextStyle(
//                 color:
//                     is_logged_in.$
//                         ? MyTheme.dark_font_grey
//                         : MyTheme.medium_grey_50,
//                 fontSize: 11.5,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget buildCountersRow() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         buildCountersRowItem(
//           _cartCounterString,
//           AppLocalizations.of(context).in_your_cart_all_lower,
//         ),
//         buildCountersRowItem(
//           _wishlistCounterString,
//           AppLocalizations.of(context).in_your_wishlist_all_lower,
//         ),
//         buildCountersRowItem(
//           _orderCounterString,
//           AppLocalizations.of(context).your_ordered_all_lower,
//         ),
//       ],
//     );
//   }

//   Widget buildCountersRowItem(String counter, String title) {
//     return Container(
//       margin: EdgeInsets.only(top: 20),
//       padding: EdgeInsets.symmetric(vertical: 14),
//       width: DeviceInfo(context).width! / 3.5,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(6),
//         color: MyTheme.white,
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             counter,
//             maxLines: 2,
//             style: TextStyle(
//               fontSize: 18,
//               color: MyTheme.dark_font_grey,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           SizedBox(height: 5),
//           Text(title, maxLines: 2, style: TextStyle(color: Color(0xff3E4447))),
//         ],
//       ),
//     );
//   }

//   Widget buildAppbarSection() {
//     return Container(
//       // color: Colors.amber,
//       alignment: Alignment.center,
//       height: 48,
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.center,
//         children: [
//           /* Container(
//             child: InkWell(
//               //padding: EdgeInsets.zero,
//               onTap: (){
//               Navigator.pop(context);
//             } ,child:Icon(Icons.arrow_back,size: 25,color: MyTheme.white,), ),
//           ),*/
//           // SizedBox(width: 10,),
//           Padding(
//             padding: const EdgeInsets.only(right: 14.0),
//             child: Container(
//               width: 48,
//               height: 48,
//               decoration: BoxDecoration(
//                 color: Colors.green,
//                 borderRadius: BorderRadius.circular(100),
//                 border: Border.all(color: MyTheme.white, width: 1),
//                 //shape: BoxShape.rectangle,
//               ),
//               child:
//                   is_logged_in.$
//                       ? ClipRRect(
//                         clipBehavior: Clip.hardEdge,
//                         borderRadius: BorderRadius.all(Radius.circular(100.0)),
//                         child: FadeInImage.assetNetwork(
//                           placeholder: 'assets/placeholder.png',
//                           image: "${avatar_original.$}",
//                           fit: BoxFit.fill,
//                         ),
//                       )
//                       : Image.asset(
//                         'assets/profile_placeholder.png',
//                         height: 48,
//                         width: 48,
//                         fit: BoxFit.fitHeight,
//                       ),
//             ),
//           ),
//           buildUserInfo(),
//           Spacer(),
//           Container(
//             width: 70,
//             height: 26,
//             child: Btn.basic(
//               padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
//               // 	rgb(50,205,50)
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(6),
//                 side: BorderSide(color: MyTheme.white),
//               ),
//               child: Text(
//                 is_logged_in.$
//                     ? AppLocalizations.of(context).logout_ucf
//                     : LangText(context).local.login_ucf,
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: 10,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               onPressed: () {
//                 if (is_logged_in.$)
//                   onTapLogout(context);
//                 else
//                   context.push("/users/login");
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget buildUserInfo() {
//     return is_logged_in.$
//         ? Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Text(
//               "${user_name.$}",
//               style: TextStyle(
//                 fontSize: 14,
//                 color: MyTheme.white,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//             Padding(
//               padding: const EdgeInsets.only(top: 4.0),
//               child: Text(
//                 //if user email is not available then check user phone if user phone is not available use empty string
//                 "${user_email.$ != ""
//                     ? user_email.$
//                     : user_phone.$ != ""
//                     ? user_phone.$
//                     : ''}",
//                 style: TextStyle(color: MyTheme.light_grey),
//               ),
//             ),
//           ],
//         )
//         : Text(
//           LangText(context).local.login_or_reg,
//           style: TextStyle(
//             fontSize: 14,
//             color: MyTheme.white,
//             fontWeight: FontWeight.bold,
//           ),
//         );
//   }

//   loading() {
//     showDialog(
//       context: context,
//       builder: (context) {
//         loadingcontext = context;
//         return AlertDialog(
//           content: Row(
//             children: [
//               CircularProgressIndicator(),
//               SizedBox(width: 10),
//               Text("${AppLocalizations.of(context).please_wait_ucf}"),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }
// ignore_for_file: dead_code
//
// import 'dart:async';
//
// import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/device_info.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
// import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
// import 'package:active_ecommerce_cms_demo_app/presenter/unRead_notification_counter.dart';
// import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/address.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/blog_list_screen.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_ads.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/my_classified_ads.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/coupon/coupons.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/digital_product/digital_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/filter.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/product/last_view_product.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/product/top_selling_products.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/refund_request.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/settings.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/wholesales_screen.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/wishlist/widgets/page_animation.dart';
// import 'package:badges/badges.dart' as badges;
// import 'package:flutter/material.dart';
//
// import 'package:go_router/go_router.dart';
// import 'package:one_context/one_context.dart';
// import 'package:provider/provider.dart';
// import 'package:route_transitions/route_transitions.dart';
//
// import '../repositories/auth_repository.dart';
// import 'auction/auction_bidded_products.dart';
// import 'auction/auction_purchase_history.dart';
// import 'change_language.dart';
// import 'chat/messenger_list.dart';
// import 'club_point.dart';
// import 'currency_change.dart';
// import 'digital_product/purchased_digital_produts.dart';
//
// import 'followed_sellers.dart';
// import 'notification/notification_list.dart';
// import 'orders/order_list.dart';
// import 'profile_edit.dart';
// import 'uploads/upload_file.dart';
// import 'wallet.dart';
// import 'wishlist/wishlist.dart';
//
// class Profile extends StatefulWidget {
//   Profile({super.key, this.show_back_button = false});
//
//   bool show_back_button;
//
//   @override
//   _ProfileState createState() => _ProfileState();
// }
//
// class _ProfileState extends State<Profile> {
//   final ScrollController _mainScrollController = ScrollController();
//   final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
//
//   bool _auctionExpand = false;
//   int? _cartCounter = 0;
//   String _cartCounterString = "00";
//   int? _wishlistCounter = 0;
//   String _wishlistCounterString = "00";
//   int? _orderCounter = 0;
//   String _orderCounterString = "00";
//   late BuildContext loadingcontext;
//
//   @override
//   void initState() {
//     // TODO: implement initState
//     super.initState();
//
//     if (is_logged_in.$ == true) {
//       fetchAll();
//     }
//   }
//
//   @override
//   void dispose() {
//     _mainScrollController.dispose();
//     super.dispose();
//   }
//
//   Future<bool> _showPermissionDialog(BuildContext context, String purpose) async {
//     bool? userAgreed = await showDialog<bool>(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext dialogContext) => AlertDialog(
//         backgroundColor: Colors.white,
//         title: const Text("Permission Required"),
//         content: Text(
//           purpose,
//           textAlign: TextAlign.center,
//         ),
//         actions: <Widget>[
//           TextButton(
//             onPressed: () => Navigator.of(dialogContext).pop(false),
//             child: Text(AppLocalizations.of(context).deny_ucf),
//           ),
//           TextButton(
//             onPressed: () => Navigator.of(dialogContext).pop(true),
//             child: const Text("Agree"),
//           ),
//         ],
//       ),
//     );
//     return userAgreed ?? false;
//   }
//
//   Future<void> _onPageRefresh() async {
//     reset();
//     fetchAll();
//   }
//
//   onPopped(value) async {
//     reset();
//     fetchAll();
//   }
//
//   fetchAll() {
//     fetchCounters();
//     getNotificationCount();
//   }
//
//   getNotificationCount() async {
//     Provider.of<UnReadNotificationCounter>(context, listen: false).getCount();
//   }
//
//   fetchCounters() async {
//     var profileCountersResponse =
//         await ProfileRepository().getProfileCountersResponse();
//
//     _cartCounter = profileCountersResponse.cart_item_count;
//     _wishlistCounter = profileCountersResponse.wishlist_item_count;
//     _orderCounter = profileCountersResponse.order_count;
//
//     _cartCounterString = counterText(
//       _cartCounter.toString(),
//       default_length: 2,
//     );
//     _wishlistCounterString = counterText(
//       _wishlistCounter.toString(),
//       default_length: 2,
//     );
//     _orderCounterString = counterText(
//       _orderCounter.toString(),
//       default_length: 2,
//     );
//
//     setState(() {});
//   }
//
//   deleteAccountReq() async {
//     loading();
//     var response = await AuthRepository().getAccountDeleteResponse();
//
//     if (response.result) {
//       AuthHelper().clearUserData();
//       Navigator.pop(loadingcontext);
//       context.go("/");
//     }
//     ToastComponent.showDialog(response.message);
//   }
//
//   String counterText(String txt, {default_length = 3}) {
//     var blankZeros = default_length == 3 ? "000" : "00";
//     var leadingZeros = "";
//     if (default_length == 3 && txt.length == 1) {
//       leadingZeros = "00";
//     } else if (default_length == 3 && txt.length == 2) {
//       leadingZeros = "0";
//     } else if (default_length == 2 && txt.length == 1) {
//       leadingZeros = "0";
//     }
//
//     var newtxt = (txt == "" || txt == null.toString()) ? blankZeros : txt;
//
//     // print(txt + " " + default_length.toString());
//     // print(newtxt);
//
//     if (default_length > txt.length) {
//       newtxt = leadingZeros + newtxt;
//     }
//     //print(newtxt);
//
//     return newtxt;
//   }
//
//   reset() {
//     _cartCounter = 0;
//     _cartCounterString = "00";
//     _wishlistCounter = 0;
//     _wishlistCounterString = "00";
//     _orderCounter = 0;
//     _orderCounterString = "00";
//     setState(() {});
//   }
//
//   List<int> listItem = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
//
//   onTapLogout(BuildContext context) async {
//     AuthHelper().clearUserData();
//     context.go("/");
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Directionality(
//       textDirection:
//           app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
//       child: buildView(context),
//     );
//   }
//
//   Widget buildView(context) {
//     return Container(
//       color: Colors.white,
//       height: DeviceInfo(context).height,
//       child: Stack(
//         children: [
//           Container(
//             height: DeviceInfo(context).height! / 1.6,
//             width: DeviceInfo(context).width,
//             color: MyTheme.accent_color,
//             alignment: Alignment.topRight,
//             child: Image.asset("assets/background_1.png"),
//           ),
//           Scaffold(
//             backgroundColor: Colors.transparent,
//             appBar: buildCustomAppBar(context),
//             body: buildBody(),
//           ),
//         ],
//       ),
//     );
//   }
//
//   RefreshIndicator buildBody() {
//     return RefreshIndicator(
//       color: MyTheme.accent_color,
//       backgroundColor: Colors.red,
//       onRefresh: _onPageRefresh,
//       displacement: 10,
//       child: buildBodyChildren(),
//     );
//   }
//
//   CustomScrollView buildBodyChildren() {
//     return CustomScrollView(
//       controller: _mainScrollController,
//       physics: const BouncingScrollPhysics(
//         parent: AlwaysScrollableScrollPhysics(),
//       ),
//       slivers: [
//         SliverList(
//           delegate: SliverChildListDelegate([
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildCountersRow(),
//             ),
//             // Padding(
//             //   padding: const EdgeInsets.symmetric(horizontal: 18.0),
//             //   child: buildHorizontalSettings(),
//             // ),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildSettingAndAddonsHorizontalMenu(),
//             ),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 18.0),
//               child: buildBottomVerticalCardList(),
//             ),
//           ]),
//         ),
//       ],
//     );
//   }
//
//   PreferredSize buildCustomAppBar(context) {
//     return PreferredSize(
//       preferredSize: Size(DeviceInfo(context).width!, 80),
//       child: Container(
//         // color: Colors.green,
//         child: SafeArea(
//           child: Column(
//             children: [
//               Align(
//                 alignment: Alignment.topRight,
//                 child: Container(
//                   margin: EdgeInsets.only(right: 18),
//                   height: 30,
//                   child: InkWell(
//                     onTap: () {
//                       Navigator.pop(context);
//                     },
//                     child: Icon(Icons.close, color: MyTheme.white, size: 20),
//                   ),
//                 ),
//               ),
//
//               // Container(
//               //   margin: EdgeInsets.symmetric(vertical: 8),
//               //   width: DeviceInfo(context).width,height: 1,color: MyTheme.medium_grey_50,),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 18.0),
//                 child: buildAppbarSection(),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget buildBottomVerticalCardList() {
//     return Container(
//       margin: EdgeInsets.only(bottom: 120, top: 14),
//       padding: EdgeInsets.symmetric(horizontal: 22, vertical: 20),
//       decoration: BoxDecorations.buildBoxDecoration_1(),
//       child: Column(
//         children: [
//           if (false)
//             // ignore: dead_code
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/coupon.png",
//                   LangText(context).local.coupons_ucf,
//                   onPressed: () {},
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//                 buildBottomVerticalCardListItem(
//                   "assets/favoriteseller.png",
//                   LangText(context).local.favorite_seller_ucf,
//                   onPressed: () {},
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               buildBottomVerticalCardListItem(
//                 "assets/products.png",
//                 LangText(context).local.top_selling_products_ucf,
//                 onPressed: () {
//                   AIZRoute.push(context, TopSellingProducts());
//                 },
//               ),
//               Divider(thickness: 1, color: MyTheme.light_grey),
//             ],
//           ),
//           if (whole_sale_addon_installed.$)
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/wholesale.png",
//                   'Wholesale',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => WholesalesScreen(),
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               buildBottomVerticalCardListItem(
//                 "assets/blog.png",
//                 'Blog List',
//                 onPressed: () {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(builder: (context) => BlogListScreen()),
//                   );
//                 },
//               ),
//               Divider(thickness: 1, color: MyTheme.light_grey),
//             ],
//           ),
//
//           buildBottomVerticalCardListItem(
//             "assets/download.png",
//             LangText(context).local.all_digital_products_ucf,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return DigitalProducts();
//                   },
//                 ),
//               );
//             },
//           ),
//           Divider(thickness: 1, color: MyTheme.light_grey),
//
//           buildBottomVerticalCardListItem(
//             "assets/coupon.png",
//             LangText(context).local.coupons_ucf,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return Coupons();
//                   },
//                 ),
//               );
//             },
//           ),
//           Divider(thickness: 1, color: MyTheme.light_grey),
//
//           // this is addon
//           if (false)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/auction.png",
//                   LangText(context).local.on_auction_products_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return AuctionProducts();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (classified_product_status.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/my_clissified.png",
//                   'My Classified Ads',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return MyClassifiedAds();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           /////
//           if (classified_product_status.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/classified_product.png",
//                   'All Classified Ads',
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return ClassifiedAds();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//
//           if (last_viewed_product_status.$ && is_logged_in.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/last_view_product.png",
//                   LangText(context).local.last_view_product_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return LastViewProduct();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//
//           // this is addon auction product
//           if (false)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/auction.png",
//                   LangText(context).local.on_auction_products_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return AuctionProducts();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (auction_addon_installed.$)
//             Column(
//               children: [
//                 Container(
//                   height: _auctionExpand
//                       ? is_logged_in.$
//                           ? 140
//                           : 77
//                       : 40,
//                   alignment: Alignment.topCenter,
//                   padding: const EdgeInsets.only(top: 10.0),
//                   child: InkWell(
//                     onTap: () {
//                       _auctionExpand = !_auctionExpand;
//                       setState(() {});
//                     },
//                     child: Column(
//                       children: [
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Row(
//                               children: [
//                                 Padding(
//                                   padding: const EdgeInsets.only(right: 24.0),
//                                   child: Image.asset(
//                                     "assets/auction.png",
//                                     height: 16,
//                                     width: 16,
//                                     color: MyTheme.dark_font_grey,
//                                   ),
//                                 ),
//                                 Text(
//                                   LangText(context).local.auction_ucf,
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: MyTheme.dark_font_grey,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                             Icon(
//                               _auctionExpand
//                                   ? Icons.keyboard_arrow_down
//                                   : Icons.navigate_next_rounded,
//                               size: 20,
//                               color: MyTheme.dark_font_grey,
//                             ),
//                           ],
//                         ),
//                         const SizedBox(height: 10),
//                         Visibility(
//                           visible: _auctionExpand,
//                           child: Container(
//                             padding: const EdgeInsets.only(left: 40),
//                             width: double.infinity,
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 GestureDetector(
//                                   onTap: () => OneContext().push(
//                                     MaterialPageRoute(
//                                       builder: (_) => AuctionProducts(),
//                                     ),
//                                   ),
//                                   child: Row(
//                                     children: [
//                                       Text(
//                                         '-',
//                                         style: TextStyle(
//                                           color: MyTheme.dark_font_grey,
//                                         ),
//                                       ),
//                                       Text(
//                                         " ${LangText(context).local.on_auction_products_ucf}",
//                                         style: TextStyle(
//                                           fontSize: 12,
//                                           color: MyTheme.dark_font_grey,
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                                 const SizedBox(height: 20),
//                                 if (is_logged_in.$)
//                                   Column(
//                                     children: [
//                                       GestureDetector(
//                                         onTap: () => OneContext().push(
//                                           MaterialPageRoute(
//                                             builder: (_) =>
//                                                 AuctionBiddedProducts(),
//                                           ),
//                                         ),
//                                         child: Row(
//                                           children: [
//                                             Text(
//                                               '-',
//                                               style: TextStyle(
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                             Text(
//                                               " ${LangText(context).local.bidded_products_ucf}",
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                       const SizedBox(height: 20),
//                                       GestureDetector(
//                                         onTap: () => OneContext().push(
//                                           MaterialPageRoute(
//                                             builder: (_) =>
//                                                 AuctionPurchaseHistory(),
//                                           ),
//                                         ),
//                                         child: Row(
//                                           children: [
//                                             Text(
//                                               '-',
//                                               style: TextStyle(
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                             Text(
//                                               " ${LangText(context).local.purchase_history_ucf}",
//                                               style: TextStyle(
//                                                 fontSize: 12,
//                                                 color: MyTheme.dark_font_grey,
//                                               ),
//                                             ),
//                                           ],
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//           if (vendor_system.$)
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/shop.png",
//                   LangText(context).local.browse_all_sellers_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return Filter(selected_filter: "sellers");
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//
//           if (is_logged_in.$ && (vendor_system.$))
//             Column(
//               children: [
//                 buildBottomVerticalCardListItem(
//                   "assets/follow_seller.png",
//                   LangText(context).local.followed_sellers_ucf,
//                   onPressed: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return FollowedSellers();
//                         },
//                       ),
//                     );
//                   },
//                 ),
//                 Divider(thickness: 1, color: MyTheme.light_grey),
//               ],
//             ),
//
//           // if (is_logged_in.$)
//           //   Column(
//           //     children: [
//           //       buildBottomVerticalCardListItem("assets/delete.png",
//           //           LangText(context).local.delete_my_account, onPressed: () {
//           //         deleteWarningDialog();
//           //       }),
//           //       Divider(
//           //         thickness: 1,
//           //         color: MyTheme.light_grey,
//           //       ),
//           //     ],
//           //   ),
//
//           // if (false)
//           //   buildBottomVerticalCardListItem(
//           //       "assets/blog.png", LangText(context).local.blogs_ucf,
//           //       onPressed: () {
//           //     Navigator.push(context,
//           //         MaterialPageRoute(builder: (context) => BlogListScreen()));
//           //   }),
//         ],
//       ),
//     );
//   }
//
//   SizedBox buildBottomVerticalCardListItem(
//     String img,
//     String label, {
//     Function()? onPressed,
//     bool isDisable = false,
//   }) {
//     return SizedBox(
//       height: 40,
//       child: TextButton(
//         onPressed: onPressed,
//         style: TextButton.styleFrom(
//           splashFactory: NoSplash.splashFactory,
//           alignment: Alignment.center,
//           padding: EdgeInsets.zero,
//         ),
//         child: Row(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             Padding(
//               padding: const EdgeInsets.only(right: 24.0),
//               child: Image.asset(
//                 img,
//                 height: 16,
//                 width: 16,
//                 color: isDisable ? MyTheme.grey_153 : MyTheme.dark_font_grey,
//               ),
//             ),
//             Text(
//               label,
//               style: TextStyle(
//                 fontSize: 12,
//                 color: isDisable ? MyTheme.grey_153 : MyTheme.dark_font_grey,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // This section show after counter section
//   // change Language, Edit Profile and Address section
//   Widget buildHorizontalSettings() {
//     return Container(
//       margin: EdgeInsets.only(top: 20),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           buildHorizontalSettingItem(
//             true,
//             "assets/language.png",
//             AppLocalizations.of(context).language_ucf,
//             () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return ChangeLanguage();
//                   },
//                 ),
//               );
//             },
//           ),
//           InkWell(
//             onTap: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) {
//                     return CurrencyChange();
//                   },
//                 ),
//               );
//             },
//             child: Column(
//               children: [
//                 Image.asset(
//                   "assets/currency.png",
//                   height: 16,
//                   width: 16,
//                   color: MyTheme.white,
//                 ),
//                 SizedBox(height: 5),
//                 Text(
//                   AppLocalizations.of(context).currency_ucf,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 10,
//                     color: MyTheme.white,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           buildHorizontalSettingItem(
//             is_logged_in.$,
//             "assets/edit.png",
//             AppLocalizations.of(context).edit_profile_ucf,
//             is_logged_in.$
//                 ? () {
//                     AIZRoute.push(context, ProfileEdit()).then((value) {
//                       //onPopped(value);
//                     });
//                   }
//                 : () => showLoginWarning(),
//           ),
//           buildHorizontalSettingItem(
//             is_logged_in.$,
//             "assets/location.png",
//             AppLocalizations.of(context).address_ucf,
//             is_logged_in.$
//                 ? () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) {
//                           return Address();
//                         },
//                       ),
//                     );
//                   }
//                 : () => showLoginWarning(),
//           ),
//         ],
//       ),
//     );
//   }
//
//   InkWell buildHorizontalSettingItem(
//     bool isLogin,
//     String img,
//     String text,
//     Function() onTap,
//   ) {
//     return InkWell(
//       onTap: onTap,
//       child: Column(
//         children: [
//           Image.asset(
//             img,
//             height: 16,
//             width: 16,
//             color: isLogin ? MyTheme.white : MyTheme.blue_grey,
//           ),
//           SizedBox(height: 5),
//           Text(
//             text,
//             textAlign: TextAlign.center,
//             style: TextStyle(
//               fontSize: 10,
//               color: isLogin ? MyTheme.white : MyTheme.blue_grey,
//               fontWeight: FontWeight.w500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   showLoginWarning() {
//     return ToastComponent.showDialog(
//       AppLocalizations.of(context).you_need_to_log_in,
//     );
//   }
//
//   deleteWarningDialog() {
//     return showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: Text(
//           LangText(context).local.delete_account_warning_title,
//           style: TextStyle(fontSize: 15, color: MyTheme.dark_font_grey),
//         ),
//         content: Text(
//           LangText(context).local.delete_account_warning_description,
//           style: TextStyle(fontSize: 13, color: MyTheme.dark_font_grey),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () {
//               pop(context);
//             },
//             child: Text(LangText(context).local.no_ucf),
//           ),
//           TextButton(
//             onPressed: () {
//               pop(context);
//               deleteAccountReq();
//             },
//             child: Text(LangText(context).local.yes_ucf),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget buildSettingAndAddonsHorizontalMenu() {
//     return Container(
//       padding: EdgeInsets.symmetric(vertical: 2, horizontal: 25),
//       margin: EdgeInsets.only(top: 14),
//       width: DeviceInfo(context).width,
//       height: 208,
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(6),
//       ),
//       child: GridView(
//         scrollDirection: Axis.horizontal,
//         physics: const PageScrollPhysics(),
//         gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//           mainAxisSpacing: 50.0,
//           crossAxisSpacing: 0.0,
//           crossAxisCount: 3,
//         ),
//         shrinkWrap: true,
//         cacheExtent: 5.0,
//         children: [
//           if (wallet_system_status.$)
//             Container(
//               child: buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/wallet.png",
//                 AppLocalizations.of(context).my_wallet_ucf,
//                 () {
//                   Navigator.push(context, PageAnimation.fadeRoute(Wallet()));
//                 },
//               ),
//             ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/orders.png",
//             AppLocalizations.of(context).orders_ucf,
//             is_logged_in.$
//                 ? () {
//                     Navigator.push(
//                         context, PageAnimation.fadeRoute(OrderList()));
//                   }
//                 : () => null,
//           ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/heart.png",
//             AppLocalizations.of(context).my_wishlist_ucf,
//             is_logged_in.$
//                 ? () {
//                     Navigator.push(
//                         context, PageAnimation.fadeRoute(Wishlist()));
//                   }
//                 : () => null,
//           ),
//           if (club_point_addon_installed.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/points.png",
//               AppLocalizations.of(context).club_point_ucf,
//               is_logged_in.$
//                   ? () {
//                       Navigator.push(
//                         context,
//                         PageAnimation.fadeRoute(Clubpoint()),
//                       );
//                     }
//                   : () => null,
//             ),
//           Container(
//             child: badges.Badge(
//               position: badges.BadgePosition.topEnd(top: 8, end: 20),
//               badgeStyle: badges.BadgeStyle(
//                 shape: badges.BadgeShape.circle,
//                 badgeColor: MyTheme.accent_color,
//                 borderRadius: BorderRadius.circular(10),
//                 padding: EdgeInsets.all(5),
//               ),
//               badgeContent: Consumer<UnReadNotificationCounter>(
//                 builder: (context, notification, child) {
//                   return Text(
//                     "${notification.unReadNotificationCounter}",
//                     style: TextStyle(fontSize: 10, color: Colors.white),
//                   );
//                 },
//               ),
//               child: buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/notification.png",
//                 "Notifications",
//                 is_logged_in.$
//                     ? () {
//                         Navigator.push(
//                           context,
//                           PageAnimation.fadeRoute(NotificationList()),
//                         ).then((value) {
//                           onPopped(value);
//                         });
//                       }
//                     : () => null,
//               ),
//             ),
//           ),
//           if (refund_addon_installed.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/refund.png",
//               AppLocalizations.of(context).refund_requests_ucf,
//               is_logged_in.$
//                   ? () {
//                       Navigator.push(
//                         context,
//                         PageAnimation.fadeRoute(RefundRequest()),
//                       );
//                     }
//                   : () => null,
//             ),
//           if (conversation_system_status.$)
//             buildSettingAndAddonsHorizontalMenuItem(
//               "assets/messages.png",
//               AppLocalizations.of(context).messages_ucf,
//               is_logged_in.$
//                   ? () {
//                       Navigator.push(
//                         context,
//                         PageAnimation.fadeRoute(MessengerList()),
//                       );
//                     }
//                   : () => null,
//             ),
//           // if (auction_addon_installed.$)
//           if (false)
//             if (classified_product_status.$)
//               buildSettingAndAddonsHorizontalMenuItem(
//                 "assets/classified_product.png",
//                 AppLocalizations.of(context).classified_products,
//                 is_logged_in.$
//                     ? () {
//                         Navigator.push(
//                           context,
//                           PageAnimation.fadeRoute(MyClassifiedAds()),
//                         );
//                       }
//                     : () => null,
//               ),
//
//           // buildSettingAndAddonsHorizontalMenuItem(
//           //   "assets/download.png",
//           //   AppLocalizations.of(context).downloads_ucf,
//           //   is_logged_in.$
//           //       ? () {
//           //           Navigator.push(
//           //             context,
//           //             PageAnimation.fadeRoute(PurchasedDigitalProducts()),
//           //           );
//           //         }
//           //       : () => null,
//           // ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/upload.png",
//             "Upload file",
//             is_logged_in.$
//                 ? () async {
//               String purpose =
//                   "To upload files, the app needs access to your device's storage.";
//               bool userAgreed = await _showPermissionDialog(context, purpose);
//
//               if (userAgreed) {
//                 Navigator.push(
//                   context,
//                   PageAnimation.fadeRoute(UploadFile()),
//                 );
//               } else {
//                 ToastComponent.showDialog("Permission is required to upload files.");
//               }
//             }
//                 : () => null,
//           ),
//           buildSettingAndAddonsHorizontalMenuItem(
//             "assets/upload.png",
//             "Upload file",
//             is_logged_in.$
//                 ? () {
//                     Navigator.push(
//                       context,
//                       PageAnimation.fadeRoute(UploadFile()),
//                     );
//                   }
//                 : () => null,
//           ),
//           // notification and badge contents
//         ],
//       ),
//     );
//   }
//
//   Container buildSettingAndAddonsHorizontalMenuItem(
//     String img,
//     String text,
//     Function() onTap,
//   ) {
//     return Container(
//       alignment: Alignment.center,
//       //color: Colors.red,
//       // width: DeviceInfo(context).width / 4,
//       child: InkWell(
//         onTap: is_logged_in.$
//             ? onTap
//             : () {
//                 showLoginWarning();
//               },
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Image.asset(
//               img,
//               width: 16,
//               height: 16,
//               color: is_logged_in.$
//                   ? MyTheme.dark_font_grey
//                   : MyTheme.medium_grey_50,
//             ),
//             SizedBox(height: 10),
//             Text(
//               text,
//               textAlign: TextAlign.center,
//               maxLines: 1,
//               style: TextStyle(
//                 color: is_logged_in.$
//                     ? MyTheme.dark_font_grey
//                     : MyTheme.medium_grey_50,
//                 fontSize: 11.5,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget buildCountersRow() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         buildCountersRowItem(
//           _cartCounterString,
//           AppLocalizations.of(context).in_your_cart_all_lower,
//         ),
//         buildCountersRowItem(
//           _wishlistCounterString,
//           AppLocalizations.of(context).in_your_wishlist_all_lower,
//         ),
//         buildCountersRowItem(
//           _orderCounterString,
//           AppLocalizations.of(context).your_ordered_all_lower,
//         ),
//       ],
//     );
//   }
//
//   Widget buildCountersRowItem(String counter, String title) {
//     return Container(
//       margin: EdgeInsets.only(top: 20),
//       padding: EdgeInsets.symmetric(vertical: 14),
//       width: DeviceInfo(context).width! / 3.5,
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(6),
//         color: MyTheme.white,
//       ),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(
//             counter,
//             maxLines: 2,
//             style: TextStyle(
//               fontSize: 18,
//               color: MyTheme.dark_font_grey,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           SizedBox(height: 5),
//           Text(title, maxLines: 2, style: TextStyle(color: Color(0xff3E4447))),
//         ],
//       ),
//     );
//   }
//
//   Widget buildAppbarSection() {
//     return Container(
//       // color: Colors.amber,
//       alignment: Alignment.center,
//       height: 48,
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.center,
//         children: [
//           /* Container(
//             child: InkWell(
//               //padding: EdgeInsets.zero,
//               onTap: (){
//               Navigator.pop(context);
//             } ,child:Icon(Icons.arrow_back,size: 25,color: MyTheme.white,), ),
//           ),*/
//           // SizedBox(width: 10,),
//           Padding(
//             padding: const EdgeInsets.only(right: 14.0),
//             child: Container(
//               width: 48,
//               height: 48,
//               decoration: BoxDecoration(
//                 color: Colors.green,
//                 borderRadius: BorderRadius.circular(100),
//                 border: Border.all(color: MyTheme.white, width: 1),
//                 //shape: BoxShape.rectangle,
//               ),
//               child: is_logged_in.$
//                   ? ClipRRect(
//                       clipBehavior: Clip.hardEdge,
//                       borderRadius: BorderRadius.all(Radius.circular(100.0)),
//                       child: FadeInImage.assetNetwork(
//                         placeholder: 'assets/placeholder.png',
//                         image: "${avatar_original.$}",
//                         fit: BoxFit.fill,
//                       ),
//                     )
//                   : Image.asset(
//                       'assets/profile_placeholder.png',
//                       height: 48,
//                       width: 48,
//                       fit: BoxFit.fitHeight,
//                     ),
//             ),
//           ),
//           buildUserInfo(),
//           Spacer(),
//
//           GestureDetector(
//             child: Icon(
//               is_logged_in.$ ? Icons.logout : Icons.login,
//               color: Colors.white,
//               size: 25,
//             ),
//             onTap: () {
//               if (is_logged_in.$) {
//                 showDialog(
//                   context: context,
//                   builder: (BuildContext context) {
//                     return AlertDialog(
//                       backgroundColor: Colors.white,
//                       title: Text("Logout"),
//                       content: Text("Are you sure you want to logout?"),
//                       actions: [
//                         TextButton(
//                           onPressed: () {
//                             Navigator.of(context).pop(); // Close dialog
//                           },
//                           child: Text("Cancel"),
//                         ),
//                         TextButton(
//                           onPressed: () {
//                             Navigator.of(context).pop(); // Close dialog
//                             AuthHelper().clearUserData();
//                             context.go("/"); // Navigate after logout
//                           },
//                           child: Text("OK"),
//                         ),
//                       ],
//                     );
//                   },
//                 );
//               } else {
//                 context.push("/users/login");
//               }
//             },
//           ),
//
//           is_logged_in.$
//               ? IconButton(
//                   onPressed: () {
//                     Navigator.of(
//                       context,
//                     ).push(MaterialPageRoute(builder: (context) => Settings()));
//                   },
//                   icon: Icon(Icons.settings, color: Colors.white),
//                 )
//               : SizedBox(),
//         ],
//       ),
//     );
//   }
//
//   Widget buildUserInfo() {
//     return is_logged_in.$
//         ? Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Text(
//                 "${user_name.$}",
//                 style: TextStyle(
//                   fontSize: 14,
//                   color: MyTheme.white,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//               Padding(
//                 padding: const EdgeInsets.only(top: 4.0),
//                 child: Text(
//                   //if user email is not available then check user phone if user phone is not available use empty string
//                   user_email.$ != ""
//                       ? user_email.$
//                       : user_phone.$ != ""
//                           ? user_phone.$
//                           : '',
//                   style: TextStyle(color: MyTheme.light_grey),
//                 ),
//               ),
//             ],
//           )
//         : Text(
//             LangText(context).local.login_or_reg,
//             style: TextStyle(
//               fontSize: 14,
//               color: MyTheme.white,
//               fontWeight: FontWeight.bold,
//             ),
//           );
//   }
//
//   loading() {
//     showDialog(
//       context: context,
//       builder: (context) {
//         loadingcontext = context;
//         return AlertDialog(
//           content: Row(
//             children: [
//               CircularProgressIndicator(),
//               SizedBox(width: 10),
//               Text(AppLocalizations.of(context).please_wait_ucf),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/unRead_notification_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_bidded_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_purchase_history.dart';
import 'package:active_ecommerce_cms_demo_app/screens/blog_list_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/change_language.dart';
import 'package:active_ecommerce_cms_demo_app/screens/chat/messenger_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_ads.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/my_classified_ads.dart';
import 'package:active_ecommerce_cms_demo_app/screens/club_point.dart';
import 'package:active_ecommerce_cms_demo_app/screens/coupon/coupons.dart';
import 'package:active_ecommerce_cms_demo_app/screens/currency_change.dart';
import 'package:active_ecommerce_cms_demo_app/screens/digital_product/digital_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/digital_product/purchased_digital_produts.dart';
import 'package:active_ecommerce_cms_demo_app/screens/followed_sellers.dart';
import 'package:active_ecommerce_cms_demo_app/screens/notification/notification_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/last_view_product.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/top_selling_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/profile_edit.dart';
import 'package:active_ecommerce_cms_demo_app/screens/refund_request.dart';
import 'package:active_ecommerce_cms_demo_app/screens/settings.dart';
import 'package:active_ecommerce_cms_demo_app/screens/uploads/upload_file.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wallet.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wholesales_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wishlist/widgets/page_animation.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wishlist/wishlist.dart';
import 'package:badges/badges.dart' as badges;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:one_context/one_context.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Profile extends StatefulWidget {
  Profile({
    super.key,
    this.show_back_button = false,
    this.has_bottomnav = false,
  });

  bool show_back_button;
  final bool has_bottomnav;

  @override
  _ProfileState createState() => _ProfileState();
}

class _ProfileServiceItem {
  const _ProfileServiceItem({
    required this.img,
    required this.label,
    required this.onTap,
    this.isNotification = false,
  });

  final String img;
  final String label;
  final VoidCallback onTap;
  final bool isNotification;
}

class _ProfileMenuEntry {
  const _ProfileMenuEntry({
    required this.img,
    required this.label,
    required this.onTap,
  });

  final String img;
  final String label;
  final VoidCallback onTap;
}

class _ProfileState extends State<Profile> with SafeSetStateMixin<Profile>{
  final ScrollController _mainScrollController = ScrollController();

  bool _auctionExpand = false;
  bool _isCountersLoading = false;
  int? _cartCounter = 0;
  String _cartCounterString = "00";
  int? _wishlistCounter = 0;
  String _wishlistCounterString = "00";
  int? _orderCounter = 0;
  String _orderCounterString = "00";

  @override
  void initState() {
    super.initState();

    if (is_logged_in.$ == true) {
      fetchAll();
    }
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  // ===================================================================
  // ========== PERMISSION DIALOG ADDED AS REQUESTED ===================
  // ===================================================================
  Future<bool> _showPermissionDialog(BuildContext context, String purpose) async {
    final bool? userAgreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LangText(context).local.permission_required_ucf,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: MyTheme.dark_font_grey,
          ),
        ),
        content: Text(
          purpose,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            color: MyTheme.font_grey,
            height: 1.5,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppLocalizations.of(context).deny_ucf,
              style: const TextStyle(color: MyTheme.font_grey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              LangText(context).local.agree_ucf,
              style: const TextStyle(
                color: MyTheme.accent_color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    return userAgreed ?? false;
  }
  // ===================================================================
  // ====================== END OF ADDED CODE ==========================
  // ===================================================================

  Future<void> _onPageRefresh() async {
    if (is_logged_in.$ == true) {
      await fetchAll();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> onPopped(dynamic value) async {
    if (is_logged_in.$ == true) {
      await fetchAll();
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> fetchAll() async {
    await Future.wait([
      fetchCounters(),
      getNotificationCount(),
    ]);
  }

  Future<void> getNotificationCount() async {
    try {
      await Provider.of<UnReadNotificationCounter>(context, listen: false)
          .getCount();
    } catch (_) {}
  }

  Future<void> fetchCounters() async {
    if (mounted) {
      setState(() {
        _isCountersLoading = true;
      });
    }

    try {
      final profileCountersResponse =
          await ProfileRepository().getProfileCountersResponse();

      _cartCounter = profileCountersResponse.cart_item_count ?? 0;
      _wishlistCounter = profileCountersResponse.wishlist_item_count ?? 0;
      _orderCounter = profileCountersResponse.order_count ?? 0;

      _cartCounterString = counterText(
        _cartCounter.toString(),
        default_length: 2,
      );
      _wishlistCounterString = counterText(
        _wishlistCounter.toString(),
        default_length: 2,
      );
      _orderCounterString = counterText(
        _orderCounter.toString(),
        default_length: 2,
      );
    } catch (_) {
      // Keep last known counters if network call fails.
    } finally {
      if (mounted) {
        setState(() {
          _isCountersLoading = false;
        });
      }
    }
  }

  String counterText(String txt, {int default_length = 3}) {
    final blankZeros = default_length == 3 ? "000" : "00";
    var leadingZeros = "";
    if (default_length == 3 && txt.length == 1) {
      leadingZeros = "00";
    } else if (default_length == 3 && txt.length == 2) {
      leadingZeros = "0";
    } else if (default_length == 2 && txt.length == 1) {
      leadingZeros = "0";
    }

    var newtxt = (txt == "" || txt == "null") ? blankZeros : txt;

    if (default_length > newtxt.length) {
      newtxt = leadingZeros + newtxt;
    }

    return newtxt;
  }

  Future<void> _performLogout() async {
    BuildContext? loadingDialogContext;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        loadingDialogContext = dialogContext;
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).please_wait_ucf,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    try {
      await AuthRepository().getLogoutResponse();
    } catch (_) {
      // Proceed with local logout even if network logout request fails.
    } finally {
      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
      }
    }

    AuthHelper().clearUserData();
    if (!mounted) return;
    context.go("/");
  }

  void _showLogoutDialog(BuildContext context) {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            LangText(context).local.logout_ucf,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          content: Text(
            LangText(context).local.logout_warning_description,
            style: const TextStyle(
              fontSize: 13.5,
              color: MyTheme.font_grey,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                LangText(context).local.cancel_ucf,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _performLogout();
              },
              child: Text(
                LangText(context).local.ok,
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void showLoginWarning() {
    ToastComponent.showDialog(
      AppLocalizations.of(context).you_need_to_log_in,
    );
  }

  String _currentLanguageLabel() {
    return (app_mobile_language.$ ?? 'ar') == 'ar' ? 'العربية' : 'English';
  }

  String _currentCurrencyLabel() {
    final currency = SystemConfig.systemCurrency;
    if (currency == null) return '';
    final symbol = (currency.symbol ?? '').trim();
    final code = (currency.code ?? '').trim();
    if (symbol.isNotEmpty) return symbol;
    if (code.isNotEmpty) return code;
    return (currency.name ?? '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onPageRefresh,
            displacement: 24,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _buildProfileHeader(context),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    14,
                    16,
                    widget.has_bottomnav
                        ? MediaQuery.paddingOf(context).bottom + 148
                        : 100,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      buildCountersRow(),
                      if (!is_logged_in.$) ...[
                        const SizedBox(height: 14),
                        _buildGuestQuickSettingsRow(),
                      ],
                      const SizedBox(height: 14),
                      buildSettingAndAddonsHorizontalMenu(),
                      const SizedBox(height: 14),
                      buildBottomVerticalCardList(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    final bool isLoggedIn = is_logged_in.$;
    final bool isRtl = app_language_rtl.$ ?? true;
    final bool showCloseButton = !widget.has_bottomnav &&
        (widget.show_back_button || Navigator.of(context).canPop());
    final String avatarUrl = (avatar_original.$ ?? "").trim();
    final bool hasCustomAvatar = avatarUrl.isNotEmpty &&
        !avatarUrl.contains('assets/img/placeholder');

    return Container(
      decoration: const BoxDecoration(
        color: MyTheme.accent_color,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.14,
              child: Image.asset(
                "assets/background_1.png",
                fit: BoxFit.cover,
                alignment: AlignmentDirectional.topEnd,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (showCloseButton) ...[
                        _buildHeaderActionButton(
                          icon: Icons.close_rounded,
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).maybePop();
                          },
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context).profile_ucf,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      _buildHeaderActionButton(
                        icon: Icons.settings_outlined,
                        tooltip: LangText(context).local.settings_ucf,
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const Settings(),
                            ),
                          );
                          onPopped(null);
                        },
                      ),
                      if (isLoggedIn) ...[
                        const SizedBox(width: 8),
                        _buildHeaderActionButton(
                          icon: Icons.logout_rounded,
                          tooltip: LangText(context).local.logout_ucf,
                          onTap: () => _showLogoutDialog(context),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        if (isLoggedIn) {
                          AIZRoute.push(context, const ProfileEdit())
                              .then(onPopped);
                        } else {
                          context.push("/users/login");
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: isLoggedIn && hasCustomAvatar
                                    ? FadeInImage.assetNetwork(
                                        placeholder:
                                            'assets/profile_placeholder.png',
                                        image: avatarUrl,
                                        fit: BoxFit.cover,
                                        imageErrorBuilder: (_, __, ___) =>
                                            Image.asset(
                                          'assets/profile_placeholder.png',
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Image.asset(
                                        'assets/profile_placeholder.png',
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: isLoggedIn
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          (user_name.$ ?? "").trim().isNotEmpty
                                              ? user_name.$!
                                              : AppLocalizations.of(context)
                                                  .profile_ucf,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (user_email.$.isNotEmpty ||
                                            user_phone.$.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Text(
                                              user_email.$.isNotEmpty
                                                  ? user_email.$
                                                  : user_phone.$,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: Colors.white
                                                    .withValues(alpha: 0.88),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          isRtl
                                              ? 'أهلاً بك في شقردي'
                                              : 'Welcome to Shgarde',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          LangText(context).local.login_or_reg,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Colors.white
                                                .withValues(alpha: 0.90),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLoggedIn
                                        ? Icons.edit_outlined
                                        : Icons.login_rounded,
                                    size: 15,
                                    color: MyTheme.accent_color,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isLoggedIn
                                        ? (isRtl ? 'تعديل' : 'Edit')
                                        : AppLocalizations.of(context)
                                            .login_ucf,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: MyTheme.accent_color,
                                    ),
                                  ),
                                ],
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
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.16),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    );
  }

  Widget buildCountersRow() {
    return Row(
      children: [
        buildCountersRowItem(
          icon: Icons.shopping_cart_outlined,
          counter: _cartCounterString,
          title: AppLocalizations.of(context).in_your_cart_all_lower,
          onTap: () {
            if (is_logged_in.$) {
              Navigator.push(
                context,
                PageAnimation.fadeRoute(
                  const Cart(has_bottomnav: false),
                ),
              ).then(onPopped);
            } else {
              context.push("/users/login");
            }
          },
        ),
        const SizedBox(width: 10),
        buildCountersRowItem(
          icon: Icons.favorite_border_rounded,
          counter: _wishlistCounterString,
          title: AppLocalizations.of(context).in_your_wishlist_all_lower,
          onTap: () {
            if (is_logged_in.$) {
              Navigator.push(
                context,
                PageAnimation.fadeRoute(Wishlist()),
              ).then(onPopped);
            } else {
              context.push("/users/login");
            }
          },
        ),
        const SizedBox(width: 10),
        buildCountersRowItem(
          icon: Icons.receipt_long_outlined,
          counter: _orderCounterString,
          title: AppLocalizations.of(context).your_ordered_all_lower,
          onTap: () {
            if (is_logged_in.$) {
              Navigator.push(
                context,
                PageAnimation.fadeRoute(OrderList()),
              ).then(onPopped);
            } else {
              context.push("/users/login");
            }
          },
        ),
      ],
    );
  }

  Widget buildCountersRowItem({
    required IconData icon,
    required String counter,
    required String title,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: MyTheme.light_grey),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 18, color: MyTheme.accent_color),
                ),
                const SizedBox(height: 8),
                _isCountersLoading
                    ? ShimmerHelper().buildBasicShimmer(
                        height: 20,
                        width: 34,
                        radius: 6,
                      )
                    : Text(
                        counter,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                const SizedBox(height: 2),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: MyTheme.font_grey,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuestQuickSettingsRow() {
    final String currencyLabel = _currentCurrencyLabel();

    return Row(
      children: [
        Expanded(
          child: _buildGuestPreferenceChip(
            img: "assets/language.png",
            title: AppLocalizations.of(context).language_ucf,
            value: _currentLanguageLabel(),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangeLanguage()),
              );
              if (mounted) setState(() {});
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildGuestPreferenceChip(
            img: "assets/currency.png",
            title: AppLocalizations.of(context).currency_ucf,
            value: currencyLabel.isNotEmpty ? currencyLabel : '—',
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CurrencyChange()),
              );
              if (mounted) setState(() {});
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGuestPreferenceChip({
    required String img,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Image.asset(
                    img,
                    width: 17,
                    height: 17,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: MyTheme.font_grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: MyTheme.dark_font_grey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: MyTheme.medium_grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildSettingAndAddonsHorizontalMenu() {
    final bool isRtl = app_language_rtl.$ ?? true;
    final bool loggedIn = is_logged_in.$;

    final List<_ProfileServiceItem> items = [
      if (wallet_system_status.$)
        _ProfileServiceItem(
          img: "assets/wallet.png",
          label: AppLocalizations.of(context).my_wallet_ucf,
          onTap: () {
            Navigator.push(context, PageAnimation.fadeRoute(Wallet()))
                .then(onPopped);
          },
        ),
      _ProfileServiceItem(
        img: "assets/orders.png",
        label: AppLocalizations.of(context).orders_ucf,
        onTap: () {
          Navigator.push(context, PageAnimation.fadeRoute(OrderList()))
              .then(onPopped);
        },
      ),
      _ProfileServiceItem(
        img: "assets/heart.png",
        label: AppLocalizations.of(context).my_wishlist_ucf,
        onTap: () {
          Navigator.push(context, PageAnimation.fadeRoute(Wishlist()))
              .then(onPopped);
        },
      ),
      if (club_point_addon_installed.$)
        _ProfileServiceItem(
          img: "assets/points.png",
          label: AppLocalizations.of(context).club_point_ucf,
          onTap: () {
            Navigator.push(context, PageAnimation.fadeRoute(Clubpoint()))
                .then(onPopped);
          },
        ),
      _ProfileServiceItem(
        img: "assets/notification.png",
        label: LangText(context).local.notifications,
        isNotification: true,
        onTap: () {
          Navigator.push(
            context,
            PageAnimation.fadeRoute(NotificationList()),
          ).then(onPopped);
        },
      ),
      if (refund_addon_installed.$)
        _ProfileServiceItem(
          img: "assets/refund.png",
          label: AppLocalizations.of(context).refund_requests_ucf,
          onTap: () {
            Navigator.push(context, PageAnimation.fadeRoute(RefundRequest()))
                .then(onPopped);
          },
        ),
      if (conversation_system_status.$)
        _ProfileServiceItem(
          img: "assets/messages.png",
          label: AppLocalizations.of(context).messages_ucf,
          onTap: () {
            Navigator.push(context, PageAnimation.fadeRoute(MessengerList()))
                .then(onPopped);
          },
        ),
      _ProfileServiceItem(
        img: "assets/download.png",
        label: AppLocalizations.of(context).downloads_ucf,
        onTap: () {
          Navigator.push(
            context,
            PageAnimation.fadeRoute(PurchasedDigitalProducts()),
          );
        },
      ),
      _ProfileServiceItem(
        img: "assets/upload.png",
        label: LangText(context).local.upload_file,
        onTap: () async {
          final String purpose =
              LangText(context).local.upload_file_permission_purpose;
          final bool userAgreed = await _showPermissionDialog(context, purpose);
          if (!mounted) return;
          if (userAgreed) {
            Navigator.push(context, PageAnimation.fadeRoute(UploadFile()));
          } else {
            ToastComponent.showDialog(
              LangText(context).local.upload_file_permission_denied,
            );
          }
        },
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 2, right: 2),
            child: Text(
              isRtl ? 'خدمات الحساب' : 'Account Services',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
          ),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildServiceGridTile(
                item: item,
                isEnabled: loggedIn,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildServiceGridTile({
    required _ProfileServiceItem item,
    required bool isEnabled,
  }) {
    final Color iconColor =
        isEnabled ? MyTheme.accent_color : MyTheme.medium_grey;
    final Color labelColor =
        isEnabled ? MyTheme.dark_font_grey : MyTheme.medium_grey;
    final Color iconBg = isEnabled
        ? MyTheme.accent_color.withValues(alpha: 0.08)
        : MyTheme.mainColor;

    final Widget iconBox = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Image.asset(
          item.img,
          width: 20,
          height: 20,
          color: iconColor,
        ),
      ),
    );

    return Material(
      color: MyTheme.mainColor.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          if (isEnabled) {
            item.onTap();
          } else {
            showLoginWarning();
          }
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              item.isNotification
                  ? Consumer<UnReadNotificationCounter>(
                      builder: (context, notification, child) {
                        return badges.Badge(
                          showBadge:
                              isEnabled && notification.unReadNotificationCounter > 0,
                          position: badges.BadgePosition.topEnd(
                            top: -6,
                            end: -6,
                          ),
                          badgeStyle: badges.BadgeStyle(
                            shape: badges.BadgeShape.square,
                            badgeColor: MyTheme.accent_color,
                            borderRadius: BorderRadius.circular(10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            elevation: 0,
                          ),
                          badgeContent: Text(
                            "${notification.unReadNotificationCounter}",
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.1,
                            ),
                          ),
                          child: iconBox,
                        );
                      },
                    )
                  : iconBox,
              const SizedBox(height: 8),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildBottomVerticalCardList() {
    final bool isRtl = app_language_rtl.$ ?? true;
    final List<_ProfileMenuEntry> entries = [
      _ProfileMenuEntry(
        img: "assets/products.png",
        label: LangText(context).local.top_selling_products_ucf,
        onTap: () {
          AIZRoute.push(context, TopSellingProducts());
        },
      ),
      if (whole_sale_addon_installed.$)
        _ProfileMenuEntry(
          img: "assets/wholesale.png",
          label: LangText(context).local.Wholesale,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => WholesalesScreen()),
            );
          },
        ),
      _ProfileMenuEntry(
        img: "assets/blog.png",
        label: LangText(context).local.blog_list,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => BlogListScreen()),
          );
        },
      ),
      _ProfileMenuEntry(
        img: "assets/download.png",
        label: LangText(context).local.all_digital_products_ucf,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => DigitalProducts()),
          );
        },
      ),
      _ProfileMenuEntry(
        img: "assets/coupon.png",
        label: LangText(context).local.coupons_ucf,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Coupons()),
          );
        },
      ),
      if (classified_product_status.$) ...[
        _ProfileMenuEntry(
          img: "assets/my_clissified.png",
          label: LangText(context).local.my_classified_ads,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => MyClassifiedAds()),
            );
          },
        ),
        _ProfileMenuEntry(
          img: "assets/classified_product.png",
          label: LangText(context).local.all_classified_ads,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ClassifiedAds()),
            );
          },
        ),
      ],
      if (last_viewed_product_status.$ && is_logged_in.$)
        _ProfileMenuEntry(
          img: "assets/last_view_product.png",
          label: LangText(context).local.last_view_product_ucf,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LastViewProduct()),
            );
          },
        ),
      if (is_logged_in.$ && vendor_system.$)
        _ProfileMenuEntry(
          img: "assets/follow_seller.png",
          label: LangText(context).local.followed_sellers_ucf,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => FollowedSellers()),
            );
          },
        ),
    ];

    final List<Widget> rows = [];
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      rows.add(
        buildBottomVerticalCardListItem(
          entry.img,
          entry.label,
          onPressed: entry.onTap,
        ),
      );
      if (i < entries.length - 1 || auction_addon_installed.$) {
        rows.add(Divider(height: 1, thickness: 1, color: MyTheme.light_grey));
      }
    }

    if (auction_addon_installed.$) {
      rows.add(_buildAuctionExpandableSection());
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              isRtl ? 'التصفح والعروض' : 'Browse & Offers',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
          ),
          ...rows,
        ],
      ),
    );
  }

  Widget _buildAuctionExpandableSection() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _auctionExpand = !_auctionExpand;
                });
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 54),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: MyTheme.mainColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Image.asset(
                          "assets/auction.png",
                          height: 18,
                          width: 18,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        LangText(context).local.auction_ucf,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                    Icon(
                      _auctionExpand
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.chevron_right_rounded,
                      size: 20,
                      color: MyTheme.medium_grey,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_auctionExpand)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 50,
                end: 14,
                bottom: 8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAuctionSubItem(
                    LangText(context).local.on_auction_products_ucf,
                    () => OneContext().push(
                      MaterialPageRoute(builder: (_) => AuctionProducts()),
                    ),
                  ),
                  if (is_logged_in.$) ...[
                    _buildAuctionSubItem(
                      LangText(context).local.bidded_products_ucf,
                      () => OneContext().push(
                        MaterialPageRoute(
                            builder: (_) => AuctionBiddedProducts()),
                      ),
                    ),
                    _buildAuctionSubItem(
                      LangText(context).local.purchase_history_ucf,
                      () => OneContext().push(
                        MaterialPageRoute(
                          builder: (_) => AuctionPurchaseHistory(),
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

  Widget _buildAuctionSubItem(String label, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: MyTheme.accent_color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildBottomVerticalCardListItem(
    String img,
    String label, {
    VoidCallback? onPressed,
    bool isDisable = false,
  }) {
    final Color fgColor = isDisable ? MyTheme.grey_153 : MyTheme.dark_font_grey;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isDisable || onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed();
              },
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Image.asset(
                    img,
                    height: 18,
                    width: 18,
                    color: fgColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: MyTheme.medium_grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
