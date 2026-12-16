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
    this.scrollToTopTrigger,
  });

  final String? title;
  final bool show_back_button;
  final bool go_back;
  final Listenable? scrollToTopTrigger;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with TickerProviderStateMixin {
  final HomePresenter homeData = HomePresenter();

  @override
  void initState() {
    super.initState();
    widget.scrollToTopTrigger?.addListener(_handleScrollToTop);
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

  @override
  void didUpdateWidget(covariant Home oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollToTopTrigger != widget.scrollToTopTrigger) {
      oldWidget.scrollToTopTrigger?.removeListener(_handleScrollToTop);
      widget.scrollToTopTrigger?.addListener(_handleScrollToTop);
    }
  }

  void _handleScrollToTop() {
    if (!mounted) return;
    if (homeData.mainScrollController.hasClients &&
        homeData.mainScrollController.offset > 0) {
      homeData.mainScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _fetchData() {
    return homeData.onRefresh();
  }

  @override
  void dispose() {
    widget.scrollToTopTrigger?.removeListener(_handleScrollToTop);
    homeData.pirated_logo_controller.dispose();
    homeData.mainScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final bottomPadding = padding.bottom;
    final isRtl = app_language_rtl.$ ?? true;

    return WillPopScope(
      onWillPop: () async => widget.go_back,
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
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
                edgeOffset: padding.top + 58,
                displacement: 24,
                child: CustomScrollView(
                  controller: homeData.mainScrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: <Widget>[
                    _buildSliverAppBar(context, isRtl),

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
                      builder: (context, child) =>
                          _buildFeaturedCategoriesSection(context, homeData),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) {
                        return homeData.isFlashDeal
                            ? _buildFlashDealSection(context, homeData)
                            : const SliverToBoxAdapter(child: SizedBox.shrink());
                      },
                    ),
                    SliverToBoxAdapter(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xffF2F1F6),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                        padding: const EdgeInsets.only(top: 10),
                        child: const PhotoWidget(),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) =>
                          _buildFeaturedProductsSection(context, homeData),
                    ),
                    ListenableBuilder(
                      listenable: homeData,
                      builder: (context, child) =>
                          _buildAllProductsSection(context, homeData, bottomPadding),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: bottomPadding > 0 ? bottomPadding + 82 : 90,
                // REASON: This loading container needs its own builder
                // to show/hide without rebuilding anything else.
                child: ListenableBuilder(
                  listenable: homeData,
                  builder: (context, child) =>
                      _buildProductLoadingContainer(context, homeData),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  SliverAppBar _buildSliverAppBar(BuildContext context, bool isRtl) {
    return SliverAppBar(
      automaticallyImplyLeading: false,
      floating: true,
      pinned: true,
      snap: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      toolbarHeight: 46,
      titleSpacing: 16,
      title: Row(
        children: [
          ClipOval(
            child: Image.asset(
              'assets/app-icon.png',
              width: 32,
              height: 32,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            isRtl ? 'شقردي' : AppConfig.app_name,
            style: const TextStyle(
              color: Color(0xff000000),
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const Filter()),
                );
              },
              child: HomeSearchBox(context: context),
            ),
          ),
        ),
      ),
    );
  }

  SliverList _buildHeaderSection(BuildContext context, HomePresenter homeData) {
    return SliverList(
      delegate: SliverChildListDelegate([
        if (AppConfig.purchase_code == "") PiratedWidget(homeData: homeData),
        const SizedBox(height: 6),
        // REASON: Carousel data is fetched asynchronously. Wrap it in a builder.
        ListenableBuilder(
          listenable: homeData,
          builder: (context, child) => HomeCarouselSlider(homeData: homeData, context: context),
        ),
        const SizedBox(height: 16),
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
                const SizedBox(height: 16),
                HomeBannerOne(context: context, homeData: homeData),
              ],
            );
          },
        ),
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 12.0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xff000000),
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildFeaturedCategoriesSection(BuildContext context, HomePresenter homeData) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(AppLocalizations.of(context).featured_categories_ucf),
            SizedBox(
              height: 142 * textScale,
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
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(AppLocalizations.of(context).flash_deals_ucf),
              FlashDealBanner(context: context, homeData: homeData),
            ],
          ),
        ),
      ]),
    );
  }

  SliverList _buildFeaturedProductsSection(BuildContext context, HomePresenter homeData) {
    return SliverList(
      delegate: SliverChildListDelegate([
        Container(
          color: const Color(0xffF2F1F6),
          padding: const EdgeInsets.only(top: 12, bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSectionTitle(AppLocalizations.of(context).featured_products_ucf),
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
          padding: EdgeInsets.only(top: 4, bottom: 124 + bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle(AppLocalizations.of(context).all_products_ucf),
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
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 50, radius: 14)),
            const SizedBox(width: 10),
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 50, radius: 14)),
            const SizedBox(width: 10),
            Expanded(child: ShimmerHelper().buildBasicShimmer(height: 50, radius: 14)),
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
      height: 50,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        scrollDirection: Axis.horizontal,
        itemCount: menuItems.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = menuItems[index];
          final Color containerColor = _getContainerColor(index);
          return ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 118),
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
    final bool isLightSurface = containerColor == const Color(0xffE9EAEB);

    return Semantics(
      button: true,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isLightSurface ? 0.04 : 0.10),
              blurRadius: 10,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: containerColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: isLightSurface
                ? BorderSide(
                    color: MyTheme.medium_grey_50.withValues(alpha: 0.35),
                    width: 1,
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isLightSurface
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Center(
                        child: Image.asset(
                          image,
                          color: textColor,
                          height: 15,
                          width: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      title,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w700,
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
