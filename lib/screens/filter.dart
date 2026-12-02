import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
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
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';

import 'package:active_ecommerce_cms_demo_app/repositories/search_repository.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';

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

class _FilterState extends State<Filter> {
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

  Container buildProductLoadingContainer() {
    return Container(
      height: _showProductLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalProductData == _productList.length ? AppLocalizations.of(context).no_more_products_ucf : AppLocalizations.of(context).loading_more_products_ucf),
      ),
    );
  }

  Container buildBrandLoadingContainer() {
    return Container(
      height: _showBrandLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalBrandData == _brandList.length ? AppLocalizations.of(context).no_more_brands_ucf : AppLocalizations.of(context).loading_more_brands_ucf),
      ),
    );
  }

  Container buildShopLoadingContainer() {
    return Container(
      height: _showShopLoadingContainer ? 36 : 0,
      width: double.infinity,
      color: Colors.white,
      child: Center(
        child: Text(_totalShopData == _shopList.length ? AppLocalizations.of(context).no_more_shops_ucf : AppLocalizations.of(context).loading_more_shops_ucf),
      ),
    );
  }

  //--------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        endDrawer: buildFilterDrawer(),
        key: _scaffoldKey,
        backgroundColor: MyTheme.mainColor,
        body: Stack(fit: StackFit.loose, children: [
          _selectedFilter!.option_key == 'product' ? buildProductList() : (_selectedFilter!.option_key == 'brands' ? buildBrandList() : buildShopList()),
          Positioned(
            top: 10.0,
            left: 0.0,
            right: 0.0,
            child: buildAppBar(context),
          ),
          Align(alignment: Alignment.bottomCenter, child: _selectedFilter!.option_key == 'product' ? buildProductLoadingContainer() : (_selectedFilter!.option_key == 'brands' ? buildBrandLoadingContainer() : buildShopLoadingContainer()))
        ]),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
        backgroundColor: MyTheme.mainColor.withOpacity(0.95),
        automaticallyImplyLeading: false,
        scrolledUnderElevation: 0.0,
        actions: [
          Container(),
        ],
        centerTitle: false,
        flexibleSpace: Padding(
          padding: const EdgeInsets.fromLTRB(0.0, 16.0, 0.0, 0.0),
          child: Column(
            children: [buildTopAppbar(context), buildBottomAppBar(context)],
          ),
        ));
  }

  Row buildBottomAppBar(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        Container(
          decoration: BoxDecoration(color: Colors.white, border: Border.symmetric(vertical: BorderSide(color: MyTheme.light_grey, width: .5), horizontal: BorderSide(color: MyTheme.light_grey, width: 1))),
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          height: 39,
          width: MediaQuery.of(context).size.width * .33,
          child: DropdownButton<WhichFilter>(
            dropdownColor: Colors.white,
            borderRadius: BorderRadius.circular(5),
            icon: Padding(
              padding: app_language_rtl.$! ? const EdgeInsets.only(right: 18.0) : const EdgeInsets.only(left: 18.0),
              child: Icon(Icons.expand_more, color: Colors.black54),
            ),
            hint: Column(
              children: [
                Text(
                  AppLocalizations.of(context).products_ucf,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            style: TextStyle(color: Colors.black, fontSize: 13),
            iconSize: 13,
            underline: SizedBox(),
            value: _selectedFilter,
            items: _dropdownWhichFilterItems,
            isExpanded: true,
            onChanged: (WhichFilter? selectedFilter) {
              setState(() {
                _selectedFilter = selectedFilter;
              });

              _onWhichFilterChange();
            },
          ),
        ),
        GestureDetector(
          onTap: () {
            _selectedFilter!.option_key == "product"
                ? _scaffoldKey.currentState!.openEndDrawer()
                : ToastComponent.showDialog(
                    AppLocalizations.of(context).you_can_use_sorting_while_searching_for_products,
                  );
          },
          child: Container(
            decoration: BoxDecoration(color: Colors.white, border: Border.symmetric(vertical: BorderSide(color: MyTheme.light_grey, width: .5), horizontal: BorderSide(color: MyTheme.light_grey, width: 1))),
            height: 36,
            width: MediaQuery.of(context).size.width * .33,
            child: Center(
                child: SizedBox(
              width: 50,
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt_outlined,
                    size: 13,
                  ),
                  SizedBox(width: 2),
                  Text(
                    AppLocalizations.of(context).filter_ucf,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )),
          ),
        ),
        GestureDetector(
          onTap: () {
            _selectedFilter!.option_key == "product"
                ? showDialog(
                    context: context,
                    builder: (_) => Directionality(
                          textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
                          child: AlertDialog(
                            contentPadding: EdgeInsets.only(top: 16.0, left: 2.0, right: 2.0, bottom: 2.0),
                            content: StatefulBuilder(builder: (BuildContext context, StateSetter setState) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                                      child: Text(
                                        AppLocalizations.of(context).sort_products_by_ucf,
                                      )),
                                  RadioListTile(
                                    dense: true,
                                    value: "",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).def_ault_ucf),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "price_high_to_low",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).price_high_to_low),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "price_low_to_high",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).price_low_to_high),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "new_arrival",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).new_arrival_ucf),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "popularity",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).popularity_ucf),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                  RadioListTile(
                                    dense: true,
                                    value: "top_rated",
                                    groupValue: _selectedSort,
                                    activeColor: MyTheme.font_grey,
                                    controlAffinity: ListTileControlAffinity.leading,
                                    title: Text(AppLocalizations.of(context).top_rated_ucf),
                                    onChanged: (dynamic value) {
                                      setState(() {
                                        _selectedSort = value;
                                      });
                                      _onSortChange();
                                      Navigator.pop(context);
                                    },
                                  ),
                                ],
                              );
                            }),
                            actions: [
                              Btn.basic(
                                child: Text(
                                  AppLocalizations.of(context).close_all_capital,
                                  style: TextStyle(color: MyTheme.medium_grey),
                                ),
                                onPressed: () {
                                  Navigator.of(context, rootNavigator: true).pop();
                                },
                              ),
                            ],
                          ),
                        ))
                : ToastComponent.showDialog(
                    AppLocalizations.of(context).you_can_use_filters_while_searching_for_products,
                  );
          },
          child: Container(
            decoration: BoxDecoration(color: Colors.white, border: Border.symmetric(vertical: BorderSide(color: MyTheme.light_grey, width: .5), horizontal: BorderSide(color: MyTheme.light_grey, width: 1))),
            height: 36,
            width: MediaQuery.of(context).size.width * .33,
            child: Center(
                child: SizedBox(
              width: 50,
              child: Row(
                children: [
                  Icon(
                    Icons.swap_vert,
                    size: 13,
                  ),
                  SizedBox(width: 2),
                  Text(
                    AppLocalizations.of(context).sort_ucf,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )),
          ),
        )
      ],
    );
  }

  Row buildTopAppbar(BuildContext context) {
    return Row(
        //  mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          IconButton(
            padding: EdgeInsets.zero,
            icon: UsefulElements.backButton(context),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(0, 10, 0, 0),
            child: SizedBox(
              width: MediaQuery.of(context).size.width * .85,
              height: 70,
              child: Container(
                child: Padding(
                    padding: MediaQuery.of(context).viewPadding.top > 30 //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                        ? const EdgeInsets.symmetric(vertical: 15.0, horizontal: 0.0)
                        : const EdgeInsets.symmetric(vertical: 5.0, horizontal: 0.0),
                    child: TypeAheadField(
                      suggestionsCallback: (pattern) async {
                        //return await BackendService.getSuggestions(pattern);
                        var suggestions = await SearchRepository().getSearchSuggestionListResponse(query_key: pattern, type: _selectedFilter!.option_key);
                        //print(suggestions.toString());
                        return suggestions;
                      },
                      loadingBuilder: (context) {
                        return Container(
                          height: 40,
                          color: Colors.white,
                          child: Center(child: Text(AppLocalizations.of(context).loading_suggestions, style: TextStyle(color: MyTheme.medium_grey))),
                        );
                      },
                      itemBuilder: (context, dynamic suggestion) {
                        //print(suggestion.toString());
                        var subtitle = "${AppLocalizations.of(context).searched_for_all_lower} ${suggestion.count} ${AppLocalizations.of(context).times_all_lower}";
                        if (suggestion.type != "search") {
                          subtitle = "${suggestion.type_string} ${AppLocalizations.of(context).found_all_lower}";
                        }
                        return ListTile(
                          tileColor: Colors.white,
                          dense: true,
                          title: Text(
                            suggestion.query,
                            style: TextStyle(color: suggestion.type != "search" ? MyTheme.accent_color : MyTheme.font_grey),
                          ),
                          subtitle: Text(subtitle, style: TextStyle(color: suggestion.type != "search" ? MyTheme.font_grey : MyTheme.medium_grey)),
                        );
                      },
                      onSelected: (dynamic suggestion) {
                        _searchController.text = suggestion.query;
                        _searchKey = suggestion.query;
                        setState(() {});
                        _onSearchSubmit();
                      },
                      builder: (context, controller, focusNode) {
                        return TextField(
                          controller: controller,
                          focusNode: focusNode,
                          obscureText: false,
                          decoration: InputDecoration(
                              filled: true,
                              fillColor: MyTheme.white,
                              suffixIcon: Icon(Icons.search, color: MyTheme.medium_grey),
                              hintText: AppLocalizations.of(context).search_here_ucf,
                              hintStyle: TextStyle(fontSize: 12.0, color: MyTheme.textfield_grey),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: MyTheme.noColor, width: 0.5),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(8.0),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: MyTheme.noColor, width: 1.0),
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(8.0),
                                ),
                              ),
                              contentPadding: EdgeInsets.only(left: 8.0, top: 5.0, bottom: 5.0)),
                        );
                      },
                    )),
              ),
            ),
          ),
          // IconButton(
          //     icon: Icon(Icons.search, color: MyTheme.dark_grey),
          //     onPressed: () {
          //       _searchKey = _searchController.text.toString();
          //       setState(() {});
          //       _onSearchSubmit();
          //     }),
        ]);
  }

  buildFilterDrawer() {
    return Directionality(
      textDirection: app_language_rtl.$! ? TextDirection.rtl : TextDirection.ltr,
      child: Drawer(
        backgroundColor: Colors.white,
        child: Container(
          padding: EdgeInsets.only(top: 50),
          child: Column(
            children: [
              SizedBox(
                height: 100,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          AppLocalizations.of(context).price_range_ucf,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: SizedBox(
                              height: 30,
                              width: 100,
                              child: TextField(
                                controller: _minPriceController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [_amountValidator],
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context).minimum_ucf,
                                    hintStyle: TextStyle(fontSize: 12.0, color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: MyTheme.textfield_grey, width: 1.0),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(4.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: MyTheme.textfield_grey, width: 2.0),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(4.0),
                                      ),
                                    ),
                                    contentPadding: EdgeInsets.all(4.0)),
                              ),
                            ),
                          ),
                          Text(" - "),
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child: SizedBox(
                              height: 30,
                              width: 100,
                              child: TextField(
                                controller: _maxPriceController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [_amountValidator],
                                decoration: InputDecoration(
                                    hintText: AppLocalizations.of(context).maximum_ucf,
                                    hintStyle: TextStyle(fontSize: 12.0, color: MyTheme.textfield_grey),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: MyTheme.textfield_grey, width: 1.0),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(4.0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: MyTheme.textfield_grey, width: 2.0),
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(4.0),
                                      ),
                                    ),
                                    contentPadding: EdgeInsets.all(4.0)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: CustomScrollView(slivers: [
                  SliverList(
                    delegate: SliverChildListDelegate([
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Text(
                          AppLocalizations.of(context).categories_ucf,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                      _filterCategoryList.isEmpty
                          ? SizedBox(
                              height: 100,
                              child: Center(
                                child: Text(
                                  _filterCategoryError ?? (_filteredCategoriesCalled ? AppLocalizations.of(context).no_category_is_available : AppLocalizations.of(context).loading_ucf),
                                  style: TextStyle(color: MyTheme.font_grey),
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: buildFilterCategoryList(),
                            ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16.0),
                        child: Text(
                          AppLocalizations.of(context).brands_ucf,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                      _filterBrandList.isEmpty
                          ? SizedBox(
                              height: 100,
                              child: Center(
                                child: Text(
                                  _filterBrandError ?? (_filteredBrandsCalled ? AppLocalizations.of(context).no_brand_is_available : AppLocalizations.of(context).loading_ucf),
                                  style: TextStyle(color: MyTheme.font_grey),
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              child: buildFilterBrandsList(),
                            ),
                    ]),
                  )
                ]),
              ),
              SizedBox(
                height: 70,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () {
                        _minPriceController.clear();
                        _maxPriceController.clear();
                        setState(() {
                          _selectedCategories.clear();
                          _selectedBrands.clear();
                        });
                      },
                      child: Text(
                        AppLocalizations.of(context).clear_all_capital,
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      onPressed: () {
                        var min = _minPriceController.text.toString();
                        var max = _maxPriceController.text.toString();
                        bool apply = true;
                        if (min != "" && max != "") {
                          if (max.compareTo(min) < 0) {
                            ToastComponent.showDialog(
                              AppLocalizations.of(context).filter_screen_min_max_warning,
                            );
                            apply = false;
                          }
                        }

                        if (apply) {
                          _applyProductFilter();
                        }
                      },
                      child: Text(
                        AppLocalizations.of(context).apply_all_capital,
                        style: TextStyle(color: Colors.white),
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
      padding: EdgeInsets.only(top: 16.0, bottom: 16.0),
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterBrandList.map(
          (brand) => CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: Text(brand.name),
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
      padding: EdgeInsets.only(top: 16.0, bottom: 16.0),
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: <Widget>[
        ..._filterCategoryList.map(
          (category) => CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: Text(category.name),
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

  Container buildProductList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildProductScrollableList(),
          )
        ],
      ),
    );
  }

  Widget _buildListError(String message, VoidCallback onRetry) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: TextStyle(color: MyTheme.font_grey)),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }

  buildProductScrollableList() {
    if (_isProductInitial && _productList.isEmpty) {
      return SingleChildScrollView(child: ShimmerHelper().buildProductGridShimmer(scontroller: _scrollController));
    } else if (_productList.isNotEmpty) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onProductListRefresh,
        child: SingleChildScrollView(
          controller: _productScrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(height: MediaQuery.of(context).viewPadding.top > 40 ? 150 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              MasonryGridView.count(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _productList.length,
                controller: _scrollController,
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                padding: EdgeInsets.only(top: 10, bottom: 10, left: 18, right: 18),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return ProductCard(
                    id: _productList[index].id,
                    slug: _productList[index].slug,
                    image: _productList[index].thumbnail_image,
                    name: _productList[index].name,
                    main_price: _productList[index].main_price,
                    stroked_price: _productList[index].stroked_price,
                    has_discount: _productList[index].has_discount,
                    discount: _productList[index].discount,
                    is_wholesale: _productList[index].isWholesale,
                  );
                },
              )
            ],
          ),
        ),
      );
    } else if (_productError != null) {
      return _buildListError(_productError!, () {
        resetProductList();
        fetchProductData();
      });
    } else if (_totalProductData == 0) {
      return Center(child: Text(AppLocalizations.of(context).no_product_is_available));
    } else {
      return const SizedBox.shrink();
    }
  }

  Container buildBrandList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildBrandScrollableList(),
          )
        ],
      ),
    );
  }

  buildBrandScrollableList() {
    if (_isBrandInitial && _brandList.isEmpty) {
      return SingleChildScrollView(child: ShimmerHelper().buildSquareGridShimmer(scontroller: _scrollController));
    } else if (_brandList.isNotEmpty) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onBrandListRefresh,
        child: SingleChildScrollView(
          controller: _brandScrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(height: MediaQuery.of(context).viewPadding.top > 40 ? 140 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              GridView.builder(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _brandList.length,
                controller: _scrollController,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1),
                padding: EdgeInsets.only(top: 20, bottom: 10, left: 18, right: 18),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return BrandSquareCard(
                    id: _brandList[index].id,
                    slug: _brandList[index].slug,
                    image: _brandList[index].logo,
                    name: _brandList[index].name,
                  );
                },
              )
            ],
          ),
        ),
      );
    } else if (_brandError != null) {
      return _buildListError(_brandError!, () {
        resetBrandList();
        fetchBrandData();
      });
    } else if (_totalBrandData == 0) {
      return Center(child: Text(AppLocalizations.of(context).no_brand_is_available));
    } else {
      return const SizedBox.shrink();
    }
  }

  Container buildShopList() {
    return Container(
      child: Column(
        children: [
          Expanded(
            child: buildShopScrollableList(),
          )
        ],
      ),
    );
  }

  buildShopScrollableList() {
    if (_isShopInitial && _shopList.isEmpty) {
      return SingleChildScrollView(controller: _scrollController, child: ShimmerHelper().buildSquareGridShimmer(scontroller: _scrollController));
    } else if (_shopList.isNotEmpty) {
      return RefreshIndicator(
        color: Colors.white,
        backgroundColor: MyTheme.accent_color,
        onRefresh: _onShopListRefresh,
        child: SingleChildScrollView(
          controller: _shopScrollController,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              SizedBox(height: MediaQuery.of(context).viewPadding.top > 40 ? 140 : 135
                  //MediaQuery.of(context).viewPadding.top is the statusbar height, with a notch phone it results almost 50, without a notch it shows 24.0.For safety we have checked if its greater than thirty
                  ),
              GridView.builder(
                // 2
                //addAutomaticKeepAlives: true,
                itemCount: _shopList.length,
                controller: _scrollController,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 0.7),
                padding: EdgeInsets.only(top: 20, bottom: 10, left: 18, right: 18),
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  // 3
                  return ShopSquareCard(
                    id: _shopList[index].id,
                    shopSlug: _shopList[index].slug,
                    image: _shopList[index].logo,
                    name: _shopList[index].name,
                    stars: double.parse(_shopList[index].rating.toString()),
                  );
                },
              )
            ],
          ),
        ),
      );
    } else if (_shopError != null) {
      return _buildListError(_shopError!, () {
        resetShopList();
        fetchShopData();
      });
    } else if (_totalShopData == 0) {
      return Center(child: Text(AppLocalizations.of(context).no_shop_is_available));
    } else {
      return const SizedBox.shrink();
    }
  }
}
