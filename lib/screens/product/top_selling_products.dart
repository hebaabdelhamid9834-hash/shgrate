import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/product_mini_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

class TopSellingProducts extends StatefulWidget {
  const TopSellingProducts({super.key});

  @override
  _TopSellingProductsState createState() => _TopSellingProductsState();
}

class _TopSellingProductsState extends State<TopSellingProducts> {
  ScrollController? _scrollController;
  late Future<ProductMiniResponse> _bestSellingProductsFuture;

  @override
  void initState() {
    super.initState();
    _bestSellingProductsFuture = _loadBestSellingProducts();
  }

  Future<ProductMiniResponse> _loadBestSellingProducts() async {
    debugPrint('========== BEST SELLING PAGE REQUEST ==========', wrapWidth: 120);
    try {
      final response = await ProductRepository().getBestSellingProducts();
      debugPrint(
        'PARSED: success=${response.success}, status=${response.status}, '
        'products=${response.products?.length ?? 0}, '
        'total=${response.meta?.total}',
        wrapWidth: 120,
      );
      debugPrint('===============================================', wrapWidth: 120);
      return response;
    } catch (error, stackTrace) {
      debugPrint('ERROR: $error', wrapWidth: 120);
      debugPrintStack(stackTrace: stackTrace);
      debugPrint('===============================================', wrapWidth: 120);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: buildProductList(context),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      scrolledUnderElevation: 0.0,
      // centerTitle: true,
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          app_language_rtl.$! ? Icons.arrow_forward : Icons.arrow_back,
          color: MyTheme.dark_font_grey,
          size: 20,
        ),
        onPressed: () => UsefulElements.safePop(context),
      ),
      title: Text(
        AppLocalizations.of(context).top_selling_products_ucf,
        style: TextStyle(
          fontSize: 16,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.bold,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildProductList(BuildContext context) {
    return FutureBuilder<ProductMiniResponse>(
      future: _bestSellingProductsFuture,
      builder: (context, AsyncSnapshot<ProductMiniResponse> snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذر تحميل المنتجات الأكثر مبيعًا',
                textAlign: TextAlign.center,
              ),
            ),
          );
        } else if (snapshot.hasData) {
          final products = snapshot.data?.products ?? const <Product>[];
          if (products.isEmpty) {
            return const Center(
              child: Text('لا توجد منتجات مباعة حاليًا'),
            );
          }

          return SingleChildScrollView(
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              itemCount: products.length,
              shrinkWrap: true,
              padding: EdgeInsets.only(
                top: 20.0,
                bottom: 10,
                left: 18,
                right: 18,
              ),
              physics: NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                // 3
                return ProductCard(
                  id: products[index].id,
                  slug: products[index].slug ?? '',
                  image: products[index].thumbnail_image,
                  name: products[index].name,
                  main_price: products[index].main_price,
                  stroked_price: products[index].stroked_price,
                  has_discount: products[index].has_discount ?? false,
                  discount: products[index].discount,
                  is_wholesale: products[index].isWholesale,
                );
              },
            ),
          );
        } else {
          return ShimmerHelper().buildProductGridShimmer(
            scontroller: _scrollController,
          );
        }
      },
    );
  }
}
