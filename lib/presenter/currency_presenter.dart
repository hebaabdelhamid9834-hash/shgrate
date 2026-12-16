import 'package:active_ecommerce_cms_demo_app/data_model/currency_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/currency_repository.dart';
import 'package:flutter/material.dart';

class CurrencyPresenter extends ChangeNotifier {
  List<CurrencyInfo> currencyList = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> fetchListData() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final int? savedCurrencyId = system_currency.$;
      final res = await CurrencyRepository().getListResponse();
      final List<CurrencyInfo> fetched = res.data ?? [];

      currencyList
        ..clear()
        ..addAll(fetched);

      CurrencyInfo? defaultCurrency;
      CurrencyInfo? matchedSaved;

      for (final element in currencyList) {
        if (element.isDefault == true) {
          defaultCurrency = element;
        }
        if (savedCurrencyId != null &&
            savedCurrencyId != 0 &&
            element.id == savedCurrencyId) {
          matchedSaved = element;
        }
      }

      if (defaultCurrency != null) {
        SystemConfig.defaultCurrency = defaultCurrency;
      }

      final CurrencyInfo? active = matchedSaved ??
          defaultCurrency ??
          (currencyList.isNotEmpty ? currencyList.first : null);

      if (active != null) {
        SystemConfig.systemCurrency = active;
        if (system_currency.$ != active.id) {
          system_currency.$ = active.id;
          await system_currency.save();
        }
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
