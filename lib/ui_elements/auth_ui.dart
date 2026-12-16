import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AuthScreen {
  static Widget buildScreen(
    BuildContext context,
    String headerText,
    Widget child, {
    String? subtitle,
    bool showCloseButton = true,
    VoidCallback? onClose,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final topPad = mediaQuery.padding.top;
    final bottomPad = mediaQuery.padding.bottom;
    final isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          resizeToAvoidBottomInset: true,
          body: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusScope.of(context).unfocus(),
            child: Stack(
              children: [
                // Curved brand header backdrop
                Container(
                  height: topPad + 232,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: Opacity(
                        opacity: 0.18,
                        child: Image.asset(
                          "assets/background_1.png",
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: topPad + 232,
                        ),
                      ),
                    ),
                  ),
                ),

                // Scrollable header + elevated white form card
                CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          topPad + 26,
                          16,
                          bottomPad + 28,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Brand logo badge
                            Container(
                              width: 76,
                              height: 76,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: MyTheme.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/app-icon.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Header title
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Text(
                                headerText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: MyTheme.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                            ),

                            if (subtitle != null &&
                                subtitle.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color:
                                        MyTheme.white.withValues(alpha: 0.88),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 20),

                            // Main form card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                22,
                                18,
                                22,
                              ),
                              decoration: BoxDecoration(
                                color: MyTheme.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: MyTheme.light_grey,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: child,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Subtle glass-style close button (RTL-aware)
                if (showCloseButton)
                  PositionedDirectional(
                    top: topPad + 10,
                    end: 16,
                    child: Material(
                      color: MyTheme.white.withValues(alpha: 0.2),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (onClose != null) {
                            onClose();
                          } else {
                            UsefulElements.safePop(context);
                          }
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MyTheme.white.withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: MyTheme.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: TextStyle(
          color: MyTheme.dark_font_grey,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  static InputDecoration buildInputDecoration({
    required String hintText,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        color: MyTheme.grey_153,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: MyTheme.mainColor,
      prefixIcon: prefixIcon != null
          ? Icon(
              prefixIcon,
              color: MyTheme.font_grey,
              size: 20,
            )
          : null,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: MyTheme.light_grey,
          width: 1.2,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: MyTheme.accent_color,
          width: 1.5,
        ),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: MyTheme.light_grey,
          width: 1.2,
        ),
      ),
    );
  }

  static Widget buildPhoneFieldContainer({required Widget child}) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: MyTheme.light_grey,
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }

  static InputDecoration buildPhoneInputDecoration({
    String hintText = "5XXX XXXX",
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 13.5,
        color: MyTheme.grey_153,
        fontWeight: FontWeight.w400,
      ),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
    );
  }

  static Widget buildSegmentedToggle({
    required String firstLabel,
    required IconData firstIcon,
    required bool isFirstSelected,
    required VoidCallback onFirstTap,
    required String secondLabel,
    required IconData secondIcon,
    required VoidCallback onSecondTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: MyTheme.mainColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegmentItem(
              label: firstLabel,
              icon: firstIcon,
              isSelected: isFirstSelected,
              onTap: onFirstTap,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildSegmentItem(
              label: secondLabel,
              icon: secondIcon,
              isSelected: !isFirstSelected,
              onTap: onSecondTap,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildSegmentItem({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: 42,
          decoration: BoxDecoration(
            color: isSelected ? MyTheme.accent_color : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: MyTheme.accent_color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isSelected ? MyTheme.white : MyTheme.font_grey,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected ? MyTheme.white : MyTheme.dark_font_grey,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget buildPrimaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    final isEnabled = onPressed != null && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Material(
        color: isEnabled ? MyTheme.accent_color : MyTheme.medium_grey,
        borderRadius: BorderRadius.circular(14),
        elevation: isEnabled ? 2 : 0,
        shadowColor: MyTheme.accent_color.withValues(alpha: 0.35),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isEnabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed();
                }
              : null,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      valueColor: AlwaysStoppedAnimation<Color>(MyTheme.white),
                    ),
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      color: MyTheme.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static Widget buildSecondaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: Material(
        color: MyTheme.accent_color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed != null
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed();
                }
              : null,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MyTheme.accent_color.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: MyTheme.accent_color,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget buildDividerWithText(String text) {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: MyTheme.light_grey,
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            text,
            style: const TextStyle(
              color: MyTheme.font_grey,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: MyTheme.light_grey,
            thickness: 1,
          ),
        ),
      ],
    );
  }
}
