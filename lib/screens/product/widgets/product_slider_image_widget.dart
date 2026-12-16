import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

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

class _ProductSliderImageWidgetState extends State<ProductSliderImageWidget> with SafeSetStateMixin<ProductSliderImageWidget>{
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
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        border: Border(
          bottom: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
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
            items: List.generate(
              imageCount,
              (itemIndex) {
                final i = images[itemIndex];
                return Builder(
                  builder: (BuildContext context) {
                    return InkWell(
                      onTap: () {
                        openPhotoDialog(context, i, initialIndex: itemIndex);
                      },
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          10,
                          54,
                          10,
                          imageCount > 1 ? 74 : 14,
                        ),
                        child: Image.network(
                          i.toString(),
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                          frameBuilder: (
                            BuildContext context,
                            Widget child,
                            int? frame,
                            bool wasSynchronouslyLoaded,
                          ) {
                            if (wasSynchronouslyLoaded) return child;
                            return AnimatedOpacity(
                              opacity: frame == null ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOut,
                              child: child,
                            );
                          },
                          loadingBuilder: (
                            BuildContext context,
                            Widget child,
                            ImageChunkEvent? loadingProgress,
                          ) {
                            if (loadingProgress == null) return child;
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: ShimmerHelper().buildBasicShimmer(
                                height: double.infinity,
                                width: double.infinity,
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/placeholder_rectangle.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          PositionedDirectional(
            start: 16,
            bottom: 14,
            child: Material(
              color: Colors.white.withOpacity(0.92),
              shape: CircleBorder(
                side: BorderSide(color: MyTheme.light_grey, width: 1),
              ),
              elevation: 0,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  openPhotoDialog(
                    context,
                    images[safeIndex],
                    initialIndex: safeIndex,
                  );
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.zoom_in_rounded,
                      size: 20,
                      color: MyTheme.dark_font_grey,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (imageCount > 1)
            Positioned(
              left: 62,
              right: 74,
              bottom: 12,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: MyTheme.light_grey),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        imageCount,
                        (index) {
                          final bool isActive = safeIndex == index;
                          return GestureDetector(
                            onTap: () {
                              widget.carouselController?.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 44,
                              height: 44,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: isActive
                                      ? MyTheme.accent_color
                                      : MyTheme.light_grey,
                                  width: isActive ? 2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: FadeInImage.assetNetwork(
                                  placeholder: 'assets/placeholder.png',
                                  image: images[index],
                                  fit: BoxFit.contain,
                                  imageErrorBuilder: (_, __, ___) =>
                                      Image.asset(
                                    'assets/placeholder.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (imageCount > 1)
            PositionedDirectional(
              end: 16,
              bottom: 16,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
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

  openPhotoDialog(BuildContext context, path, {int initialIndex = 0}) {
    final List galleryImages =
        (widget.productImageList != null && widget.productImageList!.isNotEmpty)
            ? widget.productImageList!
            : [path];
    final int safeStart = initialIndex.clamp(0, galleryImages.length - 1);
    final PageController pageController = PageController(initialPage: safeStart);
    int currentPage = safeStart;

    return showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              insetPadding: EdgeInsets.zero,
              backgroundColor: Colors.black,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: pageController,
                    itemCount: galleryImages.length,
                    onPageChanged: (index) {
                      setDialogState(() {
                        currentPage = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return PhotoView(
                        backgroundDecoration:
                            const BoxDecoration(color: Colors.black),
                        minScale: PhotoViewComputedScale.contained,
                        maxScale: PhotoViewComputedScale.covered * 3.0,
                        enableRotation: true,
                        imageProvider:
                            NetworkImage(galleryImages[index].toString()),
                        errorBuilder: (_, __, ___) => Center(
                          child: Image.asset(
                            'assets/placeholder_rectangle.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14.0,
                        vertical: 12.0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (galleryImages.length > 1)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                "${currentPage + 1} / ${galleryImages.length}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          Material(
                            color: MyTheme.medium_grey_50,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                UsefulElements.safePop(dialogContext);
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
                        ],
                      ),
                    ),
                  ),
                  if (galleryImages.length > 1)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: SafeArea(
                        top: false,
                        child: Center(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(
                                galleryImages.length,
                                (index) {
                                  final bool isSelected = currentPage == index;
                                  return GestureDetector(
                                    onTap: () {
                                      pageController.animateToPage(
                                        index,
                                        duration:
                                            const Duration(milliseconds: 260),
                                        curve: Curves.easeOutCubic,
                                      );
                                    },
                                    child: Container(
                                      width: 48,
                                      height: 48,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSelected
                                              ? MyTheme.accent_color
                                              : Colors.white54,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(7),
                                        child: Image.network(
                                          galleryImages[index].toString(),
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              Image.asset(
                                            'assets/placeholder.png',
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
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
      },
    );
  }
}
