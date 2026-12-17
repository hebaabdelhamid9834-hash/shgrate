import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/seller_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class ShopSquareCard extends StatefulWidget {
  final int? id;
  final String? image;
  final String shopSlug;
  final String? name;
  final double? stars;

  const ShopSquareCard({
    super.key,
    this.id,
    this.image,
    this.name,
    this.stars,
    required this.shopSlug,
  });

  @override
  _ShopSquareCardState createState() => _ShopSquareCardState();
}

class _ShopSquareCardState extends State<ShopSquareCard> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 12,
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
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SellerDetails(slug: widget.shopSlug),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: MyTheme.mainColor.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: MyTheme.light_grey, width: 1),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _buildImage(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _buildName(),
                const SizedBox(height: 6),
                _buildRating(),
                const SizedBox(height: 10),
                _buildVisitStoreButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _hasValidImageUrl(String? url) {
    final trimmed = (url ?? '').trim();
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

  Widget _buildImage() {
    if (!_hasValidImageUrl(widget.image)) {
      return Image.asset(
        'assets/placeholder.png',
        fit: BoxFit.contain,
      );
    }
    return FadeInImage.assetNetwork(
      placeholder: 'assets/placeholder.png',
      image: widget.image!.trim(),
      fit: BoxFit.contain,
      imageErrorBuilder: (_, __, ___) => Image.asset(
        'assets/placeholder.png',
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildName() {
    return Text(
      widget.name ?? '',
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      maxLines: 2,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontSize: 13.5,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildRating() {
    final rating = widget.stars ?? 0.0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        RatingBar(
          ignoreGestures: true,
          initialRating: rating,
          maxRating: 5,
          allowHalfRating: true,
          direction: Axis.horizontal,
          itemSize: 14.0,
          itemCount: 5,
          ratingWidget: RatingWidget(
            full: const Icon(Icons.star_rounded, color: Colors.amber),
            half: const Icon(Icons.star_half_rounded, color: Colors.amber),
            empty: const Icon(
              Icons.star_rounded,
              color: Color.fromRGBO(224, 224, 225, 1),
            ),
          ),
          onRatingUpdate: (_) {},
        ),
        if (rating > 0) ...[
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: MyTheme.font_grey,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVisitStoreButton() {
    return Container(
      height: 34,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(
          color: MyTheme.accent_color.withValues(alpha: 0.3),
        ),
        color: MyTheme.accent_color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        AppLocalizations.of(context).visit_store_ucf,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11.5,
          color: MyTheme.accent_color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
