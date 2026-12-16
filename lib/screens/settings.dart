import 'package:active_ecommerce_cms_demo_app/custom/aiz_route.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auth_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/address.dart';
import 'package:active_ecommerce_cms_demo_app/screens/change_language.dart';
import 'package:active_ecommerce_cms_demo_app/screens/currency_change.dart';
import 'package:active_ecommerce_cms_demo_app/screens/profile_edit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> with SafeSetStateMixin<Settings>{
  String _currentLanguageLabel() {
    return (app_mobile_language.$ ?? 'ar') == 'ar' ? 'العربية' : 'English';
  }

  String _currentCurrencyLabel() {
    final currency = SystemConfig.systemCurrency;
    if (currency == null) return '';
    final symbol = (currency.symbol ?? '').trim();
    final code = (currency.code ?? '').trim();
    if (symbol.isNotEmpty) return symbol;
    if (code.isNotEmpty) return code;
    return (currency.name ?? '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          backgroundColor: MyTheme.mainColor,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          scrolledUnderElevation: 0.0,
          elevation: 0.0,
          centerTitle: false,
          titleSpacing: 0,
          leading: UsefulElements.backButton(context),
          title: Text(
            LangText(context).local.settings_ucf,
            style: TextStyle(
              fontSize: 18,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: buildBody(context),
        ),
      ),
    );
  }

  Widget buildBody(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final bool isLoggedIn = is_logged_in.$;
    final String currencyLabel = _currentCurrencyLabel();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            isRtl ? 'تفضيلات التطبيق' : 'App Preferences',
          ),
          const SizedBox(height: 8),
          _buildGroupCard(
            children: [
              _buildSettingRow(
                img: "assets/language.png",
                label: AppLocalizations.of(context).language_ucf,
                trailingBadge: _currentLanguageLabel(),
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ChangeLanguage()),
                  );
                  if (mounted) setState(() {});
                },
              ),
              Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
              _buildSettingRow(
                img: "assets/currency.png",
                label: AppLocalizations.of(context).currency_ucf,
                trailingBadge: currencyLabel.isNotEmpty ? currencyLabel : null,
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CurrencyChange()),
                  );
                  if (mounted) setState(() {});
                },
              ),
            ],
          ),
          if (isLoggedIn) ...[
            const SizedBox(height: 20),
            _buildSectionTitle(
              isRtl ? 'إدارة الحساب' : 'Account Management',
            ),
            const SizedBox(height: 8),
            _buildGroupCard(
              children: [
                _buildSettingRow(
                  img: "assets/edit.png",
                  label: AppLocalizations.of(context).edit_profile_ucf,
                  onPressed: () async {
                    await AIZRoute.push(context, const ProfileEdit());
                    if (mounted) setState(() {});
                  },
                ),
                Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
                _buildSettingRow(
                  img: "assets/location.png",
                  label: AppLocalizations.of(context).address_ucf,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => Address()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildSectionTitle(
              isRtl ? 'منطقة الخطر' : 'Danger Zone',
              color: MyTheme.brick_red,
            ),
            const SizedBox(height: 8),
            _buildGroupCard(
              borderColor: MyTheme.brick_red.withValues(alpha: 0.25),
              children: [
                _buildSettingRow(
                  img: "assets/delete.png",
                  label: LangText(context).local.delete_my_account,
                  isDanger: true,
                  onPressed: () => deleteWarningDialog(context),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: color ?? MyTheme.font_grey,
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required List<Widget> children,
    Color? borderColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? MyTheme.light_grey),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildSettingRow({
    required String img,
    required String label,
    String? trailingBadge,
    bool isDanger = false,
    required VoidCallback onPressed,
  }) {
    final Color fgColor =
        isDanger ? MyTheme.brick_red : MyTheme.dark_font_grey;
    final Color iconBg = isDanger
        ? MyTheme.brick_red.withValues(alpha: 0.10)
        : MyTheme.mainColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Image.asset(
                    img,
                    height: 18,
                    width: 18,
                    color: fgColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ),
              if (trailingBadge != null && trailingBadge.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    trailingBadge,
                    style: const TextStyle(
                      fontSize: 12,
                      color: MyTheme.font_grey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDanger
                    ? MyTheme.brick_red.withValues(alpha: 0.75)
                    : MyTheme.medium_grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void deleteWarningDialog(BuildContext context) {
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
                Icons.warning_amber_rounded,
                color: MyTheme.brick_red,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                LangText(context).local.delete_account_warning_title,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          LangText(context).local.delete_account_warning_description,
          style: const TextStyle(
            fontSize: 13.5,
            color: MyTheme.font_grey,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              LangText(context).local.no_ucf,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              deleteAccountReq(context);
            },
            child: Text(
              LangText(context).local.yes_ucf,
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

  Future<void> deleteAccountReq(BuildContext context) async {
    if (!mounted) return;

    BuildContext? loadingDialogContext;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        loadingDialogContext = dialogContext;
        return AlertDialog(
          backgroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).please_wait_ucf,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    try {
      final response = await AuthRepository().getAccountDeleteResponse();

      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
        loadingDialogContext = null;
      }

      if (!mounted) return;

      ToastComponent.showDialog(response.message);

      if (response.result == true) {
        AuthHelper().clearUserData();
        this.context.go("/");
      }
    } catch (_) {
      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
      }
      if (!mounted) return;
      final bool isRtl = app_language_rtl.$ ?? true;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حذف الحساب حالياً، يرجى المحاولة مرة أخرى'
            : 'Unable to delete account right now, please try again',
      );
    }
  }
}
