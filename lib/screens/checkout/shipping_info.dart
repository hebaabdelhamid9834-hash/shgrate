import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/delivery_info_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/shipping_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/checkout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class ShippingInfo extends StatefulWidget {
  final String? guestCheckOutShippingAddress;

  const ShippingInfo({
    super.key,
    this.guestCheckOutShippingAddress,
  });

  @override
  State<ShippingInfo> createState() => _ShippingInfoState();
}

class _ShippingInfoState extends State<ShippingInfo> with SafeSetStateMixin<ShippingInfo>{
  final ScrollController _mainScrollController = ScrollController();
  final List<SellerWithShipping> _sellerWiseShippingOption = [];
  List<DeliveryInfoResponse> _deliveryInfoList = [];

  String? _shippingCostString = '. . .';
  bool _isFetchDeliveryInfo = false;
  bool _hasError = false;
  bool _isCostLoading = false;
  bool _isProceeding = false;

  @override
  void initState() {
    super.initState();
    fetchAll();
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  Future<void> fetchAll() async {
    await getDeliveryInfo();
  }

  Future<void> getDeliveryInfo() async {
    try {
      final response = await ShippingRepository().getDeliveryInfo(
        guestAddress: widget.guestCheckOutShippingAddress,
      );
      if (!mounted) return;

      _deliveryInfoList = response;
      _sellerWiseShippingOption.clear();

      for (final element in _deliveryInfoList) {
        final ShippingOption shippingOption = carrier_base_shipping.$
            ? ShippingOption.Carrier
            : ShippingOption.HomeDelivery;

        final bool isAllDigital = element.cartItems != null &&
            element.cartItems!.isNotEmpty &&
            element.cartItems!.every((item) => item.isDigital ?? false);

        int? shippingId;
        final carriers = element.carriers?.data;
        if (carrier_base_shipping.$ &&
            carriers != null &&
            carriers.isNotEmpty &&
            !isAllDigital) {
          shippingId = carriers.first.id;
        }

        _sellerWiseShippingOption.add(
          SellerWithShipping(
            element.ownerId,
            shippingOption,
            shippingId,
            isAllDigital: isAllDigital,
          ),
        );
      }

      setState(() {
        _hasError = false;
        _isFetchDeliveryInfo = true;
      });

      if (_deliveryInfoList.isNotEmpty) {
        await getSetShippingCost();
      } else {
        setState(() {
          _shippingCostString = '0.0';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isFetchDeliveryInfo = true;
      });
    }
  }

  Future<void> getSetShippingCost() async {
    if (mounted) {
      setState(() {
        _isCostLoading = true;
      });
    }
    try {
      final shippingCostResponse = await AddressRepository()
          .getShippingCostResponse(shipping_type: _sellerWiseShippingOption);
      if (!mounted) return;

      setState(() {
        if (shippingCostResponse.result == true &&
            shippingCostResponse.value_string != null) {
          _shippingCostString = shippingCostResponse.value_string;
        } else {
          _shippingCostString = '0.0';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _shippingCostString ??= '0.0';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCostLoading = false;
        });
      }
    }
  }

  Future<void> resetData() async {
    clearData();
    await fetchAll();
  }

  void clearData() {
    _deliveryInfoList.clear();
    _sellerWiseShippingOption.clear();
    _shippingCostString = '. . .';
    _isFetchDeliveryInfo = false;
    _hasError = false;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _onRefresh() async {
    clearData();
    await fetchAll();
  }

  void onPopped(dynamic value) {
    resetData();
  }

  void afterAddingAnAddress() {
    resetData();
  }

  void changeShippingOption(ShippingOption option, int index) {
    if (index < 0 ||
        index >= _deliveryInfoList.length ||
        index >= _sellerWiseShippingOption.length) {
      return;
    }

    final sellerInfo = _deliveryInfoList[index];
    final current = _sellerWiseShippingOption[index];

    if (option == ShippingOption.PickUpPoint) {
      final pickupPoints = sellerInfo.pickupPoints;
      if (pickupPoints != null && pickupPoints.isNotEmpty) {
        current.shippingId = pickupPoints.first.id;
      } else {
        current.shippingId = 0;
      }
    } else if (option == ShippingOption.Carrier) {
      final carriers = sellerInfo.carriers?.data;
      if (carriers != null && carriers.isNotEmpty) {
        current.shippingId = carriers.first.id;
      } else {
        current.shippingId = 0;
      }
    } else {
      current.shippingId = 0;
    }

    current.shippingOption = option;
    setState(() {});
    getSetShippingCost();
  }

  Future<void> onPressProceed(BuildContext context) async {
    if (_isProceeding) return;

    final shippingErrors = _sellerWiseShippingOption.where((element) {
      return (element.shippingId == 0 || element.shippingId == null) &&
          !element.isAllDigital;
    });

    if (shippingErrors.isNotEmpty && carrier_base_shipping.$) {
      ToastComponent.showDialog(
        LangText(context).local.please_choose_valid_info,
      );
      return;
    }

    setState(() {
      _isProceeding = true;
    });

    try {
      final shippingCostResponse = await AddressRepository()
          .getShippingCostResponse(shipping_type: _sellerWiseShippingOption);

      if (!context.mounted) return;

      if (shippingCostResponse.result == false) {
        ToastComponent.showDialog(
          LangText(context).local.network_error,
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Checkout(
            title: AppLocalizations.of(context).checkout_ucf,
            paymentFor: PaymentFor.Order,
            guestCheckOutShippingAddress: widget.guestCheckOutShippingAddress,
          ),
        ),
      ).then((value) {
        if (mounted) {
          onPopped(value);
        }
      });
    } catch (_) {
      if (context.mounted) {
        ToastComponent.showDialog(
          LangText(context).local.network_error,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProceeding = false;
        });
      }
    }
  }

  String _formatCurrency(String? rawValue) {
    final value = rawValue ?? '. . .';
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;
    final bool canProceed =
        _isFetchDeliveryInfo && !_hasError && _deliveryInfoList.isNotEmpty;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          backgroundColor: MyTheme.white,
          centerTitle: true,
          automaticallyImplyLeading: false,
          leading: UsefulElements.backButton(context),
          title: Text(
            LangText(context).local.shipping_info,
            style: TextStyle(
              fontSize: 16,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        bottomNavigationBar: CheckoutBottomActionBar(
          summaryLabel: AppLocalizations.of(context).shipping_cost_ucf,
          summaryValue: _formatCurrency(_shippingCostString),
          isSummaryLoading: _isCostLoading || !_isFetchDeliveryInfo,
          buttonLabel: AppLocalizations.of(context).proceed_to_checkout,
          isLoading: _isProceeding,
          enabled: canProceed,
          onPressed: canProceed ? () => onPressProceed(context) : null,
        ),
        body: Column(
          children: [
            const CheckoutStepIndicator(currentStep: 1),
            Expanded(
              child: RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: MyTheme.white,
                onRefresh: _onRefresh,
                displacement: 12,
                child: _buildCartSellerList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSellerList() {
    if (!_isFetchDeliveryInfo) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        child: ShimmerHelper().buildListShimmer(
          item_count: 3,
          item_height: 150.0,
        ),
      );
    }

    if (_hasError) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
        child: CheckoutStateCard(
          icon: Icons.wifi_off_rounded,
          title: LangText(context).local.network_error,
          isError: true,
          actionLabel:
              (app_language_rtl.$ ?? true) ? 'إعادة المحاولة' : 'Try Again',
          onAction: resetData,
        ),
      );
    }

    if (_deliveryInfoList.isEmpty) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 96),
        child: CheckoutStateCard(
          icon: Icons.shopping_cart_outlined,
          title: AppLocalizations.of(context).cart_is_empty,
        ),
      );
    }

    return ListView.separated(
      controller: _mainScrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: _deliveryInfoList.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) => _buildSellerCard(index),
    );
  }

  Widget _buildSellerCard(int index) {
    final seller = _deliveryInfoList[index];
    final items = seller.cartItems ?? <CartItem>[];
    final bool isAllDigital = items.isNotEmpty &&
        items.every((element) => element.isDigital ?? false);

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.storefront_outlined,
                  size: 17,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  seller.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${items.length}',
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: MyTheme.light_grey),
          const SizedBox(height: 10),
          _buildSellerItemList(items),
          if (!isAllDigital) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: MyTheme.light_grey),
            const SizedBox(height: 12),
            Text(
              LangText(context).local.choose_delivery_ucf,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            _buildChooseShippingOptions(context, index),
            _buildShippingListBody(index),
          ],
        ],
      ),
    );
  }

  Widget _buildSellerItemList(List<CartItem> items) {
    return ListView.separated(
      itemCount: items.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, itemIndex) {
        final item = items[itemIndex];
        final String? imageUrl = item.productThumbnailImage;
        final bool validImage = isValidCheckoutImageUrl(imageUrl);

        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: MyTheme.mainColor.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 58,
                  height: 58,
                  color: MyTheme.white,
                  child: validImage
                      ? FadeInImage.assetNetwork(
                          placeholder: 'assets/placeholder.png',
                          image: imageUrl!,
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
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.productName ?? '',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChooseShippingOptions(BuildContext context, int sellerIndex) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (carrier_base_shipping.$)
          _buildShippingOptionPill(
            sellerIndex: sellerIndex,
            option: ShippingOption.Carrier,
            icon: Icons.local_shipping_outlined,
            label: AppLocalizations.of(context).carrier_ucf,
          )
        else
          _buildShippingOptionPill(
            sellerIndex: sellerIndex,
            option: ShippingOption.HomeDelivery,
            icon: Icons.home_outlined,
            label: AppLocalizations.of(context).home_delivery_ucf,
          ),
        if (pick_up_status.$)
          _buildShippingOptionPill(
            sellerIndex: sellerIndex,
            option: ShippingOption.PickUpPoint,
            icon: Icons.store_mall_directory_outlined,
            label: AppLocalizations.of(context).pickup_point_ucf,
          ),
      ],
    );
  }

  Widget _buildShippingOptionPill({
    required int sellerIndex,
    required ShippingOption option,
    required IconData icon,
    required String label,
  }) {
    final bool isSelected =
        _sellerWiseShippingOption[sellerIndex].shippingOption == option;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected
            ? MyTheme.accent_color
            : MyTheme.accent_color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: isSelected
              ? MyTheme.accent_color
              : MyTheme.accent_color.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: () {
            HapticFeedback.selectionClick();
            changeShippingOption(option, sellerIndex);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? Icons.check_circle_rounded : icon,
                    size: 17,
                    color: isSelected ? Colors.white : MyTheme.accent_color,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color: isSelected ? Colors.white : MyTheme.accent_color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShippingListBody(int sellerIndex) {
    final option = _sellerWiseShippingOption[sellerIndex].shippingOption;
    if (option == ShippingOption.PickUpPoint) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _buildPickupPoint(sellerIndex),
      );
    }
    if (carrier_base_shipping.$) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: _buildCarrierSection(sellerIndex),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildCarrierSection(int sellerArrayIndex) {
    if (!_isFetchDeliveryInfo) {
      return ShimmerHelper().buildListShimmer(item_count: 2, item_height: 70.0);
    }
    final carriers = _deliveryInfoList[sellerArrayIndex].carriers?.data ?? [];
    if (carriers.isEmpty) {
      return _buildUnavailableNote(
        AppLocalizations.of(context).carrier_points_is_unavailable_ucf,
      );
    }

    return ListView.separated(
      itemCount: carriers.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _buildCarrierItemCard(carriers[index], sellerArrayIndex),
    );
  }

  Widget _buildCarrierItemCard(Datum carrier, int sellerArrayIndex) {
    final bool isSelected =
        _sellerWiseShippingOption[sellerArrayIndex].shippingId == carrier.id;
    final bool validLogo = isValidCheckoutImageUrl(carrier.logo);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected
            ? MyTheme.accent_color.withValues(alpha: 0.04)
            : MyTheme.mainColor.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? MyTheme.accent_color : MyTheme.light_grey,
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_sellerWiseShippingOption[sellerArrayIndex].shippingId !=
                carrier.id) {
              HapticFeedback.selectionClick();
              setState(() {
                _sellerWiseShippingOption[sellerArrayIndex].shippingId =
                    carrier.id;
              });
              getSetShippingCost();
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 56,
                    height: 56,
                    color: MyTheme.white,
                    child: validLogo
                        ? FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: carrier.logo!,
                            fit: BoxFit.contain,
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        carrier.name ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${carrier.transitTime ?? ''} ${LangText(context).local.day_ucf}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: MyTheme.font_grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      carrier.transitPrice?.toString() ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: MyTheme.dark_font_grey,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildCheckCircle(isSelected),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPickupPoint(int sellerArrayIndex) {
    if (!_isFetchDeliveryInfo) {
      return ShimmerHelper().buildListShimmer(item_count: 2, item_height: 70.0);
    }

    final pickupPoints =
        _deliveryInfoList[sellerArrayIndex].pickupPoints ?? [];
    if (pickupPoints.isEmpty) {
      return _buildUnavailableNote(
        AppLocalizations.of(context).pickup_point_is_unavailable_ucf,
      );
    }

    return ListView.separated(
      itemCount: pickupPoints.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _buildPickupPointItemCard(pickupPoints[index], sellerArrayIndex),
    );
  }

  Widget _buildPickupPointItemCard(
    PickupPoint pickupPoint,
    int sellerArrayIndex,
  ) {
    final bool isSelected =
        _sellerWiseShippingOption[sellerArrayIndex].shippingId ==
            pickupPoint.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected
            ? MyTheme.accent_color.withValues(alpha: 0.04)
            : MyTheme.mainColor.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? MyTheme.accent_color : MyTheme.light_grey,
          width: isSelected ? 1.6 : 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (_sellerWiseShippingOption[sellerArrayIndex].shippingId !=
                pickupPoint.id) {
              HapticFeedback.selectionClick();
              setState(() {
                _sellerWiseShippingOption[sellerArrayIndex].shippingId =
                    pickupPoint.id;
              });
              getSetShippingCost();
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: MyTheme.accent_color,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pickupPoint.name ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if ((pickupPoint.address ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          pickupPoint.address!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MyTheme.font_grey,
                          ),
                        ),
                      ],
                      if ((pickupPoint.phone ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              pickupPoint.phone!,
                              style: TextStyle(
                                fontSize: 12,
                                color: MyTheme.dark_font_grey,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _buildCheckCircle(isSelected),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailableNote(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: MyTheme.font_grey,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCheckCircle(bool isSelected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? MyTheme.accent_color : Colors.transparent,
        border: Border.all(
          color: isSelected ? MyTheme.accent_color : MyTheme.medium_grey,
          width: 1.6,
        ),
      ),
      child: isSelected
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
          : null,
    );
  }
}

enum ShippingOption { HomeDelivery, PickUpPoint, Carrier }

class SellerWithShipping {
  int? sellerId;
  ShippingOption shippingOption;
  int? shippingId;
  bool isAllDigital;

  SellerWithShipping(
    this.sellerId,
    this.shippingOption,
    this.shippingId, {
    this.isAllDigital = false,
  });

  Map<String, dynamic> toJson() => {
        'seller_id': sellerId,
        'shipping_type': shippingOption == ShippingOption.HomeDelivery
            ? 'home_delivery'
            : shippingOption == ShippingOption.Carrier
                ? 'carrier'
                : 'pickup_point',
        'shipping_id': shippingId,
      };
}
