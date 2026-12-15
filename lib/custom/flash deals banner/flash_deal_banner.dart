import 'package:active_ecommerce_cms_demo_app/app_config.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/home_presenter.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FlashDealBanner extends StatelessWidget {
  final HomePresenter? homeData;
  final BuildContext? context;

  const FlashDealBanner({super.key, this.homeData, this.context});

  @override
  Widget build(BuildContext context) {
    // Null safety check for homeData
    if (homeData == null) {
      return const SizedBox.shrink();
    }

    // When data is loading and no images are available
    if (homeData!.isFlashDealInitial &&
        homeData!.flashDealBannerImageList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 8.0,
        ),
        child: ShimmerHelper().buildBasicShimmer(height: 150, radius: 12),
      );
    }
    // When banner images are available
    else if (homeData!.flashDealBannerImageList.isNotEmpty) {
      return CarouselSlider(
        options: CarouselOptions(
          height: 224,
          aspectRatio: 1,
          viewportFraction: .60,
          initialPage: 0,
          padEnds: false,
          enableInfiniteScroll: homeData!.flashDealBannerImageList.length > 1,
          autoPlay: homeData!.flashDealBannerImageList.length > 1,
          onPageChanged: (index, reason) {
            // Optionally handle page change
          },
        ),
        items: homeData!.flashDealBannerImageList.map((i) {
          return Builder(
            builder: (BuildContext context) {
              return Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 16,
                  bottom: 10,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xff000000).withValues(alpha: 0.08),
                        spreadRadius: 0,
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () {
                        // Null safety for URL and handle it properly
                        var url = i.url?.split(AppConfig.DOMAIN_PATH).last;
                        if (url != null && url.isNotEmpty) {
                          final router = GoRouter.of(context);
                          router.go(url);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invalid URL')),
                          );
                        }
                      },
                      child: i.photo == null || (i.photo?.isEmpty ?? true)
                          ? Image.asset(
                              'assets/placeholder_rectangle.png',
                              fit: BoxFit.cover,
                            )
                          : Image.network(
                              i.photo!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) =>
                                  Image.asset(
                                'assets/placeholder_rectangle.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                ),
              );
            },
          );
        }).toList(),
      );
    }
    // When images are not found and loading is complete
    return const SizedBox.shrink();
  }
}
