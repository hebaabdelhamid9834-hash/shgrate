import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_cms_demo_app/single_banner/photo_provider.dart';
import 'package:go_router/go_router.dart';

class PhotoWidget extends StatefulWidget {
  const PhotoWidget({super.key});

  @override
  _PhotoWidgetState createState() => _PhotoWidgetState();
}

class _PhotoWidgetState extends State<PhotoWidget>
    with SafeSetStateMixin<PhotoWidget> {
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  void _loadPhotos() async {
    try {
      await Provider.of<PhotoProvider>(context, listen: false).fetchPhotos();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String extractSlug(String url) {
    try {
      final uri = Uri.parse(url);
      final segments = uri.pathSegments;
      final categoryIndex = segments.indexOf('category');
      if (categoryIndex != -1 && categoryIndex + 1 < segments.length) {
        return segments[categoryIndex + 1];
      }
    } catch (e) {
      print('Invalid URL: $e');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ShimmerHelper().buildBasicShimmer(height: 110, radius: 12),
      );
    }

    if (_hasError) {
      return const SizedBox.shrink();
    }

    return Consumer<PhotoProvider>(
      builder: (context, photoProvider, child) {
        if (photoProvider.singleBanner.isEmpty) {
          return const SizedBox.shrink();
        }

        final photoData = photoProvider.singleBanner.first;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Material(
                color: Colors.white,
                child: InkWell(
                  onTap: () {
                    final slug = extractSlug(photoData.url);
                    if (slug.isNotEmpty) {
                      context.go('/category/$slug');
                    }
                  },
                  child: (photoData.photo.isNotEmpty)
                      ? Image.network(
                          photoData.photo,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return ShimmerHelper().buildBasicShimmer(
                              height: 110,
                              radius: 16,
                            );
                          },
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/placeholder_rectangle.png',
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          'assets/placeholder_rectangle.png',
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
