import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/select_address_provider.dart';
import 'package:active_ecommerce_cms_demo_app/screens/address.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class SelectAddress extends StatefulWidget {
  final int? owner_id;
  const SelectAddress({super.key, this.owner_id});

  @override
  State<SelectAddress> createState() => _SelectAddressState();
}

class _SelectAddressState extends State<SelectAddress> {
  double mWidth = 0;
  double mHeight = 0;

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  void _openManageAddresses(
    BuildContext context,
    SelectAddressProvider provider,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Address(from_shipping_info: true),
      ),
    ).then((value) {
      if (context.mounted) {
        provider.onPopped(value, context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    mHeight = MediaQuery.sizeOf(context).height;
    mWidth = MediaQuery.sizeOf(context).width;

    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    return ChangeNotifierProvider(
      create: (_) => SelectAddressProvider()..init(context),
      child: Consumer<SelectAddressProvider>(
        builder: (context, selectAddressProvider, _) {
          final bool isRtl = app_language_rtl.$ ?? true;
          final bool canProceed = is_logged_in.$ == true &&
              selectAddressProvider.shippingAddressList.isNotEmpty &&
              selectAddressProvider.selectedShippingAddress != 0;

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
                buttonLabel: LangText(context).local.continue_to_delivery_info_ucf,
                isLoading: selectAddressProvider.isProceeding,
                enabled: canProceed,
                onPressed: canProceed
                    ? () => selectAddressProvider.onPressProceed(context)
                    : null,
              ),
              body: Column(
                children: [
                  const CheckoutStepIndicator(currentStep: 0),
                  Expanded(
                    child: RefreshIndicator(
                      color: MyTheme.accent_color,
                      backgroundColor: MyTheme.white,
                      onRefresh: () => selectAddressProvider.onRefresh(context),
                      displacement: 12,
                      child: CustomScrollView(
                        controller: selectAddressProvider.mainScrollController,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                _buildSectionHeader(context),
                                const SizedBox(height: 12),
                                _buildShippingInfoList(
                                  selectAddressProvider,
                                  context,
                                ),
                                if (is_logged_in.$ == true) ...[
                                  const SizedBox(height: 14),
                                  _buildAddOrEditAddressCard(
                                    context,
                                    selectAddressProvider,
                                  ),
                                ],
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.location_on_outlined,
            size: 17,
            color: MyTheme.accent_color,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            LangText(context).local.choose_an_address,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShippingInfoList(
    SelectAddressProvider provider,
    BuildContext context,
  ) {
    if (is_logged_in.$ == false) {
      return CheckoutStateCard(
        icon: Icons.lock_outline_rounded,
        title: LangText(context).local.you_need_to_log_in,
      );
    }

    if (!provider.faceData && provider.shippingAddressList.isEmpty) {
      return ShimmerHelper().buildListShimmer(item_count: 3, item_height: 128.0);
    }

    if (provider.hasError) {
      return CheckoutStateCard(
        icon: Icons.wifi_off_rounded,
        title: LangText(context).local.network_error,
        isError: true,
        actionLabel: (app_language_rtl.$ ?? true)
            ? 'إعادة المحاولة'
            : 'Try Again',
        onAction: () => provider.fetchAll(context),
      );
    }

    if (provider.shippingAddressList.isEmpty) {
      return CheckoutStateCard(
        icon: Icons.location_off_outlined,
        title: LangText(context).local.no_address_is_added,
        subtitle: LangText(context).local.to_add_or_edit_addresses_go_to_address_page,
        actionLabel: LangText(context).local.add_new_address,
        onAction: () => _openManageAddresses(context, provider),
      );
    }

    return ListView.separated(
      itemCount: provider.shippingAddressList.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _buildAddressCard(index, provider, context);
      },
    );
  }

  Widget _buildAddressCard(
    int index,
    SelectAddressProvider provider,
    BuildContext context,
  ) {
    final item = provider.shippingAddressList[index];
    final bool isSelected = provider.selectedShippingAddress == item.id;
    final bool isDefault = item.set_default == 1;

    final String addressLine = (item.address ?? '').toString().trim();
    final String city = (item.city_name ?? '').toString().trim();
    final String state = (item.state_name ?? '').toString().trim();
    final String country = (item.country_name ?? '').toString().trim();
    final String postal = (item.postal_code ?? '').toString().trim();
    final String phone = (item.phone ?? '').toString().trim();

    final String locationLine = [city, state, country]
        .where((part) => part.isNotEmpty)
        .join(' • ');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? MyTheme.accent_color : MyTheme.light_grey,
          width: isSelected ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? MyTheme.accent_color.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: isSelected ? 12 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            provider.shippingInfoCardFnc(index, context);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? MyTheme.accent_color.withValues(alpha: 0.12)
                            : MyTheme.mainColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.home_work_outlined,
                        size: 18,
                        color: isSelected
                            ? MyTheme.accent_color
                            : MyTheme.font_grey,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            addressLine.isNotEmpty
                                ? addressLine
                                : LangText(context).local.address_ucf,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                          if (isDefault) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: MyTheme.soft_accent_color,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                (app_language_rtl.$ ?? true)
                                    ? 'الافتراضي'
                                    : 'Default',
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildCheckIndicator(isSelected),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  color: MyTheme.light_grey,
                ),
                const SizedBox(height: 10),
                if (locationLine.isNotEmpty)
                  _buildDetailRow(
                    icon: Icons.map_outlined,
                    label: LangText(context).local.city_ucf,
                    value: locationLine,
                  ),
                if (postal.isNotEmpty)
                  _buildDetailRow(
                    icon: Icons.markunread_mailbox_outlined,
                    label: LangText(context).local.postal_code,
                    value: postal,
                  ),
                if (phone.isNotEmpty)
                  _buildDetailRow(
                    icon: Icons.phone_outlined,
                    label: LangText(context).local.phone_ucf,
                    value: phone,
                    forceLtrValue: true,
                    isLast: true,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool forceLtrValue = false,
    bool isLast = false,
  }) {
    final Widget valueText = Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: MyTheme.dark_font_grey,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.5),
            child: Icon(icon, size: 15, color: MyTheme.grey_153),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 68, maxWidth: 100),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: forceLtrValue
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: valueText,
                    ),
                  )
                : valueText,
          ),
        ],
      ),
    );
  }

  Widget _buildCheckIndicator(bool isSelected) {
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

  Widget _buildAddOrEditAddressCard(
    BuildContext context,
    SelectAddressProvider provider,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MyTheme.accent_color.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HapticFeedback.selectionClick();
            _openManageAddresses(context, provider);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_location_alt_outlined,
                    size: 19,
                    color: MyTheme.accent_color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    LangText(context)
                        .local
                        .to_add_or_edit_addresses_go_to_address_page,
                    style: const TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: MyTheme.accent_color,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
