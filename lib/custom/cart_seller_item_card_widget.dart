import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CartSellerItemCardWidget extends StatelessWidget {
  final int sellerIndex;
  final int itemIndex;
  final CartProvider cartProvider;

  const CartSellerItemCardWidget({
    super.key,
    required this.cartProvider,
    required this.sellerIndex,
    required this.itemIndex,
  });

  String _formatPrice(String? rawPrice) {
    final String value = rawPrice ?? "";
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  bool _hasValidImageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return false;
    }
    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    if (normalized.endsWith('/public')) return false;
    return Uri.tryParse(trimmed) != null;
  }

  @override
  Widget build(BuildContext context) {
    final cartItem = cartProvider.shopList[sellerIndex].cartItems[itemIndex];
    final bool isOutOfStock =
        (cartItem.digital ?? 0) == 0 && (cartItem.stock ?? 0) == 0;
    final bool showQuantityControls =
        !isOutOfStock && (cartItem.digital ?? 0) != 1;
    final bool canEditQuantity = (cartItem.auctionProduct ?? 0) == 0;
    final bool isOpening = cartProvider.isOpeningProduct(cartItem.productId);
    final String thumbnailUrl = cartItem.productThumbnailImage ?? "";
    final String variationText = (cartItem.variation ?? "").trim();

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 112),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isOutOfStock
                ? const Color(0xffE62E04).withOpacity(0.35)
                : MyTheme.light_grey,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: isOpening
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    cartProvider.openProductDetails(context, cartItem);
                  },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
            Container(
              width: 88,
              height: 88,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: MyTheme.mainColor.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: _hasValidImageUrl(thumbnailUrl)
                        ? FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: thumbnailUrl.trim(),
                            fit: BoxFit.contain,
                            imageErrorBuilder: (_, __, ___) => Image.asset(
                              'assets/placeholder.png',
                              fit: BoxFit.contain,
                            ),
                          )
                        : Image.asset(
                            'assets/placeholder.png',
                            fit: BoxFit.contain,
                          ),
                  ),
                  if (isOutOfStock)
                    Container(
                      color: Colors.black.withOpacity(0.62),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xffE62E04),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            app_language_rtl.$ == true
                                ? 'نفدت الكمية'
                                : 'Out of Stock',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (isOpening)
                    Container(
                      color: Colors.white.withOpacity(0.75),
                      child: const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: MyTheme.accent_color,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          cartItem.productName ?? "",
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 13.5,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: const Color(0xffE62E04).withOpacity(0.08),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            cartProvider.onPressDelete(
                              context,
                              cartItem.id.toString(),
                            );
                          },
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Center(
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: Color(0xffE62E04),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (variationText.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: MyTheme.mainColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        variationText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MyTheme.font_grey,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            _formatPrice(cartItem.price),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(
                              color: MyTheme.accent_color,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (showQuantityControls) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {},
                            child: Container(
                              height: 36,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: MyTheme.mainColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildQtyCircleButton(
                                    icon: Icons.remove_rounded,
                                    enabled: canEditQuantity,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      cartProvider.onQuantityDecrease(
                                        context,
                                        sellerIndex,
                                        itemIndex,
                                      );
                                    },
                                  ),
                                  SizedBox(
                                    width: 34,
                                    child: Center(
                                      child: Text(
                                        "${cartItem.quantity ?? 1}",
                                        style: TextStyle(
                                          color: MyTheme.dark_font_grey,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  _buildQtyCircleButton(
                                    icon: Icons.add_rounded,
                                    enabled: canEditQuantity,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      cartProvider.onQuantityIncrease(
                                        context,
                                        sellerIndex,
                                        itemIndex,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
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

  Widget _buildQtyCircleButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 4,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: enabled ? MyTheme.accent_color : MyTheme.grey_153,
            ),
          ),
        ),
      ),
    );
  }
}
