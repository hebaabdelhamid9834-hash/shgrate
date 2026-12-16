import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class InhouseProducts extends StatefulWidget {
  const InhouseProducts({super.key});

  @override
  State<InhouseProducts> createState() => _InhouseProductsState();
}

class _InhouseProductsState extends State<InhouseProducts> with SafeSetStateMixin<InhouseProducts>{
  final ScrollController _scrollController = ScrollController();
  final ScrollController _xcrollController = ScrollController();

  final List<dynamic> _inhouseProductList = [];
  bool _isFetch = true;
  int _page = 1;
  int? _totalData = 0;
  bool _showLoadingContainer = false;

  fetchData() async {
    var productResponse = await ProductRepository().getInHouseProducts(
      page: _page,
    );
    _inhouseProductList.addAll(productResponse.products!);
    _isFetch = false;
    _totalData = productResponse.meta!.total;
    _showLoadingContainer = false;
    setState(() {});
  }

  reset() {
    _inhouseProductList.clear();
    _isFetch = true;
    _totalData = 0;
    _page = 1;
    _showLoadingContainer = false;
    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    fetchData();
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    fetchData();

    _xcrollController.addListener(() {
      if (_xcrollController.position.pixels == _xcrollController.position.maxScrollExtent) {
        setState(() {
          _page++;
        });
        _showLoadingContainer = true;
        fetchData();
      }
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _scrollController.dispose();
    _xcrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: buildAppBar(context),
        body: Stack(
          children: [
            buildInhouserProductList(context),
            Align(
              alignment: Alignment.bottomCenter,
              child: buildLoadingContainer(),
            ),
          ],
        ),
      ),
    );
  }

  Container buildLoadingContainer() {
    return Container(
      height: _showLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(
          _totalData == _inhouseProductList.length ? AppLocalizations.of(context).no_more_products_ucf : AppLocalizations.of(context).loading_more_products_ucf,
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      // centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back, color: MyTheme.dark_grey),
          onPressed: () => UsefulElements.safePop(context),
        ),
      ),
      title: Text(
        LangText(context).local.in_house_products_ucf,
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

  buildInhouserProductList(context) {
    if (_isFetch && _inhouseProductList.isEmpty) {
      return SingleChildScrollView(
        child: ShimmerHelper().buildProductGridShimmer(
          scontroller: _scrollController,
        ),
      );
    } else if (_inhouseProductList.isNotEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        displacement: 0,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          controller: _xcrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: MasonryGridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            itemCount: _inhouseProductList.length,
            shrinkWrap: true,
            padding: EdgeInsets.only(
              top: 20.0,
              bottom: 10,
              left: 18,
              right: 18,
            ),
            physics: NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              return ProductCard(
                id: _inhouseProductList[index].id,
                slug: _inhouseProductList[index].slug,
                image: _inhouseProductList[index].thumbnail_image,
                name: _inhouseProductList[index].name,
                main_price: _inhouseProductList[index].main_price,
                stroked_price: _inhouseProductList[index].stroked_price,
                has_discount: _inhouseProductList[index].has_discount,
                discount: _inhouseProductList[index].discount,
                is_wholesale: _inhouseProductList[index].isWholesale,
              );
            },
          ),
        ),
      );
    } else if (_totalData == 0) {
      return Center(
        child: Text(AppLocalizations.of(context).no_data_is_available),
      );
    } else {
      return Container(); // should never be happening
    }
  }
}
