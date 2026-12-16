import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Validates remote image URLs before passing them to [FadeInImage]/[NetworkImage]
/// so bare `/public` or malformed URLs do not trigger uncaught image decoder exceptions.
bool isValidCheckoutImageUrl(String? url) {
  if (url == null) return false;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
    return false;
  }
  final normalized = trimmed.endsWith('/')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  if (normalized.endsWith('/public')) return false;
  return Uri.tryParse(trimmed)?.hasAuthority ?? false;
}

/// Unified 3-step progress bar shown at the top of checkout screens:
/// 0 = Address, 1 = Shipping, 2 = Payment.
class CheckoutStepIndicator extends StatelessWidget {
  const CheckoutStepIndicator({
    super.key,
    required this.currentStep,
  });

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final steps = <String>[
      l10n.address_ucf,
      l10n.shipping,
      l10n.payment_method_ucf,
    ];

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: MyTheme.white,
        border: Border(
          bottom: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            Expanded(
              flex: 2,
              child: _StepNode(
                index: i,
                label: steps[i],
                isCompleted: i < currentStep,
                isActive: i == currentStep,
              ),
            ),
            if (i < steps.length - 1)
              Expanded(
                flex: 1,
                child: Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 2,
                    decoration: BoxDecoration(
                      color: i < currentStep
                          ? MyTheme.accent_color
                          : MyTheme.light_grey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.index,
    required this.label,
    required this.isCompleted,
    required this.isActive,
  });

  final int index;
  final String label;
  final bool isCompleted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final bool isHighlighted = isCompleted || isActive;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isHighlighted ? MyTheme.accent_color : MyTheme.mainColor,
            border: Border.all(
              color: isHighlighted ? MyTheme.accent_color : MyTheme.light_grey,
              width: 1.5,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: MyTheme.accent_color.withValues(alpha: 0.22),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  )
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : MyTheme.font_grey,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isActive
                ? FontWeight.w700
                : (isCompleted ? FontWeight.w600 : FontWeight.w500),
            color: isActive
                ? MyTheme.accent_color
                : (isCompleted ? MyTheme.dark_font_grey : MyTheme.font_grey),
          ),
        ),
      ],
    );
  }
}

/// Docked bottom action bar shared across checkout steps, matching Cart's pill CTA.
class CheckoutBottomActionBar extends StatelessWidget {
  const CheckoutBottomActionBar({
    super.key,
    required this.buttonLabel,
    required this.onPressed,
    this.summaryLabel,
    this.summaryValue,
    this.isSummaryLoading = false,
    this.isLoading = false,
    this.enabled = true,
  });

  final String buttonLabel;
  final VoidCallback? onPressed;
  final String? summaryLabel;
  final String? summaryValue;
  final bool isSummaryLoading;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final bool hasSummary =
        summaryLabel != null && summaryLabel!.trim().isNotEmpty;
    final bool canTap = enabled && !isLoading && onPressed != null;

    final Widget ctaButton = Container(
      height: 48,
      decoration: BoxDecoration(
        color: canTap ? MyTheme.accent_color : MyTheme.medium_grey,
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: canTap
            ? [
                BoxShadow(
                  color: MyTheme.accent_color.withValues(alpha: 0.28),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(14.0),
          onTap: canTap
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed?.call();
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: isLoading
                  ? const [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      ),
                    ]
                  : [
                      Flexible(
                        child: Text(
                          buttonLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                      ),
                    ],
            ),
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        border: Border(
          top: BorderSide(color: MyTheme.light_grey, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: hasSummary
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summaryLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MyTheme.font_grey,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          isSummaryLoading
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: MyTheme.accent_color,
                                  ),
                                )
                              : Text(
                                  summaryValue ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: MyTheme.dark_font_grey,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(flex: 6, child: ctaButton),
                  ],
                )
              : ctaButton,
        ),
      ),
    );
  }
}

/// Reusable empty/error/auth state card matching Cart and Filter state cards.
class CheckoutStateCard extends StatelessWidget {
  const CheckoutStateCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final Color iconColor =
        isError ? const Color(0xffE62E04) : MyTheme.accent_color;
    final Color tintColor = isError
        ? const Color(0xffE62E04).withValues(alpha: 0.1)
        : MyTheme.accent_color.withValues(alpha: 0.1);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: tintColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: iconColor),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontSize: 12.5,
                height: 1.5,
              ),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              height: 42,
              child: Material(
                color: MyTheme.accent_color,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onAction,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
}
