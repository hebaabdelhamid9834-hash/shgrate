import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/city_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/country_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/state_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/map_location.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:go_router/go_router.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Address extends StatefulWidget {
  Address({super.key, this.from_shipping_info = false});

  bool from_shipping_info;

  @override
  _AddressState createState() => _AddressState();
}

class _AddressState extends State<Address> with SafeSetStateMixin<Address>{
  final ScrollController _mainScrollController = ScrollController();

  int? _defaultShippingAddress = 0;
  Country? _defaultCountry;
  Future<Country?>? _defaultCountryFuture;
  City? _selectedCity;
  Country? _selectedCountry;
  MyState? _selectedState;

  bool _isInitial = true;
  bool _isSubmitting = false;
  int? _switchingDefaultId;
  int? _deletingId;
  String? _errorMessage;

  final List<dynamic> _shippingAddressList = [];

  // Controllers for adding an address
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  // Controllers for updating existing addresses
  final List<TextEditingController> _addressControllerListForUpdate = [];
  final List<TextEditingController> _postalCodeControllerListForUpdate = [];
  final List<TextEditingController> _phoneControllerListForUpdate = [];
  final List<TextEditingController> _cityControllerListForUpdate = [];
  final List<TextEditingController> _stateControllerListForUpdate = [];
  final List<TextEditingController> _countryControllerListForUpdate = [];

  final List<City?> _selectedCityListForUpdate = [];
  final List<MyState?> _selectedStateListForUpdate = [];
  final List<Country?> _selectedCountryListForUpdate = [];

  @override
  void initState() {
    super.initState();
    if (is_logged_in.$ == true) {
      fetchShippingAddressList();
      _ensureDefaultCountry();
    } else {
      _isInitial = false;
    }
  }

  Future<Country?> _ensureDefaultCountry() async {
    if (_defaultCountry != null) return _defaultCountry;
    _defaultCountryFuture ??= () async {
      try {
        final res = await AddressRepository().getCountryList();
        final countries = res.countries ?? <Country>[];
        if (countries.isEmpty) return null;
        final kuwait = countries.where(
          (c) => (c.code ?? '').toUpperCase() == 'KW',
        );
        _defaultCountry = kuwait.isNotEmpty ? kuwait.first : countries.first;
        return _defaultCountry;
      } catch (_) {
        return null;
      } finally {
        _defaultCountryFuture = null;
      }
    }();
    return _defaultCountryFuture!;
  }

  void _disposeUpdateControllers() {
    for (final c in _addressControllerListForUpdate) {
      c.dispose();
    }
    for (final c in _postalCodeControllerListForUpdate) {
      c.dispose();
    }
    for (final c in _phoneControllerListForUpdate) {
      c.dispose();
    }
    for (final c in _cityControllerListForUpdate) {
      c.dispose();
    }
    for (final c in _stateControllerListForUpdate) {
      c.dispose();
    }
    for (final c in _countryControllerListForUpdate) {
      c.dispose();
    }
    _addressControllerListForUpdate.clear();
    _postalCodeControllerListForUpdate.clear();
    _phoneControllerListForUpdate.clear();
    _cityControllerListForUpdate.clear();
    _stateControllerListForUpdate.clear();
    _countryControllerListForUpdate.clear();
    _selectedCityListForUpdate.clear();
    _selectedStateListForUpdate.clear();
    _selectedCountryListForUpdate.clear();
  }

  @override
  void dispose() {
    _disposeUpdateControllers();
    _mainScrollController.dispose();
    _addressController.dispose();
    _postalCodeController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  Future<void> fetchShippingAddressList({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _isInitial = true;
        _errorMessage = null;
      });
    }

    try {
      final addressResponse = await AddressRepository().getAddressList();
      if (!mounted) return;

      final List<dynamic> fetched =
          (addressResponse.addresses as List<dynamic>?) ?? [];

      _disposeUpdateControllers();
      _shippingAddressList
        ..clear()
        ..addAll(fetched);

      int? defaultId = 0;
      for (final address in _shippingAddressList) {
        if (address.set_default == 1) {
          defaultId = address.id as int?;
        }
        _addressControllerListForUpdate
            .add(TextEditingController(text: (address.address ?? '').toString()));
        _postalCodeControllerListForUpdate.add(
            TextEditingController(text: (address.postal_code ?? '').toString()));
        _phoneControllerListForUpdate
            .add(TextEditingController(text: (address.phone ?? '').toString()));
        _countryControllerListForUpdate.add(TextEditingController(
            text: (address.country_name ?? '').toString()));
        _stateControllerListForUpdate.add(
            TextEditingController(text: (address.state_name ?? '').toString()));
        _cityControllerListForUpdate.add(
            TextEditingController(text: (address.city_name ?? '').toString()));
        _selectedCountryListForUpdate.add(
          address.country_id != null
              ? Country(id: address.country_id, name: address.country_name)
              : _defaultCountry,
        );
        _selectedStateListForUpdate.add(
          address.state_id != null
              ? MyState(
                  id: address.state_id,
                  country_id: address.country_id,
                  name: address.state_name,
                )
              : null,
        );
        _selectedCityListForUpdate.add(
          address.city_id != null
              ? City(
                  id: address.city_id,
                  state_id: address.state_id,
                  name: address.city_name,
                )
              : null,
        );
      }

      setState(() {
        _defaultShippingAddress = defaultId;
        _isInitial = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _clearAddFormFields() {
    _addressController.clear();
    _postalCodeController.clear();
    _phoneController.clear();
    _countryController.text = _defaultCountry?.name ?? '';
    _stateController.clear();
    _cityController.clear();
    _selectedCountry = _defaultCountry;
    _selectedState = null;
    _selectedCity = null;
  }

  Future<void> _onRefresh() async {
    if (is_logged_in.$ == true) {
      await fetchShippingAddressList(showLoader: false);
    }
  }

  Future<void> onAddressSwitch(int id) async {
    if (_switchingDefaultId != null || _defaultShippingAddress == id) return;
    HapticFeedback.selectionClick();
    setState(() {
      _switchingDefaultId = id;
    });

    try {
      final addressMakeDefaultResponse =
          await AddressRepository().getAddressMakeDefaultResponse(id);
      if (!mounted) return;

      ToastComponent.showDialog(addressMakeDefaultResponse.message ?? '');
      if (addressMakeDefaultResponse.result == true) {
        setState(() {
          _defaultShippingAddress = id;
        });
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر تعيين العنوان الافتراضي، يرجى المحاولة مرة أخرى'
            : 'Unable to set default address, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _switchingDefaultId = null;
        });
      }
    }
  }

  void onPressDelete(int id) {
    HapticFeedback.selectionClick();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: MyTheme.brick_red.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: MyTheme.brick_red,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppLocalizations.of(context).delete_ucf,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          AppLocalizations.of(context).are_you_sure_to_remove_this_address,
          style: const TextStyle(
            color: MyTheme.font_grey,
            fontSize: 13.5,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              AppLocalizations.of(context).cancel_ucf,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              confirmDelete(id);
            },
            child: Text(
              AppLocalizations.of(context).confirm_ucf,
              style: const TextStyle(
                color: MyTheme.brick_red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> confirmDelete(int id) async {
    if (_deletingId != null) return;
    setState(() {
      _deletingId = id;
    });

    try {
      final addressDeleteResponse =
          await AddressRepository().getAddressDeleteResponse(id);
      if (!mounted) return;

      ToastComponent.showDialog(addressDeleteResponse.message ?? '');
      if (addressDeleteResponse.result == true) {
        await fetchShippingAddressList(showLoader: false);
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حذف العنوان، يرجى المحاولة مرة أخرى'
            : 'Unable to delete address, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _deletingId = null;
        });
      }
    }
  }

  Future<void> onAddressAdd(
    BuildContext modalContext,
    StateSetter setModalState,
  ) async {
    if (_isSubmitting) return;
    FocusScope.of(modalContext).unfocus();
    HapticFeedback.lightImpact();

    final String address = _addressController.text.trim();
    final String postalCode = _postalCodeController.text.trim();
    final String phone = _phoneController.text.trim();

    if (_selectedState == null) {
      ToastComponent.showDialog(AppLocalizations.of(context).select_a_state);
      return;
    }
    if (_selectedCity == null) {
      ToastComponent.showDialog(AppLocalizations.of(context).select_a_city);
      return;
    }
    if (address.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_address_ucf);
      return;
    }
    if (phone.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).phone_number_required,
      );
      return;
    }

    setModalState(() => _isSubmitting = true);

    try {
      final Country? country = _selectedCountry ??
          (_selectedState?.country_id != null
              ? Country(
                  id: _selectedState!.country_id,
                  name: _defaultCountry?.name,
                )
              : await _ensureDefaultCountry());
      if (country == null || country.id == null) {
        if (!mounted) return;
        ToastComponent.showDialog(AppLocalizations.of(context).select_a_country);
        return;
      }
      _selectedCountry = country;

      final addressAddResponse = await AddressRepository().getAddressAddResponse(
        address: address,
        country_id: country.id,
        state_id: _selectedState!.id,
        city_id: _selectedCity!.id,
        postal_code: postalCode,
        phone: phone,
      );

      if (!mounted) return;

      ToastComponent.showDialog(addressAddResponse.message ?? '');
      if (addressAddResponse.result == true) {
        if (modalContext.mounted) {
          Navigator.of(modalContext).pop();
        }
        _clearAddFormFields();
        await fetchShippingAddressList(showLoader: false);
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر إضافة العنوان، يرجى المحاولة مرة أخرى'
            : 'Unable to add address, please try again',
      );
    } finally {
      _isSubmitting = false;
      if (modalContext.mounted) {
        setModalState(() {});
      }
    }
  }

  Future<void> onAddressUpdate(
    BuildContext modalContext,
    StateSetter setModalState,
    int index,
    int id,
  ) async {
    if (_isSubmitting) return;
    FocusScope.of(modalContext).unfocus();
    HapticFeedback.lightImpact();

    final String address = _addressControllerListForUpdate[index].text.trim();
    final String postalCode =
        _postalCodeControllerListForUpdate[index].text.trim();
    final String phone = _phoneControllerListForUpdate[index].text.trim();

    if (_selectedStateListForUpdate[index] == null) {
      ToastComponent.showDialog(AppLocalizations.of(context).select_a_state);
      return;
    }
    if (_selectedCityListForUpdate[index] == null) {
      ToastComponent.showDialog(AppLocalizations.of(context).select_a_city);
      return;
    }
    if (address.isEmpty) {
      ToastComponent.showDialog(AppLocalizations.of(context).enter_address_ucf);
      return;
    }
    if (phone.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).phone_number_required,
      );
      return;
    }

    setModalState(() => _isSubmitting = true);

    try {
      final MyState selectedState = _selectedStateListForUpdate[index]!;
      final Country? existingCountry = _selectedCountryListForUpdate[index];
      final Country? country =
          (existingCountry?.id != null ? existingCountry : null) ??
              (selectedState.country_id != null
                  ? Country(
                      id: selectedState.country_id,
                      name: _defaultCountry?.name,
                    )
                  : await _ensureDefaultCountry());
      if (country == null || country.id == null) {
        if (!mounted) return;
        ToastComponent.showDialog(AppLocalizations.of(context).select_a_country);
        return;
      }
      _selectedCountryListForUpdate[index] = country;

      final addressUpdateResponse =
          await AddressRepository().getAddressUpdateResponse(
        id: id,
        address: address,
        country_id: country.id,
        state_id: selectedState.id,
        city_id: _selectedCityListForUpdate[index]!.id,
        postal_code: postalCode,
        phone: phone,
      );

      if (!mounted) return;

      ToastComponent.showDialog(addressUpdateResponse.message ?? '');
      if (addressUpdateResponse.result == true) {
        if (modalContext.mounted) {
          Navigator.of(modalContext).pop();
        }
        await fetchShippingAddressList(showLoader: false);
      }
    } catch (_) {
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر تحديث العنوان، يرجى المحاولة مرة أخرى'
            : 'Unable to update address, please try again',
      );
    } finally {
      _isSubmitting = false;
      if (modalContext.mounted) {
        setModalState(() {});
      }
    }
  }

  void onSelectCountryDuringAdd(Country country, StateSetter setModalState) {
    if (_selectedCountry != null && country.id == _selectedCountry!.id) {
      setModalState(() {
        _countryController.text = country.name ?? '';
      });
      return;
    }
    _selectedCountry = country;
    _selectedState = null;
    _selectedCity = null;
    setModalState(() {
      _countryController.text = country.name ?? '';
      _stateController.text = '';
      _cityController.text = '';
    });
  }

  void onSelectStateDuringAdd(MyState state, StateSetter setModalState) {
    if (_selectedCountry == null && state.country_id != null) {
      _selectedCountry = Country(
        id: state.country_id,
        name: _defaultCountry?.name,
      );
    }
    if (_selectedState != null && state.id == _selectedState!.id) {
      setModalState(() {
        _stateController.text = state.name ?? '';
      });
      return;
    }
    _selectedState = state;
    _selectedCity = null;
    setModalState(() {
      _stateController.text = state.name ?? '';
      _cityController.text = '';
    });
  }

  void onClearStateDuringAdd(StateSetter setModalState) {
    if (_selectedState == null && _selectedCity == null) return;
    _selectedState = null;
    _selectedCity = null;
    setModalState(() {
      _cityController.text = '';
    });
  }

  void onSelectCityDuringAdd(City city, StateSetter setModalState) {
    _selectedCity = city;
    setModalState(() {
      _cityController.text = city.name ?? '';
    });
  }

  void onClearCityDuringAdd(StateSetter setModalState) {
    if (_selectedCity == null) return;
    _selectedCity = null;
    setModalState(() {});
  }

  void onSelectCountryDuringUpdate(
    int index,
    Country country,
    StateSetter setModalState,
  ) {
    if (_selectedCountryListForUpdate[index]?.id == country.id) {
      setModalState(() {
        _countryControllerListForUpdate[index].text = country.name ?? '';
      });
      return;
    }
    _selectedCountryListForUpdate[index] = country;
    _selectedStateListForUpdate[index] = null;
    _selectedCityListForUpdate[index] = null;
    setModalState(() {
      _countryControllerListForUpdate[index].text = country.name ?? '';
      _stateControllerListForUpdate[index].text = '';
      _cityControllerListForUpdate[index].text = '';
    });
  }

  void onSelectStateDuringUpdate(
    int index,
    MyState state,
    StateSetter setModalState,
  ) {
    if (_selectedCountryListForUpdate[index]?.id == null &&
        state.country_id != null) {
      _selectedCountryListForUpdate[index] = Country(
        id: state.country_id,
        name: _defaultCountry?.name,
      );
    }
    if (_selectedStateListForUpdate[index]?.id == state.id) {
      setModalState(() {
        _stateControllerListForUpdate[index].text = state.name ?? '';
      });
      return;
    }
    _selectedStateListForUpdate[index] = state;
    _selectedCityListForUpdate[index] = null;
    setModalState(() {
      _stateControllerListForUpdate[index].text = state.name ?? '';
      _cityControllerListForUpdate[index].text = '';
    });
  }

  void onClearStateDuringUpdate(int index, StateSetter setModalState) {
    if (_selectedStateListForUpdate[index] == null &&
        _selectedCityListForUpdate[index] == null) {
      return;
    }
    _selectedStateListForUpdate[index] = null;
    _selectedCityListForUpdate[index] = null;
    setModalState(() {
      _cityControllerListForUpdate[index].text = '';
    });
  }

  void onSelectCityDuringUpdate(
    int index,
    City city,
    StateSetter setModalState,
  ) {
    _selectedCityListForUpdate[index] = city;
    setModalState(() {
      _cityControllerListForUpdate[index].text = city.name ?? '';
    });
  }

  void onClearCityDuringUpdate(int index, StateSetter setModalState) {
    if (_selectedCityListForUpdate[index] == null) return;
    _selectedCityListForUpdate[index] = null;
    setModalState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        bottomNavigationBar: buildBottomAppBar(context),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: _onRefresh,
            displacement: 16,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      if (is_logged_in.$ == true) ...[
                        _buildAddAddressBanner(context),
                        const SizedBox(height: 16),
                      ],
                      buildAddressList(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      scrolledUnderElevation: 0.0,
      elevation: 0.0,
      centerTitle: false,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              AppLocalizations.of(context).addresses_of_user,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (_shippingAddressList.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_shippingAddressList.length}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddAddressBanner(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _clearAddFormFields();
          buildShowAddFormDialog(context);
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: MyTheme.accent_color.withValues(alpha: 0.45),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: MyTheme.accent_color,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).add_new_address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: MyTheme.accent_color,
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

  Widget buildAddressList() {
    final bool isRtl = app_language_rtl.$ ?? true;

    if (is_logged_in.$ == false) {
      return _buildStateCard(
        icon: Icons.location_off_outlined,
        message: AppLocalizations.of(context).you_need_to_log_in,
        actionLabel: AppLocalizations.of(context).login_ucf,
        onAction: () => context.push("/users/login"),
      );
    }

    if (_isInitial && _shippingAddressList.isEmpty) {
      return Column(
        children: List.generate(
          3,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 2 ? 0 : 12),
            child: ShimmerHelper().buildBasicShimmer(height: 150, radius: 16),
          ),
        ),
      );
    }

    if (_errorMessage != null && _shippingAddressList.isEmpty) {
      return _buildStateCard(
        icon: Icons.wifi_off_rounded,
        message: isRtl
            ? 'تعذر تحميل العناوين، يرجى المحاولة مرة أخرى'
            : 'Unable to load addresses, please try again',
        actionLabel: isRtl ? 'إعادة المحاولة' : 'Retry',
        onAction: () => fetchShippingAddressList(showLoader: true),
      );
    }

    if (_shippingAddressList.isEmpty) {
      return _buildStateCard(
        icon: Icons.location_on_outlined,
        message: AppLocalizations.of(context).no_address_is_added,
      );
    }

    return ListView.separated(
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemCount: _shippingAddressList.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) => buildAddressItemCard(index),
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: MyTheme.accent_color, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            Material(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onAction();
                },
                child: Container(
                  constraints:
                      const BoxConstraints(minHeight: 44, minWidth: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildAddressItemCard(int index) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final dynamic item = _shippingAddressList[index];
    final int? itemId = item.id as int?;
    final bool isDefault = _defaultShippingAddress == itemId;
    final bool isSwitching = _switchingDefaultId == itemId;
    final bool isDeleting = _deletingId == itemId;

    final String addressLine = (item.address ?? '').toString().trim();
    final String city = (item.city_name ?? '').toString().trim();
    final String state = (item.state_name ?? '').toString().trim();
    final String country = (item.country_name ?? '').toString().trim();
    final String postalCode = (item.postal_code ?? '').toString().trim();
    final String phone = (item.phone ?? '').toString().trim();

    final String locationSummary = [city, state, country]
        .where((part) => part.isNotEmpty)
        .join('، ');

    return GestureDetector(
      onDoubleTap: () {
        if (itemId != null && !isDefault) {
          onAddressSwitch(itemId);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDefault ? MyTheme.accent_color : MyTheme.light_grey,
            width: isDefault ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top header: default badge or set-as-default button
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isDefault
                          ? MyTheme.accent_color.withValues(alpha: 0.12)
                          : MyTheme.mainColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: isDefault
                          ? MyTheme.accent_color
                          : MyTheme.dark_font_grey,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      addressLine.isNotEmpty
                          ? addressLine
                          : AppLocalizations.of(context).address_ucf,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isDefault)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: MyTheme.accent_color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: MyTheme.accent_color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isRtl ? 'الافتراضي' : 'Default',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: MyTheme.accent_color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Material(
                      color: MyTheme.mainColor,
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: (itemId == null || isSwitching)
                            ? null
                            : () => onAddressSwitch(itemId),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          alignment: Alignment.center,
                          child: isSwitching
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: MyTheme.accent_color,
                                  ),
                                )
                              : Text(
                                  isRtl ? 'تعيين كافتراضي' : 'Set default',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: MyTheme.dark_font_grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Address details
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (locationSummary.isNotEmpty)
                    _buildDetailRow(
                      label: AppLocalizations.of(context).city_ucf,
                      value: locationSummary,
                    ),
                  if (postalCode.isNotEmpty)
                    _buildDetailRow(
                      label: AppLocalizations.of(context).postal_code,
                      value: postalCode,
                    ),
                  if (phone.isNotEmpty)
                    _buildDetailRow(
                      label: AppLocalizations.of(context).phone_ucf,
                      value: phone,
                      isLtrValue: true,
                    ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
            // Bottom action strip
            Row(
              children: [
                Expanded(
                  child: _buildCardActionButton(
                    icon: Icons.edit_outlined,
                    label: AppLocalizations.of(context).edit_ucf,
                    color: MyTheme.dark_font_grey,
                    onTap: () => buildShowUpdateFormDialog(context, index),
                  ),
                ),
                Container(width: 1, height: 24, color: MyTheme.light_grey),
                Expanded(
                  child: _buildCardActionButton(
                    icon: Icons.pin_drop_outlined,
                    label: AppLocalizations.of(context).add_location_ucf,
                    color: MyTheme.accent_color,
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MapLocation(address: item),
                        ),
                      );
                      if (updated == true && mounted) {
                        fetchShippingAddressList(showLoader: false);
                      }
                    },
                  ),
                ),
                Container(width: 1, height: 24, color: MyTheme.light_grey),
                Expanded(
                  child: _buildCardActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: AppLocalizations.of(context).delete_ucf,
                    color: MyTheme.brick_red,
                    isLoading: isDeleting,
                    onTap: itemId == null ? null : () => onPressDelete(itemId),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    bool isLtrValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: MyTheme.font_grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: isLtrValue
                  ? Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: MyTheme.dark_font_grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : Text(
                      value,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: MyTheme.dark_font_grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardActionButton({
    required IconData icon,
    required String label,
    required Color color,
    bool isLoading = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          alignment: Alignment.center,
          child: isLoading
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 17, color: color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> buildShowAddFormDialog(BuildContext context) {
    _ensureDefaultCountry();
    return _showAddressFormSheet(
      context: context,
      title: AppLocalizations.of(context).add_new_address,
      submitLabel: LangText(context).local.add_ucf,
      addressController: _addressController,
      countryController: _countryController,
      stateController: _stateController,
      cityController: _cityController,
      postalCodeController: _postalCodeController,
      phoneController: _phoneController,
      getSelectedState: () => _selectedState,
      getSelectedCity: () => _selectedCity,
      countrySuggestions: (name) async {
        try {
          final res = await AddressRepository().getCountryList(name: name);
          return res.countries ?? [];
        } catch (_) {
          return [];
        }
      },
      stateSuggestions: (name) async {
        final country = _selectedCountry ?? await _ensureDefaultCountry();
        if (country == null || country.id == null) return [];
        _selectedCountry = country;
        final String query =
            name.trim() == (_selectedState?.name ?? '').trim() ? '' : name;
        try {
          final res = await AddressRepository().getStateListByCountry(
            country_id: country.id,
            name: query,
          );
          return res.states ?? [];
        } catch (_) {
          return [];
        }
      },
      citySuggestions: (name) async {
        if (_selectedState == null || _selectedState!.id == null) return [];
        final String query =
            name.trim() == (_selectedCity?.name ?? '').trim() ? '' : name;
        try {
          final res = await AddressRepository().getCityListByState(
            state_id: _selectedState!.id,
            name: query,
          );
          return res.cities ?? [];
        } catch (_) {
          return [];
        }
      },
      onSelectCountry: onSelectCountryDuringAdd,
      onSelectState: onSelectStateDuringAdd,
      onClearState: onClearStateDuringAdd,
      onSelectCity: onSelectCityDuringAdd,
      onClearCity: onClearCityDuringAdd,
      onSubmit: onAddressAdd,
    );
  }

  Future<void> buildShowUpdateFormDialog(BuildContext context, int index) {
    final int id = _shippingAddressList[index].id as int;
    return _showAddressFormSheet(
      context: context,
      title: AppLocalizations.of(context).edit_ucf,
      submitLabel: AppLocalizations.of(context).update_all_capital,
      addressController: _addressControllerListForUpdate[index],
      countryController: _countryControllerListForUpdate[index],
      stateController: _stateControllerListForUpdate[index],
      cityController: _cityControllerListForUpdate[index],
      postalCodeController: _postalCodeControllerListForUpdate[index],
      phoneController: _phoneControllerListForUpdate[index],
      getSelectedState: () => _selectedStateListForUpdate[index],
      getSelectedCity: () => _selectedCityListForUpdate[index],
      countrySuggestions: (name) async {
        try {
          final res = await AddressRepository().getCountryList(name: name);
          return res.countries ?? [];
        } catch (_) {
          return [];
        }
      },
      stateSuggestions: (name) async {
        final existingCountry = _selectedCountryListForUpdate[index];
        final country = (existingCountry?.id != null ? existingCountry : null) ??
            await _ensureDefaultCountry();
        if (country == null || country.id == null) return [];
        _selectedCountryListForUpdate[index] = country;
        final String query =
            name.trim() == (_selectedStateListForUpdate[index]?.name ?? '').trim()
                ? ''
                : name;
        try {
          final res = await AddressRepository().getStateListByCountry(
            country_id: country.id,
            name: query,
          );
          return res.states ?? [];
        } catch (_) {
          return [];
        }
      },
      citySuggestions: (name) async {
        final selectedState = _selectedStateListForUpdate[index];
        if (selectedState == null || selectedState.id == null) return [];
        final String query =
            name.trim() == (_selectedCityListForUpdate[index]?.name ?? '').trim()
                ? ''
                : name;
        try {
          final res = await AddressRepository().getCityListByState(
            state_id: selectedState.id,
            name: query,
          );
          return res.cities ?? [];
        } catch (_) {
          return [];
        }
      },
      onSelectCountry: (country, setModalState) =>
          onSelectCountryDuringUpdate(index, country, setModalState),
      onSelectState: (state, setModalState) =>
          onSelectStateDuringUpdate(index, state, setModalState),
      onClearState: (setModalState) =>
          onClearStateDuringUpdate(index, setModalState),
      onSelectCity: (city, setModalState) =>
          onSelectCityDuringUpdate(index, city, setModalState),
      onClearCity: (setModalState) =>
          onClearCityDuringUpdate(index, setModalState),
      onSubmit: (modalCtx, setModalState) =>
          onAddressUpdate(modalCtx, setModalState, index, id),
    );
  }

  Future<void> _showAddressFormSheet({
    required BuildContext context,
    required String title,
    required String submitLabel,
    required TextEditingController addressController,
    required TextEditingController countryController,
    required TextEditingController stateController,
    required TextEditingController cityController,
    required TextEditingController postalCodeController,
    required TextEditingController phoneController,
    required MyState? Function() getSelectedState,
    required City? Function() getSelectedCity,
    required Future<List<Country>> Function(String) countrySuggestions,
    required Future<List<MyState>> Function(String) stateSuggestions,
    required Future<List<City>> Function(String) citySuggestions,
    required void Function(Country, StateSetter) onSelectCountry,
    required void Function(MyState, StateSetter) onSelectState,
    required void Function(StateSetter) onClearState,
    required void Function(City, StateSetter) onSelectCity,
    required void Function(StateSetter) onClearCity,
    required Future<void> Function(BuildContext, StateSetter) onSubmit,
  }) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    bool hasAttemptedSubmit = false;

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            final double keyboardInset = MediaQuery.viewInsetsOf(ctx).bottom;
            final double bottomSafe = MediaQuery.paddingOf(ctx).bottom;

            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: MyTheme.light_grey,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: MyTheme.dark_font_grey,
                              ),
                            ),
                          ),
                          IconButton(
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: Icon(
                              Icons.close_rounded,
                              color: MyTheme.font_grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: MyTheme.light_grey),
                    Flexible(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          16,
                          16,
                          keyboardInset + bottomSafe + 20,
                        ),
                        child: Form(
                          key: formKey,
                          autovalidateMode: hasAttemptedSubmit
                              ? AutovalidateMode.onUserInteraction
                              : AutovalidateMode.disabled,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // الدولة (معمول لها كومنت - يتم اختيار الكويت تلقائيًا)
                              // _buildFormLabel(
                              //   "${AppLocalizations.of(ctx).country_ucf} *",
                              // ),
                              // const SizedBox(height: 6),
                              // TypeAheadField<Country>(
                              //   controller: countryController,
                              //   suggestionsCallback: countrySuggestions,
                              //   builder: (context, controller, focusNode) {
                              //     return TextField(
                              //       controller: controller,
                              //       focusNode: focusNode,
                              //       style: TextStyle(
                              //         fontSize: 14,
                              //         color: MyTheme.dark_font_grey,
                              //         fontWeight: FontWeight.w500,
                              //       ),
                              //       decoration: buildAddressInputDecoration(
                              //         ctx,
                              //         AppLocalizations.of(ctx).enter_country_ucf,
                              //       ),
                              //     );
                              //   },
                              //   loadingBuilder: (context) => Padding(
                              //     padding: const EdgeInsets.all(14),
                              //     child: Center(
                              //       child: Text(
                              //         AppLocalizations.of(ctx)
                              //             .loading_countries_ucf,
                              //         style: TextStyle(color: MyTheme.medium_grey),
                              //       ),
                              //     ),
                              //   ),
                              //   itemBuilder: (context, Country country) {
                              //     return ListTile(
                              //       dense: true,
                              //       title: Text(
                              //         country.name ?? '',
                              //         style: TextStyle(
                              //           color: MyTheme.dark_font_grey,
                              //           fontSize: 13.5,
                              //         ),
                              //       ),
                              //     );
                              //   },
                              //   onSelected: (value) =>
                              //       onSelectCountry(value, setModalState),
                              // ),
                              // const SizedBox(height: 14),
                              _buildFormLabel(
                                "${AppLocalizations.of(ctx).state_ucf} *",
                              ),
                              const SizedBox(height: 6),
                              TypeAheadField<MyState>(
                                controller: stateController,
                                suggestionsCallback: stateSuggestions,
                                builder: (context, controller, focusNode) {
                                  return TextFormField(
                                    controller: controller,
                                    focusNode: focusNode,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: MyTheme.dark_font_grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    onChanged: (value) {
                                      final current = getSelectedState();
                                      if (current != null &&
                                          value.trim() !=
                                              (current.name ?? '').trim()) {
                                        onClearState(setModalState);
                                      }
                                    },
                                    validator: (_) {
                                      if (getSelectedState() == null) {
                                        return AppLocalizations.of(ctx)
                                            .state_required;
                                      }
                                      return null;
                                    },
                                    decoration: buildAddressInputDecoration(
                                      ctx,
                                      AppLocalizations.of(ctx).enter_state_ucf,
                                      suffixIcon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: MyTheme.grey_153,
                                      ),
                                    ),
                                  );
                                },
                                loadingBuilder: (context) => Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Center(
                                    child: Text(
                                      AppLocalizations.of(ctx)
                                          .loading_states_ucf,
                                      style:
                                          TextStyle(color: MyTheme.medium_grey),
                                    ),
                                  ),
                                ),
                                emptyBuilder: (context) => Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Center(
                                    child: Text(
                                      AppLocalizations.of(ctx)
                                          .no_state_available,
                                      style:
                                          TextStyle(color: MyTheme.medium_grey),
                                    ),
                                  ),
                                ),
                                itemBuilder: (context, MyState state) {
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      state.name ?? '',
                                      style: TextStyle(
                                        color: MyTheme.dark_font_grey,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  );
                                },
                                onSelected: (value) {
                                  onSelectState(value, setModalState);
                                  if (hasAttemptedSubmit) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      formKey.currentState?.validate();
                                    });
                                  }
                                },
                              ),
                              const SizedBox(height: 14),
                              _buildFormLabel(
                                "${AppLocalizations.of(ctx).city_ucf} *",
                              ),
                              const SizedBox(height: 6),
                              TypeAheadField<City>(
                                key: ValueKey(
                                  'city_${getSelectedState()?.id ?? 0}',
                                ),
                                controller: cityController,
                                suggestionsCallback: citySuggestions,
                                builder: (context, controller, focusNode) {
                                  return TextFormField(
                                    controller: controller,
                                    focusNode: focusNode,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: MyTheme.dark_font_grey,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    onChanged: (value) {
                                      final current = getSelectedCity();
                                      if (current != null &&
                                          value.trim() !=
                                              (current.name ?? '').trim()) {
                                        onClearCity(setModalState);
                                      }
                                    },
                                    validator: (_) {
                                      if (getSelectedCity() == null) {
                                        return AppLocalizations.of(ctx)
                                            .city_required;
                                      }
                                      return null;
                                    },
                                    decoration: buildAddressInputDecoration(
                                      ctx,
                                      AppLocalizations.of(ctx).enter_city_ucf,
                                      suffixIcon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: MyTheme.grey_153,
                                      ),
                                    ),
                                  );
                                },
                                loadingBuilder: (context) => Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Center(
                                    child: Text(
                                      AppLocalizations.of(ctx)
                                          .loading_cities_ucf,
                                      style:
                                          TextStyle(color: MyTheme.medium_grey),
                                    ),
                                  ),
                                ),
                                emptyBuilder: (context) => Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Center(
                                    child: Text(
                                      getSelectedState() == null
                                          ? AppLocalizations.of(ctx)
                                              .select_a_state_first
                                          : AppLocalizations.of(ctx)
                                              .no_city_available,
                                      style:
                                          TextStyle(color: MyTheme.medium_grey),
                                    ),
                                  ),
                                ),
                                itemBuilder: (context, City city) {
                                  return ListTile(
                                    dense: true,
                                    title: Text(
                                      city.name ?? '',
                                      style: TextStyle(
                                        color: MyTheme.dark_font_grey,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  );
                                },
                                onSelected: (value) {
                                  onSelectCity(value, setModalState);
                                  if (hasAttemptedSubmit) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                      formKey.currentState?.validate();
                                    });
                                  }
                                },
                              ),
                              const SizedBox(height: 14),
                              _buildFormLabel(
                                "${AppLocalizations.of(ctx).address_ucf} *",
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: addressController,
                                maxLines: 2,
                                minLines: 1,
                                keyboardType: TextInputType.multiline,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: MyTheme.dark_font_grey,
                                  fontWeight: FontWeight.w500,
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return AppLocalizations.of(ctx)
                                        .address_required;
                                  }
                                  return null;
                                },
                                decoration: buildAddressInputDecoration(
                                  ctx,
                                  AppLocalizations.of(ctx).enter_address_ucf,
                                ),
                              ),
                              // الرمز البريدي (معمول له كومنت بدون حذف)
                              // const SizedBox(height: 14),
                              // _buildFormLabel(
                              //   AppLocalizations.of(ctx).postal_code,
                              // ),
                              // const SizedBox(height: 6),
                              // TextField(
                              //   controller: postalCodeController,
                              //   keyboardType: TextInputType.number,
                              //   style: TextStyle(
                              //     fontSize: 14,
                              //     color: MyTheme.dark_font_grey,
                              //     fontWeight: FontWeight.w500,
                              //   ),
                              //   decoration: buildAddressInputDecoration(
                              //     ctx,
                              //     AppLocalizations.of(ctx).enter_postal_code_ucf,
                              //   ),
                              // ),
                              const SizedBox(height: 14),
                              _buildFormLabel(
                                "${AppLocalizations.of(ctx).phone_ucf} *",
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: phoneController,
                                keyboardType: TextInputType.phone,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: MyTheme.dark_font_grey,
                                  fontWeight: FontWeight.w500,
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return AppLocalizations.of(ctx)
                                        .phone_number_required;
                                  }
                                  return null;
                                },
                                decoration: buildAddressInputDecoration(
                                  ctx,
                                  AppLocalizations.of(ctx).enter_phone_number,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Material(
                                      color: MyTheme.mainColor,
                                      borderRadius: BorderRadius.circular(12),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => Navigator.of(ctx).pop(),
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            LangText(ctx).local.close_ucf,
                                            style: TextStyle(
                                              color: MyTheme.dark_font_grey,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    flex: 5,
                                    child: Material(
                                      color: MyTheme.accent_color,
                                      borderRadius: BorderRadius.circular(12),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: _isSubmitting
                                            ? null
                                            : () {
                                                if (!hasAttemptedSubmit) {
                                                  setModalState(() {
                                                    hasAttemptedSubmit = true;
                                                  });
                                                }
                                                formKey.currentState
                                                    ?.validate();
                                                onSubmit(ctx, setModalState);
                                              },
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          alignment: Alignment.center,
                                          child: _isSubmitting
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  submitLabel,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFormLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
    );
  }

  InputDecoration buildAddressInputDecoration(
    BuildContext context,
    String hintText, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: MyTheme.mainColor.withValues(alpha: 0.55),
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13.0, color: MyTheme.grey_153),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: MyTheme.light_grey),
        borderRadius: const BorderRadius.all(Radius.circular(12.0)),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: MyTheme.accent_color, width: 1.4),
        borderRadius: BorderRadius.all(Radius.circular(12.0)),
      ),
      errorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: MyTheme.brick_red, width: 1.2),
        borderRadius: BorderRadius.all(Radius.circular(12.0)),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: MyTheme.brick_red, width: 1.5),
        borderRadius: BorderRadius.all(Radius.circular(12.0)),
      ),
      errorStyle: const TextStyle(
        fontSize: 11.5,
        color: MyTheme.brick_red,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget? buildBottomAppBar(BuildContext context) {
    if (!widget.from_shipping_info) return null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: MyTheme.light_grey)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: Material(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop();
                },
                child: Center(
                  child: Text(
                    AppLocalizations.of(context).back_to_shipping_info,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
