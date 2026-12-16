import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/providers/locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class ChangeLanguage extends StatefulWidget {
  const ChangeLanguage({super.key});

  @override
  _ChangeLanguageState createState() => _ChangeLanguageState();
}

class _ChangeLanguageState extends State<ChangeLanguage> {
  final ScrollController _mainScrollController = ScrollController();

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  void _applyLanguage({
    required String code,
    required String mobileCode,
    required bool rtl,
  }) {
    HapticFeedback.selectionClick();
    if (app_mobile_language.$ == mobileCode) {
      Navigator.of(context).maybePop();
      return;
    }

    app_language.$ = code;
    app_language.save();
    app_mobile_language.$ = mobileCode;
    app_mobile_language.save();
    app_language_rtl.$ = rtl;
    app_language_rtl.save();

    Provider.of<LocaleProvider>(context, listen: false).setLocale(mobileCode);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final String activeCode = app_mobile_language.$ ?? 'ar';

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: SafeArea(
          top: false,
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
                            ? 'اختر لغة عرض التطبيق المفضلة'
                            : 'Choose your preferred app display language',
                        style: const TextStyle(
                          fontSize: 13,
                          color: MyTheme.font_grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    _languageBox(
                      badge: 'ع',
                      title: 'العربية',
                      subtitle: 'Arabic',
                      isActive: activeCode == 'ar',
                      onTap: () => _applyLanguage(
                        code: 'ar',
                        mobileCode: 'ar',
                        rtl: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _languageBox(
                      badge: 'EN',
                      title: 'English',
                      subtitle: 'الإنجليزية',
                      isActive: activeCode == 'en',
                      onTap: () => _applyLanguage(
                        code: 'en',
                        mobileCode: 'en',
                        rtl: false,
                      ),
                    ),
                  ]),
                ),
              ),
            ],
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
        AppLocalizations.of(context).change_language_ucf,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _languageBox({
    required String badge,
    required String title,
    required String subtitle,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: isActive,
      label: title,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isActive
                  ? MyTheme.accent_color.withValues(alpha: 0.04)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive ? MyTheme.accent_color : MyTheme.light_grey,
                width: isActive ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isActive
                        ? MyTheme.accent_color.withValues(alpha: 0.12)
                        : MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: isActive
                          ? MyTheme.accent_color
                          : MyTheme.dark_font_grey,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w600,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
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
                const SizedBox(width: 12),
                Icon(
                  isActive
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isActive ? MyTheme.accent_color : MyTheme.medium_grey,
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
