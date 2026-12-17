import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/classified_ads_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/user_info_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/classified_product_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/profile_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_product_add.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_product_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_product_edit.dart';
import 'package:active_ecommerce_cms_demo_app/screens/package/packages.dart';
import 'package:flutter/material.dart';

class MyClassifiedAds extends StatefulWidget {
  final bool fromBottomBar;

  const MyClassifiedAds({super.key, this.fromBottomBar = false});

  @override
  _MyClassifiedAdsState createState() => _MyClassifiedAdsState();
}

class _MyClassifiedAdsState extends State<MyClassifiedAds>
    with SafeSetStateMixin<MyClassifiedAds> {
  bool _isProductInit = false;
  bool _hasError = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  List<ClassifiedAdsMiniData> _productList = [];
  UserInformation? _userInfo;

  String _remainingProduct = "...";
  String _currentPackageName = "...";
  BuildContext? loadingContext;
  BuildContext? switchContext;

  final ScrollController _scrollController = ScrollController();
  int _page = 1;

  bool _hasValidImageUrl(String? url) {
    if (url == null) return false;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<void> getProductList({bool isLoadMore = false}) async {
    if (isLoadMore && (_isLoadingMore || !_hasMore)) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final productResponse = await ClassifiedProductRepository()
          .getOwnClassifiedProducts(page: _page);
      if (!mounted) return;

      final fetched = productResponse.data ?? <ClassifiedAdsMiniData>[];
      setState(() {
        if (_page == 1) {
          _productList = List<ClassifiedAdsMiniData>.from(fetched);
        } else {
          _productList.addAll(fetched);
        }
        _isLoadingMore = false;
        _isProductInit = true;
        _hasError = false;
        _hasMore = fetched.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Failed to load own classified products: $e');
      if (!mounted) return;
      if (isLoadMore && _page > 1) {
        _page--;
      }
      setState(() {
        _isLoadingMore = false;
        _isProductInit = true;
        if (_productList.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  Future<void> getUserInfo() async {
    try {
      final userInfoRes = await ProfileRepository().getUserInfoResponse();
      if (!mounted) return;
      if (userInfoRes.data.isNotEmpty) {
        _userInfo = userInfoRes.data.first;
        _remainingProduct = (_userInfo?.remainingUploads ?? 0).toString();
        _currentPackageName = _userInfo?.packageName ?? '-';
      }
      setState(() {});
    } catch (e) {
      debugPrint('Failed to load classified user info: $e');
    }
  }

  Future<void> deleteProduct(int? id) async {
    if (id == null) return;
    loading();
    try {
      final response = await ClassifiedProductRepository()
          .getDeleteClassifiedProductResponse(id);
      dismissLoading();
      if (!mounted) return;
      if (response.result == true) {
        await resetAll();
      }
      ToastComponent.showDialog(
        response.message,
        duration: 3,
      );
    } catch (e) {
      debugPrint('Failed to delete classified product: $e');
      dismissLoading();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  Future<void> productStatusChange(int index, bool value, int? id) async {
    if (id == null) return;
    loading();
    try {
      final response = await ClassifiedProductRepository()
          .getStatusChangeClassifiedProductResponse(id, value ? 1 : 0);
      dismissLoading();
      if (switchContext != null && switchContext!.mounted) {
        Navigator.of(switchContext!).pop();
        switchContext = null;
      }
      if (!mounted) return;
      if (response.result == true) {
        if (index >= 0 && index < _productList.length) {
          _productList[index].status = value;
        }
        await resetAll();
      }
      ToastComponent.showDialog(
        response.message,
        duration: 3,
      );
    } catch (e) {
      debugPrint('Failed to change classified product status: $e');
      dismissLoading();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  void scrollControllerPosition() {
    _scrollController.addListener(() {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 180 &&
          !_isLoadingMore &&
          _isProductInit &&
          _hasMore) {
        _page++;
        getProductList(isLoadMore: true);
      }
    });
  }

  void cleanAll() {
    _isProductInit = false;
    _hasError = false;
    _isLoadingMore = false;
    _hasMore = true;
    _productList = [];
    _page = 1;
    _remainingProduct = "...";
    _currentPackageName = "...";
    setState(() {});
  }

  Future<void> fetchAll() async {
    await Future.wait<void>([
      getProductList(),
      getUserInfo(),
    ]);
  }

  Future<void> resetAll() async {
    cleanAll();
    await fetchAll();
  }

  Future<void> _tabOption(int index, int? productId, int listIndex) async {
    switch (index) {
      case 0:
        showChangeStatusDialog(listIndex, productId);
        break;
      case 1:
        showDeleteWarningDialog(productId);
        break;
      case 2:
        final bool? result = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => ClassifiedProductEdit(productId: productId),
          ),
        );
        if (result == true && mounted) {
          await resetAll();
        }
        break;
      default:
        break;
    }
  }

  void _onTapAddProduct() {
    final remaining = int.tryParse(_remainingProduct) ?? 0;
    if (remaining <= 0) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const UpdatePackage()),
      ).then((_) {
        if (mounted) resetAll();
      });
      ToastComponent.showDialog(
        LangText(context).local.classified_product_limit_expired,
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ClassifiedProductAdd(),
        ),
      ).then((_) {
        if (mounted) resetAll();
      });
    }
  }

  void dismissLoading() {
    if (loadingContext != null && loadingContext!.mounted) {
      Navigator.of(loadingContext!).pop();
    }
    loadingContext = null;
  }

  @override
  void initState() {
    super.initState();
    scrollControllerPosition();
    fetchAll();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          scrolledUnderElevation: 0.0,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 0,
          backgroundColor: MyTheme.mainColor,
          leading: UsefulElements.backButton(context),
          title: Text(
            LangText(context).local.my_products_ucf,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
        ),
        body: buildBody(context),
      ),
    );
  }

  Widget buildBody(BuildContext context) {
    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: resetAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        controller: _scrollController,
        padding: const EdgeInsets.only(top: 6, bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            buildTop2BoxContainer(context),
            if (classified_product_status.$) ...[
              const SizedBox(height: 12),
              buildPackageUpgradeContainer(context),
            ],
            const SizedBox(height: 18),
            _buildProductsSection(context),
          ],
        ),
      ),
    );
  }

  Widget buildPackageUpgradeContainer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: const Color(0xffFBEAE6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const UpdatePackage()),
            ).then((_) {
              if (mounted) resetAll();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MyTheme.accent_color.withValues(alpha: 0.6),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    "assets/package.png",
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LangText(context).local.current_package_ucf,
                        style: const TextStyle(
                          fontSize: 11,
                          color: MyTheme.font_grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currentPackageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: MyTheme.accent_color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    LangText(context).local.upgrade_package_ucf,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: MyTheme.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildTop2BoxContainer(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 92,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: MyTheme.accent_color,
                boxShadow: [
                  BoxShadow(
                    color: MyTheme.accent_color.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    LangText(context).local.remaining_uploads,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MyTheme.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _remainingProduct,
                    style: const TextStyle(
                      color: MyTheme.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Material(
              color: const Color(0xffFEF0D7),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _onTapAddProduct,
                child: Container(
                  height: 92,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xffFFA800),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.add_circle_rounded,
                        color: MyTheme.accent_color,
                        size: 26,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        LangText(context).local.add_new_products_ucf,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: MyTheme.accent_color,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsSection(BuildContext context) {
    if (!_isProductInit) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: List.generate(
            4,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ShimmerHelper().buildBasicShimmer(
                  height: 96.0,
                  width: double.infinity,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_hasError && _productList.isEmpty) {
      return _buildErrorCard(context);
    }

    if (_productList.isEmpty) {
      return _buildEmptyCard(context);
    }

    return productsContainer();
  }

  Widget _buildEmptyCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 28,
                color: MyTheme.accent_color,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              LangText(context).local.no_data_is_available,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.accent_color,
                foregroundColor: MyTheme.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _onTapAddProduct,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                LangText(context).local.add_new_products_ucf,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MyTheme.brick_red.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 28,
                color: MyTheme.brick_red,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              LangText(context).local.network_error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.accent_color,
                foregroundColor: MyTheme.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: resetAll,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                isRtl ? 'إعادة المحاولة' : 'Retry',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget productsContainer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                LangText(context).local.all_products_ucf,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_productList.length}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _productList.length + (_isLoadingMore ? 1 : 0),
            shrinkWrap: true,
            itemBuilder: (context, index) {
              if (index == _productList.length) {
                return moreProductLoading();
              }
              final item = _productList[index];
              return productItem(
                index: index,
                productId: item.id,
                imageUrl: item.thumbnailImage,
                slug: item.slug,
                productTitle: item.name ?? '',
                productPrice: item.unitPrice,
                condition: item.condition?.toString(),
                isPublished: item.status ?? false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget productItem({
    required int index,
    required int? productId,
    String? slug,
    String? imageUrl,
    required String productTitle,
    String? productPrice,
    String? condition,
    bool isPublished = false,
  }) {
    final safeCondition = (condition ?? '').trim();

    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ClassifiedAdsDetails(slug: slug ?? ''),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: MyTheme.light_grey.withValues(alpha: 0.85)),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    color: MyTheme.mainColor,
                    child: _hasValidImageUrl(imageUrl)
                        ? FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: imageUrl!.trim(),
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
                  if (safeCondition.isNotEmpty)
                    PositionedDirectional(
                      top: 6,
                      start: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: safeCondition.toLowerCase() == "new"
                              ? MyTheme.golden
                              : MyTheme.accent_color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          safeCondition,
                          style: const TextStyle(
                            fontSize: 10,
                            color: MyTheme.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        productTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      if ((productPrice ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          productPrice!,
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (isPublished ? MyTheme.green : MyTheme.font_grey)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isPublished
                              ? LangText(context).local.published_ucf
                              : LangText(context).local.unpublished_ucf,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: isPublished
                                ? MyTheme.green
                                : MyTheme.font_grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              showOptions(listIndex: index, productId: productId),
            ],
          ),
        ),
      ),
    );
  }

  void showDeleteWarningDialog(int? id) {
    final isRtl = app_language_rtl.$ ?? false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: MyTheme.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            LangText(context).local.do_you_want_to_delete_it,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: MyTheme.brick_red,
            ),
          ),
          content: Text(
            isRtl
                ? 'هل أنت متأكد من حذف هذا المنتج نهائياً؟'
                : 'Are you sure you want to delete this product?',
            style: const TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 14,
              color: MyTheme.font_grey,
            ),
          ),
          actions: [
            TextButton(
              child: Text(
                LangText(context).local.cancel_ucf,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.brick_red,
                foregroundColor: MyTheme.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                deleteProduct(id);
              },
              child: Text(
                LangText(context).local.yes_ucf,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget showOptions({required int listIndex, required int? productId}) {
    return PopupMenuButton<MenuOptions>(
      color: MyTheme.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      icon: Icon(
        Icons.more_vert_rounded,
        color: MyTheme.dark_font_grey,
        size: 20,
      ),
      onSelected: (MenuOptions result) {
        _tabOption(result.index, productId, listIndex);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<MenuOptions>>[
        PopupMenuItem<MenuOptions>(
          value: MenuOptions.Edit,
          child: Row(
            children: [
              const Icon(Icons.edit_outlined, size: 18, color: MyTheme.accent_color),
              const SizedBox(width: 8),
              Text(LangText(context).local.edit_ucf),
            ],
          ),
        ),
        PopupMenuItem<MenuOptions>(
          value: MenuOptions.Status,
          child: Row(
            children: [
              Icon(Icons.toggle_on_outlined, size: 18, color: MyTheme.dark_font_grey),
              const SizedBox(width: 8),
              Text(LangText(context).local.status_ucf),
            ],
          ),
        ),
        PopupMenuItem<MenuOptions>(
          value: MenuOptions.Delete,
          child: Row(
            children: [
              const Icon(Icons.delete_outline_rounded, size: 18, color: MyTheme.brick_red),
              const SizedBox(width: 8),
              Text(
                LangText(context).local.delete_ucf,
                style: const TextStyle(color: MyTheme.brick_red),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void showChangeStatusDialog(int index, int? id) {
    if (index < 0 || index >= _productList.length) return;
    final isRtl = app_language_rtl.$ ?? false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        switchContext = dialogContext;
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              final currentStatus = _productList[index].status ?? false;
              return AlertDialog(
                backgroundColor: MyTheme.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(
                  LangText(context).local.status_ucf,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
                content: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      currentStatus
                          ? LangText(context).local.published_ucf
                          : LangText(context).local.unpublished_ucf,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    Switch(
                      value: currentStatus,
                      activeThumbColor: MyTheme.green,
                      activeTrackColor: MyTheme.green_light,
                      inactiveThumbColor: MyTheme.grey_153,
                      onChanged: (value) {
                        productStatusChange(index, value, id);
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  void loading() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        loadingContext = dialogContext;
        return AlertDialog(
          backgroundColor: MyTheme.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  LangText(context).local.please_wait_ucf,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget moreProductLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: MyTheme.accent_color,
          ),
        ),
      ),
    );
  }
}

enum MenuOptions { Status, Delete, Edit }
