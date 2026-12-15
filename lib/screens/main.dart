import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/main.dart';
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

class Main extends StatefulWidget {
  Main({super.key, go_back = true});
  late bool go_back;

  @override
  _MainState createState() => _MainState();
}

class _MainState extends State<Main> {
  int _currentIndex = 0;
  var _children = [];
  CartCounter counter = CartCounter();
  BottomAppbarIndex bottomAppbarIndex = BottomAppbarIndex();

  void fetchAll() {
    getCartCount();
  }

  void onTapped(int i) {
    fetchAll();

    if (guest_checkout_status.$ && (i == 2)) {
    } else if (!guest_checkout_status.$ && (i == 2) && !is_logged_in.$) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => Login()));
      return;
    }

    if (i == 3) {
      routes.push("/dashboard");
      return;
    }
    setState(() {
      _currentIndex = i;
    });
  }

  Future<void> getCartCount() async {
    Provider.of<CartCounter>(context, listen: false).getCount();
  }

  @override
  void initState() {
    _children = [
      Home(),
      CategoryList(slug: "", is_base_category: true),
      Cart(has_bottomnav: true, from_navigation: true, counter: counter),
      Profile(),
    ];
    fetchAll();
    // TODO: implement initState
    //re appear statusbar in case it was not there in the previous page
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );
    super.initState();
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
    return WillPopScope(
      onWillPop: willPop,
      child: Directionality(
        textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          extendBody: true,
          body: _children[_currentIndex],
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              border: Border(
                top: BorderSide(
                  color: MyTheme.light_grey,
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              onTap: onTapped,
              currentIndex: _currentIndex,
              backgroundColor: Colors.white.withValues(alpha: 0.95),
              unselectedItemColor: const Color.fromRGBO(168, 175, 179, 1),
              selectedItemColor: MyTheme.accent_color,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              selectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                color: MyTheme.accent_color,
                fontSize: 12,
                height: 1.3,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Color.fromRGBO(168, 175, 179, 1),
                fontSize: 12,
                height: 1.3,
              ),
              items: [
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
                    child: Image.asset(
                      "assets/home.png",
                      color: _currentIndex == 0
                          ? MyTheme.accent_color
                          : const Color.fromRGBO(153, 153, 153, 1),
                      height: 21,
                    ),
                  ),
                  label: AppLocalizations.of(context).home_ucf,
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
                    child: Image.asset(
                      "assets/categories.png",
                      color: _currentIndex == 1
                          ? MyTheme.accent_color
                          : const Color.fromRGBO(153, 153, 153, 1),
                      height: 21,
                    ),
                  ),
                  label: AppLocalizations.of(context).categories_ucf,
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
                    child: Consumer<CartCounter>(
                      builder: (context, cart, child) {
                        return badges.Badge(
                          showBadge: cart.cartCounter > 0,
                          position: badges.BadgePosition.topEnd(
                            top: -8,
                            end: -10,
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
                          badgeAnimation: const badges.BadgeAnimation.slide(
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
                          child: Image.asset(
                            "assets/cart.png",
                            color: _currentIndex == 2
                                ? MyTheme.accent_color
                                : const Color.fromRGBO(153, 153, 153, 1),
                            height: 21,
                          ),
                        );
                      },
                    ),
                  ),
                  label: AppLocalizations.of(context).cart_ucf,
                ),
                BottomNavigationBarItem(
                  icon: Padding(
                    padding: const EdgeInsets.only(top: 4.0, bottom: 4.0),
                    child: Image.asset(
                      "assets/profile.png",
                      color: _currentIndex == 3
                          ? MyTheme.accent_color
                          : const Color.fromRGBO(153, 153, 153, 1),
                      height: 21,
                    ),
                  ),
                  label: AppLocalizations.of(context).profile_ucf,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
