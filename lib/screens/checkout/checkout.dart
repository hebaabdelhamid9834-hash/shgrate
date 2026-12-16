import 'package:active_ecommerce_cms_demo_app/custom/btn.dart';
import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/cart_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/coupon_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/guest_checkout_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/payment_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/guest_checkout_pages/guest_checkout_address.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_list.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/amarpay_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/bkash_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/cybersource_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/flutterwave_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/iyzico_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/khalti_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/my_fatoora_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/nagad_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/offline_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/online_pay.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/payfast_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/paypal_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/paystack_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/paytm_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/razorpay_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/sslcommerz_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/payment_method_screen/stripe_screen.dart';
import 'package:active_ecommerce_cms_demo_app/services/analytics_tracker_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:one_context/one_context.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class Checkout extends StatefulWidget {
  final int? order_id; // only need when making manual payment from order details
  final String list;
  final PaymentFor? paymentFor;
  final double rechargeAmount;
  final String? title;
  final dynamic packageId;
  final String? guestCheckOutShippingAddress;

  const Checkout({
    super.key,
    this.guestCheckOutShippingAddress,
    this.order_id = 0,
    this.paymentFor,
    this.list = 'both',
    this.rechargeAmount = 0.0,
    this.title,
    this.packageId = 0,
  });

  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> with SafeSetStateMixin<Checkout>{
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedPaymentMethodIndex = 0;
  String? _selectedPaymentMethod = '';
  String? _selectedPaymentMethodKey = '';

  final ScrollController _mainScrollController = ScrollController();
  final TextEditingController _couponController = TextEditingController();
  final List<dynamic> _paymentTypeList = [];

  bool _isInitial = true;
  bool _hasError = false;
  bool _isApplyingCoupon = false;
  bool _isSubmitting = false;

  String? _totalString = '. . .';
  double? _grandTotalValue = 0.00;
  String? _subTotalString = '. . .';
  String? _taxString = '. . .';
  String _shippingCostString = '. . .';
  String? _discountString = '. . .';
  String _usedCouponCode = '';
  bool? _couponApplied = false;

  BuildContext? _loadingDialogContext;
  String payment_type = 'cart_payment';
  String? _title;

  @override
  void initState() {
    super.initState();
    fetchAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_title == null) {
      if (widget.paymentFor == PaymentFor.WalletRecharge) {
        _title = AppLocalizations.of(context).recharge_wallet_ucf;
      } else if (widget.paymentFor == PaymentFor.PackagePay) {
        _title = AppLocalizations.of(context).buy_package_ucf;
      } else if (widget.paymentFor == PaymentFor.OrderRePayment) {
        _title = AppLocalizations.of(context).re_order_ucf;
      } else if (widget.paymentFor == PaymentFor.ManualPayment) {
        _title = AppLocalizations.of(context).make_offline_payment_ucf;
      } else {
        _title = AppLocalizations.of(context).checkout_ucf;
      }
    }
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  String _formatCurrency(String? rawValue) {
    final String value = rawValue ?? '. . .';
    final currency = SystemConfig.systemCurrency;
    if (currency != null && currency.code != null && currency.symbol != null) {
      return value.replaceAll(currency.code!, currency.symbol!);
    }
    return value;
  }

  String balance() {
    if (widget.paymentFor == PaymentFor.ManualPayment ||
        widget.paymentFor == PaymentFor.WalletRecharge ||
        widget.paymentFor == PaymentFor.PackagePay ||
        widget.paymentFor == PaymentFor.OrderRePayment) {
      return SystemConfig.systemCurrency != null
          ? '${SystemConfig.systemCurrency!.symbol!} ${widget.rechargeAmount.toStringAsFixed(2)}'
          : widget.rechargeAmount.toStringAsFixed(2);
    }
    return _formatCurrency(_totalString);
  }

  Future<void> fetchAll() async {
    final String mode = widget.paymentFor != PaymentFor.Order &&
            widget.paymentFor != PaymentFor.ManualPayment
        ? 'wallet'
        : 'order';

    try {
      final paymentTypeResponseList =
          await PaymentRepository().getPaymentResponseList(
        list: widget.list,
        mode: mode,
      );
      if (!mounted) return;

      _paymentTypeList.clear();
      _paymentTypeList.addAll(paymentTypeResponseList);
      if (_paymentTypeList.isNotEmpty) {
        final int safeIndex =
            _selectedPaymentMethodIndex < _paymentTypeList.length
                ? _selectedPaymentMethodIndex
                : 0;
        _selectedPaymentMethodIndex = safeIndex;
        _selectedPaymentMethod = _paymentTypeList[safeIndex].payment_type;
        _selectedPaymentMethodKey =
            _paymentTypeList[safeIndex].payment_type_key;
      } else {
        _selectedPaymentMethodIndex = 0;
        _selectedPaymentMethod = '';
        _selectedPaymentMethodKey = '';
      }

      setState(() {
        _isInitial = false;
        _hasError = false;
      });

      await fetchSummary();
      if (!mounted) return;

      if (widget.paymentFor == PaymentFor.WalletRecharge ||
          widget.paymentFor == PaymentFor.PackagePay ||
          widget.paymentFor == PaymentFor.OrderRePayment ||
          widget.paymentFor == PaymentFor.ManualPayment) {
        _grandTotalValue = widget.rechargeAmount;
        if (widget.paymentFor == PaymentFor.OrderRePayment) {
          payment_type = 'order_re_payment';
        } else if (widget.paymentFor == PaymentFor.WalletRecharge) {
          payment_type = 'wallet_payment';
        } else if (widget.paymentFor == PaymentFor.PackagePay) {
          payment_type = 'customer_package_payment';
        }
      } else {
        payment_type = 'cart_payment';
      }

      setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _hasError = true;
      });
    }
  }

  Future<void> fetchSummary() async {
    try {
      final cartSummaryResponse = await CartRepository().getCartSummaryResponse();
      if (!mounted || cartSummaryResponse == null) return;

      setState(() {
        _subTotalString = cartSummaryResponse.sub_total ?? '. . .';
        _taxString = cartSummaryResponse.tax ?? '. . .';
        _shippingCostString = cartSummaryResponse.shipping_cost ?? '. . .';
        _discountString = cartSummaryResponse.discount ?? '. . .';
        _totalString = cartSummaryResponse.grand_total ?? '. . .';
        _grandTotalValue = cartSummaryResponse.grand_total_value ?? 0.0;
        _usedCouponCode = cartSummaryResponse.coupon_code ?? '';
        _couponController.text = _usedCouponCode;
        _couponApplied = cartSummaryResponse.coupon_applied ?? false;
      });
    } catch (_) {
      // Leave existing summary intact if transient summary call fails.
    }
  }

  void reset() {
    _paymentTypeList.clear();
    _isInitial = true;
    _hasError = false;
    _selectedPaymentMethodIndex = 0;
    _selectedPaymentMethod = '';
    _selectedPaymentMethodKey = '';
    setState(() {});
    reset_summary();
  }

  void reset_summary() {
    _totalString = '. . .';
    _grandTotalValue = 0.00;
    _subTotalString = '. . .';
    _taxString = '. . .';
    _shippingCostString = '. . .';
    _discountString = '. . .';
    _usedCouponCode = '';
    _couponController.text = _usedCouponCode;
    _couponApplied = false;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _onRefresh() async {
    reset();
    await fetchAll();
  }

  void onPopped(dynamic value) {
    fetchAll();
  }

  Future<void> onCouponApply() async {
    if (_isApplyingCoupon) return;
    final couponCode = _couponController.text.trim();
    if (couponCode.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).enter_coupon_code,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isApplyingCoupon = true;
    });

    try {
      final couponApplyResponse =
          await CouponRepository().getCouponApplyResponse(couponCode);
      if (!mounted) return;

      if (couponApplyResponse.result == false) {
        ToastComponent.showDialog(couponApplyResponse.message);
        return;
      }

      ToastComponent.showDialog(couponApplyResponse.message);
      reset_summary();
      await fetchSummary();
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isApplyingCoupon = false;
        });
      }
    }
  }

  Future<void> onCouponRemove() async {
    if (_isApplyingCoupon) return;
    setState(() {
      _isApplyingCoupon = true;
    });

    try {
      final couponRemoveResponse =
          await CouponRepository().getCouponRemoveResponse();
      if (!mounted) return;

      if (couponRemoveResponse.result == false) {
        ToastComponent.showDialog(couponRemoveResponse.message);
        return;
      }

      ToastComponent.showDialog(couponRemoveResponse.message);
      reset_summary();
      await fetchSummary();
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isApplyingCoupon = false;
        });
      }
    }
  }

  Future<void> onPressPlaceOrderOrProceed() async {
    if (_isSubmitting) return;

    if (guest_checkout_status.$ && !is_logged_in.$) {
      _isSubmitting = true;
      setState(() {});
      Loading.show(context);
      try {
        final guestUserAccountCreateResponse = await GuestCheckoutRepository()
            .guestUserAccountCreate(widget.guestCheckOutShippingAddress);
        Loading.close();
        if (!mounted) return;

        await AuthHelper().setUserData(guestUserAccountCreateResponse);
        if (!mounted) return;

        if (!(guestUserAccountCreateResponse.result ?? false)) {
          ToastComponent.showDialog(
            LangText(context).local.already_have_account,
          );
          Navigator.pushAndRemoveUntil(
            OneContext().context!,
            MaterialPageRoute(builder: (context) => GuestCheckoutAddress()),
            (Route<dynamic> route) => true,
          );
          return;
        }
      } catch (_) {
        Loading.close();
        if (mounted) {
          ToastComponent.showDialog(LangText(context).local.network_error);
        }
        return;
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }

    if ((_selectedPaymentMethod ?? '').isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).please_choose_one_option_to_pay,
      );
      return;
    }

    if (_grandTotalValue == null || _grandTotalValue! <= 0.00) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).nothing_to_pay,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await AnalyticsTrackerService.instance.logInitiateCheckout(
        total: _grandTotalValue!,
      );
      await AnalyticsTrackerService.instance.logAddPaymentInfo();
      if (!mounted) return;

      final String method = _selectedPaymentMethod!;

      if (method == 'wallet_system') {
        await pay_by_wallet();
        return;
      }
      if (method == 'cash_payment') {
        await pay_by_cod();
        return;
      }
      if (method == 'manual_payment' &&
          widget.paymentFor == PaymentFor.Order) {
        await pay_by_manual_payment();
        return;
      }

      Widget? destination;
      if (method == 'bkash') {
        destination = BkashScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'stripe') {
        destination = StripeScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'aamarpay') {
        destination = AmarpayScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'paypal') {
        destination = PaypalScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'razorpay') {
        destination = RazorpayScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'paystack') {
        destination = PaystackScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'iyzico') {
        destination = IyzicoScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'myfatoorah') {
        destination = MyFatooraScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'cybersource') {
        destination = CybersourceScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'nagad') {
        destination = NagadScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'sslcommerz') {
        destination = SslCommerzScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'flutterwave') {
        destination = FlutterwaveScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'paytm') {
        destination = PaytmScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'khalti') {
        destination = KhaltiScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'instamojo') {
        destination = OnlinePay(
          title: LangText(context).local.pay_with_instamojo,
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'payfast') {
        destination = PayfastScreen(
          amount: _grandTotalValue,
          payment_type: payment_type,
          payment_method_key: _selectedPaymentMethodKey,
          package_id: widget.packageId.toString(),
          orderId: widget.order_id,
        );
      } else if (method == 'manual_payment' &&
          (widget.paymentFor == PaymentFor.ManualPayment ||
              widget.paymentFor == PaymentFor.WalletRecharge ||
              widget.paymentFor == PaymentFor.PackagePay)) {
        destination = OfflineScreen(
          order_id: widget.order_id,
          paymentInstruction:
              _paymentTypeList[_selectedPaymentMethodIndex].details,
          offline_payment_id:
              _paymentTypeList[_selectedPaymentMethodIndex].offline_payment_id,
          rechargeAmount: widget.rechargeAmount,
          offLinePaymentFor: widget.paymentFor,
          paymentMethod: _paymentTypeList[_selectedPaymentMethodIndex].name,
          packageId: widget.packageId,
        );
      }

      if (destination != null && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => destination!),
        ).then((value) {
          if (mounted) {
            onPopped(value);
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _closeLoadingDialog() {
    final dialogCtx = _loadingDialogContext;
    _loadingDialogContext = null;
    if (dialogCtx != null && dialogCtx.mounted) {
      Navigator.of(dialogCtx).pop();
    }
  }

  Future<void> pay_by_wallet() async {
    loading();
    try {
      final orderCreateResponse = await PaymentRepository()
          .getOrderCreateResponseFromWallet(
        _selectedPaymentMethodKey,
        _grandTotalValue,
      );
      _closeLoadingDialog();
      if (!mounted) return;

      if (orderCreateResponse.result == false) {
        ToastComponent.showDialog(orderCreateResponse.message);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => OrderList(from_checkout: true)),
      );
    } catch (_) {
      _closeLoadingDialog();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  Future<void> pay_by_cod() async {
    loading();
    try {
      final orderCreateResponse = await PaymentRepository()
          .getOrderCreateResponseFromCod(_selectedPaymentMethodKey);
      _closeLoadingDialog();
      if (!mounted) return;

      if (orderCreateResponse.result == false) {
        ToastComponent.showDialog(orderCreateResponse.message);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => OrderList(from_checkout: true)),
      );
    } catch (_) {
      _closeLoadingDialog();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  Future<void> pay_by_manual_payment() async {
    loading();
    try {
      final orderCreateResponse = await PaymentRepository()
          .getOrderCreateResponseFromManualPayment(_selectedPaymentMethodKey);
      _closeLoadingDialog();
      if (!mounted) return;

      if (orderCreateResponse.result == false) {
        ToastComponent.showDialog(orderCreateResponse.message);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => OrderList(from_checkout: true)),
      );
    } catch (_) {
      _closeLoadingDialog();
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  void onPaymentMethodItemTap(int index) {
    if (index < 0 || index >= _paymentTypeList.length) return;
    if (_selectedPaymentMethodKey !=
        _paymentTypeList[index].payment_type_key) {
      HapticFeedback.selectionClick();
      setState(() {
        _selectedPaymentMethodIndex = index;
        _selectedPaymentMethod = _paymentTypeList[index].payment_type;
        _selectedPaymentMethodKey = _paymentTypeList[index].payment_type_key;
      });
    }
  }

  void onPressDetails() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: MyTheme.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSummaryRow(
              AppLocalizations.of(context).subtotal_all_capital,
              _formatCurrency(_subTotalString),
            ),
            const SizedBox(height: 10),
            _buildSummaryRow(
              AppLocalizations.of(context).shipping_cost_all_capital,
              _formatCurrency(_shippingCostString),
            ),
            const SizedBox(height: 10),
            _buildSummaryRow(
              AppLocalizations.of(context).tax_all_capital,
              _formatCurrency(_taxString),
            ),
            const SizedBox(height: 10),
            _buildSummaryRow(
              AppLocalizations.of(context).discount_all_capital,
              _formatCurrency(_discountString),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(height: 1, color: MyTheme.light_grey),
            ),
            _buildSummaryRow(
              AppLocalizations.of(context).grand_total_all_capital,
              _formatCurrency(_totalString),
              isTotal: true,
            ),
          ],
        ),
        actions: [
          Btn.basic(
            child: Text(
              AppLocalizations.of(context).close_all_lower,
              style: const TextStyle(
                color: MyTheme.accent_color,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;
    final bool isOrderFlow = widget.paymentFor == PaymentFor.Order;
    final bool showBottomSummary =
        widget.paymentFor != PaymentFor.WalletRecharge &&
            widget.paymentFor != PaymentFor.PackagePay;

    final String buttonLabel = widget.paymentFor == PaymentFor.WalletRecharge
        ? AppLocalizations.of(context).recharge_wallet_ucf
        : widget.paymentFor == PaymentFor.ManualPayment
            ? AppLocalizations.of(context).proceed_all_caps
            : widget.paymentFor == PaymentFor.PackagePay
                ? AppLocalizations.of(context).buy_package_ucf
                : AppLocalizations.of(context).place_my_order_all_capital;

    final bool canSubmit =
        !_isInitial && !_hasError && _paymentTypeList.isNotEmpty;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: MyTheme.mainColor,
        appBar: AppBar(
          backgroundColor: MyTheme.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: true,
          leading: UsefulElements.backButton(context),
          title: Text(
            widget.title ?? _title ?? AppLocalizations.of(context).checkout_ucf,
            style: TextStyle(
              fontSize: 16,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        bottomNavigationBar: CheckoutBottomActionBar(
          summaryLabel: showBottomSummary
              ? AppLocalizations.of(context).total_amount_ucf
              : null,
          summaryValue: showBottomSummary ? balance() : null,
          buttonLabel: buttonLabel,
          isLoading: _isSubmitting,
          enabled: canSubmit,
          onPressed: canSubmit ? onPressPlaceOrderOrProceed : null,
        ),
        body: Column(
          children: [
            if (isOrderFlow) const CheckoutStepIndicator(currentStep: 2),
            Expanded(
              child: RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: MyTheme.white,
                onRefresh: _onRefresh,
                displacement: 12,
                child: ListView(
                  controller: _mainScrollController,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
                  children: [
                    _buildSectionHeader(
                      icon: Icons.payments_outlined,
                      title: AppLocalizations.of(context).select_payment_type_ucf,
                    ),
                    const SizedBox(height: 10),
                    _buildPaymentMethodList(),
                    if (isOrderFlow) ...[
                      const SizedBox(height: 12),
                      _buildCouponCard(context),
                      const SizedBox(height: 12),
                      _buildOrderSummaryCard(context),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
  }) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 17, color: MyTheme.accent_color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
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

  Widget _buildPaymentMethodList() {
    if (_isInitial && _paymentTypeList.isEmpty) {
      return ShimmerHelper().buildListShimmer(item_count: 3, item_height: 82.0);
    }

    if (_hasError) {
      return CheckoutStateCard(
        icon: Icons.wifi_off_rounded,
        title: LangText(context).local.network_error,
        isError: true,
        actionLabel:
            (app_language_rtl.$ ?? true) ? 'إعادة المحاولة' : 'Try Again',
        onAction: _onRefresh,
      );
    }

    if (_paymentTypeList.isEmpty) {
      return CheckoutStateCard(
        icon: Icons.credit_card_off_outlined,
        title: AppLocalizations.of(context).no_payment_method_is_added,
      );
    }

    return ListView.separated(
      itemCount: _paymentTypeList.length,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _buildPaymentMethodItemCard(index),
    );
  }

  Widget _buildPaymentMethodItemCard(int index) {
    final method = _paymentTypeList[index];
    final bool isSelected =
        _selectedPaymentMethodKey == method.payment_type_key;
    final bool validImage = isValidCheckoutImageUrl(method.image?.toString());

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
          onTap: () => onPaymentMethodItemTap(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 48,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: validImage
                      ? FadeInImage.assetNetwork(
                          placeholder: 'assets/placeholder.png',
                          image: method.image.toString(),
                          fit: BoxFit.contain,
                          imageErrorBuilder: (_, __, ___) => Image.asset(
                            'assets/placeholder.png',
                            fit: BoxFit.contain,
                          ),
                        )
                      : Image.asset(
                          'assets/placeholder.png',
                          fit: BoxFit.contain,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    method.title?.toString() ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _buildPaymentMethodCheckContainer(isSelected),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodCheckContainer(bool isSelected) {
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

  Widget _buildCouponCard(BuildContext context) {
    final bool isApplied = _couponApplied ?? false;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_offer_outlined,
                size: 18,
                color: MyTheme.accent_color,
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).coupon_code_ucf,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isApplied)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: MyTheme.soft_accent_color,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: MyTheme.accent_color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _couponController.text.isNotEmpty
                          ? _couponController.text
                          : _usedCouponCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _isApplyingCoupon ? null : onCouponRemove,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: _isApplyingCoupon
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                AppLocalizations.of(context).remove_ucf,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Form(
              key: _formKey,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _couponController,
                      readOnly: isApplied,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => onCouponApply(),
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: MyTheme.mainColor,
                        isDense: true,
                        hintText: AppLocalizations.of(context).enter_coupon_code,
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: MyTheme.grey_153,
                        ),
                        contentPadding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: MyTheme.light_grey, width: 1),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(
                            color: MyTheme.accent_color,
                            width: 1.4,
                          ),
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 44,
                    child: Material(
                      color: MyTheme.accent_color,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: _isApplyingCoupon ? null : onCouponApply,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Center(
                            child: _isApplyingCoupon
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    AppLocalizations.of(context)
                                        .apply_coupon_all_capital,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderSummaryCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_outlined,
                size: 18,
                color: MyTheme.accent_color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.total_amount_ucf,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onPressDetails,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      l10n.see_details_all_lower,
                      style: const TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            l10n.subtotal_all_capital,
            _formatCurrency(_subTotalString),
          ),
          const SizedBox(height: 5),
          _buildSummaryRow(
            l10n.shipping_cost_all_capital,
            _formatCurrency(_shippingCostString),
          ),
          const SizedBox(height: 5),
          _buildSummaryRow(
            l10n.tax_all_capital,
            _formatCurrency(_taxString),
          ),
          const SizedBox(height: 5),
          _buildSummaryRow(
            l10n.discount_all_capital,
            _formatCurrency(_discountString),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(height: 1, color: MyTheme.light_grey),
          ),
          _buildSummaryRow(
            l10n.grand_total_all_capital,
            balance(),
            isTotal: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isTotal = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: isTotal ? MyTheme.dark_font_grey : MyTheme.font_grey,
              fontSize: isTotal ? 14 : 13,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            color: isTotal ? MyTheme.accent_color : MyTheme.dark_font_grey,
            fontSize: isTotal ? 15.5 : 13,
            fontWeight: isTotal ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void loading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        _loadingDialogContext = dialogCtx;
        return AlertDialog(
          backgroundColor: MyTheme.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              const CircularProgressIndicator(color: MyTheme.accent_color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).please_wait_ucf,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
