import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';

// ignore: must_be_immutable
class ProductSliderImageWidget extends StatefulWidget {
  final List? productImageList;
  final CarouselSliderController? carouselController;
  int? currentImage;
  ProductSliderImageWidget({
    super.key,
    this.productImageList,
    this.carouselController,
    this.currentImage,
  });

  @override
  State<ProductSliderImageWidget> createState() =>
      _ProductSliderImageWidgetState();
}

class _ProductSliderImageWidgetState extends State<ProductSliderImageWidget> {
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _activeIndex = widget.currentImage ?? 0;
  }

  @override
  void didUpdateWidget(covariant ProductSliderImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentImage != widget.currentImage &&
        widget.currentImage != null) {
      _activeIndex = widget.currentImage!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.productImageList ?? const [];
    final int imageCount = images.length;

    if (images.isEmpty) {
      return Container(
        color: Colors.white,
        child: ShimmerHelper().buildBasicShimmer(
          height: double.infinity,
          width: double.infinity,
        ),
      );
    }

    final int safeIndex = _activeIndex.clamp(0, imageCount - 1);

    return Container(
      color: Colors.white,
      child: Stack(
        children: [
          CarouselSlider(
            carouselController: widget.carouselController,
            options: CarouselOptions(
              height: double.infinity,
              viewportFraction: 1.0,
              initialPage: safeIndex,
              enableInfiniteScroll: imageCount > 1,
              autoPlay: imageCount > 1,
              autoPlayInterval: const Duration(seconds: 5),
              autoPlayAnimationDuration: const Duration(milliseconds: 700),
              autoPlayCurve: Curves.easeOutCubic,
              enlargeCenterPage: false,
              scrollDirection: Axis.horizontal,
              onPageChanged: (index, reason) {
                if (!mounted) return;
                setState(() {
                  _activeIndex = index;
                  widget.currentImage = index;
                });
              },
            ),
            items: images.map(
              (i) {
                return Builder(
                  builder: (BuildContext context) {
                    return InkWell(
                      onTap: () {
                        openPhotoDialog(context, i);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 62, 20, 34),
                        child: SizedBox(
                          height: double.infinity,
                          width: double.infinity,
                          child: FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder_rectangle.png',
                            image: i,
                            fit: BoxFit.contain,
                            imageErrorBuilder: (_, __, ___) => Image.asset(
                              'assets/placeholder_rectangle.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ).toList(),
          ),
          if (imageCount > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: IgnorePointer(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    imageCount,
                    (index) {
                      final bool isActive = safeIndex == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: isActive ? 20.0 : 6.0,
                        height: 6.0,
                        margin: const EdgeInsets.symmetric(horizontal: 3.0),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: isActive
                              ? MyTheme.accent_color
                              : MyTheme.medium_grey.withOpacity(0.55),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          if (imageCount > 1)
            PositionedDirectional(
              end: 16,
              bottom: 12,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${safeIndex + 1} / $imageCount",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  openPhotoDialog(BuildContext context, path) => showDialog(
        context: context,
        builder: (BuildContext context) {
          return Dialog(
            insetPadding: EdgeInsets.zero,
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                PhotoView(
                  backgroundDecoration: const BoxDecoration(color: Colors.black),
                  enableRotation: true,
                  heroAttributes: const PhotoViewHeroAttributes(tag: "someTag"),
                  imageProvider: NetworkImage(path),
                ),
                SafeArea(
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Material(
                        color: MyTheme.medium_grey_50,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.close_rounded,
                              color: MyTheme.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}
