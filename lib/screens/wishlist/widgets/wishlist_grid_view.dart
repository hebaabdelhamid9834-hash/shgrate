import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class WishListGridView extends StatelessWidget {
  const WishListGridView({
    super.key,
    required List wishlistItems,
    this.onRemoveItem,
    this.onProductReturn,
  }) : _wishlistItems = wishlistItems;

  final List _wishlistItems;
  final Future<void> Function(int index)? onRemoveItem;
  final VoidCallback? onProductReturn;

  String _formatPrice(String? rawPrice) {
    final String value = (rawPrice ?? '').trim();
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      itemCount: _wishlistItems.length,
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final item = _wishlistItems[index];
        final product = item.product;
        final String slug = (product?.slug ?? '').toString();
        final String imageUrl = (product?.thumbnail_image ?? '').toString().trim();
        final String name = (product?.name ?? '').toString();
        final String price = _formatPrice(product?.base_price?.toString());

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: slug.isEmpty
                ? null
                : () async {
                    HapticFeedback.selectionClick();
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetails(slug: slug),
                      ),
                    );
                    onProductReturn?.call();
                  },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: MyTheme.light_grey),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          width: double.infinity,
                          color: MyTheme.mainColor.withValues(alpha: 0.45),
                          child: imageUrl.isEmpty
                              ? Image.asset(
                                  'assets/placeholder.png',
                                  fit: BoxFit.cover,
                                )
                              : FadeInImage.assetNetwork(
                                  placeholder: 'assets/placeholder.png',
                                  image: imageUrl,
                                  fit: BoxFit.cover,
                                  imageErrorBuilder: (_, __, ___) =>
                                      Image.asset(
                                    'assets/placeholder.png',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                        ),
                      ),
                      if (onRemoveItem != null)
                        PositionedDirectional(
                          top: 4,
                          end: 4,
                          child: Semantics(
                            button: true,
                            label: isRtl
                                ? 'إزالة من المفضلة'
                                : 'Remove from wishlist',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  onRemoveItem?.call(index);
                                },
                                customBorder: const CircleBorder(),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.94),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: MyTheme.light_grey,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.favorite_rounded,
                                        color: MyTheme.brick_red,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
