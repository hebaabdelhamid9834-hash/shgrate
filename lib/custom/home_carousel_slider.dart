import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeCarouselSlider extends StatelessWidget {
  final HomePresenter? homeData;
  final BuildContext? context;

  const HomeCarouselSlider({super.key, this.homeData, this.context});

  @override
  Widget build(BuildContext context) {
    if (homeData == null) {
      return const SizedBox.shrink();
    }

    if (homeData!.isCarouselInitial && homeData!.carouselImageList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: AspectRatio(
          aspectRatio: 2.8,
          child: ShimmerHelper().buildBasicShimmer(radius: 14),
        ),
      );
    } else if (homeData!.carouselImageList.isNotEmpty) {
      final itemCount = homeData!.carouselImageList.length;
      final activeIndex = homeData!.current_slider % itemCount;

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CarouselSlider(
                  options: CarouselOptions(
                    aspectRatio: 2.8,
                    viewportFraction: 1,
                    initialPage: 0,
                    enableInfiniteScroll: itemCount > 1,
                    autoPlay: itemCount > 1,
                    autoPlayInterval: const Duration(seconds: 5),
                    autoPlayAnimationDuration: const Duration(milliseconds: 1000),
                    autoPlayCurve: Curves.easeInExpo,
                    enlargeCenterPage: false,
                    scrollDirection: Axis.horizontal,
                    onPageChanged: (index, reason) {
                      homeData?.incrementCurrentSlider(index);
                    },
                  ),
                  items: homeData?.carouselImageList.map((i) {
                    return Builder(
                      builder: (BuildContext context) {
                        final String fullUrl = (i.photo ?? "").startsWith("http")
                            ? i.photo!
                            : "${AppConfig.BASE_URL}${i.photo}";

                        return SizedBox(
                          width: double.infinity,
                          child: InkWell(
                            onTap: () {
                              var url = i.url?.split(AppConfig.DOMAIN_PATH).last ?? "";
                              GoRouter.of(context).go(url);
                            },
                            child: Image.network(
                              fullUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Image.asset(
                                    "assets/banner.png",
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                  ),
                                );
                              },
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return ShimmerHelper().buildBasicShimmer(radius: 14);
                              },
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          if (itemCount > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(itemCount, (index) {
                final isActive = index == activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: isActive ? 18 : 6,
                  decoration: BoxDecoration(
                    color: isActive ? MyTheme.accent_color : MyTheme.medium_grey_50,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        ],
      );
    } else {
      return const SizedBox.shrink();
    }
  }
}
