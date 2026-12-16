import 'dart:async';
import 'dart:ui';

import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/review_repositories.dart';
import 'package:expandable/expandable.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class ProductReviews extends StatefulWidget {
  int? id;

  ProductReviews({super.key, this.id});

  @override
  _ProductReviewsState createState() => _ProductReviewsState();
}

class _ProductReviewsState extends State<ProductReviews> with SafeSetStateMixin<ProductReviews>{
  final TextEditingController _myReviewTextController = TextEditingController();
  final ScrollController _xcrollController = ScrollController();
  ScrollController scrollController = ScrollController();

  double _my_rating = 0.0;

  final List<dynamic> _reviewList = [];
  bool _isInitial = true;
  int _page = 1;
  int? _totalData = 0;
  bool _showLoadingContainer = false;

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

  fetchData() async {
    var reviewResponse = await ReviewRepository().getReviewResponse(
      widget.id,
      page: _page,
    );
    _reviewList.addAll(reviewResponse.reviews);
    _isInitial = false;
    _totalData = reviewResponse.meta.total;
    _showLoadingContainer = false;
    setState(() {});
  }

  reset() {
    _reviewList.clear();
    _isInitial = true;
    _totalData = 0;
    _page = 1;
    _showLoadingContainer = false;
    _my_rating = 0.0;
    _myReviewTextController.text = "";
    setState(() {});
  }

  Future<void> _onRefresh() async {
    reset();
    fetchData();
  }

  onTapReviewSubmit(context) async {
    if (is_logged_in.$ == false) {
      ToastComponent.showDialog(
        LangText(context).local.you_need_to_login_to_give_a_review,
      );
      return;
    }

    //return;
    var myReviewText = _myReviewTextController.text.toString();
    //print(chatText);
    if (myReviewText == "") {
      ToastComponent.showDialog(
        AppLocalizations.of(context).review_can_not_empty_warning,
      );
      return;
    } else if (_my_rating < 1.0) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).at_least_one_star_must_be_given,
      );
      return;
    }

    var reviewSubmitResponse = await ReviewRepository().getReviewSubmitResponse(
      widget.id,
      _my_rating.toInt(),
      myReviewText,
    );

    if (reviewSubmitResponse.result == false) {
      ToastComponent.showDialog(reviewSubmitResponse.message);
      return;
    }

    ToastComponent.showDialog(reviewSubmitResponse.message);

    reset();
    fetchData();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _xcrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: Stack(
          children: [
            RefreshIndicator(
              color: MyTheme.accent_color,
              backgroundColor: Colors.white,
              onRefresh: _onRefresh,
              displacement: 0,
              child: CustomScrollView(
                controller: _xcrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverList(
                    delegate: SliverChildListDelegate([
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: buildProductReviewsList(),
                      ),
                      const SizedBox(height: 165),
                    ]),
                  ),
                ],
              ),
            ),

            Align(
              alignment: Alignment.bottomCenter,
              child: buildBottomBar(context),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: buildLoadingContainer(),
            ),
          ],
        ),
      ),
    );
  }

  buildBottomBar(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.97),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: MyTheme.light_grey, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 18,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 12.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: MyTheme.light_grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  buildGiveReviewSection(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: MyTheme.dark_font_grey),
          onPressed: () => UsefulElements.safePop(context),
        ),
      ),
      title: Text(
        AppLocalizations.of(context).reviews_ucf,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: MyTheme.dark_font_grey,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: MyTheme.light_grey,
          height: 1.0,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget _buildRatingSummaryCard() {
    final int count = _reviewList.length;
    double sum = 0;
    final Map<int, int> counts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final r in _reviewList) {
      final double rating = (r.rating ?? 0).toDouble();
      sum += rating;
      final int star = rating.round().clamp(1, 5);
      counts[star] = (counts[star] ?? 0) + 1;
    }
    final double average = count > 0 ? sum / count : 0.0;
    final int totalDisplay = _totalData ?? count;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                average.toStringAsFixed(1),
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              RatingBar(
                itemSize: 16.0,
                ignoreGestures: true,
                initialRating: average,
                direction: Axis.horizontal,
                allowHalfRating: true,
                itemCount: 5,
                ratingWidget: RatingWidget(
                  full: const Icon(Icons.star_rounded, color: Colors.amber),
                  half:
                      const Icon(Icons.star_half_rounded, color: Colors.amber),
                  empty: const Icon(
                    Icons.star_rounded,
                    color: Color.fromRGBO(224, 224, 225, 1),
                  ),
                ),
                itemPadding: const EdgeInsets.symmetric(horizontal: 0.5),
                onRatingUpdate: (_) {},
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "$totalDisplay ${AppLocalizations.of(context).reviews_ucf}",
                  style: TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Container(
            height: 68,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            color: MyTheme.light_grey,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(5, (i) {
                final int star = 5 - i;
                final int starCount = counts[star] ?? 0;
                final double ratio = count > 0 ? starCount / count : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 14,
                        child: Text(
                          "$star",
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.star_rounded,
                          size: 13, color: Colors.amber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            height: 6,
                            color: MyTheme.mainColor,
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(
                              widthFactor: ratio,
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: MyTheme.golden,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 22,
                        child: Text(
                          "$starCount",
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  buildProductReviewsList() {
    if (_isInitial && _reviewList.isEmpty) {
      return SingleChildScrollView(
        child: ShimmerHelper().buildListShimmer(
          item_count: 10,
          item_height: 88.0,
        ),
      );
    } else if (_reviewList.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildRatingSummaryCard(),
          ListView.builder(
            controller: scrollController,
            itemCount: _reviewList.length,
            scrollDirection: Axis.vertical,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return buildProductReviewsItem(index);
            },
          ),
        ],
      );
    } else if (_totalData == 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 52.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 38),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.accent_color.withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.rate_review_rounded,
                  size: 32,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).no_reviews_yet_be_the_first,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      return Container(); // should never be happening
    }
  }

  buildProductReviewsItem(index) {
    final double itemRating = (_reviewList[index].rating ?? 0).toDouble();
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: MyTheme.light_grey,
                    width: 1,
                  ),
                ),
                child: ClipOval(
                  child: FadeInImage.assetNetwork(
                    placeholder: 'assets/placeholder.png',
                    image: _reviewList[index].avatar,
                    fit: BoxFit.cover,
                    imageErrorBuilder: (_, __, ___) => Image.asset(
                      'assets/placeholder.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _reviewList[index].user_name,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _reviewList[index].time,
                      style: TextStyle(
                        color: MyTheme.medium_grey,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xffFFF4E8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Colors.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      itemRating.toStringAsFixed(1),
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          buildExpandableDescription(index),
        ],
      ),
    );
  }

  ExpandableNotifier buildExpandableDescription(index) {
    return ExpandableNotifier(
      child: ScrollOnExpand(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expandable(
              collapsed: Text(
                _reviewList[index].comment,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
              expanded: Text(
                _reviewList[index].comment,
                style: TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),
            if (_reviewList[index].comment.length > 100)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Builder(
                    builder: (context) {
                      var controller = ExpandableController.of(context)!;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          controller.toggle();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: MyTheme.mainColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            !controller.expanded
                                ? AppLocalizations.of(context).view_more
                                : AppLocalizations.of(context).show_less_ucf,
                            style: const TextStyle(
                              color: MyTheme.accent_color,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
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
          _totalData == _reviewList.length ? AppLocalizations.of(context).no_more_reviews_ucf : AppLocalizations.of(context).loading_more_reviews_ucf,
        ),
      ),
    );
  }

  buildGiveReviewSection(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RatingBar.builder(
                itemSize: 28.0,
                initialRating: _my_rating,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: false,
                itemCount: 5,
                glowColor: Colors.amber,
                itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                itemBuilder: (context, _) {
                  return const Icon(Icons.star_rounded, color: Colors.amber);
                },
                onRatingUpdate: (rating) {
                  setState(() {
                    _my_rating = rating;
                  });
                },
              ),
              if (_my_rating > 0) ...[
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xffFFF4E8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    "${_my_rating.toInt()} / 5",
                    style: TextStyle(
                      color: MyTheme.golden,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46, maxHeight: 96),
                child: TextField(
                  autofocus: false,
                  maxLines: null,
                  inputFormatters: [LengthLimitingTextInputFormatter(125)],
                  controller: _myReviewTextController,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: MyTheme.dark_font_grey,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: MyTheme.mainColor,
                    hintText:
                        AppLocalizations.of(context).type_your_review_here,
                    hintStyle: TextStyle(
                      fontSize: 13.5,
                      color: MyTheme.font_grey,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                        color: MyTheme.light_grey,
                        width: 1.0,
                      ),
                      borderRadius:
                          const BorderRadius.all(Radius.circular(24.0)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(
                        color: MyTheme.accent_color,
                        width: 1.2,
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(24.0)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 11.0,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: MyTheme.accent_color,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTapReviewSubmit(context);
                },
                child: const SizedBox(
                  width: 46,
                  height: 46,
                  child: Center(
                    child: Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

//
// import 'dart:async';
// import 'dart:ui';
//
// import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
// import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
// import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
// import 'package:active_ecommerce_cms_demo_app/repositories/review_repositories.dart';
// import 'package:expandable/expandable.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
// import 'package:flutter_rating_bar/flutter_rating_bar.dart';
//
// import '../../custom/lang_text.dart';
//
// class ProductReviews extends StatefulWidget {
//   int? id;
//
//   ProductReviews({super.key, this.id});
//
//   @override
//   _ProductReviewsState createState() => _ProductReviewsState();
// }
//
// class _ProductReviewsState extends State<ProductReviews> {
//   final TextEditingController _myReviewTextController = TextEditingController();
//   final ScrollController _xcrollController = ScrollController();
//   ScrollController scrollController = ScrollController();
//
//   double _my_rating = 0.0;
//
//   final List<dynamic> _reviewList = [];
//   bool _isInitial = true;
//   int _page = 1;
//   int? _totalData = 0;
//   bool _showLoadingContainer = false;
//
//   @override
//   void initState() {
//     super.initState();
//
//     fetchData();
//
//     _xcrollController.addListener(() {
//       if (_xcrollController.position.pixels ==
//           _xcrollController.position.maxScrollExtent) {
//         setState(() {
//           _page++;
//         });
//         _showLoadingContainer = true;
//         fetchData();
//       }
//     });
//   }
//
//   //<<<------------- CORRECTED METHOD HERE ------------- >>>
//   fetchData() async {
//     var reviewResponse = await ReviewRepository().getReviewResponse(
//       widget.id,
//       page: _page,
//     );
//
//     // Check if the reviews list from the response is not null before adding
//     if (reviewResponse.reviews != null) {
//       _reviewList.addAll(reviewResponse.reviews!);
//     }
//     _isInitial = false;
//     // Also, a good practice to check meta before accessing its properties
//     if (reviewResponse.meta != null) {
//       _totalData = reviewResponse.meta!.total;
//     }
//
//     _showLoadingContainer = false;
//     setState(() {});
//   }
//   //<<<--------------------------------------------------- >>>
//
//   reset() {
//     _reviewList.clear();
//     _isInitial = true;
//     _totalData = 0;
//     _page = 1;
//     _showLoadingContainer = false;
//     _my_rating = 0.0;
//     _myReviewTextController.text = "";
//     setState(() {});
//   }
//
//   Future<void> _onRefresh() async {
//     reset();
//     fetchData();
//   }
//
//   onTapReviewSubmit(context) async {
//     if (is_logged_in.$ == false) {
//       ToastComponent.showDialog(
//         LangText(context).local.you_need_to_login_to_give_a_review,
//       );
//       return;
//     }
//
//     var myReviewText = _myReviewTextController.text.toString();
//     if (myReviewText.isEmpty) {
//       ToastComponent.showDialog(
//         AppLocalizations.of(context).review_can_not_empty_warning,
//       );
//       return;
//     } else if (_my_rating < 1.0) {
//       ToastComponent.showDialog(
//         AppLocalizations.of(context).at_least_one_star_must_be_given,
//       );
//       return;
//     }
//
//     var reviewSubmitResponse = await ReviewRepository().getReviewSubmitResponse(
//       widget.id,
//       _my_rating.toInt(),
//       myReviewText,
//     );
//
//     if (reviewSubmitResponse.result == false) {
//       ToastComponent.showDialog(reviewSubmitResponse.message);
//       return;
//     }
//
//     ToastComponent.showDialog(reviewSubmitResponse.message);
//
//     reset();
//     fetchData();
//   }
//
//   @override
//   void dispose() {
//     _xcrollController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Directionality(
//       textDirection:
//       app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
//       child: Scaffold(
//         backgroundColor: Colors.white,
//         appBar: buildAppBar(context),
//         body: Stack(
//           children: [
//             RefreshIndicator(
//               color: MyTheme.accent_color,
//               backgroundColor: Colors.white,
//               onRefresh: _onRefresh,
//               displacement: 0,
//               child: CustomScrollView(
//                 controller: _xcrollController,
//                 physics: const BouncingScrollPhysics(
//                   parent: AlwaysScrollableScrollPhysics(),
//                 ),
//                 slivers: [
//                   SliverList(
//                     delegate: SliverChildListDelegate([
//                       Padding(
//                         padding: const EdgeInsets.all(16.0),
//                         child: buildProductReviewsList(),
//                       ),
//                       Container(height: 120),
//                     ]),
//                   ),
//                 ],
//               ),
//             ),
//             Align(
//               alignment: Alignment.bottomCenter,
//               child: buildBottomBar(context),
//             ),
//             Align(
//               alignment: Alignment.bottomCenter,
//               child: buildLoadingContainer(),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   buildBottomBar(BuildContext context) {
//     return ClipRRect(
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
//         child: Container(
//           decoration: BoxDecoration(color: Colors.white54.withOpacity(0.6)),
//           height: 120,
//           child: Padding(
//             padding: const EdgeInsets.only(
//               top: 8.0,
//               bottom: 8.0,
//               left: 16.0,
//               right: 16.0,
//             ),
//             child: buildGiveReviewSection(context),
//           ),
//         ),
//       ),
//     );
//   }
//
//   AppBar buildAppBar(BuildContext context) {
//     return AppBar(
//       backgroundColor: Colors.white,
//       centerTitle: true,
//       leading: Builder(
//         builder: (context) => IconButton(
//           icon: Icon(CupertinoIcons.arrow_left, color: MyTheme.dark_grey),
//           onPressed: () => Navigator.of(context).pop(),
//         ),
//       ),
//       title: Text(
//         AppLocalizations.of(context).reviews_ucf,
//         style: TextStyle(fontSize: 16, color: MyTheme.accent_color),
//       ),
//       elevation: 0.0,
//       titleSpacing: 0,
//     );
//   }
//
//   buildProductReviewsList() {
//     if (_isInitial && _reviewList.isEmpty) {
//       return SingleChildScrollView(
//         child: ShimmerHelper().buildListShimmer(
//           item_count: 10,
//           item_height: 75.0,
//         ),
//       );
//     } else if (_reviewList.isNotEmpty) {
//       return SingleChildScrollView(
//         child: ListView.builder(
//           controller: scrollController,
//           itemCount: _reviewList.length,
//           scrollDirection: Axis.vertical,
//           physics: NeverScrollableScrollPhysics(),
//           shrinkWrap: true,
//           itemBuilder: (context, index) {
//             return Padding(
//               padding: const EdgeInsets.only(bottom: 0.0),
//               child: buildProductReviewsItem(index),
//             );
//           },
//         ),
//       );
//     } else if (_totalData == 0) {
//       return SizedBox(
//         height: 300,
//         child: Center(
//           child: Text(
//             AppLocalizations.of(context).no_reviews_yet_be_the_first,
//           ),
//         ),
//       );
//     } else {
//       return Container(); // should never be happening
//     }
//   }
//
//   buildProductReviewsItem(index) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.start,
//             children: <Widget>[
//               Container(
//                 width: 40,
//                 height: 40,
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(35),
//                   border: Border.all(
//                     color: Color.fromRGBO(112, 112, 112, .3),
//                     width: 1,
//                   ),
//                 ),
//                 child: ClipRRect(
//                   borderRadius: BorderRadius.circular(35),
//                   child: FadeInImage.assetNetwork(
//                     placeholder: 'assets/placeholder.png',
//                     image: _reviewList[index].avatar,
//                     fit: BoxFit.cover,
//                   ),
//                 ),
//               ),
//               Column(
//                 children: [
//                   SizedBox(
//                     width: 180,
//                     child: Padding(
//                       padding: EdgeInsets.only(left: 16.0),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         mainAxisSize: MainAxisSize.max,
//                         children: [
//                           Text(
//                             _reviewList[index].user_name,
//                             textAlign: TextAlign.left,
//                             overflow: TextOverflow.ellipsis,
//                             maxLines: 1,
//                             style: TextStyle(
//                               color: MyTheme.font_grey,
//                               fontSize: 13,
//                               height: 1.6,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                           Padding(
//                             padding: const EdgeInsets.only(bottom: 4.0),
//                             child: Text(
//                               _reviewList[index].time,
//                               style: TextStyle(color: MyTheme.medium_grey),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               Spacer(),
//               Padding(
//                 padding: const EdgeInsets.only(
//                   top: 0.0,
//                   bottom: 0.0,
//                   left: 16.0,
//                 ),
//                 child: RatingBar(
//                   itemSize: 12.0,
//                   ignoreGestures: true,
//                   initialRating: _reviewList[index].rating.toDouble(),
//                   direction: Axis.horizontal,
//                   allowHalfRating: false,
//                   itemCount: 5,
//                   ratingWidget: RatingWidget(
//                     full: Icon(Icons.star, color: Colors.amber),
//                     half: Icon(Icons.star_half, color: Colors.amber),
//                     empty: Icon(
//                       Icons.star,
//                       color: Color.fromRGBO(224, 224, 225, 1),
//                     ),
//                   ),
//                   itemPadding: EdgeInsets.only(right: 1.0),
//                   onRatingUpdate: (rating) {
//                     //print(rating);
//                   },
//                 ),
//               ),
//             ],
//           ),
//           Padding(
//             padding: const EdgeInsets.only(left: 56.0),
//             child: buildExpandableDescription(index),
//           ),
//         ],
//       ),
//     );
//   }
//
//   ExpandableNotifier buildExpandableDescription(index) {
//     return ExpandableNotifier(
//       child: ScrollOnExpand(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: <Widget>[
//             Expandable(
//               collapsed: SizedBox(
//                 height: _reviewList[index].comment.length > 100 ? 32 : 16,
//                 child: Text(
//                   _reviewList[index].comment,
//                   style: TextStyle(color: MyTheme.font_grey),
//                 ),
//               ),
//               expanded: Container(
//                 child: Text(
//                   _reviewList[index].comment,
//                   style: TextStyle(color: MyTheme.font_grey),
//                 ),
//               ),
//             ),
//             _reviewList[index].comment.length > 100
//                 ? Row(
//               mainAxisAlignment: MainAxisAlignment.end,
//               children: <Widget>[
//                 Builder(
//                   builder: (context) {
//                     var controller = ExpandableController.of(context)!;
//                     return Btn.basic(
//                       child: Text(
//                         !controller.expanded
//                             ? AppLocalizations.of(context).view_more
//                             : AppLocalizations.of(context).show_less_ucf,
//                         style: TextStyle(
//                           color: MyTheme.font_grey,
//                           fontSize: 11,
//                         ),
//                       ),
//                       onPressed: () {
//                         controller.toggle();
//                       },
//                     );
//                   },
//                 ),
//               ],
//             )
//                 : Container(),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Container buildLoadingContainer() {
//     return Container(
//       height: _showLoadingContainer ? 36 : 0,
//       width: double.infinity,
//       color: Colors.white,
//       child: Center(
//         child: Text(
//           _totalData == _reviewList.length
//               ? AppLocalizations.of(context).no_more_reviews_ucf
//               : AppLocalizations.of(context).loading_more_reviews_ucf,
//         ),
//       ),
//     );
//   }
//
//   buildGiveReviewSection(BuildContext context) {
//     return Column(
//       children: [
//         Padding(
//           padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
//           child: RatingBar.builder(
//             itemSize: 20.0,
//             initialRating: _my_rating,
//             minRating: 1,
//             direction: Axis.horizontal,
//             allowHalfRating: false,
//             itemCount: 5,
//             glowColor: Colors.amber,
//             itemPadding: EdgeInsets.symmetric(horizontal: 4.0),
//             itemBuilder: (context, _) {
//               return Icon(Icons.star, color: Colors.amber);
//             },
//             onRatingUpdate: (rating) {
//               setState(() {
//                 _my_rating = rating;
//               });
//             },
//           ),
//         ),
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//           children: [
//             SizedBox(
//               height: 40,
//               width: (MediaQuery.of(context).size.width - 32) * (4 / 5),
//               child: TextField(
//                 autofocus: false,
//                 maxLines: null,
//                 inputFormatters: [LengthLimitingTextInputFormatter(125)],
//                 controller: _myReviewTextController,
//                 decoration: InputDecoration(
//                   filled: true,
//                   fillColor: Color.fromRGBO(251, 251, 251, 1),
//                   hintText: AppLocalizations.of(context).type_your_review_here,
//                   hintStyle: TextStyle(
//                     fontSize: 14.0,
//                     color: MyTheme.textfield_grey,
//                   ),
//                   enabledBorder: OutlineInputBorder(
//                     borderSide: BorderSide(
//                       color: MyTheme.textfield_grey,
//                       width: 0.5,
//                     ),
//                     borderRadius: const BorderRadius.all(Radius.circular(35.0)),
//                   ),
//                   focusedBorder: OutlineInputBorder(
//                     borderSide: BorderSide(
//                       color: MyTheme.medium_grey,
//                       width: 0.5,
//                     ),
//                     borderRadius: const BorderRadius.all(Radius.circular(35.0)),
//                   ),
//                   contentPadding: EdgeInsets.symmetric(horizontal: 16.0),
//                 ),
//               ),
//             ),
//             Padding(
//               padding: const EdgeInsets.all(8.0),
//               child: GestureDetector(
//                 onTap: () {
//                   onTapReviewSubmit(context);
//                 },
//                 child: Container(
//                   width: 40,
//                   height: 40,
//                   margin: EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
//                   decoration: BoxDecoration(
//                     color: MyTheme.accent_color,
//                     borderRadius: BorderRadius.circular(35),
//                     border: Border.all(
//                       color: Color.fromRGBO(112, 112, 112, .3),
//                       width: 1,
//                     ),
//                   ),
//                   child: Center(
//                     child: Icon(Icons.send, color: Colors.white, size: 16),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }
// }
