import 'package:active_ecommerce_cms_demo_app/data_model/category_response.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/screens/category_list_n_product/category_products.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CategoryItemCardWidget extends StatelessWidget {
  final CategoryResponse categoryResponse;
  final int index;

  const CategoryItemCardWidget({
    super.key,
    required this.categoryResponse,
    required this.index,
  });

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
    return Uri.tryParse(trimmed)?.hasAuthority ?? false;
  }

  String? _resolveImageUrl(Category category) {
    if (_hasValidImageUrl(category.coverImage)) {
      return category.coverImage!.trim();
    }
    if (_hasValidImageUrl(category.banner)) {
      return category.banner!.trim();
    }
    if (_hasValidImageUrl(category.icon)) {
      return category.icon!.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final categories = categoryResponse.categories;
    if (categories == null || index < 0 || index >= categories.length) {
      return const SizedBox.shrink();
    }
    final category = categories[index];
    final String? imageUrl = _resolveImageUrl(category);

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CategoryProducts(
                  slug: category.slug ?? '',
                ),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: MyTheme.mainColor.withValues(alpha: 0.45),
                      child: imageUrl != null
                          ? FadeInImage.assetNetwork(
                              placeholder: 'assets/placeholder.png',
                              image: imageUrl,
                              fit: BoxFit.cover,
                              imageErrorBuilder: (_, __, ___) => Image.asset(
                                'assets/placeholder.png',
                                fit: BoxFit.cover,
                              ),
                            )
                          : Image.asset(
                              'assets/placeholder.png',
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                ),
              ),
              Container(
                height: 38,
                alignment: Alignment.center,
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                child: Text(
                  category.name ?? '',
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 11.5,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryGrid extends StatelessWidget {
  final CategoryResponse categoryResponse;

  const CategoryGrid({super.key, required this.categoryResponse});

  @override
  Widget build(BuildContext context) {
    final categories = categoryResponse.categories ?? const <Category>[];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GridView.builder(
        itemCount: categories.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.76,
        ),
        itemBuilder: (context, index) {
          return CategoryItemCardWidget(
            categoryResponse: categoryResponse,
            index: index,
          );
        },
      ),
    );
  }
}
