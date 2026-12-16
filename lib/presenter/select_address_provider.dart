import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/shipping_info.dart';
import 'package:flutter/material.dart';

class SelectAddressProvider with ChangeNotifier {
  ScrollController mainScrollController = ScrollController();

  int? selectedShippingAddress = 0;
  List<dynamic> shippingAddressList = [];
  bool isVisible = true;
  bool faceData = false;
  bool hasError = false;
  bool isProceeding = false;
  bool _isDisposed = false;
  double mWidth = 0;
  double mHeight = 0;

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  void init(BuildContext context) {
    if (is_logged_in.$ == true) {
      fetchAll(context);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    mainScrollController.dispose();
    super.dispose();
  }

  Future<void> fetchAll(BuildContext context) async {
    if (is_logged_in.$ == true) {
      await fetchShippingAddressList(context);
    }
  }

  Future<void> fetchShippingAddressList(BuildContext context) async {
    reset();
    try {
      final addressResponse = await AddressRepository().getAddressList();
      if (_isDisposed) return;

      shippingAddressList.addAll(addressResponse.addresses ?? []);
      if (shippingAddressList.isNotEmpty) {
        selectedShippingAddress = shippingAddressList[0].id;

        for (var address in shippingAddressList) {
          if (address.set_default == 1) {
            selectedShippingAddress = address.id;
          }
        }
      }
      hasError = false;
    } catch (_) {
      hasError = true;
    } finally {
      faceData = true;
      notifyListeners();
    }
  }

  void reset() {
    shippingAddressList.clear();
    faceData = false;
    hasError = false;
    selectedShippingAddress = 0;
    notifyListeners();
  }

  Future<void> onRefresh(BuildContext context) async {
    if (is_logged_in.$ == true) {
      await fetchAll(context);
    } else {
      reset();
    }
  }

  void onPopped(dynamic value, BuildContext context) {
    fetchAll(context);
  }

  void afterAddingAnAddress(BuildContext context) {
    fetchAll(context);
  }

  void shippingInfoCardFnc(int index, BuildContext context) {
    if (index < 0 || index >= shippingAddressList.length) return;
    if (selectedShippingAddress != shippingAddressList[index].id) {
      selectedShippingAddress = shippingAddressList[index].id;
      notifyListeners();
    }
  }

  Future<void> onPressProceed(BuildContext context) async {
    if (isProceeding) return;

    if (selectedShippingAddress == 0 || selectedShippingAddress == null) {
      ToastComponent.showDialog(
        LangText(context).local.choose_an_address_or_pickup_point,
      );
      return;
    }

    isProceeding = true;
    notifyListeners();

    try {
      final addressUpdateInCartResponse = await AddressRepository()
          .getAddressUpdateInCartResponse(address_id: selectedShippingAddress);

      if (!context.mounted) return;

      if (addressUpdateInCartResponse.result == false) {
        ToastComponent.showDialog(
          addressUpdateInCartResponse.message,
        );
        return;
      }

      ToastComponent.showDialog(
        addressUpdateInCartResponse.message,
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ShippingInfo(),
        ),
      ).then((value) {
        if (context.mounted) {
          onPopped(value, context);
        }
      });
    } catch (_) {
      if (context.mounted) {
        ToastComponent.showDialog(
          LangText(context).local.network_error,
        );
      }
    } finally {
      isProceeding = false;
      notifyListeners();
    }
  }
}
