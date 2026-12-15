import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/mini_product_card.dart';

class FeaturedProductHorizontalListWidget extends StatelessWidget {
  final HomePresenter homeData;
  const FeaturedProductHorizontalListWidget({super.key, required this.homeData});

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);

    if (homeData.isFeaturedProductInitial == true && homeData.featuredProductList.isEmpty) {
      return SizedBox(
        height: 214 * textScale,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (_, __) => ShimmerHelper().buildBasicShimmer(
            height: 204 * textScale,
            width: 140,
            radius: 12,
          ),
        ),
      );
    } else if (homeData.featuredProductList.isNotEmpty) {
      return SizedBox(
        height: 214 * textScale,
        child: NotificationListener<ScrollNotification>(
          onNotification: (ScrollNotification scrollInfo) {
            if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
              homeData.fetchFeaturedProducts();
            }
            return true;
          },
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemCount: homeData.totalFeaturedProductData! > homeData.featuredProductList.length
                ? homeData.featuredProductList.length + 1
                : homeData.featuredProductList.length,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            itemBuilder: (context, index) {
              return (index == homeData.featuredProductList.length)
                  ? SizedBox(
                      width: 48,
                      child: Center(
                        child: SpinKitFadingFour(
                          size: 28,
                          itemBuilder: (BuildContext context, int index) {
                            return const DecoratedBox(
                              decoration: BoxDecoration(
                                color: MyTheme.accent_color,
                              ),
                            );
                          },
                        ),
                      ),
                    )
                  : MiniProductCard(
                      id: homeData.featuredProductList[index].id,
                      slug: homeData.featuredProductList[index].slug,
                      image: homeData.featuredProductList[index].thumbnail_image,
                      name: homeData.featuredProductList[index].name,
                      main_price: homeData.featuredProductList[index].main_price,
                      stroked_price: homeData.featuredProductList[index].stroked_price,
                      has_discount: homeData.featuredProductList[index].has_discount,
                      is_wholesale: homeData.featuredProductList[index].isWholesale,
                      discount: homeData.featuredProductList[index].discount,
                    );
            },
          ),
        ),
      );
    } else {
      return SizedBox(
        height: 96,
        child: Center(
          child: Text(
            AppLocalizations.of(context).no_related_product,
            style: const TextStyle(color: MyTheme.font_grey, fontSize: 13),
          ),
        ),
      );
    }
  }
}
