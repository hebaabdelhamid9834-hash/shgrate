import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/currency_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/currency_presenter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class CurrencyChange extends StatefulWidget {
  const CurrencyChange({super.key});

  @override
  _CurrencyChangeState createState() => _CurrencyChangeState();
}

class _CurrencyChangeState extends State<CurrencyChange> with SafeSetStateMixin<CurrencyChange>{
  final ScrollController _mainScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final presenter = Provider.of<CurrencyPresenter>(context, listen: false);
      if (presenter.currencyList.isEmpty && !presenter.isLoading) {
        presenter.fetchListData();
      }
    });
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  Future<void> onchange(CurrencyInfo currencyInfo) async {
    HapticFeedback.selectionClick();
    if (currencyInfo.id == system_currency.$) {
      Navigator.of(context).maybePop();
      return;
    }

    SystemConfig.systemCurrency = currencyInfo;
    system_currency.$ = currencyInfo.id;
    setState(() {});

    await system_currency.save();
    if (!mounted) return;
    context.go("/");
  }

  String _currencyBadge(CurrencyInfo currencyInfo) {
    final symbol = (currencyInfo.symbol ?? '').trim();
    final code = (currencyInfo.code ?? '').trim();
    if (symbol.isNotEmpty) return symbol;
    if (code.isNotEmpty) return code;
    return (currencyInfo.name ?? '').trim();
  }

  String _currencyTitle(CurrencyInfo currencyInfo) {
    final name = (currencyInfo.name ?? '').trim();
    final code = (currencyInfo.code ?? '').trim();
    final symbol = (currencyInfo.symbol ?? '').trim();
    if (name.isNotEmpty) return name;
    if (code.isNotEmpty) return code;
    return symbol;
  }

  String? _currencySubtitle(CurrencyInfo currencyInfo) {
    final name = (currencyInfo.name ?? '').trim();
    final code = (currencyInfo.code ?? '').trim();
    final symbol = (currencyInfo.symbol ?? '').trim();

    if (code.isNotEmpty && code.toLowerCase() != name.toLowerCase()) {
      return code;
    }
    if (symbol.isNotEmpty && symbol.toLowerCase() != name.toLowerCase()) {
      return symbol;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: () {
              return Provider.of<CurrencyPresenter>(
                context,
                listen: false,
              ).fetchListData();
            },
            displacement: 16,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          isRtl
                              ? 'اختر عملة عرض الأسعار داخل المتجر'
                              : 'Choose your preferred display currency',
                          style: const TextStyle(
                            fontSize: 13,
                            color: MyTheme.font_grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      buildLanguageMethodList(),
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
      centerTitle: false,
      elevation: 0.0,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Text(
        AppLocalizations.of(context).currency_change_ucf,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildLanguageMethodList() {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Consumer<CurrencyPresenter>(
      builder: (context, currencyModel, child) {
        if (currencyModel.isLoading && currencyModel.currencyList.isEmpty) {
          return Column(
            children: List.generate(
              3,
              (index) => Padding(
                padding: EdgeInsets.only(bottom: index == 2 ? 0 : 12),
                child: ShimmerHelper().buildBasicShimmer(
                  height: 68,
                  radius: 16,
                ),
              ),
            ),
          );
        }

        if (currencyModel.errorMessage != null &&
            currencyModel.currencyList.isEmpty) {
          return _buildStateCard(
            icon: Icons.wifi_off_rounded,
            message: isRtl
                ? 'تعذر تحميل العملات، يرجى المحاولة مرة أخرى'
                : 'Unable to load currencies, please try again',
            actionLabel: isRtl ? 'إعادة المحاولة' : 'Retry',
            onAction: () => currencyModel.fetchListData(),
          );
        }

        if (currencyModel.currencyList.isEmpty) {
          return _buildStateCard(
            icon: Icons.currency_exchange_rounded,
            message: AppLocalizations.of(context).no_data_is_available,
            actionLabel: isRtl ? 'تحديث' : 'Refresh',
            onAction: () => currencyModel.fetchListData(),
          );
        }

        return ListView.separated(
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemCount: currencyModel.currencyList.length,
          scrollDirection: Axis.vertical,
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (context, index) {
            return buildPaymentMethodItemCard(
              currencyModel.currencyList[index],
            );
          },
        );
      },
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: MyTheme.font_grey, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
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
                constraints: const BoxConstraints(minHeight: 44, minWidth: 140),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
      ),
    );
  }

  Widget buildPaymentMethodItemCard(CurrencyInfo currencyInfo) {
    final bool isSelected = currencyInfo.id == system_currency.$;
    final String title = _currencyTitle(currencyInfo);
    final String? subtitle = _currencySubtitle(currencyInfo);
    final String badge = _currencyBadge(currencyInfo);

    return Semantics(
      button: true,
      selected: isSelected,
      label: title,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onchange(currencyInfo),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected
                  ? MyTheme.accent_color.withValues(alpha: 0.04)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? MyTheme.accent_color : MyTheme.light_grey,
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MyTheme.accent_color.withValues(alpha: 0.12)
                        : MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected
                          ? MyTheme.accent_color
                          : MyTheme.dark_font_grey,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color:
                      isSelected ? MyTheme.accent_color : MyTheme.medium_grey,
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
