import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/shop_square_card.dart';
import 'package:flutter/material.dart';

import 'package:active_ecommerce_cms_demo_app/data_model/shop_response.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class TopSellers extends StatefulWidget {
  const TopSellers({super.key});

  @override
  State<TopSellers> createState() => _TopSellersState();
}

class _TopSellersState extends State<TopSellers> with SafeSetStateMixin<TopSellers>{
  ScrollController? _scrollController;
  List<Shop> topSellers = [];
  bool isInit = false;
  String? _errorMessage;

  Future<void> getTopSellers() async {
    try {
      final response = await ShopRepository().topSellers();
      debugPrint('========== TOP SELLERS PAGE RESPONSE ==========', wrapWidth: 120);
      debugPrint(
        'success=${response.success}, status=${response.status}, '
        'sellers=${response.shops?.length ?? 0}',
        wrapWidth: 120,
      );
      debugPrint('===============================================', wrapWidth: 120);

      if (!mounted) return;
      setState(() {
        isInit = true;
        _errorMessage = null;
        topSellers.addAll(response.shops ?? []);
      });
    } catch (error, stackTrace) {
      debugPrint('========== TOP SELLERS PAGE ERROR ==========', wrapWidth: 120);
      debugPrint('ERROR: $error', wrapWidth: 120);
      debugPrintStack(stackTrace: stackTrace);
      debugPrint('============================================', wrapWidth: 120);

      if (!mounted) return;
      setState(() {
        isInit = true;
        _errorMessage = 'تعذر تحميل البائعين الأكثر مبيعًا';
      });
    }
  }

  clearAll() {
    isInit = false;
    _errorMessage = null;
    topSellers.clear();
    setState(() {});
  }

  Future<void> onRefresh() async {
    clearAll();

    return await getTopSellers();
  }

  @override
  void initState() {
    super.initState();
    getTopSellers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyTheme.mainColor,
      appBar: buildAppBar(context),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            child: buildTopSellerList(context)),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      // centerTitle: true,
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.arrow_back,
          color: MyTheme.dark_font_grey,
          size: 20,
        ),
        onPressed: () => UsefulElements.safePop(context),
      ),
      title: Text(
        LangText(context).local.top_sellers_ucf,
        style: TextStyle(
            fontSize: 16,
            color: MyTheme.dark_font_grey,
            fontWeight: FontWeight.bold),
      ),
      elevation: 0.0,
      scrolledUnderElevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget buildTopSellerList(context) {
    if (isInit) {
      if (_errorMessage != null) {
        return Center(child: Text(_errorMessage!));
      }

      if (topSellers.isEmpty) {
        return Center(
          child: Text(
            'لا توجد متاجر أو بائعون في قائمة الأكثر مبيعًا حاليًا',
            textAlign: TextAlign.center,
          ),
        );
      }

      return GridView.builder(
        // 2
        //addAutomaticKeepAlives: true,
        itemCount: topSellers.length,
        controller: _scrollController,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.68),
        padding: EdgeInsets.only(top: 20, bottom: 10, left: 18, right: 18),
        physics: NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemBuilder: (context, index) {
          // 3
          return ShopSquareCard(
            id: topSellers[index].id,
            shopSlug: topSellers[index].slug ?? "",
            image: topSellers[index].logo,
            name: topSellers[index].name,
            stars: double.parse(topSellers[index].rating.toString()),
          );
        },
      );
    } else {
      return ShimmerHelper()
          .buildSquareGridShimmer(scontroller: _scrollController);
    }
  }
}
