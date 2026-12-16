// import 'package:active_ecommerce_cms_demo_app/custom/box_decorations.dart';
// import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
// import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
// import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
// import 'package:flutter/material.dart';

// import '../helpers/shared_value_helper.dart';

// class MiniProductCard extends StatefulWidget {
//   int? id;
//   String slug;
//   String? image;
//   String? name;
//   String? main_price;
//   String? stroked_price;
//   bool? has_discount;
//   bool? is_wholesale;
//   var discount;
//   MiniProductCard({
//     Key? key,
//     this.id,
//     required this.slug,
//     this.image,
//     this.name,
//     this.main_price,
//     this.stroked_price,
//     this.has_discount,
//     this.is_wholesale = false,
//     this.discount,
//   }) : super(key: key);

//   @override
//   _MiniProductCardState createState() => _MiniProductCardState();
// }

// class _MiniProductCardState extends State<MiniProductCard> {
//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: () {
//         Navigator.push(context, MaterialPageRoute(builder: (context) {
//           return ProductDetails(
//             slug: widget.slug,
//           );
//         }));
//       },
//       child: Container(
//         width: 135,
//         decoration: BoxDecorations.buildBoxDecoration_1(),
//         child: Stack(children: [
//           Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisSize: MainAxisSize.min,
//               children: <Widget>[
//                 AspectRatio(
//                   aspectRatio: 1,
//                   child: Container(
//                       width: double.infinity,
//                       child: ClipRRect(
//                           borderRadius: BorderRadius.vertical(
//                               top: Radius.circular(6), bottom: Radius.zero),
//                           child: FadeInImage.assetNetwork(
//                             placeholder: 'assets/placeholder.png',
//                             image: widget.image!,
//                             fit: BoxFit.cover,
//                           ))),
//                 ),
//                 Padding(
//                   padding: EdgeInsets.fromLTRB(8, 4, 8, 6),
//                   child: Text(
//                     widget.name!,
//                     overflow: TextOverflow.ellipsis,
//                     maxLines: 2,
//                     style: TextStyle(
//                         color: MyTheme.font_grey,
//                         fontSize: 12,
//                         height: 1.2,
//                         fontWeight: FontWeight.w400),
//                   ),
//                 ),
//                 widget.has_discount!
//                     ? Padding(
//                         padding: EdgeInsets.fromLTRB(8, 0, 8, 0),
//                         child: Text(
//                           SystemConfig.systemCurrency != null
//                               ? widget.stroked_price!.replaceAll(
//                                   SystemConfig.systemCurrency!.code!,
//                                   SystemConfig.systemCurrency!.symbol!)
//                               : widget.stroked_price!,
//                           maxLines: 1,
//                           style: TextStyle(
//                               decoration: TextDecoration.lineThrough,
//                               color: MyTheme.medium_grey,
//                               fontSize: 13,
//                               fontWeight: FontWeight.w600),
//                         ),
//                       )
//                     : Container(),
//                 Padding(
//                   padding: EdgeInsets.fromLTRB(8, 0, 8, 0),
//                   child: Text(
//                     SystemConfig.systemCurrency != null
//                         ? widget.main_price!.replaceAll(
//                             SystemConfig.systemCurrency!.code!,
//                             SystemConfig.systemCurrency!.symbol!)
//                         : widget.main_price!,
//                     maxLines: 1,
//                     style: TextStyle(
//                         color: MyTheme.accent_color,
//                         fontSize: 16,
//                         fontWeight: FontWeight.w700),
//                   ),
//                 ),
//               ]),

//           // discount and wholesale
//           Positioned.fill(
//             child: Align(
//               alignment: Alignment.topRight,
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.end,
//                 children: [
//                   if (widget.has_discount!)
//                     Container(
//                       padding:
//                           EdgeInsets.symmetric(horizontal: 12, vertical: 4),
//                       margin: EdgeInsets.only(bottom: 5),
//                       decoration: BoxDecoration(
//                         color: const Color(0xffe62e04),
//                         borderRadius: BorderRadius.only(
//                           topRight: Radius.circular(6.0),
//                           bottomLeft: Radius.circular(6.0),
//                         ),
//                         boxShadow: [
//                           BoxShadow(
//                             color: const Color(0x14000000),
//                             offset: Offset(-1, 1),
//                             blurRadius: 1,
//                           ),
//                         ],
//                       ),
//                       child: Text(
//                         widget.discount ?? "",
//                         style: TextStyle(
//                           fontSize: 10,
//                           color: const Color(0xffffffff),
//                           fontWeight: FontWeight.w700,
//                           height: 1.8,
//                         ),
//                         textHeightBehavior:
//                             TextHeightBehavior(applyHeightToFirstAscent: false),
//                         softWrap: false,
//                       ),
//                     ),
//                   Visibility(
//                     visible: whole_sale_addon_installed.$,
//                     child: widget.is_wholesale!
//                         ? Container(
//                             padding: EdgeInsets.symmetric(
//                                 horizontal: 12, vertical: 4),
//                             decoration: BoxDecoration(
//                               color: Colors.blueGrey,
//                               borderRadius: BorderRadius.only(
//                                 topRight: Radius.circular(6.0),
//                                 bottomLeft: Radius.circular(6.0),
//                               ),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: const Color(0x14000000),
//                                   offset: Offset(-1, 1),
//                                   blurRadius: 1,
//                                 ),
//                               ],
//                             ),
//                             child: Text(
//                               "Wholesale",
//                               style: TextStyle(
//                                 fontSize: 10,
//                                 color: const Color(0xffffffff),
//                                 fontWeight: FontWeight.w700,
//                                 height: 1.8,
//                               ),
//                               textHeightBehavior: TextHeightBehavior(
//                                   applyHeightToFirstAscent: false),
//                               softWrap: false,
//                             ),
//                           )
//                         : SizedBox.shrink(),
//                   )
//                 ],
//               ),
//             ),
//           ),

//           // whole sale
//         ]),
//       ),
//     );
//   }
// }

import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/product/product_details.dart';
import 'package:flutter/material.dart';

class MiniProductCard extends StatefulWidget {
  int? id;
  String slug;
  String? image;
  String? name;
  String? main_price;
  String? stroked_price;
  bool? has_discount;
  bool? is_wholesale;
  var discount;
  MiniProductCard({
    super.key,
    this.id,
    required this.slug,
    this.image,
    this.name,
    this.main_price,
    this.stroked_price,
    this.has_discount,
    this.is_wholesale = false,
    this.discount,
  });

  @override
  _MiniProductCardState createState() => _MiniProductCardState();
}

class _MiniProductCardState extends State<MiniProductCard> {
  @override
  Widget build(BuildContext context) {
    final formattedPrice = SystemConfig.systemCurrency != null
        ? (widget.main_price ?? '').replaceAll(
            SystemConfig.systemCurrency!.code!,
            SystemConfig.systemCurrency!.symbol!,
          )
        : (widget.main_price ?? '');
    final hasDiscount =
        (widget.has_discount ?? false) && (widget.discount?.toString().isNotEmpty ?? false);

    return SizedBox(
      width: 144,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: MyTheme.light_grey,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) {
                return ProductDetails(
                  slug: widget.slug,
                );
              }));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: AspectRatio(
                    aspectRatio: 1.18,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ColoredBox(
                            color: MyTheme.mainColor,
                            child: FadeInImage.assetNetwork(
                              placeholder: 'assets/placeholder.png',
                              image: widget.image ?? '',
                              fit: BoxFit.cover,
                              imageErrorBuilder: (_, __, ___) => Image.asset(
                                'assets/placeholder.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        if (hasDiscount)
                          PositionedDirectional(
                            top: 6,
                            start: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xffe62e04),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                widget.discount.toString(),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                                softWrap: false,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 30,
                        child: Text(
                          widget.name ?? '',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
                          textAlign: TextAlign.start,
                          style: const TextStyle(
                            color: MyTheme.font_grey_Light,
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formattedPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          color: Color(0xff000000),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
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
    );
  }
}
