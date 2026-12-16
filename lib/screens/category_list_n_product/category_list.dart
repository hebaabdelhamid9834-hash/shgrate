import 'package:active_ecommerce_cms_demo_app/custom/category_item_card_widget.dart';
import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/category_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/bottom_appbar_index.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/category_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/category_list_n_product/category_products.dart';
import 'package:flutter/material.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class CategoryList extends StatefulWidget {
  const CategoryList({
    super.key,
    required this.slug,
    this.is_base_category = false,
    this.is_top_category = false,
    this.bottomAppbarIndex,
  });

  final String slug;
  final bool is_base_category;
  final bool is_top_category;
  final BottomAppbarIndex? bottomAppbarIndex;

  @override
  State<CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<CategoryList> with SafeSetStateMixin<CategoryList>{
  final TextEditingController _searchController = TextEditingController();

  List<Category> _categories = const <Category>[];
  bool _isLoading = true;
  bool _hasError = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  @override
  void didUpdateWidget(covariant CategoryList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slug != widget.slug ||
        oldWidget.is_top_category != widget.is_top_category) {
      _fetchCategories();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  Future<void> _fetchCategories({bool showShimmer = true}) async {
    if (showShimmer && mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }

    try {
      final CategoryResponse response = widget.is_top_category
          ? await CategoryRepository().getTopCategories()
          : await CategoryRepository().getCategories(parent_id: widget.slug);
      if (!mounted) return;
      setState(() {
        _categories = response.categories ?? const <Category>[];
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  Future<void> _onRefresh() async {
    await _fetchCategories(showShimmer: false);
  }

  List<Category> get _filteredCategories {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return _categories;
    return _categories
        .where((cat) => (cat.name ?? '').toLowerCase().contains(query))
        .toList(growable: false);
  }

  String _getAppBarTitle(BuildContext context) {
    return widget.is_top_category
        ? AppLocalizations.of(context).top_categories_ucf
        : AppLocalizations.of(context).categories_ucf;
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;
    final bool showAllProductsBar =
        !widget.is_base_category && !widget.is_top_category;
    final double bottomClearance = widget.is_base_category
        ? (MediaQuery.paddingOf(context).bottom + 32)
        : 96;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context),
        bottomNavigationBar: showAllProductsBar
            ? CheckoutBottomActionBar(
                buttonLabel: AppLocalizations.of(context).all_products_of_ucf,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CategoryProducts(slug: widget.slug),
                    ),
                  );
                },
              )
            : null,
        body: Column(
          children: [
            _buildSearchHeader(context, isRtl),
            Expanded(
              child: RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: MyTheme.white,
                onRefresh: _onRefresh,
                displacement: 12,
                child: _buildBody(context, isRtl, bottomClearance),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final int count = _filteredCategories.length;
    return AppBar(
      backgroundColor: MyTheme.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: true,
      leading: widget.is_base_category
          ? null
          : UsefulElements.backButton(context),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              _getAppBarTitle(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isLoading && !_hasError && count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchHeader(BuildContext context, bool isRtl) {
    final String hint =
        isRtl ? 'ابحث في التصنيفات...' : 'Search categories...';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: MyTheme.white,
        border: Border(
          bottom: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: SizedBox(
        height: 42,
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
          style: TextStyle(
            color: MyTheme.dark_font_grey,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: MyTheme.mainColor,
            isDense: true,
            hintText: hint,
            hintStyle: const TextStyle(
              color: MyTheme.grey_153,
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 20,
              color: MyTheme.font_grey,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: MyTheme.font_grey,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: MyTheme.light_grey, width: 1),
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(
                color: MyTheme.accent_color,
                width: 1.3,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isRtl,
    double bottomClearance,
  ) {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(0, 12, 0, bottomClearance),
        child: ShimmerHelper().buildCategoryCardShimmer(
          is_base_category: widget.is_base_category,
        ),
      );
    }

    if (_hasError) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 24, 16, bottomClearance),
        child: CheckoutStateCard(
          icon: Icons.wifi_off_rounded,
          title: AppLocalizations.of(context).network_error,
          isError: true,
          actionLabel: isRtl ? 'إعادة المحاولة' : 'Try Again',
          onAction: () => _fetchCategories(showShimmer: true),
        ),
      );
    }

    final filtered = _filteredCategories;
    if (filtered.isEmpty) {
      final bool isSearchEmpty =
          _searchQuery.trim().isNotEmpty && _categories.isNotEmpty;
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 24, 16, bottomClearance),
        child: CheckoutStateCard(
          icon: isSearchEmpty
              ? Icons.search_off_rounded
              : Icons.category_outlined,
          title: isSearchEmpty
              ? (isRtl
                  ? 'لا توجد تصنيفات مطابقة لبحثك'
                  : 'No matching categories')
              : AppLocalizations.of(context).no_data_is_available,
          actionLabel: isSearchEmpty
              ? (isRtl ? 'مسح البحث' : 'Clear Search')
              : null,
          onAction: isSearchEmpty
              ? () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                }
              : null,
        ),
      );
    }

    final filteredResponse = CategoryResponse(
      categories: filtered,
      success: true,
      status: 200,
    );

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, bottomClearance),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.76,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => CategoryItemCardWidget(
                categoryResponse: filteredResponse,
                index: index,
              ),
              childCount: filtered.length,
            ),
          ),
        ),
      ],
    );
  }
}
