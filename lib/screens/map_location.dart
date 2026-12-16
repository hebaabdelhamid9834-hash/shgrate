library;

import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/other_config.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/address_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_place_picker_mb/google_maps_place_picker.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class MapLocation extends StatefulWidget {
  const MapLocation({super.key, this.address});

  final dynamic address;

  @override
  State<MapLocation> createState() => MapLocationState();
}

class MapLocationState extends State<MapLocation>
    with SingleTickerProviderStateMixin, SafeSetStateMixin<MapLocation> {
  static const LatLng _kuwaitCityDefault = LatLng(29.3759, 47.9774);

  PickResult? selectedPlace;
  late LatLng _initialPosition;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final bool hasLocation = widget.address?.location_available == true &&
        widget.address?.lat != null &&
        widget.address?.lang != null;

    if (hasLocation) {
      _initialPosition = LatLng(
        (widget.address.lat as num).toDouble(),
        (widget.address.lang as num).toDouble(),
      );
    } else {
      _initialPosition = _kuwaitCityDefault;
    }
  }

  Future<void> onTapPickHere(PickResult? place) async {
    if (_isSaving) return;
    final bool isRtl = app_language_rtl.$ ?? true;
    final double? lat = place?.geometry?.location.lat;
    final double? lng = place?.geometry?.location.lng;
    final dynamic addressId = widget.address?.id;

    if (addressId == null || lat == null || lng == null) {
      ToastComponent.showDialog(
        isRtl
            ? 'يرجى تحديد موقع صالح على الخريطة أولاً'
            : 'Please pick a valid location on the map first',
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _isSaving = true;
    });

    try {
      final addressUpdateLocationResponse = await AddressRepository()
          .getAddressUpdateLocationResponse(addressId, lat, lng);
      if (!mounted) return;

      ToastComponent.showDialog(addressUpdateLocationResponse.message ?? '');

      if (addressUpdateLocationResponse.result == true) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (!mounted) return;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حفظ الموقع حالياً، يرجى المحاولة مرة أخرى'
            : 'Unable to save location right now, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final double bottomSafe = MediaQuery.paddingOf(context).bottom;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: PlacePicker(
        hintText: AppLocalizations.of(context).your_delivery_location,
        apiKey: OtherConfig.GOOGLE_MAP_API_KEY,
        initialPosition: _initialPosition,
        useCurrentLocation: false,
        onPlacePicked: (result) {
          setState(() {
            selectedPlace = result;
          });
        },
        selectedPlaceWidgetBuilder: (
          _,
          pickedPlace,
          state,
          isSearchBarFocused,
        ) {
          if (isSearchBarFocused) {
            return const SizedBox.shrink();
          }

          final String addressText =
              (pickedPlace?.formattedAddress ?? '').trim().isNotEmpty
                  ? pickedPlace!.formattedAddress!.trim()
                  : AppLocalizations.of(context).your_delivery_location;

          return FloatingCard(
            bottomPosition: bottomSafe + 24.0,
            leftPosition: 16.0,
            rightPosition: 16.0,
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.0),
            elevation: 6,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: state == SearchingState.Searching
                  ? SizedBox(
                      height: 44,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: MyTheme.accent_color,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            AppLocalizations.of(context).calculating,
                            style: const TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: MyTheme.accent_color.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.location_on_outlined,
                            color: MyTheme.accent_color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            addressText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: MyTheme.accent_color,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _isSaving
                                ? null
                                : () => onTapPickHere(pickedPlace),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: 44,
                                minWidth: 96,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              alignment: Alignment.center,
                              child: _isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      AppLocalizations.of(context).pick_here,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
        pinBuilder: (context, state) {
          if (state == PinState.Idle) {
            return Image.asset('assets/delivery_map_icon.png', height: 56);
          } else {
            return Image.asset('assets/delivery_map_icon.png', height: 72);
          }
        },
      ),
    );
  }
}
