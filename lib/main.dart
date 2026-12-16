import 'dart:async';
import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/lang_config.dart';
import 'package:active_ecommerce_cms_demo_app/middlewares/auth_middleware.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/other_config.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_provider.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/currency_presenter.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/select_address_provider.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/unRead_notification_counter.dart';
import 'package:active_ecommerce_cms_demo_app/providers/blog_provider.dart';
import 'package:active_ecommerce_cms_demo_app/providers/locale_provider.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_bidded_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_products_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auction/auction_purchase_history.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/registration.dart';
import 'package:active_ecommerce_cms_demo_app/screens/brand_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/category_list_n_product/category_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/category_list_n_product/category_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/cart.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_ads.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_product_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_provider.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/my_classified_ads.dart';
import 'package:active_ecommerce_cms_demo_app/screens/coupon/coupons.dart';
import 'package:active_ecommerce_cms_demo_app/screens/filter.dart';
import 'package:active_ecommerce_cms_demo_app/screens/flash_deal/flash_deal_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/flash_deal/flash_deal_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/followed_sellers.dart';
import 'package:active_ecommerce_cms_demo_app/screens/index.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/package/packages.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/todays_deal_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/profile.dart';
import 'package:active_ecommerce_cms_demo_app/screens/seller_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/shorts_screen.dart';
import 'package:active_ecommerce_cms_demo_app/services/push_notification_service.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:active_ecommerce_cms_demo_app/single_banner/photo_provider.dart';
import 'package:active_ecommerce_cms_demo_app/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:one_context/one_context.dart';
import 'package:provider/provider.dart';
import 'package:shared_value/shared_value.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _AppHttpOverrides();

  var firebaseInitialized = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseInitialized = true;
  } catch (error, stackTrace) {
    // Firebase is optional for opening the shopping app. Keep startup alive
    // when a Firebase configuration or native service is unavailable.
    debugPrint('Firebase initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  // Initialize WebView platform based on the current platform
  // if (Platform.isAndroid) {
  //   WebViewPlatform.instance = AndroidWebViewPlatform();
  // } else if (Platform.isIOS) {
  //   WebViewPlatform.instance = WebKitWebViewPlatform();
  // }
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  runApp(SharedValue.wrapApp(MyApp(firebaseInitialized: firebaseInitialized)));
}

class _WhatsAppRouteObserver extends NavigatorObserver {
  final List<Route<dynamic>> _stack = <Route<dynamic>>[];

  void _syncTopRoute() {
    final topName = _stack.isNotEmpty ? _stack.last.settings.name : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WhatsAppFloatingButton.activeRouteNameNotifier.value = topName;
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.add(route);
    _syncTopRoute();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _syncTopRoute();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _syncTopRoute();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (index != -1 && newRoute != null) {
      _stack[index] = newRoute;
    } else if (newRoute != null) {
      _stack.add(newRoute);
    }
    _syncTopRoute();
  }
}

final _whatsAppRouteObserver = _WhatsAppRouteObserver();

MaterialPage<void> _buildMaterialPage(GoRouterState state, Widget child) {
  return MaterialPage<void>(
    key: state.pageKey,
    name: state.name ?? state.matchedLocation,
    restorationId: state.pageKey.value,
    child: child,
  );
}

GoRouter routes = GoRouter(
  overridePlatformDefaultLocation: false,
  navigatorKey: OneContext().key,
  observers: [_whatsAppRouteObserver],
  initialLocation: "/",
  routes: [
    GoRoute(
      path: '/',
      name: "Home",
      onExit: (BuildContext context, GoRouterState state) {
        final matches = routes.routerDelegate.currentConfiguration.matches;
        if (matches.length <= 1) {
          return false;
        }
        final first = matches.first;
        if (first is RouteMatch && first.pageKey == state.pageKey) {
          return false;
        }
        return true;
      },
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _buildMaterialPage(state, Index()),
      routes: [
        GoRoute(
          path: "customer_products",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, MyClassifiedAds()),
        ),
        GoRoute(
          path: "customer-products",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, ClassifiedAds()),
        ),
        GoRoute(
          path: "customer-product/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            ClassifiedAdsDetails(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "product/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            ProductDetails(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "customer-packages",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, UpdatePackage()),
        ),
        GoRoute(
          path: "auction_product_bids",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            AuthMiddleware(AuctionBiddedProducts()).next(),
          ),
        ),
        GoRoute(
          path: "users/login",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, Login()),
        ),
        GoRoute(
          path: "users/registration",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, Registration()),
        ),
        GoRoute(
          path: "dashboard",
          name: "Profile",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              AIZRoute.rightTransition(
            Profile(),
            key: state.pageKey,
            name: state.name ?? state.matchedLocation,
          ),
        ),
        GoRoute(
          path: "auction-products",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, AuctionProducts()),
        ),
        GoRoute(
          path: "auction-product/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            AuctionProductsDetails(
              slug: getParameter(state, "slug"),
            ),
          ),
        ),
        GoRoute(
          path: "auction/purchase_history",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            AuthMiddleware(AuctionPurchaseHistory()).next(),
          ),
        ),
        GoRoute(
          path: "brand/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            BrandProducts(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "brands",
          name: "Brands",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, Filter(selected_filter: "brands")),
        ),
        GoRoute(
          path: "cart",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, AuthMiddleware(Cart()).next()),
        ),
        GoRoute(
          path: "categories",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            CategoryList(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "category/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            CategoryProducts(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "flash-deals",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, FlashDealList()),
        ),
        GoRoute(
          path: "flash-deal/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            FlashDealProducts(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "followed-seller",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, FollowedSellers()),
        ),
        GoRoute(
          path: "purchase_history",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, OrderList()),
        ),
        GoRoute(
          path: "purchase_history/details/:id",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            OrderDetails(id: int.parse(getParameter(state, "id"))),
          ),
        ),
        GoRoute(
          path: "sellers",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, Filter(selected_filter: "sellers")),
        ),
        GoRoute(
          path: "shop/:slug",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            SellerDetails(slug: getParameter(state, "slug")),
          ),
        ),
        GoRoute(
          path: "todays-deal",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, TodaysDealProducts()),
        ),
        GoRoute(
          path: "coupons",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(state, Coupons()),
        ),
        GoRoute(
          path: "offers",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            ShortsScreen(
              url: state.uri.queryParameters['url'],
              isVideo: state.uri.queryParameters['video'] == '1',
            ),
          ),
        ),
        GoRoute(
          path: "shorts",
          pageBuilder: (BuildContext context, GoRouterState state) =>
              _buildMaterialPage(
            state,
            ShortsScreen(
              url: state.uri.queryParameters['url'],
              isVideo: state.uri.queryParameters['video'] == '1',
            ),
          ),
        ),
      ],
    ),
  ],
);

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.firebaseInitialized = false});

  final bool firebaseInitialized;

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final analytics = AnalyticsTrackerService.instance;
      await analytics.initialize();

      if (OtherConfig.USE_PUSH_NOTIFICATION && widget.firebaseInitialized) {
        await PushNotificationService().initialise();
      } else if (OtherConfig.USE_PUSH_NOTIFICATION) {
        debugPrint('Push notifications disabled because Firebase is unavailable.');
      }

      // Keep the iOS ATT dialog separate from the notification permission
      // dialog so that one system prompt does not suppress the other.
      await Future<void>.delayed(const Duration(seconds: 1));
      await analytics.requestTrackingAuthorization();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => CartCounter()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => SelectAddressProvider()),
        ChangeNotifierProvider(
          create: (_) => UnReadNotificationCounter(),
        ),
        ChangeNotifierProvider(create: (_) => CurrencyPresenter()),
        ChangeNotifierProvider(create: (_) => HomePresenter()),
        ChangeNotifierProvider(create: (_) => BlogProvider()),
        ChangeNotifierProvider(create: (_) => PhotoProvider()),
        ChangeNotifierProvider(create: (_) => MyClassifiedProvider()),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, provider, snapshot) {
          return MaterialApp.router(
            builder: (context, child) {
              final locale = provider.locale;
              final lang = locale.languageCode.toLowerCase();
              final isRtl = lang == 'ar' || lang == 'fa' || lang == 'ur' || lang == 'he';
              final double baseBottom =
                  MediaQuery.viewPaddingOf(context).bottom > 0
                      ? MediaQuery.viewPaddingOf(context).bottom + 86
                      : 94;
              // MaterialApp.builder is above the Router inherited scope, so
              // GoRouter.of(context) is unavailable here. Listen to the app's
              // router delegate, imperative navigator observer, and splash
              // state so WhatsAppFloatingButton updates reactively on every
              // navigation transition.
              final wrapped = Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: ListenableBuilder(
                  listenable: WhatsAppFloatingButton.extraBottomOffsetNotifier,
                  child: child,
                  builder: (context, appChild) {
                    final double extraBottom =
                        WhatsAppFloatingButton.extraBottomOffsetNotifier.value;
                    return Stack(
                      children: [
                        appChild!,
                        AnimatedPositionedDirectional(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          end: 16,
                          bottom: baseBottom + extraBottom,
                          child: ListenableBuilder(
                            listenable: Listenable.merge([
                              routes.routerDelegate,
                              WhatsAppFloatingButton.activeRouteNameNotifier,
                              WhatsAppFloatingButton.splashFinishedNotifier,
                            ]),
                            builder: (context, _) {
                              if (!WhatsAppFloatingButton
                                  .splashFinishedNotifier.value) {
                                return const SizedBox.shrink();
                              }
                              final config =
                                  routes.routerDelegate.currentConfiguration;
                              final currentPath = config.uri.path;
                              final lastLocation = config.isNotEmpty
                                  ? config.last.matchedLocation
                                  : null;
                              final topRouteName = WhatsAppFloatingButton
                                  .activeRouteNameNotifier.value;
                              final shouldHide =
                                  WhatsAppFloatingButton.shouldHideForRoute(
                                    currentPath,
                                  ) ||
                                  WhatsAppFloatingButton.shouldHideForRoute(
                                    lastLocation,
                                  ) ||
                                  WhatsAppFloatingButton.shouldHideForRoute(
                                    topRouteName,
                                  );
                              if (shouldHide) {
                                return const SizedBox.shrink();
                              }
                              return const WhatsAppFloatingButton();
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
              return OneContext().builder(context, wrapped);
            },
            routerConfig: routes,
            title: AppConfig.app_name,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              primaryColor: MyTheme.white,
              scaffoldBackgroundColor: MyTheme.white,
              visualDensity: VisualDensity.adaptivePlatformDensity,
              fontFamily: "PublicSansSerif",
              textTheme: MyTheme.textTheme1,
              fontFamilyFallback: ['NotoSans'],
              scrollbarTheme: ScrollbarThemeData(
                thumbVisibility: WidgetStateProperty.all<bool>(false),
              ),
              snackBarTheme: AppSnackBar.themeData(),
            ),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              AppLocalizations.delegate,
            ],
            locale: provider.locale,
            supportedLocales: LangConfig().supportedLocales(),
            localeResolutionCallback: (deviceLocale, supportedLocales) {
              if (deviceLocale != null && AppLocalizations.delegate.isSupported(deviceLocale)) {
                return deviceLocale;
              }
              return const Locale('ar');
            },
          );
        },
      ),
    );
  }
}

class _AppHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.maxConnectionsPerHost = 6;
    client.connectionTimeout = const Duration(seconds: 20);
    client.idleTimeout = const Duration(seconds: 10);
    return client;
  }
}
