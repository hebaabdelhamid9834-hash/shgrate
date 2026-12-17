import 'package:active_ecommerce_cms_demo_app/presenter/cart_provider.dart';
import 'package:flutter/material.dart';

import 'package:active_ecommerce_cms_demo_app/custom/cart_seller_item_card_widget.dart';

class CartSellerItemListWidget extends StatelessWidget {
  final int sellerIndex;
  final CartProvider cartProvider;
  final BuildContext? context;

  const CartSellerItemListWidget({
    super.key,
    required this.sellerIndex,
    required this.cartProvider,
    this.context,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: cartProvider.shopList[sellerIndex].cartItems.length,
      scrollDirection: Axis.vertical,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) {
        final cartItem = cartProvider.shopList[sellerIndex].cartItems[index];
        return CartSellerItemCardWidget(
          key: ValueKey(cartItem.id ?? '${sellerIndex}_$index'),
          sellerIndex: sellerIndex,
          itemIndex: index,
          cartProvider: cartProvider,
        );
      },
    );
  }
}
