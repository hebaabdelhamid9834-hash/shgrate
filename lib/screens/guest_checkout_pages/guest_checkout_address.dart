import 'dart:convert';

import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/city_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/country_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/state_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/guest_checkout_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/shipping_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class GuestCheckoutAddress extends StatefulWidget {
  final bool from_shipping_info;

  const GuestCheckoutAddress({super.key, this.from_shipping_info = false});

  @override
  State<GuestCheckoutAddress> createState() => _GuestCheckoutAddressState();
}

class _GuestCheckoutAddressState extends State<GuestCheckoutAddress> with SafeSetStateMixin<GuestCheckoutAddress>{
  final ScrollController _mainScrollController = ScrollController();

  City? _selectedCity;
  Country? _selectedCountry;
  MyState? _selectedState;

  bool _isSubmitting = false;

  String? name, email, address, country, state, city, postalCode, phone;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();
  final TextEditingController _countryController = TextEditingController();

  @override
  void dispose() {
    _mainScrollController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _postalCodeController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  void _setValues() {
    name = _nameController.text.trim();
    email = _emailController.text.trim();
    address = _addressController.text.trim();
    country = _selectedCountry!.id.toString();
    state = _selectedState!.id.toString();
    city = _selectedCity!.id.toString();
    postalCode = _postalCodeController.text.trim();
    phone = _phoneController.text.trim();
  }

  bool requiredFieldVerification() {
    final trimmedEmail = _emailController.text.trim();
    final bool emailValid =
        RegExp(r'^[\w.+\-]+@[\w\-]+(\.[\w\-]+)+$').hasMatch(trimmedEmail);

    if (_nameController.text.trim().isEmpty) {
      ToastComponent.showDialog(LangText(context).local.name_required);
      return false;
    } else if (trimmedEmail.isEmpty) {
      ToastComponent.showDialog(LangText(context).local.email_required);
      return false;
    } else if (!emailValid) {
      ToastComponent.showDialog(LangText(context).local.enter_correct_email);
      return false;
    } else if (_addressController.text.trim().isEmpty) {
      ToastComponent.showDialog(
        LangText(context).local.shipping_address_required,
      );
      return false;
    } else if (_selectedCountry == null) {
      ToastComponent.showDialog(LangText(context).local.country_required);
      return false;
    } else if (_selectedState == null) {
      ToastComponent.showDialog(LangText(context).local.state_required);
      return false;
    } else if (_selectedCity == null) {
      ToastComponent.showDialog(LangText(context).local.city_required);
      return false;
    } else if (_postalCodeController.text.trim().isEmpty) {
      ToastComponent.showDialog(LangText(context).local.postal_code_required);
      return false;
    } else if (_phoneController.text.trim().isEmpty) {
      ToastComponent.showDialog(LangText(context).local.phone_number_required);
      return false;
    }
    return true;
  }

  Future<void> continueToDeliveryInfo() async {
    if (_isSubmitting) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!requiredFieldVerification()) return;

    setState(() {
      _isSubmitting = true;
    });
    Loading.show(context);

    try {
      _setValues();

      final Map<String, dynamic> postValue = {
        'email': email!,
        'phone': phone!,
      };

      var postBody = jsonEncode(postValue);
      final response =
          await GuestCheckoutRepository().guestCustomerInfoCheck(postBody);
      Loading.close();
      if (!mounted) return;

      if (response.result == true) {
        ToastComponent.showDialog(LangText(context).local.already_have_account);
        return;
      }

      postValue.addAll({
        'name': name!,
        'address': address!,
        'country_id': country!,
        'state_id': state!,
        'city_id': city!,
        'postal_code': postalCode!,
        'longitude': '',
        'latitude': '',
        'temp_user_id': temp_user_id.$ ?? '',
      });

      postBody = jsonEncode(postValue);

      guestEmail.$ = email!;
      guestEmail.save();

      AIZRoute.push(
        context,
        ShippingInfo(guestCheckOutShippingAddress: postBody),
      );
    } catch (_) {
      Loading.close();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _onSelectCountry(Country selected) {
    if (_selectedCountry != null && selected.id == _selectedCountry!.id) {
      _countryController.text = selected.name ?? '';
      return;
    }
    setState(() {
      _selectedCountry = selected;
      _selectedState = null;
      _selectedCity = null;
      _countryController.text = selected.name ?? '';
      _stateController.clear();
      _cityController.clear();
    });
  }

  void _onSelectState(MyState selected) {
    if (_selectedState != null && selected.id == _selectedState!.id) {
      _stateController.text = selected.name ?? '';
      return;
    }
    setState(() {
      _selectedState = selected;
      _selectedCity = null;
      _stateController.text = selected.name ?? '';
      _cityController.clear();
    });
  }

  void _onSelectCity(City selected) {
    setState(() {
      _selectedCity = selected;
      _cityController.text = selected.name ?? '';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          backgroundColor: MyTheme.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          leading: UsefulElements.backButton(context),
          title: Text(
            AppLocalizations.of(context).shipping_address_ucf,
            style: TextStyle(
              fontSize: 16,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        bottomNavigationBar: CheckoutBottomActionBar(
          buttonLabel: widget.from_shipping_info
              ? AppLocalizations.of(context).back_to_shipping_info
              : LangText(context).local.continue_to_delivery_info_ucf,
          isLoading: _isSubmitting,
          onPressed: widget.from_shipping_info
              ? () => UsefulElements.safePop(context)
              : continueToDeliveryInfo,
        ),
        body: Column(
          children: [
            const CheckoutStepIndicator(currentStep: 0),
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  controller: _mainScrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
                  child: Container(
                    padding: const EdgeInsets.all(16),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color:
                                    MyTheme.accent_color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.location_on_outlined,
                                size: 18,
                                color: MyTheme.accent_color,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppLocalizations.of(context)
                                    .shipping_address_ucf,
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).name_ucf} *',
                        ),
                        _buildTextField(
                          controller: _nameController,
                          hintText: AppLocalizations.of(context).enter_your_name,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).email_ucf} *',
                        ),
                        _buildTextField(
                          controller: _emailController,
                          hintText: AppLocalizations.of(context).enter_email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).address_ucf} *',
                        ),
                        _buildTextField(
                          controller: _addressController,
                          hintText:
                              AppLocalizations.of(context).enter_address_ucf,
                          keyboardType: TextInputType.streetAddress,
                          textInputAction: TextInputAction.next,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).country_ucf} *',
                        ),
                        TypeAheadField<Country>(
                          controller: _countryController,
                          builder: (context, controller, focusNode) => TextField(
                            controller: controller,
                            focusNode: focusNode,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _buildInputDecoration(
                              AppLocalizations.of(context).enter_country_ucf,
                              suffixIcon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: MyTheme.grey_153,
                              ),
                            ),
                          ),
                          suggestionsCallback: (pattern) async {
                            final countryResponse = await AddressRepository()
                                .getCountryList(name: pattern);
                            return countryResponse.countries ?? <Country>[];
                          },
                          loadingBuilder: (context) => SizedBox(
                            height: 50,
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context)
                                    .loading_countries_ucf,
                                style: TextStyle(color: MyTheme.medium_grey),
                              ),
                            ),
                          ),
                          itemBuilder: (context, Country countryItem) {
                            return ListTile(
                              dense: true,
                              title: Text(
                                countryItem.name ?? '',
                                style: const TextStyle(color: MyTheme.font_grey),
                              ),
                            );
                          },
                          onSelected: _onSelectCountry,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).state_ucf} *',
                        ),
                        TypeAheadField<MyState>(
                          controller: _stateController,
                          builder: (context, controller, focusNode) => TextField(
                            controller: controller,
                            focusNode: focusNode,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _buildInputDecoration(
                              AppLocalizations.of(context).enter_state_ucf,
                              suffixIcon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: MyTheme.grey_153,
                              ),
                            ),
                          ),
                          suggestionsCallback: (pattern) async {
                            if (_selectedCountry == null) {
                              final stateResponse = await AddressRepository()
                                  .getStateListByCountry();
                              return stateResponse.states ?? <MyState>[];
                            }
                            final stateResponse = await AddressRepository()
                                .getStateListByCountry(
                              country_id: _selectedCountry!.id,
                              name: pattern,
                            );
                            return stateResponse.states ?? <MyState>[];
                          },
                          loadingBuilder: (context) => SizedBox(
                            height: 50,
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context).loading_states_ucf,
                                style: TextStyle(color: MyTheme.medium_grey),
                              ),
                            ),
                          ),
                          itemBuilder: (context, MyState stateItem) {
                            return ListTile(
                              dense: true,
                              title: Text(
                                stateItem.name ?? '',
                                style: const TextStyle(color: MyTheme.font_grey),
                              ),
                            );
                          },
                          onSelected: _onSelectState,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).city_ucf} *',
                        ),
                        TypeAheadField<City>(
                          controller: _cityController,
                          builder: (context, controller, focusNode) => TextField(
                            controller: controller,
                            focusNode: focusNode,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                            decoration: _buildInputDecoration(
                              AppLocalizations.of(context).enter_city_ucf,
                              suffixIcon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: MyTheme.grey_153,
                              ),
                            ),
                          ),
                          suggestionsCallback: (pattern) async {
                            if (_selectedState == null) {
                              final cityResponse = await AddressRepository()
                                  .getCityListByState();
                              return cityResponse.cities ?? <City>[];
                            }
                            final cityResponse =
                                await AddressRepository().getCityListByState(
                              state_id: _selectedState!.id,
                              name: pattern,
                            );
                            return cityResponse.cities ?? <City>[];
                          },
                          loadingBuilder: (context) => SizedBox(
                            height: 50,
                            child: Center(
                              child: Text(
                                AppLocalizations.of(context).loading_cities_ucf,
                                style: TextStyle(color: MyTheme.medium_grey),
                              ),
                            ),
                          ),
                          itemBuilder: (context, City cityItem) {
                            return ListTile(
                              dense: true,
                              title: Text(
                                cityItem.name ?? '',
                                style: const TextStyle(color: MyTheme.font_grey),
                              ),
                            );
                          },
                          onSelected: _onSelectCity,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).postal_code} *',
                        ),
                        _buildTextField(
                          controller: _postalCodeController,
                          hintText: AppLocalizations.of(context)
                              .enter_postal_code_ucf,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),
                        _buildFieldLabel(
                          '${AppLocalizations.of(context).phone_ucf} *',
                        ),
                        _buildTextField(
                          controller: _phoneController,
                          hintText:
                              AppLocalizations.of(context).enter_phone_number,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: TextStyle(
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required TextInputType keyboardType,
    required TextInputAction textInputAction,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
      ),
      decoration: _buildInputDecoration(hintText),
    );
  }

  InputDecoration _buildInputDecoration(
    String hintText, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: MyTheme.mainColor,
      isDense: true,
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 12.5, color: MyTheme.grey_153),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: MyTheme.light_grey, width: 1),
        borderRadius: BorderRadius.circular(11),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: MyTheme.accent_color, width: 1.4),
        borderRadius: BorderRadius.circular(11),
      ),
    );
  }
}
