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
          aspectRatio: 2.75,
          child: ShimmerHelper().buildBasicShimmer(radius: 18),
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
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: MyTheme.light_grey,
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.09),
                    blurRadius: 16,
                    spreadRadius: 0,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: CarouselSlider(
                  options: CarouselOptions(
                    aspectRatio: 2.75,
                    viewportFraction: 1,
                    initialPage: 0,
                    enableInfiniteScroll: itemCount > 1,
                    autoPlay: itemCount > 1,
                    autoPlayInterval: const Duration(seconds: 5),
                    autoPlayAnimationDuration: const Duration(milliseconds: 900),
                    autoPlayCurve: Curves.easeInOutCubic,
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
                              var url = (i.url?.split(AppConfig.DOMAIN_PATH).last ?? "").trim();
                              if (url.startsWith('/')) {
                                GoRouter.of(context).go(url);
                              }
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
                                return ShimmerHelper().buildBasicShimmer(radius: 17);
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
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: isActive ? 22 : 6,
                  decoration: BoxDecoration(
                    color: isActive ? MyTheme.accent_color : MyTheme.medium_grey_50,
                    borderRadius: BorderRadius.circular(4),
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
