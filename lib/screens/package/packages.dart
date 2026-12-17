import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/customer_package_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/customer_package_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/auth/login.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/checkout.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';

class UpdatePackage extends StatefulWidget {
  final bool goHome;

  const UpdatePackage({super.key, this.goHome = false});

  @override
  State<UpdatePackage> createState() => _UpdatePackageState();
}

class _UpdatePackageState extends State<UpdatePackage>
    with SafeSetStateMixin<UpdatePackage> {
  List<Package> _packages = [];
  bool _isFetchAllData = false;
  bool _hasError = false;
  int? _submittingPackageId;

  bool _hasValidImageUrl(String? url) {
    if (url == null) return false;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<bool> getPackageList() async {
    try {
      final response = await CustomerPackageRepository().getList();
      if (!mounted) return false;
      setState(() {
        _packages = List<Package>.from(response.data ?? <Package>[]);
        _hasError = false;
      });
      return true;
    } catch (e) {
      debugPrint('Failed to load customer packages: $e');
      if (!mounted) return false;
      setState(() {
        _hasError = true;
      });
      return false;
    }
  }

  Future<bool> sendFreePackageReq(int? id) async {
    if (id == null || _submittingPackageId != null) return false;
    setState(() => _submittingPackageId = id);

    try {
      final response = await CustomerPackageRepository().freePackagePayment(id);
      if (!mounted) return false;
      ToastComponent.showDialog(response.message);

      if (response.result == true && mounted) {
        UsefulElements.safePop(context);
      }
      return response.result == true;
    } catch (e) {
      debugPrint('Failed to activate free package: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _submittingPackageId = null);
      }
    }
  }

  Future<bool> fetchData() async {
    await getPackageList();
    if (!mounted) return false;
    setState(() {
      _isFetchAllData = true;
    });
    return true;
  }

  void clearData() {
    _isFetchAllData = false;
    _hasError = false;
    _packages = [];
    setState(() {});
  }

  Future<bool> resetData() {
    clearData();
    return fetchData();
  }

  Future<void> refresh() async {
    await resetData();
  }

  void _navigateHome() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => Main()),
    );
  }

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: !widget.goHome,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && widget.goHome) {
            _navigateHome();
          }
        },
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          appBar: AppBar(
            titleSpacing: 0,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            backgroundColor: MyTheme.mainColor,
            title: Text(
              AppLocalizations.of(context).packages_ucf,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
            leading: widget.goHome
                ? UsefulElements.backToMain(context, go_back: false)
                : IconButton(
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: MyTheme.dark_font_grey,
                    ),
                    onPressed: () => UsefulElements.safePop(context),
                  ),
          ),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: MyTheme.white,
            onRefresh: refresh,
            child: buildList(context),
          ),
        ),
      ),
    );
  }

  Widget buildList(BuildContext context) {
    if (!_isFetchAllData) {
      return loadingShimmer();
    }

    if (_hasError && _packages.isEmpty) {
      return _buildErrorState(context);
    }

    if (_packages.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemCount: _packages.length,
      itemBuilder: (context, index) {
        final pkg = _packages[index];
        return packageItem(
          index,
          context,
          pkg.logo,
          pkg.name ?? '',
          pkg.amount ?? '',
          (pkg.productUploadLimit ?? 0).toString(),
          pkg.price,
          pkg.id,
        );
      },
    );
  }

  Widget loadingShimmer() {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: ShimmerHelper().buildBasicShimmer(
            height: 190.0,
            width: double.infinity,
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Container(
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
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  size: 32,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).no_data_is_available,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isRtl
                    ? 'لا توجد باقات متاحة حالياً، اسحب للأسفل للتحديث.'
                    : 'No packages are available right now. Pull down to refresh.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: MyTheme.font_grey,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: MyTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isRtl ? 'تحديث' : 'Refresh',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Container(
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
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.brick_red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 30,
                  color: MyTheme.brick_red,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).network_error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: MyTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isRtl ? 'إعادة المحاولة' : 'Retry',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget packageItem(
    int index,
    BuildContext context,
    String? url,
    String packageName,
    String packagePrice,
    String packageProduct,
    dynamic price,
    int? packageId,
  ) {
    final parsedPrice = double.tryParse(price?.toString() ?? '') ?? 0.0;
    final isSubmitting =
        packageId != null && _submittingPackageId == packageId;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: MyTheme.light_grey.withValues(alpha: 0.9),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: _hasValidImageUrl(url)
                ? FadeInImage.assetNetwork(
                    placeholder: 'assets/placeholder.png',
                    image: url!.trim(),
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    imageErrorBuilder: (context, error, stackTrace) =>
                        const Icon(
                      Icons.workspace_premium_rounded,
                      size: 28,
                      color: MyTheme.accent_color,
                    ),
                  )
                : const Icon(
                    Icons.workspace_premium_rounded,
                    size: 28,
                    color: MyTheme.accent_color,
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            packageName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            packagePrice,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: MyTheme.accent_color,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: MyTheme.accent_color,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '$packageProduct ${LangText(context).local.upload_limit_ucf}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: MyTheme.dark_font_grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.accent_color,
                foregroundColor: MyTheme.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: isSubmitting
                  ? null
                  : () {
                      if (is_logged_in.$) {
                        if (parsedPrice <= 0) {
                          sendFreePackageReq(packageId);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Checkout(
                                title:
                                    AppLocalizations.of(context).buy_package_ucf,
                                rechargeAmount: parsedPrice,
                                paymentFor: PaymentFor.PackagePay,
                                packageId: packageId,
                              ),
                            ),
                          );
                        }
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => Login()),
                        );
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: MyTheme.white,
                      ),
                    )
                  : Text(
                      AppLocalizations.of(context).buy_package_ucf,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
