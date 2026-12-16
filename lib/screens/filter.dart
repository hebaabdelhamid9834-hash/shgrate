import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/reg_ex_inpur_formatter.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/brand_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/category_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shop_repository.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/brand_square_card.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/product_card.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/shop_square_card.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

import 'package:active_ecommerce_cms_demo_app/repositories/search_repository.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class WhichFilter {
  String option_key;
  String name;

  WhichFilter(this.option_key, this.name);

  static List<WhichFilter> getWhichFilterList(BuildContext context) {
    return <WhichFilter>[
      WhichFilter('product', AppLocalizations.of(context).product_ucf),
      WhichFilter('sellers', AppLocalizations.of(context).sellers_ucf),
      WhichFilter('brands', AppLocalizations.of(context).brands_ucf),
    ];
  }
}

class Filter extends StatefulWidget {
  const Filter({
    super.key,
    this.selected_filter = "product",
  });

  final String selected_filter;

  @override
  _FilterState createState() => _FilterState();
}

class _FilterState extends State<Filter> with SafeSetStateMixin<Filter>{
  final _amountValidator = RegExInputFormatter.withRegex('^\$|^(0|([1-9][0-9]{0,}))(\\.[0-9]{0,})?\$');

  final ScrollController _productScrollController = ScrollController();
  final ScrollController _brandScrollController = ScrollController();
  final ScrollController _shopScrollController = ScrollController();

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  ScrollController? _scrollController;
  WhichFilter? _selectedFilter;
  String? _givenSelectedFilterOptionKey; // may be it can come from another page
  String? _selectedSort = "";

  late final List<WhichFilter> _which_filter_list;
  bool _didInitialize = false;
  List<DropdownMenuItem<WhichFilter>>? _dropdownWhichFilterItems;
  final List<dynamic> _selectedCategories = [];
  final List<dynamic> _selectedBrands = [];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _minPriceController = TextEditingController();
  final TextEditingController _maxPriceController = TextEditingController();

  //--------------------
  final List<dynamic> _filterBrandList = [];
  bool _filteredBrandsCalled = false;
  final List<dynamic> _filterCategoryList = [];
  bool _filteredCategoriesCalled = false;

  final List<dynamic> _searchSuggestionList = [];

  //----------------------------------------
  String? _searchKey = "";

  final List<dynamic> _productList = [];
  bool _isProductInitial = true;
  int _productPage = 1;
  int? _totalProductData = 0;
  bool _showProductLoadingContainer = false;
  String? _productError;

  final List<dynamic> _brandList = [];
  bool _isBrandInitial = true;
  int _brandPage = 1;
  int? _totalBrandData = 0;
  bool _showBrandLoadingContainer = false;
  String? _brandError;

  final List<dynamic> _shopList = [];
  bool _isShopInitial = true;
  int _shopPage = 1;
  int? _totalShopData = 0;
  bool _showShopLoadingContainer = false;
  String? _shopError;

  String? _filterBrandError;
  String? _filterCategoryError;

  //----------------------------------------

  Future<void> fetchFilteredBrands() async {
    try {
      final filteredBrandResponse = await BrandRepository().getFilterPageBrands();
      if (!mounted) return;
      setState(() {
        _filterBrandList.addAll(filteredBrandResponse.brands ?? []);
        _filteredBrandsCalled = true;
        _filterBrandError = null;
      });
    } catch (error) {
      debugPrint('Filter brands error: $error');
      if (!mounted) return;
      setState(() {
        _filteredBrandsCalled = true;
        _filterBrandError = 'تعذر تحميل العلامات التجارية';
      });
    }
  }

  Future<void> fetchFilteredCategories() async {
    try {
      final filteredCategoriesResponse = await CategoryRepository().getFilterPageCategories();
      if (!mounted) return;
      setState(() {
        _filterCategoryList.addAll(filteredCategoriesResponse.categories ?? []);
        _filteredCategoriesCalled = true;
        _filterCategoryError = null;
      });
    } catch (error) {
      debugPrint('Filter categories error: $error');
      if (!mounted) return;
      setState(() {
        _filteredCategoriesCalled = true;
        _filterCategoryError = 'تعذر تحميل الأقسام';
      });
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialize) return;

    _which_filter_list = WhichFilter.getWhichFilterList(context);
    init();
    _didInitialize = true;
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _productScrollController.dispose();
    _brandScrollController.dispose();
    _shopScrollController.dispose();
    _searchController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  init() {
    _givenSelectedFilterOptionKey = widget.selected_filter;

    _dropdownWhichFilterItems = buildDropdownWhichFilterItems(_which_filter_list);
    _selectedFilter = _dropdownWhichFilterItems![0].value;

    for (int x = 0; x < _dropdownWhichFilterItems!.length; x++) {
      if (_dropdownWhichFilterItems![x].value!.option_key == _givenSelectedFilterOptionKey) {
        _selectedFilter = _dropdownWhichFilterItems![x].value;
      }
    }

    fetchFilteredCategories();
    fetchFilteredBrands();

    if (_selectedFilter!.option_key == "sellers") {
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      fetchBrandData();
    } else {
      fetchProductData();
    }

    //set scroll listeners

    _productScrollController.addListener(() {
      if (_productScrollController.position.pixels == _productScrollController.position.maxScrollExtent) {
        setState(() {
          _productPage++;
        });
        _showProductLoadingContainer = true;
        fetchProductData();
      }
    });

    _brandScrollController.addListener(() {
      if (_brandScrollController.position.pixels == _brandScrollController.position.maxScrollExtent) {
        setState(() {
          _brandPage++;
        });
        _showBrandLoadingContainer = true;
        fetchBrandData();
      }
    });

    _shopScrollController.addListener(() {
      if (_shopScrollController.position.pixels == _shopScrollController.position.maxScrollExtent) {
        setState(() {
          _shopPage++;
        });
        _showShopLoadingContainer = true;
        fetchShopData();
      }
    });
  }

  Future<void> fetchProductData() async {
    try {
      final productResponse = await ProductRepository().getFilteredProducts(
        page: _productPage,
        name: _searchKey,
        sort_key: _selectedSort,
        brands: _selectedBrands.join(",").toString(),
        categories: _selectedCategories.join(",").toString(),
        max: _maxPriceController.text.toString(),
        min: _minPriceController.text.toString(),
      );

      if (!mounted) return;
      setState(() {
        _productList.addAll(productResponse.products ?? []);
        _isProductInitial = false;
        _totalProductData = productResponse.meta?.total ?? _productList.length;
        _showProductLoadingContainer = false;
        _productError = null;
      });
    } catch (error) {
      debugPrint('Filter products error: $error');
      if (!mounted) return;
      setState(() {
        _isProductInitial = false;
        _showProductLoadingContainer = false;
        _productError = 'تعذر تحميل المنتجات';
      });
    }
  }

  resetProductList() {
    _productList.clear();
    _isProductInitial = true;
    _totalProductData = 0;
    _productPage = 1;
    _showProductLoadingContainer = false;
    _productError = null;
    setState(() {});
  }

  Future<void> fetchBrandData() async {
    try {
      final brandResponse = await BrandRepository().getBrands(page: _brandPage, name: _searchKey);
      if (!mounted) return;
      setState(() {
        _brandList.addAll(brandResponse.brands ?? []);
        _isBrandInitial = false;
        _totalBrandData = brandResponse.meta?.total ?? _brandList.length;
        _showBrandLoadingContainer = false;
        _brandError = null;
      });
    } catch (error) {
      debugPrint('Filter brand list error: $error');
      if (!mounted) return;
      setState(() {
        _isBrandInitial = false;
        _showBrandLoadingContainer = false;
        _brandError = 'تعذر تحميل العلامات التجارية';
      });
    }
  }

  resetBrandList() {
    _brandList.clear();
    _isBrandInitial = true;
    _totalBrandData = 0;
    _brandPage = 1;
    _showBrandLoadingContainer = false;
    _brandError = null;
    setState(() {});
  }

  Future<void> fetchShopData() async {
    try {
      final shopResponse = await ShopRepository().getShops(page: _shopPage, name: _searchKey);
      if (!mounted) return;
      setState(() {
        _shopList.addAll(shopResponse.shops ?? []);
        _isShopInitial = false;
        _totalShopData = shopResponse.meta?.total ?? _shopList.length;
        _showShopLoadingContainer = false;
        _shopError = null;
      });
    } catch (error) {
      debugPrint('Filter shops error: $error');
      if (!mounted) return;
      setState(() {
        _isShopInitial = false;
        _showShopLoadingContainer = false;
        _shopError = 'تعذر تحميل المتاجر';
      });
    }
  }

  reset() {
    _searchSuggestionList.clear();
    setState(() {});
  }

  resetShopList() {
    _shopList.clear();
    _isShopInitial = true;
    _totalShopData = 0;
    _shopPage = 1;
    _showShopLoadingContainer = false;
    _shopError = null;
    setState(() {});
  }

  Future<void> _onProductListRefresh() async {
    reset();
    resetProductList();
    fetchProductData();
  }

  Future<void> _onBrandListRefresh() async {
    reset();
    resetBrandList();
    fetchBrandData();
  }

  Future<void> _onShopListRefresh() async {
    reset();
    resetShopList();
    fetchShopData();
  }

  _applyProductFilter() {
    reset();
    resetProductList();
    fetchProductData();
  }

  _onSearchSubmit() {
    AnalyticsTrackerService.instance.logSearch(_searchKey ?? '');
    reset();
    if (_selectedFilter!.option_key == "sellers") {
      resetShopList();
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      resetBrandList();
      fetchBrandData();
    } else {
      resetProductList();
      fetchProductData();
    }
  }

  _onSortChange() {
    reset();
    resetProductList();
    fetchProductData();
  }

  _onWhichFilterChange() {
    if (_selectedFilter!.option_key == "sellers") {
      resetShopList();
      fetchShopData();
    } else if (_selectedFilter!.option_key == "brands") {
      resetBrandList();
      fetchBrandData();
    } else {
      resetProductList();
      fetchProductData();
    }
  }

  List<DropdownMenuItem<WhichFilter>> buildDropdownWhichFilterItems(List whichFilterList) {
    List<DropdownMenuItem<WhichFilter>> items = [];
    for (WhichFilter which_filter_item in whichFilterList as Iterable<WhichFilter>) {
      items.add(
        DropdownMenuItem(
          value: which_filter_item,
          child: Text(which_filter_item.name),
        ),
      );
    }
    return items;
  }

  int get _activeFilterCount =>
      (_minPriceController.text.trim().isNotEmpty ||
              _maxPriceController.text.trim().isNotEmpty
          ? 1
          : 0) +
      _selectedCategories.length +
      _selectedBrands.length;

  String _sortLabel(BuildContext context, String sortKey) {
    final l10n = AppLocalizations.of(context);
    switch (sortKey) {
      case "price_high_to_low":
        return l10n.price_high_to_low;
      case "price_low_to_high":
        return l10n.price_low_to_high;
      case "new_arrival":
        return l10n.new_arrival_ucf;
      case "popularity":
        return l10n.popularity_ucf;
      case "top_rated":
        return l10n.top_rated_ucf;
      default:
        return l10n.def_ault_ucf;
    }
  }

  Widget _buildLoadingPill({
    required bool visible,
    required bool isDone,
    required String doneText,
    required String loadingText,
  }) {
    if (!visible) {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isDone) ...[
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: MyTheme.accent_color,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            isDone ? doneText : loadingText,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: MyTheme.dark_font_grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductLoadingContainer() {
    return _buildLoadingPill(
      visible: _showProductLoadingContainer,
      isDone: _totalProductData == _productList.length,
      doneText: AppLocalizations.of(context).no_more_products_ucf,
      loadingText: AppLocalizations.of(context).loading_more_products_ucf,
    );
  }

  Widget buildBrandLoadingContainer() {
    return _buildLoadingPill(
      visible: _showBrandLoadingContainer,
      isDone: _totalBrandData == _brandList.length,
      doneText: AppLocalizations.of(context).no_more_brands_ucf,
      loadingText: AppLocalizations.of(context).loading_more_brands_ucf,
    );
  }

  Widget buildShopLoadingContainer() {
    return _buildLoadingPill(
      visible: _showShopLoadingContainer,
      isDone: _totalShopData == _shopList.length,
      doneText: AppLocalizations.of(context).no_more_shops_ucf,
      loadingText: AppLocalizations.of(context).loading_more_shops_ucf,
    );
  }

  //--------------------

  @override
  Widget build(BuildContext context) {
    final String activeKey = _selectedFilter?.option_key ?? 'product';

    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        endDrawer: buildFilterDrawer(),
        key: _scaffoldKey,
        backgroundColor: MyTheme.mainColor,
        body: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Stack(
                children: [
                  activeKey == 'product'
                      ? buildProductList()
                      : (activeKey == 'brands'
                          ? buildBrandList()
                          : buildShopList()),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: activeKey == 'product'
                            ? buildProductLoadingContainer()
                            : (activeKey == 'brands'
                                ? buildBrandLoadingContainer()
                                : buildShopLoadingContainer()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final bool isProductMode = _selectedFilter?.option_key == "product";
    final bool hasActiveFilters = isProductMode && _activeFilterCount > 0;
    final bool hasActiveSort =
        isProductMode && (_selectedSort?.isNotEmpty ?? false);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            buildTopAppbar(context),
            buildBottomAppBar(context),
            if (hasActiveFilters || hasActiveSort)
              _buildActiveFiltersStrip(context),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFiltersStrip(BuildContext context) {
    final List<Widget> chips = [];
    final String minText = _minPriceController.text.trim();
    final String maxText = _maxPriceController.text.trim();

    if (minText.isNotEmpty || maxText.isNotEmpty) {
      chips.add(
        _buildActiveChip(
          label: "${minText.isEmpty ? '0' : minText} – ${maxText.isEmpty ? '∞' : maxText}",
          onRemove: () {
            _minPriceController.clear();
            _maxPriceController.clear();
            _applyProductFilter();
          },
        ),
      );
    }

    for (final catId in List<dynamic>.from(_selectedCategories)) {
      String? label;
      for (final category in _filterCategoryList) {
        if (category.id == catId) {
          label = category.name?.toString();
          break;
        }
      }
      if (label != null && label.isNotEmpty) {
        chips.add(
          _buildActiveChip(
            label: label,
            onRemove: () {
              setState(() {
                _selectedCategories.remove(catId);
              });
              _applyProductFilter();
            },
          ),
        );
      }
    }

    for (final brandId in List<dynamic>.from(_selectedBrands)) {
      String? label;
      for (final brand in _filterBrandList) {
        if (brand.id == brandId) {
          label = brand.name?.toString();
          break;
        }
      }
      if (label != null && label.isNotEmpty) {
        chips.add(
          _buildActiveChip(
            label: label,
            onRemove: () {
              setState(() {
                _selectedBrands.remove(brandId);
              });
              _applyProductFilter();
            },
          ),
        );
      }
    }

    if (_selectedSort?.isNotEmpty ?? false) {
      chips.add(
        _buildActiveChip(
          label: _sortLabel(context, _selectedSort!),
          onRemove: () {
            setState(() {
              _selectedSort = "";
            });
            _onSortChange();
          },
        ),
      );
    }

    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) => chips[index],
      ),
    );
  }

  Widget _buildActiveChip({
    required String label,
    required VoidCallback onRemove,
  }) {
    return Material(
      color: MyTheme.accent_color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onRemove();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.close_rounded,
                size: 14,
                color: MyTheme.accent_color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildBottomAppBar(BuildContext context) {
    final bool isProductMode = _selectedFilter?.option_key == "product";
    final int filterCount = _activeFilterCount;
    final bool hasFilter = isProductMode && filterCount > 0;
    final bool hasSort = isProductMode && (_selectedSort?.isNotEmpty ?? false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: MyTheme.mainColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MyTheme.light_grey, width: 1),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<WhichFilter>(
                  dropdownColor: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: MyTheme.dark_font_grey,
                    size: 18,
                  ),
                  hint: Text(
                    AppLocalizations.of(context).products_ucf,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  value: _selectedFilter,
                  items: _dropdownWhichFilterItems,
                  isExpanded: true,
                  onChanged: (WhichFilter? selectedFilter) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _selectedFilter = selectedFilter;
                    });
                    _onWhichFilterChange();
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Opacity(
              opacity: isProductMode ? 1.0 : 0.55,
              child: Material(
                color: hasFilter
                    ? MyTheme.accent_color.withOpacity(0.1)
                    : MyTheme.mainColor,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _selectedFilter!.option_key == "product"
                        ? _scaffoldKey.currentState!.openEndDrawer()
                        : ToastComponent.showDialog(
                            AppLocalizations.of(context)
                                .you_can_use_sorting_while_searching_for_products,
                          );
                  },
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasFilter
                            ? MyTheme.accent_color
                            : MyTheme.light_grey,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: hasFilter
                              ? MyTheme.accent_color
                              : MyTheme.dark_font_grey,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppLocalizations.of(context).filter_ucf,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasFilter
                                  ? MyTheme.accent_color
                                  : MyTheme.dark_font_grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (hasFilter) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: const BoxDecoration(
                              color: MyTheme.accent_color,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "$filterCount",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Opacity(
              opacity: isProductMode ? 1.0 : 0.55,
              child: Material(
                color: hasSort
                    ? MyTheme.accent_color.withOpacity(0.1)
                    : MyTheme.mainColor,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _selectedFilter!.option_key == "product"
                        ? _showSortBottomSheet(context)
                        : ToastComponent.showDialog(
                            AppLocalizations.of(context)
                                .you_can_use_filters_while_searching_for_products,
                          );
                  },
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasSort
                            ? MyTheme.accent_color
                            : MyTheme.light_grey,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.swap_vert_rounded,
                          size: 16,
                          color: hasSort
                              ? MyTheme.accent_color
                              : MyTheme.dark_font_grey,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            AppLocalizations.of(context).sort_ucf,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasSort
                                  ? MyTheme.accent_color
                                  : MyTheme.dark_font_grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (hasSort) ...[
                          const SizedBox(width: 5),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: MyTheme.accent_color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSortBottomSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final List<Map<String, String>> options = [
      {"value": "", "label": l10n.def_ault_ucf},
      {"value": "price_high_to_low", "label": l10n.price_high_to_low},
      {"value": "price_low_to_high", "label": l10n.price_low_to_high},
      {"value": "new_arrival", "label": l10n.new_arrival_ucf},
      {"value": "popularity", "label": l10n.popularity_ucf},
      {"value": "top_rated", "label": l10n.top_rated_ucf},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return Directionality(
          textDirection:
              app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MyTheme.light_grey,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        color: MyTheme.accent_color,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.sort_products_by_ucf,
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Material(
                        color: MyTheme.mainColor,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.of(sheetContext).pop(),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: MyTheme.font_grey,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: MyTheme.light_grey),
                  const SizedBox(height: 8),
                  ...options.map((opt) {
                    final String value = opt["value"]!;
                    final String label = opt["label"]!;
                    final bool isSelected = _selectedSort == value;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Material(
                        color: isSelected
                            ? MyTheme.accent_color.withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedSort = value;
                            });
                            _onSortChange();
                            Navigator.of(sheetContext).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 20,
                                  color: isSelected
                                      ? MyTheme.accent_color
                                      : MyTheme.medium_grey,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      color: isSelected
                                          ? MyTheme.accent_color
                                          : MyTheme.dark_font_grey,
                                      fontSize: 14,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildTopAppbar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: <Widget>[
          Material(
            color: MyTheme.mainColor,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => UsefulElements.safePop(context),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: UsefulElements.backIcon(context),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TypeAheadField<dynamic>(
              controller: _searchController,
              decorationBuilder: (context, child) => Material(
                type: MaterialType.card,
                color: Colors.white,
                elevation: 6,
                shadowColor: Colors.black.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
              emptyBuilder: (_) => const SizedBox.shrink(),
              errorBuilder: (_, __) => const SizedBox.shrink(),
              itemSeparatorBuilder: (context, index) => Divider(
                height: 1,
                color: MyTheme.light_grey,
              ),
              suggestionsCallback: (pattern) async {
                var suggestions = await SearchRepository()
                    .getSearchSuggestionListResponse(
                  query_key: pattern,
                  type: _selectedFilter!.option_key,
                );
                return suggestions;
              },
              loadingBuilder: (context) {
                return Container(
                  height: 44,
                  color: Colors.white,
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context).loading_suggestions,
                      style: TextStyle(
                        color: MyTheme.medium_grey,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                );
              },
              itemBuilder: (context, dynamic suggestion) {
                var subtitle =
                    "${AppLocalizations.of(context).searched_for_all_lower} ${suggestion.count} ${AppLocalizations.of(context).times_all_lower}";
                if (suggestion.type != "search") {
                  subtitle =
                      "${suggestion.type_string} ${AppLocalizations.of(context).found_all_lower}";
                }
                return ListTile(
                  tileColor: Colors.white,
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  leading: Icon(
                    suggestion.type != "search"
                        ? Icons.north_west_rounded
                        : Icons.search_rounded,
                    size: 18,
                    color: suggestion.type != "search"
                        ? MyTheme.accent_color
                        : MyTheme.medium_grey,
                  ),
                  title: Text(
                    suggestion.query,
                    style: TextStyle(
                      color: suggestion.type != "search"
                          ? MyTheme.accent_color
                          : MyTheme.dark_font_grey,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    subtitle,
                    style: TextStyle(
                      color: suggestion.type != "search"
                          ? MyTheme.font_grey
                          : MyTheme.medium_grey,
                      fontSize: 11.5,
                    ),
                  ),
                );
              },
              onSelected: (dynamic suggestion) {
                _searchController.text = suggestion.query;
                _searchKey = suggestion.query;
                setState(() {});
                _onSearchSubmit();
              },
              builder: (context, controller, focusNode) {
                return SizedBox(
                  height: 44,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    obscureText: false,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (value) {
                      _searchKey = value;
                      setState(() {});
                      _onSearchSubmit();
                    },
                    style: TextStyle(
                      fontSize: 13.5,
                      color: MyTheme.dark_font_grey,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: MyTheme.mainColor,
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: MyTheme.accent_color,
                        size: 20,
                      ),
                      suffixIcon: controller.text.isNotEmpty
                          ? IconButton(
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: MyTheme.font_grey,
                              ),
                              onPressed: () {
                                controller.clear();
                                _searchKey = "";
                                setState(() {});
                                _onSearchSubmit();
                              },
                            )
                          : null,
                      hintText: AppLocalizations.of(context).search_here_ucf,
                      hintStyle: TextStyle(
                        fontSize: 13.0,
                        color: MyTheme.medium_grey,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: MyTheme.light_grey,
                          width: 1.0,
                        ),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(14.0),
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderSide: BorderSide(
                          color: MyTheme.accent_color,
                          width: 1.3,
                        ),
                        borderRadius: BorderRadius.all(
                          Radius.circular(14.0),
                        ),
                      ),
                      contentPadding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        10,
                        14,
                        10,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterDrawer() {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Drawer(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(
            start: Radius.circular(22),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.tune_rounded,
                      color: MyTheme.accent_color,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context).filter_ucf,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                    Material(
                      color: MyTheme.mainColor,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _scaffoldKey.currentState?.closeEndDrawer(),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: MyTheme.font_grey,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: MyTheme.light_grey),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      AppLocalizations.of(context).price_range_ucf,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: TextField(
                              controller: _minPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [_amountValidator],
                              style: TextStyle(
                                fontSize: 13.5,
                                color: MyTheme.dark_font_grey,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: MyTheme.mainColor,
                                hintText: AppLocalizations.of(context).minimum_ucf,
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  color: MyTheme.medium_grey,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: MyTheme.light_grey,
                                    width: 1.0,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(
                                    color: MyTheme.accent_color,
                                    width: 1.3,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            "—",
                            style: TextStyle(
                              color: MyTheme.medium_grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: TextField(
                              controller: _maxPriceController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [_amountValidator],
                              style: TextStyle(
                                fontSize: 13.5,
                                color: MyTheme.dark_font_grey,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: MyTheme.mainColor,
                                hintText: AppLocalizations.of(context).maximum_ucf,
                                hintStyle: TextStyle(
                                  fontSize: 12.5,
                                  color: MyTheme.medium_grey,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: MyTheme.light_grey,
                                    width: 1.0,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: const BorderSide(
                                    color: MyTheme.accent_color,
                                    width: 1.3,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Divider(height: 1, color: MyTheme.light_grey),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).categories_ucf,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _filterCategoryList.isEmpty
                        ? SizedBox(
                            height: 88,
                            child: Center(
                              child: Text(
                                _filterCategoryError ??
                                    (_filteredCategoriesCalled
                                        ? AppLocalizations.of(context)
                                            .no_category_is_available
                                        : AppLocalizations.of(context)
                                            .loading_ucf),
                                style: TextStyle(
                                  color: MyTheme.font_grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : buildFilterCategoryList(),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: MyTheme.light_grey),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context).brands_ucf,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _filterBrandList.isEmpty
                        ? SizedBox(
                            height: 88,
                            child: Center(
                              child: Text(
                                _filterBrandError ??
                                    (_filteredBrandsCalled
                                        ? AppLocalizations.of(context)
                                            .no_brand_is_available
                                        : AppLocalizations.of(context)
                                            .loading_ucf),
                                style: TextStyle(
                                  color: MyTheme.font_grey,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : buildFilterBrandsList(),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: MyTheme.light_grey, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: MyTheme.mainColor,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _minPriceController.clear();
                            _maxPriceController.clear();
                            setState(() {
                              _selectedCategories.clear();
                              _selectedBrands.clear();
                            });
                          },
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: MyTheme.light_grey,
                                width: 1,
                              ),
                            ),
                            child: Text(
                              AppLocalizations.of(context).clear_all_capital,
                              style: TextStyle(
                                color: MyTheme.dark_font_grey,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: MyTheme.accent_color,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.lightImpact();
                            var min = _minPriceController.text.toString();
                            var max = _maxPriceController.text.toString();
                            bool apply = true;
                            if (min != "" && max != "") {
                              if (max.compareTo(min) < 0) {
                                ToastComponent.showDialog(
                                  AppLocalizations.of(context)
                                      .filter_screen_min_max_warning,
                                );
                                apply = false;
                              }
                            }

                            if (apply) {
                              _applyProductFilter();
                              _scaffoldKey.currentState?.closeEndDrawer();
                            }
                          },
                          child: SizedBox(
                            height: 46,
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context).apply_all_capital,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ListView buildFilterBrandsList() {
    return ListView(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterBrandList.map(
          (brand) => CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeColor: MyTheme.accent_color,
            checkColor: Colors.white,
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            title: Text(
              brand.name,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            value: _selectedBrands.contains(brand.id),
            onChanged: (bool? value) {
              if (value!) {
                setState(() {
                  _selectedBrands.add(brand.id);
                });
              } else {
                setState(() {
                  _selectedBrands.remove(brand.id);
                });
              }
            },
          ),
        )
      ],
    );
  }

  ListView buildFilterCategoryList() {
    return ListView(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterCategoryList.map(
          (category) => CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            contentPadding: EdgeInsets.zero,
            activeColor: MyTheme.accent_color,
            checkColor: Colors.white,
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            title: Text(
              category.name,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            value: _selectedCategories.contains(category.id),
            onChanged: (bool? value) {
              if (value!) {
                setState(() {
                  _selectedCategories.clear();
                  _selectedCategories.add(category.id);
                });
              } else {
                setState(() {
                  _selectedCategories.remove(category.id);
                });
              }
            },
          ),
        )
      ],
    );
  }

  Widget buildProductList() {
    return Column(
      children: [
        Expanded(
          child: buildProductScrollableList(),
        ),
      ],
    );
  }

  Widget _buildEmptyStateCard({
    required IconData icon,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.accent_color.withOpacity(0.1),
                ),
                child: Icon(
                  icon,
                  size: 34,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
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
      ),
    );
  }

  Widget _buildListError(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xffE62E04).withOpacity(0.1),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 34,
                  color: Color(0xffE62E04),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Material(
                color: MyTheme.accent_color,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onRetry();
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 11,
                    ),
                    child: Text(
                      'إعادة المحاولة',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildProductScrollableList() {
    if (_isProductInitial && _productList.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: ShimmerHelper().buildProductGridShimmer(
          scontroller: _scrollController,
        ),
      );
    } else if (_productList.isNotEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        onRefresh: _onProductListRefresh,
        child: SingleChildScrollView(
          controller: _productScrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: MasonryGridView.count(
            itemCount: _productList.length,
            controller: _scrollController,
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MyTheme.light_grey, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.045),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ProductCard(
                  id: _productList[index].id,
                  slug: _productList[index].slug,
                  image: _productList[index].thumbnail_image,
                  name: _productList[index].name,
                  main_price: _productList[index].main_price,
                  stroked_price: _productList[index].stroked_price,
                  has_discount: _productList[index].has_discount,
                  discount: _productList[index].discount,
                  is_wholesale: _productList[index].isWholesale,
                ),
              );
            },
          ),
        ),
      );
    } else if (_productError != null) {
      return _buildListError(_productError!, () {
        resetProductList();
        fetchProductData();
      });
    } else if (_totalProductData == 0) {
      return _buildEmptyStateCard(
        icon: Icons.search_off_rounded,
        message: AppLocalizations.of(context).no_product_is_available,
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget buildBrandList() {
    return Column(
      children: [
        Expanded(
          child: buildBrandScrollableList(),
        ),
      ],
    );
  }

  Widget buildBrandScrollableList() {
    if (_isBrandInitial && _brandList.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: ShimmerHelper().buildSquareGridShimmer(
          scontroller: _scrollController,
        ),
      );
    } else if (_brandList.isNotEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        onRefresh: _onBrandListRefresh,
        child: SingleChildScrollView(
          controller: _brandScrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: GridView.builder(
            itemCount: _brandList.length,
            controller: _scrollController,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return BrandSquareCard(
                id: _brandList[index].id,
                slug: _brandList[index].slug,
                image: _brandList[index].logo,
                name: _brandList[index].name,
              );
            },
          ),
        ),
      );
    } else if (_brandError != null) {
      return _buildListError(_brandError!, () {
        resetBrandList();
        fetchBrandData();
      });
    } else if (_totalBrandData == 0) {
      return _buildEmptyStateCard(
        icon: Icons.local_offer_outlined,
        message: AppLocalizations.of(context).no_brand_is_available,
      );
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget buildShopList() {
    return Column(
      children: [
        Expanded(
          child: buildShopScrollableList(),
        ),
      ],
    );
  }

  Widget buildShopScrollableList() {
    if (_isShopInitial && _shopList.isEmpty) {
      return SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.only(top: 8),
        child: ShimmerHelper().buildSquareGridShimmer(
          scontroller: _scrollController,
        ),
      );
    } else if (_shopList.isNotEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        onRefresh: _onShopListRefresh,
        child: SingleChildScrollView(
          controller: _shopScrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: GridView.builder(
            itemCount: _shopList.length,
            controller: _scrollController,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              return ShopSquareCard(
                id: _shopList[index].id,
                shopSlug: _shopList[index].slug,
                image: _shopList[index].logo,
                name: _shopList[index].name,
                stars: double.tryParse(_shopList[index].rating.toString()) ?? 0.0,
              );
            },
          ),
        ),
      );
    } else if (_shopError != null) {
      return _buildListError(_shopError!, () {
        resetShopList();
        fetchShopData();
      });
    } else if (_totalShopData == 0) {
      return _buildEmptyStateCard(
        icon: Icons.storefront_outlined,
        message: AppLocalizations.of(context).no_shop_is_available,
      );
    } else {
      return const SizedBox.shrink();
    }
  }
}
