import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/bottom_appbar_index.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/screens/category_list_n_product/category_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:active_ecommerce_cms_demo_app/screens/home.dart';
import 'package:active_ecommerce_cms_demo_app/screens/profile.dart';
import 'package:badges/badges.dart' as badges;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Main extends StatefulWidget {
  Main({super.key, go_back = true});
  late bool go_back;

  static final ValueNotifier<int?> tabChangeRequest = ValueNotifier<int?>(null);

  static void requestTab(int index) {
    tabChangeRequest.value = null;
    tabChangeRequest.value = index;
  }

  @override
  _MainState createState() => _MainState();
}

class _MainState extends State<Main> with SafeSetStateMixin<Main>{
  int _currentIndex = 0;
  int _cartVisitCount = 0;
  int _profileVisitCount = 0;
  final ValueNotifier<int> _homeScrollToTopTrigger = ValueNotifier<int>(0);
  late final Widget _homeTab;
  late final Widget _categoriesTab;
  CartCounter counter = CartCounter();
  BottomAppbarIndex bottomAppbarIndex = BottomAppbarIndex();

  void fetchAll() {
    getCartCount();
  }

  void onTapped(int i) {
    HapticFeedback.selectionClick();
    fetchAll();

    if (i == 0 && _currentIndex == 0) {
      _homeScrollToTopTrigger.value++;
      return;
    }

    if (guest_checkout_status.$ && (i == 2)) {
    } else if (!guest_checkout_status.$ && (i == 2) && !is_logged_in.$) {
      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(name: '/users/login'),
          builder: (context) => Login(),
        ),
      );
      return;
    }

    setState(() {
      if (i == 2 && _currentIndex != 2) {
        _cartVisitCount++;
      }
      if (i == 3 && _currentIndex != 3) {
        _profileVisitCount++;
      }
      _currentIndex = i;
    });
  }

  Future<void> getCartCount() async {
    Provider.of<CartCounter>(context, listen: false).getCount();
  }

  void _handleExternalTabRequest() {
    final int? targetIndex = Main.tabChangeRequest.value;
    if (targetIndex == null) return;
    Main.tabChangeRequest.value = null;
    if (!mounted) return;
    if (targetIndex == _currentIndex) {
      if (targetIndex == 0) {
        _homeScrollToTopTrigger.value++;
      }
      return;
    }
    onTapped(targetIndex);
  }

  @override
  void initState() {
    _homeTab = Home(scrollToTopTrigger: _homeScrollToTopTrigger);
    _categoriesTab = const CategoryList(slug: "", is_base_category: true);
    Main.tabChangeRequest.addListener(_handleExternalTabRequest);
    if (Main.tabChangeRequest.value != null) {
      final int requested = Main.tabChangeRequest.value!;
      Main.tabChangeRequest.value = null;
      if (requested >= 0 && requested <= 3) {
        _currentIndex = requested;
      }
    }
    fetchAll();
    //re appear statusbar in case it was not there in the previous page
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );
    super.initState();
  }

  @override
  void dispose() {
    Main.tabChangeRequest.removeListener(_handleExternalTabRequest);
    _homeScrollToTopTrigger.dispose();
    super.dispose();
  }

  // bool _dialogShowing = false;
  // Future<bool> willPop() async {
  //   print(_currentIndex);
  //   if (_currentIndex != 0) {
  //     fetchAll();
  //     setState(() {
  //       _currentIndex = 0;
  //     });
  //   } else {
  //     // print("Main will back");
  //     // CommonFunctions(context).appExitDialog();

  //     if (_dialogShowing) {
  //       return Future.value(false); // Dialog already showing, don't show again
  //     }
  //     setState(() {
  //       _dialogShowing = true;
  //     });

  //     final shouldPop = (await showDialog<bool>(
  //       context: context,
  //       barrierDismissible: false,
  //       builder: (BuildContext context) {
  //         return Directionality(
  //           textDirection:
  //               app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
  //           child: AlertDialog(
  //             content:
  //                 Text(AppLocalizations.of(context).do_you_want_close_the_app),
  //             actions: [
  //               TextButton(
  //                   onPressed: () {
  //                     Platform.isAndroid ? SystemNavigator.pop() : exit(0);
  //                   },
  //                   child: Text(AppLocalizations.of(context).yes_ucf)),
  //               TextButton(
  //                   onPressed: () {
  //                     Navigator.pop(context);
  //                     // setState(() {
  //                     //   _dialogShowing =
  //                     //       false; // Reset flag after dialog is closed
  //                     // });
  //                   },
  //                   child: Text(AppLocalizations.of(context).no_ucf)),
  //             ],
  //           ),
  //         );
  //       },
  //     ))!;

  //     return shouldPop;
  //   }
  //   return Future.value(false);

  // }
  bool _dialogShowing = false;

  Future<bool> willPop() async {
    print(_currentIndex);
    if (_currentIndex != 0) {
      fetchAll();
      setState(() {
        _currentIndex = 0;
      });
    } else {
      if (_dialogShowing) {
        return Future.value(false); // Dialog already showing, don't show again
      }
      setState(() {
        _dialogShowing = true;
      });

      final shouldPop = (await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext context) {
              return Directionality(
                textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
                child: AlertDialog(
                  content: Text(
                    AppLocalizations.of(context).do_you_want_close_the_app,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Platform.isAndroid ? SystemNavigator.pop() : exit(0);
                      },
                      child: Text(AppLocalizations.of(context).yes_ucf),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context, false);
                      },
                      child: Text(AppLocalizations.of(context).no_ucf),
                    ),
                  ],
                ),
              );
            },
          )) ??
          false;

      setState(() {
        _dialogShowing = false; // Reset flag after dialog is closed
      });

      return shouldPop;
    }
    return Future.value(false);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return WillPopScope(
      onWillPop: willPop,
      child: Directionality(
        textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: [
              _homeTab,
              _categoriesTab,
              _currentIndex == 2
                  ? Cart(
                      key: ValueKey(_cartVisitCount),
                      has_bottomnav: true,
                      from_navigation: true,
                      counter: counter,
                    )
                  : const SizedBox.shrink(),
              _currentIndex == 3
                  ? Profile(
                      key: ValueKey(_profileVisitCount),
                      has_bottomnav: true,
                      show_back_button: false,
                    )
                  : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                bottomInset > 0 ? 4 : 12,
              ),
              child: Container(
                height: 70,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: MyTheme.light_grey,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 20,
                      spreadRadius: 0,
                      offset: const Offset(0, 6),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      spreadRadius: 0,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildDockItem(
                        index: 0,
                        activeIcon: Icons.home_rounded,
                        inactiveIcon: Icons.home_outlined,
                        label: AppLocalizations.of(context).home_ucf,
                      ),
                    ),
                    Expanded(
                      child: _buildDockItem(
                        index: 1,
                        activeIcon: Icons.grid_view_rounded,
                        inactiveIcon: Icons.grid_view_outlined,
                        label: AppLocalizations.of(context).categories_ucf,
                      ),
                    ),
                    Expanded(
                      child: _buildDockItem(
                        index: 2,
                        activeIcon: Icons.shopping_cart_rounded,
                        inactiveIcon: Icons.shopping_cart_outlined,
                        label: AppLocalizations.of(context).cart_ucf,
                        showCartBadge: true,
                      ),
                    ),
                    Expanded(
                      child: _buildDockItem(
                        index: 3,
                        activeIcon: Icons.person_rounded,
                        inactiveIcon: Icons.person_outline_rounded,
                        label: AppLocalizations.of(context).profile_ucf,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required int index,
    required IconData activeIcon,
    required IconData inactiveIcon,
    required String label,
    bool showCartBadge = false,
  }) {
    final isSelected = _currentIndex == index;
    final iconColor = isSelected
        ? MyTheme.accent_color
        : const Color.fromRGBO(153, 153, 153, 1);
    final labelColor = isSelected
        ? MyTheme.accent_color
        : const Color.fromRGBO(168, 175, 179, 1);

    final iconWidget = Icon(
      isSelected ? activeIcon : inactiveIcon,
      color: iconColor,
      size: 23,
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.none,
        child: InkWell(
          onTap: () => onTapped(index),
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: isSelected
                  ? MyTheme.accent_color.withValues(alpha: 0.11)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 28,
                  child: Center(
                    child: AnimatedScale(
                      scale: isSelected ? 1.05 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: showCartBadge
                          ? Consumer<CartCounter>(
                              builder: (context, cart, child) {
                                return badges.Badge(
                                  showBadge: cart.cartCounter > 0,
                                  position: badges.BadgePosition.topEnd(
                                    top: -5,
                                    end: -9,
                                  ),
                                  badgeStyle: badges.BadgeStyle(
                                    shape: badges.BadgeShape.square,
                                    badgeColor: MyTheme.accent_color,
                                    borderRadius: BorderRadius.circular(10),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1.5,
                                    ),
                                    elevation: 0,
                                  ),
                                  badgeAnimation:
                                      const badges.BadgeAnimation.slide(
                                    toAnimate: false,
                                  ),
                                  badgeContent: Text(
                                    "${cart.cartCounter}",
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      height: 1.1,
                                    ),
                                  ),
                                  child: iconWidget,
                                );
                              },
                            )
                          : iconWidget,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: labelColor,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
