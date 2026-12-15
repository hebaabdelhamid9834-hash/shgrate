import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/custom/feature_categories_widget.dart';
import 'package:active_ecommerce_cms_demo_app/custom/featured_product_horizontal_list_widget.dart';
import 'package:active_ecommerce_cms_demo_app/custom/flash%20deals%20banner/flash_deal_banner.dart';
import 'package:active_ecommerce_cms_demo_app/custom/home_all_products_2.dart';
import 'package:active_ecommerce_cms_demo_app/custom/home_banner_one.dart';
import 'package:active_ecommerce_cms_demo_app/custom/home_carousel_slider.dart';
import 'package:active_ecommerce_cms_demo_app/custom/home_search_box.dart';
import 'package:active_ecommerce_cms_demo_app/custom/pirated_widget.dart';
import 'package:active_ecommerce_cms_demo_app/custom/shgarde_shorts_section.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:active_ecommerce_cms_demo_app/screens/filter.dart';
import 'package:active_ecommerce_cms_demo_app/screens/flash_deal/flash_deal_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/top_selling_products.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/todays_deal_products.dart';
import 'package:active_ecommerce_cms_demo_app/single_banner/sincle_banner_page.dart';
import 'package:flutter/material.dart';

class Home extends StatefulWidget {
  const Home({
    super.key,
    this.title,
    this.show_back_button = false,
    this.go_back = true,
  });

  final String? title;
  final bool show_back_button;
  final bool go_back;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  final HomePresenter homeData = HomePresenter();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchData();
      // REASON: Pre-cache critical images to prevent loading jank on first appearance.
      precacheImage(const AssetImage("assets/todays_deal.png"), context);
      precacheImage(const AssetImage("assets/flash_deal.png"), context);
      precacheImage(const AssetImage("assets/brands.png"), context);
      precacheImage(const AssetImage("assets/top_sellers.png"), context);
    });
    homeData.mainScrollListener();
    homeData.initPiratedAnimation(this);
  }

  Future<void> _fetchData() {
    return homeData.onRefresh();
  }

  @override
  void dispose() {
    homeData.pirated_logo_controller.dispose();
    homeData.mainScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return WillPopScope(
      onWillPop: () async => widget.go_back,
      child: Directionality(
        textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: const _HomeAppBar(),
          backgroundColor: Colors.white,
          // REASON: The main structure (Stack, RefreshIndicator, CustomScrollView) is now static.
          // We removed the top-level ListenableBuilder to prevent rebuilding the entire screen
          // for every small change in the HomePresenter.
          body: Stack(
            children: [
              RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: Colors.white,
                onRefresh: _fetchData,
                displacement: 12,
                child: CustomScrollView(
                  controller: homeData.mainScrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: <Widget>[
                    // REASON: This section contains multiple dynamic widgets.
                    // Instead of one builder, we wrap each dynamic part below.
                    _buildHeaderSection(context, homeData),

                    // REASON: Wrap each dynamic section in its own builder
                    // to ensure only that part rebuilds when its data changes.
                    const SliverToBoxAdapter(
                      child: ShgardeShortsSection(),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) => _buildFeaturedCategoriesSection(context, homeData),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) {
                        return homeData.isFlashDeal
                            ? _buildFlashDealSection(context, homeData)
                            : const SliverToBoxAdapter(child: SizedBox.shrink());
                      },
                    ),
                    const SliverList(
                      delegate: SliverChildListDelegate.fixed([PhotoWidget()]),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) => _buildFeaturedProductsSection(context, homeData),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) => _buildAllProductsSection(context, homeData, bottomPadding),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: kBottomNavigationBarHeight + bottomPadding,
                // REASON: This loading container needs its own builder
                // to show/hide without rebuilding anything else.
                child: ListenableBuilder(
                  listenable: homeData,
                  builder: (context, child) => _buildProductLoadingContainer(context, homeData),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  SliverList _buildHeaderSection(BuildContext context, HomePresenter homeData) {
    return SliverList(
      delegate: SliverChildListDelegate([
        if (AppConfig.purchase_code == "") PiratedWidget(homeData: homeData),
        const SizedBox(height: 8),
        // REASON: Carousel data is fetched asynchronously. Wrap it in a builder.
        ListenableBuilder(
          listenable: homeData,
          builder: (context, child) => HomeCarouselSlider(homeData: homeData, context: context),
        ),
        const SizedBox(height: 14),
        // REASON: Menu items can be conditional. Wrap in a builder.
        ListenableBuilder(
          listenable: homeData,
          builder: (context, child) => _HomeMenu(homeData: homeData),
        ),
        // REASON: Banner data is also fetched. Wrap it in a builder and collapse gap when empty.
        ListenableBuilder(
          listenable: homeData,
          builder: (context, child) {
            final hasBannerContent =
                homeData.isBannerOneInitial || homeData.bannerOneImageList.isNotEmpty;
            if (!hasBannerContent) {
              return const SizedBox.shrink();
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 14),
                HomeBannerOne(context: context, homeData: homeData),
              ],
            );
          },
        ),
      ]),
    );
  }

  SliverToBoxAdapter _buildFeaturedCategoriesSection(BuildContext context, HomePresenter homeData) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 10.0),
              child: Text(
                AppLocalizations.of(context).featured_categories_ucf,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
            SizedBox(
              height: 146 * textScale,
              child: FeaturedCategoriesWidget(homeData: homeData),
            ),
          ],
        ),
      ),
    );
  }

  SliverList _buildFlashDealSection(BuildContext context, HomePresenter homeData) {
    return SliverList(
      delegate: SliverChildListDelegate([
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16.0, 4.0, 16.0, 10.0),
          child: Text(
            AppLocalizations.of(context).flash_deals_ucf,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ),
        FlashDealBanner(context: context, homeData: homeData),
      ]),
    );
  }

  SliverList _buildFeaturedProductsSection(BuildContext context, HomePresenter homeData) {
    return SliverList(
      delegate: SliverChildListDelegate([
        Container(
          color: const Color(0xffF2F1F6),
          padding: const EdgeInsets.only(top: 18, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
                child: Text(
                  AppLocalizations.of(context).featured_products_ucf,
                  style: const TextStyle(
                    color: Color(0xff000000),
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              FeaturedProductHorizontalListWidget(homeData: homeData),
            ],
          ),
        ),
      ]),
    );
  }

  SliverList _buildAllProductsSection(
    BuildContext context,
    HomePresenter homeData,
    double bottomPadding,
  ) {
    return SliverList(
      delegate: SliverChildListDelegate([
        Container(
          color: const Color(0xffF2F1F6),
          padding: EdgeInsets.only(bottom: 108 + bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16.0, 4.0, 16.0, 0.0),
                child: Text(
                  AppLocalizations.of(context).all_products_ucf,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              HomeAllProducts2(homeData: homeData),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildProductLoadingContainer(BuildContext context, HomePresenter homeData) {
    final isComplete = homeData.totalAllProductData == homeData.allProductList.length;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: homeData.showAllLoadingContainer ? 40 : 0,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: homeData.showAllLoadingContainer
            ? Border(top: BorderSide(color: MyTheme.light_grey, width: 1))
            : null,
      ),
      clipBehavior: Clip.hardEdge,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isComplete && homeData.showAllLoadingContainer) ...[
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              isComplete
                  ? AppLocalizations.of(context).no_more_products_ucf
                  : AppLocalizations.of(context).loading_more_products_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Extracted AppBar to a const-constructible StatelessWidget
class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      elevation: 0,
      toolbarHeight: 60,
      titleSpacing: 16,
      title: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const Filter()),
            );
          },
          child: HomeSearchBox(context: context),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(60);
}

// Extracted Home Menu to a StatelessWidget for better performance
class _HomeMenu extends StatelessWidget {
  final HomePresenter homeData;

  const _HomeMenu({required this.homeData});

  @override
  Widget build(BuildContext context) {
    // Shimmer effect while loading
    if (!homeData.isFlashDeal && !homeData.isTodayDeal) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(
          children: [
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 44, radius: 10)),
            const SizedBox(width: 10),
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 44, radius: 10)),
            const SizedBox(width: 10),
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 44, radius: 10)),
          ],
        ),
      );
    }

    final List<Map<String, dynamic>> menuItems = _getMenuItems(context);

    if (menuItems.length <= 3) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(
          children: List.generate(menuItems.length, (index) {
            final item = menuItems[index];
            final containerColor = _getContainerColor(index);
            return Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  end: index < menuItems.length - 1 ? 10 : 0,
                ),
                child: _buildPill(item, containerColor),
              ),
            );
          }),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        scrollDirection: Axis.horizontal,
        itemCount: menuItems.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = menuItems[index];
          final Color containerColor = _getContainerColor(index);
          return ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 112),
            child: _buildPill(item, containerColor),
          );
        },
      ),
    );
  }

  Widget _buildPill(Map<String, dynamic> item, Color containerColor) {
    final String title = item['title'] as String;
    final Color textColor = item['textColor'] as Color;
    final String image = item['image'] as String;
    final VoidCallback onTap = item['onTap'] as VoidCallback;

    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: containerColor,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    image,
                    color: textColor,
                    height: 15,
                    width: 15,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getContainerColor(int index) {
    if (index == 0 && homeData.isTodayDeal) {
      return const Color(0xffE62D05);
    } else if (index == 1 || (index == 0 && !homeData.isTodayDeal)) {
      return const Color(0xff000000);
    } else {
      return const Color(0xffE9EAEB);
    }
  }

  List<Map<String, dynamic>> _getMenuItems(BuildContext context) {
    return [
      if (homeData.isTodayDeal)
        {
          "title": AppLocalizations.of(context).todays_deal_ucf,
          "image": "assets/todays_deal.png",
          "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TodaysDealProducts())),
          "textColor": Colors.white,
        },
      if (homeData.isFlashDeal)
        {
          "title": AppLocalizations.of(context).flash_deal_ucf,
          "image": "assets/flash_deal.png",
          "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FlashDealList())),
          "textColor": Colors.white,
        },
      {
        "title": AppLocalizations.of(context).brands_ucf,
        "image": "assets/brands.png",
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const Filter(selected_filter: "brands"))),
        "textColor": Colors.white,
      },
      if (vendor_system.$)
        {
          "title": AppLocalizations.of(context).top_sellers_ucf,
          "image": "assets/top_sellers.png",
          "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const TopSellingProducts())),
          "textColor": const Color(0xff263140),
        },
    ];
  }
}
