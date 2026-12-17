import 'dart:async';
import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/confirm_dialog.dart';
import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/info_dialog.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/order_detail_response.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/order_item_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/cart_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/refund_request_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/checkout.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/screens/refund_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';

class OrderDetails extends StatefulWidget {
  int? id;
  final bool from_notification;
  bool go_back;

  OrderDetails({
    super.key,
    this.id,
    this.from_notification = false,
    this.go_back = true,
  });

  @override
  _OrderDetailsState createState() => _OrderDetailsState();
}

class _OrderDetailsState extends State<OrderDetails>
    with SafeSetStateMixin<OrderDetails> {
  final ScrollController _mainScrollController = ScrollController();
  final TextEditingController _refundReasonController = TextEditingController();
  Timer? _reasonWarningTimer;

  bool _showReasonWarning = false;
  bool _isDetailsLoading = true;
  bool _detailsError = false;
  bool _orderItemsInit = false;
  bool _itemsError = false;
  bool _isDownloadingInvoice = false;
  bool _isActionBusy = false;

  DetailedOrder? _orderDetails;
  final List<OrderItem> _orderedItemList = [];

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchAll();
  }

  @override
  void dispose() {
    _reasonWarningTimer?.cancel();
    _mainScrollController.dispose();
    _refundReasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchAll() async {
    await Future.wait([
      _fetchOrderDetails(),
      _fetchOrderedItems(),
    ]);
  }

  Future<void> _fetchOrderDetails() async {
    setState(() {
      _isDetailsLoading = true;
      _detailsError = false;
    });

    try {
      final OrderDetailResponse orderDetailsResponse =
          await OrderRepository().getOrderDetails(id: widget.id);

      if (!mounted) return;
      final orders = orderDetailsResponse.detailed_orders ?? <DetailedOrder>[];
      setState(() {
        _orderDetails = orders.isNotEmpty ? orders.first : null;
        _isDetailsLoading = false;
        _detailsError = _orderDetails == null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDetailsLoading = false;
        _detailsError = true;
      });
    }
  }

  Future<void> _fetchOrderedItems() async {
    setState(() {
      _orderItemsInit = false;
      _itemsError = false;
    });

    try {
      final OrderItemResponse orderItemResponse =
          await OrderRepository().getOrderItems(id: widget.id);

      if (!mounted) return;
      setState(() {
        _orderedItemList
          ..clear()
          ..addAll(orderItemResponse.ordered_items ?? <OrderItem>[]);
        _orderItemsInit = true;
        _itemsError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _orderItemsInit = true;
        _itemsError = true;
      });
    }
  }

  Future<void> _onPageRefresh() async {
    await _fetchAll();
  }

  void _handleBackNavigation() {
    if (widget.from_notification || widget.go_back == false) {
      Main.requestTab(0);
      final router = GoRouter.maybeOf(context);
      if (router != null &&
          router.routerDelegate.currentConfiguration.uri.path != '/') {
        router.go('/');
        return;
      }
      final navigator = Navigator.maybeOf(context);
      if (navigator != null && navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
        return;
      }
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => Main()),
        (route) => false,
      );
    } else {
      UsefulElements.safePop(context);
    }
  }

  String _formatAmount(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (SystemConfig.systemCurrency?.code != null &&
        SystemConfig.systemCurrency?.symbol != null) {
      return convertPrice(value);
    }
    return value;
  }

  double? _extractNumericAmount({dynamic plainAmount, String? formattedAmount}) {
    if (plainAmount != null) {
      final parsedPlain = double.tryParse(
        plainAmount.toString().replaceAll(',', '').trim(),
      );
      if (parsedPlain != null && parsedPlain.isFinite && parsedPlain > 0) {
        return parsedPlain;
      }
    }
    if (formattedAmount != null && formattedAmount.trim().isNotEmpty) {
      final cleaned = formattedAmount
          .replaceAll(',', '')
          .replaceAll(RegExp(r'[^0-9.]'), '');
      final parsed = double.tryParse(cleaned);
      if (parsed != null && parsed.isFinite && parsed > 0) {
        return parsed;
      }
    }
    return null;
  }

  int _visualStepForStatus(String? deliveryStatus) {
    switch (deliveryStatus) {
      case 'pending':
        return 0;
      case 'confirmed':
        return 1;
      case 'on_delivery':
      case 'picked_up':
      case 'on_the_way':
        return 2;
      case 'delivered':
        return 3;
      default:
        return -1;
    }
  }

  Future<void> _downloadInvoice(int? id) async {
    if (id == null || _isDownloadingInvoice) return;
    HapticFeedback.lightImpact();

    setState(() {
      _isDownloadingInvoice = true;
    });

    try {
      final response = await OrderRepository().downloadInvoice(id: id);
      if (!mounted) return;

      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        AppSnackBar.error(
          _isArabic
              ? 'تعذر تحميل الفاتورة حالياً، حاول مرة أخرى'
              : 'Could not download the invoice right now',
          context: context,
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final safeCode = (_orderDetails?.code ?? '$id')
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${tempDir.path}/invoice_$safeCode.pdf');
      await file.writeAsBytes(response.bodyBytes, flush: true);

      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 100, 100);

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: _isArabic ? 'فاتورة الطلب $safeCode' : 'Order Invoice $safeCode',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.error(
        _isArabic
            ? 'حدث خطأ أثناء تحميل الفاتورة'
            : 'Failed to download invoice',
        context: context,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDownloadingInvoice = false;
        });
      }
    }
  }

  Future<void> _onPressCancelOrder(int? id) async {
    if (id == null || _isActionBusy) return;
    _isActionBusy = true;
    Loading.show(context);
    try {
      final response = await OrderRepository().cancelOrder(id: id);
      if (!mounted) return;
      if (response.result) {
        AppSnackBar.success(response.message, context: context);
        await _onPageRefresh();
      } else {
        AppSnackBar.error(response.message, context: context);
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.error(
          _isArabic
              ? 'تعذر إلغاء الطلب، حاول مرة أخرى'
              : 'Could not cancel order, please try again',
          context: context,
        );
      }
    } finally {
      Loading.close();
      _isActionBusy = false;
    }
  }

  Future<void> _onPressReorder(int? id) async {
    if (id == null || _isActionBusy) return;
    HapticFeedback.lightImpact();
    _isActionBusy = true;
    Loading.show(context);
    try {
      final response = await OrderRepository().reOrder(id: id);
      if (!mounted) return;

      final successMsgs = response.successMsgs ?? <String>[];
      final failedMsgs = response.failedMsgs ?? <String>[];

      if (successMsgs.isNotEmpty) {
        try {
          Provider.of<CartCounter>(context, listen: false).getCount();
        } catch (_) {}
      }

      if (successMsgs.isEmpty && failedMsgs.isEmpty) {
        AppSnackBar.info(
          _isArabic
              ? 'لم يتم العثور على منتجات متاحة لإعادة الطلب'
              : 'No items available to reorder',
          context: context,
        );
        return;
      }

      InfoDialog.show(
        title: LangText(context).local.info_ucf,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (successMsgs.isNotEmpty)
              Text(
                successMsgs.join("\n"),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: MyTheme.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (successMsgs.isNotEmpty && failedMsgs.isNotEmpty)
              const SizedBox(height: 8),
            if (failedMsgs.isNotEmpty)
              Text(
                failedMsgs.join("\n"),
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: MyTheme.brick_red,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        AppSnackBar.error(
          _isArabic
              ? 'تعذر إعادة الطلب حالياً، حاول مرة أخرى'
              : 'Could not reorder right now, please try again',
          context: context,
        );
      }
    } finally {
      Loading.close();
      _isActionBusy = false;
    }
  }

  void _showCancelDialog(int? id) {
    HapticFeedback.mediumImpact();
    ConfirmDialog.show(
      context,
      title: _isArabic ? 'تأكيد إلغاء الطلب' : 'Confirm Cancellation',
      message: AppLocalizations.of(context).are_you_sure_to_request_cancellation,
      yesText: LangText(context).local.yes_ucf,
      noText: LangText(context).local.no_ucf,
      pressYes: () {
        _onPressCancelOrder(id);
      },
    );
  }

  Future<void> _makeRePayment() async {
    final details = _orderDetails;
    if (details == null) return;

    final double? amount = _extractNumericAmount(
      plainAmount: details.plane_grand_total,
      formattedAmount: details.grand_total,
    );

    if (amount == null) {
      AppSnackBar.error(
        _isArabic
            ? 'تعذر قراءة مبلغ الطلب لإعادة الدفع'
            : 'Invalid order amount for repayment',
        context: context,
      );
      return;
    }

    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Checkout(
          title: _isArabic ? 'إعادة دفع الطلب' : 'Order Repayment',
          rechargeAmount: amount,
          paymentFor: PaymentFor.OrderRePayment,
          packageId: 0,
          order_id: details.id,
        ),
      ),
    );
    if (mounted) {
      _onPageRefresh();
    }
  }

  Future<void> _onPressOfflinePaymentButton() async {
    final details = _orderDetails;
    if (details == null) return;

    final double? amount = _extractNumericAmount(
      plainAmount: details.plane_grand_total,
      formattedAmount: details.grand_total,
    );

    if (amount == null) {
      AppSnackBar.error(
        _isArabic
            ? 'تعذر قراءة مبلغ الطلب للدفع اليدوي'
            : 'Invalid order amount for offline payment',
        context: context,
      );
      return;
    }

    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Checkout(
          order_id: widget.id,
          title: AppLocalizations.of(context).checkout_ucf,
          list: "offline",
          paymentFor: PaymentFor.ManualPayment,
          rechargeAmount: amount,
        ),
      ),
    );
    if (mounted) {
      _onPageRefresh();
    }
  }

  Future<void> _onTapAskRefund(
    int? itemId,
    String itemName,
    String orderCode,
  ) async {
    if (itemId == null) return;
    HapticFeedback.selectionClick();
    _refundReasonController.clear();
    _showReasonWarning = false;
    bool isSubmitting = false;
    final bool isRtl = app_language_rtl.$ ?? true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext modalCtx, StateSetter modalSetState) {
            final local = AppLocalizations.of(modalCtx);
            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    color: MyTheme.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: MyTheme.textfield_grey,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            local.ask_for_refund_ucf,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: MyTheme.dark_font_grey,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: MyTheme.mainColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSheetMetaRow(
                                  local.product_name_ucf,
                                  itemName,
                                ),
                                const SizedBox(height: 6),
                                _buildSheetMetaRow(
                                  local.order_code_ucf,
                                  orderCode,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Text(
                                '${local.reason_ucf} *',
                                style: TextStyle(
                                  color: MyTheme.dark_font_grey,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (_showReasonWarning) ...[
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    local.reason_cannot_be_empty,
                                    style: const TextStyle(
                                      color: MyTheme.brick_red,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _refundReasonController,
                            maxLines: 3,
                            minLines: 3,
                            keyboardType: TextInputType.multiline,
                            decoration: InputDecoration(
                              hintText: local.enter_reason_ucf,
                              hintStyle: const TextStyle(
                                fontSize: 13,
                                color: MyTheme.grey_153,
                              ),
                              filled: true,
                              fillColor: MyTheme.mainColor,
                              contentPadding: const EdgeInsets.all(14),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: _showReasonWarning
                                      ? MyTheme.brick_red
                                      : MyTheme.light_grey,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: const BorderSide(
                                  color: MyTheme.accent_color,
                                  width: 1.4,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    onPressed: isSubmitting
                                        ? null
                                        : () {
                                            _reasonWarningTimer?.cancel();
                                            _refundReasonController.clear();
                                            UsefulElements.safePop(
                                              sheetContext,
                                            );
                                          },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: MyTheme.font_grey,
                                      side: BorderSide(
                                        color: MyTheme.light_grey,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      local.close_all_capital,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: MyTheme.font_grey,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton(
                                    onPressed: isSubmitting
                                        ? null
                                        : () async {
                                            final reason =
                                                _refundReasonController.text
                                                    .trim();
                                            if (reason.isEmpty) {
                                              _showReasonWarningBriefly(
                                                modalSetState,
                                                sheetContext,
                                              );
                                              return;
                                            }
                                            modalSetState(() {
                                              isSubmitting = true;
                                            });
                                            await _submitRefundRequest(
                                              itemId: itemId,
                                              reason: reason,
                                              sheetContext: sheetContext,
                                              onDone: () {
                                                if (sheetContext.mounted) {
                                                  modalSetState(() {
                                                    isSubmitting = false;
                                                  });
                                                }
                                              },
                                            );
                                          },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: MyTheme.accent_color,
                                      foregroundColor: MyTheme.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: isSubmitting
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: MyTheme.white,
                                            ),
                                          )
                                        : Text(
                                            local.submit_ucf,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: MyTheme.white,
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
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSheetMetaRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12.5,
            color: MyTheme.grey_153,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  void _showReasonWarningBriefly(
    StateSetter modalSetState,
    BuildContext sheetContext,
  ) {
    if (!mounted || !sheetContext.mounted) return;
    modalSetState(() {
      _showReasonWarning = true;
    });
    _reasonWarningTimer?.cancel();
    _reasonWarningTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted || !sheetContext.mounted) return;
      modalSetState(() {
        _showReasonWarning = false;
      });
    });
  }

  Future<void> _submitRefundRequest({
    required int itemId,
    required String reason,
    required BuildContext sheetContext,
    required VoidCallback onDone,
  }) async {
    try {
      final response = await RefundRequestRepository()
          .getRefundRequestSendResponse(id: itemId, reason: reason);
      if (!mounted) return;

      if (response.result == false) {
        onDone();
        ToastComponent.showDialog(response.message);
        return;
      }

      _reasonWarningTimer?.cancel();
      if (sheetContext.mounted) {
        UsefulElements.safePop(sheetContext);
      }
      _refundReasonController.clear();

      if (mounted) {
        AppSnackBar.success(
          response.message,
          context: context,
          actionLabel: AppLocalizations.of(context).show_request_list_ucf,
          onAction: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => RefundRequest()),
            );
            if (mounted) {
              _onPageRefresh();
            }
          },
        );
      }
      await _onPageRefresh();
    } catch (_) {
      onDone();
      if (mounted) {
        AppSnackBar.error(
          _isArabic
              ? 'تعذر إرسال طلب الاسترداد، حاول مرة أخرى'
              : 'Could not submit refund request',
          context: context,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return PopScope(
      canPop: !(widget.from_notification || widget.go_back == false),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && (widget.from_notification || widget.go_back == false)) {
          _handleBackNavigation();
        }
      },
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          appBar: _buildAppBar(context, local),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: MyTheme.white,
            onRefresh: _onPageRefresh,
            child: _buildBody(context, local),
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, AppLocalizations local) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      leading: IconButton(
        padding: EdgeInsets.zero,
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: UsefulElements.backIcon(context),
        onPressed: _handleBackNavigation,
      ),
      title: Text(
        local.order_details_ucf,
        style: TextStyle(
          fontSize: 18,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations local) {
    if (_detailsError && _orderDetails == null && !_isDetailsLoading) {
      return SingleChildScrollView(
        controller: _mainScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 48, 16, 100),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.brick_red.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 32,
                  color: MyTheme.brick_red,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isArabic
                    ? 'تعذر تحميل تفاصيل الطلب'
                    : 'Unable to load order details',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isArabic
                    ? 'تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.'
                    : 'Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: MyTheme.font_grey,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _onPageRefresh,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MyTheme.accent_color,
                    foregroundColor: MyTheme.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _isArabic ? 'إعادة المحاولة' : 'Retry',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: MyTheme.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      controller: _mainScrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        if (_orderDetails == null)
          _buildDetailsShimmer()
        else ...[
          _buildTrackingCard(local, _orderDetails!),
          const SizedBox(height: 14),
          _buildShippingAndPaymentCard(local, _orderDetails!),
        ],
        const SizedBox(height: 14),
        _buildOrderedProductsCard(local),
        const SizedBox(height: 14),
        if (_orderDetails == null)
          _buildShimmerCard(height: 136)
        else ...[
          _buildCostSummaryCard(local, _orderDetails!),
          const SizedBox(height: 14),
          _buildActionsCard(local, _orderDetails!),
        ],
      ],
    );
  }

  Widget _buildCardShell({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: child,
    );
  }

  Widget _buildShimmerCard({required double height}) {
    return _buildCardShell(
      child: Shimmer.fromColors(
        baseColor: MyTheme.shimmer_base,
        highlightColor: MyTheme.shimmer_highlighted,
        child: Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsShimmer() {
    return Column(
      children: [
        _buildShimmerCard(height: 140),
        const SizedBox(height: 14),
        _buildShimmerCard(height: 180),
      ],
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: MyTheme.accent_color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: MyTheme.accent_color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildStatusPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _deliveryStatusColor(String? status) {
    switch (status) {
      case 'delivered':
        return MyTheme.green;
      case 'cancelled':
        return MyTheme.brick_red;
      case 'on_the_way':
      case 'on_delivery':
      case 'picked_up':
        return MyTheme.golden;
      case 'confirmed':
        return MyTheme.accent_color;
      default:
        return MyTheme.font_grey;
    }
  }

  IconData _deliveryStatusIcon(String? status) {
    switch (status) {
      case 'delivered':
        return Icons.done_all_rounded;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'on_the_way':
      case 'on_delivery':
      case 'picked_up':
        return Icons.local_shipping_outlined;
      case 'confirmed':
        return Icons.thumb_up_alt_outlined;
      default:
        return Icons.hourglass_top_rounded;
    }
  }

  Widget _buildTrackingCard(AppLocalizations local, DetailedOrder details) {
    final bool isPaid = details.payment_status == 'paid';
    final bool isCancelled = details.delivery_status == 'cancelled';
    final int activeStep = _visualStepForStatus(details.delivery_status);
    final String code = details.code ?? '';

    final steps = <({String label, IconData icon})>[
      (label: local.order_placed, icon: Icons.receipt_long_rounded),
      (label: local.confirmed_ucf, icon: Icons.thumb_up_alt_rounded),
      (label: local.on_the_way_ucf, icon: Icons.local_shipping_rounded),
      (label: local.delivered_ucf, icon: Icons.done_all_rounded),
    ];

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      local.order_code_ucf,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: MyTheme.grey_153,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: code.isEmpty
                            ? null
                            : () async {
                                HapticFeedback.selectionClick();
                                await Clipboard.setData(
                                  ClipboardData(text: code),
                                );
                                if (mounted) {
                                  AppSnackBar.success(
                                    _isArabic
                                        ? 'تم نسخ كود الطلب'
                                        : 'Order code copied',
                                    context: context,
                                  );
                                }
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: MyTheme.accent_color,
                                  ),
                                ),
                              ),
                              if (code.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 15,
                                  color: MyTheme.grey_153,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12.5,
                          color: MyTheme.grey_153,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            details.date ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: MyTheme.grey_153,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  _formatAmount(details.grand_total),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildStatusPill(
                icon: isPaid
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
                label: details.payment_status_string ?? '',
                color: isPaid ? MyTheme.green : MyTheme.brick_red,
              ),
              _buildStatusPill(
                icon: _deliveryStatusIcon(details.delivery_status),
                label: details.delivery_status_string ?? '',
                color: _deliveryStatusColor(details.delivery_status),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
          ),
          if (isCancelled)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: MyTheme.brick_red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: MyTheme.brick_red.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cancel_rounded,
                    color: MyTheme.brick_red,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      details.delivery_status_string ??
                          local.cancelled_delivery_ucf,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.brick_red,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                Row(
                  children: List.generate(steps.length * 2 - 1, (i) {
                    if (i.isOdd) {
                      final int lineIndex = i ~/ 2;
                      final bool isLineCompleted = activeStep > lineIndex;
                      return Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isLineCompleted
                                ? MyTheme.green
                                : MyTheme.light_grey,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }
                    final int stepIndex = i ~/ 2;
                    final bool isCompleted = activeStep > stepIndex;
                    final bool isCurrent = activeStep == stepIndex;
                    final bool isReached = activeStep >= stepIndex;

                    return Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCompleted
                            ? MyTheme.green
                            : isCurrent
                                ? MyTheme.accent_color
                                : MyTheme.mainColor,
                        border: Border.all(
                          color: isCompleted
                              ? MyTheme.green
                              : isCurrent
                                  ? MyTheme.accent_color
                                  : MyTheme.textfield_grey,
                          width: isCurrent ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        isCompleted ? Icons.check_rounded : steps[stepIndex].icon,
                        size: 17,
                        color: isReached ? MyTheme.white : MyTheme.grey_153,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: List.generate(steps.length, (index) {
                    final bool isCurrent = activeStep == index;
                    final bool isReached = activeStep >= index;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          steps[index].label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            fontWeight:
                                isCurrent ? FontWeight.w700 : FontWeight.w500,
                            color: isCurrent
                                ? MyTheme.accent_color
                                : isReached
                                    ? MyTheme.dark_font_grey
                                    : MyTheme.grey_153,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildShippingAndPaymentCard(
    AppLocalizations local,
    DetailedOrder details,
  ) {
    final shippingAddress = details.shipping_address;
    final pickupPoint = details.pickupPoint;
    final bool hasLocationBlock =
        shippingAddress != null || pickupPoint != null;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.local_shipping_outlined,
            title: _isArabic ? 'معلومات الشحن والدفع' : 'Shipping & Payment',
          ),
          const SizedBox(height: 14),
          _buildInfoRow(
            label: local.shipping_method_ucf,
            value: details.shipping_type_string ?? '-',
          ),
          const SizedBox(height: 10),
          _buildInfoRow(
            label: local.payment_method_ucf,
            value: details.payment_type ?? '-',
          ),
          if (hasLocationBlock) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(
                height: 1,
                thickness: 1,
                color: MyTheme.light_grey,
              ),
            ),
            Row(
              children: [
                Icon(
                  shippingAddress != null
                      ? Icons.location_on_outlined
                      : Icons.store_mall_directory_outlined,
                  size: 18,
                  color: MyTheme.accent_color,
                ),
                const SizedBox(width: 6),
                Text(
                  shippingAddress != null
                      ? local.shipping_address_ucf
                      : local.pickup_point_ucf,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (shippingAddress != null) ...[
              if ((shippingAddress.name ?? '').trim().isNotEmpty)
                _buildAddressLine(local.name_ucf, shippingAddress.name!.trim()),
              if ((shippingAddress.email ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.email_ucf,
                  shippingAddress.email!.trim(),
                  isLtrValue: true,
                ),
              if ((shippingAddress.address ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.address_ucf,
                  shippingAddress.address!.trim(),
                ),
              if (_formatAddressRegion(shippingAddress).isNotEmpty)
                _buildAddressLine(
                  local.city_ucf,
                  _formatAddressRegion(shippingAddress),
                ),
              if ((shippingAddress.postal_code ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.postal_code,
                  shippingAddress.postal_code!.trim(),
                  isLtrValue: true,
                ),
              if ((shippingAddress.phone ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.phone_ucf,
                  shippingAddress.phone!.trim(),
                  isLtrValue: true,
                ),
            ] else if (pickupPoint != null) ...[
              if ((pickupPoint.name ?? '').trim().isNotEmpty)
                _buildAddressLine(local.name_ucf, pickupPoint.name!.trim()),
              if ((pickupPoint.address ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.address_ucf,
                  pickupPoint.address!.trim(),
                ),
              if ((pickupPoint.phone ?? '').trim().isNotEmpty)
                _buildAddressLine(
                  local.phone_ucf,
                  pickupPoint.phone!.trim(),
                  isLtrValue: true,
                ),
            ],
          ],
        ],
      ),
    );
  }

  String _formatAddressRegion(ShippingAddress address) {
    final parts = <String>[
      if ((address.city ?? '').trim().isNotEmpty) address.city!.trim(),
      if ((address.state ?? '').trim().isNotEmpty) address.state!.trim(),
      if ((address.country ?? '').trim().isNotEmpty) address.country!.trim(),
    ];
    return parts.join('، ');
  }

  Widget _buildInfoRow({
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: MyTheme.font_grey,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: MyTheme.dark_font_grey,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAddressLine(
    String label,
    String value, {
    bool isLtrValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: MyTheme.grey_153,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: isLtrValue
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        value,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                  )
                : Text(
                    value,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: MyTheme.dark_font_grey,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderedProductsCard(AppLocalizations local) {
    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.shopping_bag_outlined,
            title: local.ordered_product_ucf,
            trailing: _orderItemsInit && _orderedItemList.isNotEmpty
                ? Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_orderedItemList.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.accent_color,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          if (!_orderItemsInit)
            Shimmer.fromColors(
              baseColor: MyTheme.shimmer_base,
              highlightColor: MyTheme.shimmer_highlighted,
              child: Column(
                children: List.generate(
                  2,
                  (index) => Padding(
                    padding: EdgeInsets.only(bottom: index == 0 ? 12 : 0),
                    child: Container(
                      height: 62,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (_itemsError && _orderedItemList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: MyTheme.brick_red,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isArabic
                          ? 'تعذر تحميل المنتجات'
                          : 'Could not load ordered items',
                      style: const TextStyle(
                        fontSize: 13,
                        color: MyTheme.font_grey,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _fetchOrderedItems,
                    style: TextButton.styleFrom(
                      foregroundColor: MyTheme.accent_color,
                      minimumSize: const Size(44, 44),
                    ),
                    child: Text(
                      _isArabic ? 'إعادة' : 'Retry',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.accent_color,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (_orderedItemList.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  local.no_item_ordered,
                  style: const TextStyle(
                    fontSize: 13,
                    color: MyTheme.font_grey,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _orderedItemList.length,
              separatorBuilder: (_, __) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: MyTheme.light_grey,
                ),
              ),
              itemBuilder: (context, index) =>
                  _buildOrderedProductRow(local, _orderedItemList[index]),
            ),
        ],
      ),
    );
  }

  Color _refundStatusColor(int? status) {
    if (status == 0) {
      return MyTheme.accent_color;
    } else if (status == 2) {
      return MyTheme.golden;
    } else if (status == 1) {
      return MyTheme.green;
    }
    return MyTheme.font_grey;
  }

  Widget _buildOrderedProductRow(AppLocalizations local, OrderItem item) {
    final String variation = (item.variation ?? '').trim();
    final bool canAskRefund =
        (item.refund_section ?? false) && (item.refund_button ?? false);
    final bool hasRefundLabel =
        (item.refund_section ?? false) &&
            (item.refund_label ?? '').trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.product_name ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: MyTheme.dark_font_grey,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.mainColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${item.quantity ?? 1}×',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
            ),
            if (variation.isNotEmpty) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  variation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: MyTheme.font_grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ] else
              const Spacer(),
            const SizedBox(width: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                _formatAmount(item.price),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ],
        ),
        if (canAskRefund || hasRefundLabel) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (canAskRefund)
                Material(
                  color: MyTheme.accent_color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _onTapAskRefund(
                      item.id,
                      item.product_name ?? '',
                      _orderDetails?.code ?? '',
                    ),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.rotate_left_rounded,
                            size: 16,
                            color: MyTheme.accent_color,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            local.ask_for_refund_ucf,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: MyTheme.accent_color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (hasRefundLabel) ...[
                if (canAskRefund) const SizedBox(width: 8),
                _buildStatusPill(
                  icon: Icons.assignment_return_outlined,
                  label:
                      '${local.refund_status_ucf}: ${item.refund_label!.trim()}',
                  color: _refundStatusColor(item.refund_request_status),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCostSummaryCard(AppLocalizations local, DetailedOrder details) {
    final String taxText = _formatAmount(details.tax);
    final double? parsedTax = _extractNumericAmount(formattedAmount: details.tax);
    final bool showTax = taxText.isNotEmpty && parsedTax != null && parsedTax > 0;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            icon: Icons.receipt_outlined,
            title: _isArabic ? 'ملخص الفاتورة' : 'Order Summary',
          ),
          const SizedBox(height: 14),
          _buildSummaryRow(
            label: local.sub_total_all_capital,
            value: _formatAmount(details.subtotal),
          ),
          const SizedBox(height: 9),
          _buildSummaryRow(
            label: local.shipping_cost_all_capital,
            value: _formatAmount(details.shipping_cost),
          ),
          if (showTax) ...[
            const SizedBox(height: 9),
            _buildSummaryRow(
              label: local.tax_all_capital,
              value: taxText,
            ),
          ],
          const SizedBox(height: 9),
          _buildSummaryRow(
            label: local.discount_all_capital,
            value: _formatAmount(details.coupon_discount),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  local.grand_total_all_capital,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  _formatAmount(details.grand_total),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: MyTheme.font_grey,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsCard(AppLocalizations local, DetailedOrder details) {
    final bool canPayOrCancel =
        details.delivery_status == 'pending' &&
            details.payment_status == 'unpaid';
    final bool canOfflinePay = details.manually_payable == true;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canPayOrCancel) ...[
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _makeRePayment,
                icon: const Icon(
                  Icons.payment_rounded,
                  size: 19,
                  color: MyTheme.white,
                ),
                label: Text(
                  local.make_payment_ucf,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: MyTheme.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => _showCancelDialog(details.id),
                icon: const Icon(
                  Icons.cancel_outlined,
                  size: 19,
                  color: MyTheme.brick_red,
                ),
                label: Text(
                  local.cancel_order_ucf,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.brick_red,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MyTheme.brick_red,
                  side: BorderSide(
                    color: MyTheme.brick_red.withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (canOfflinePay) ...[
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: _onPressOfflinePaymentButton,
                icon: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 19,
                  color: MyTheme.dark_font_grey,
                ),
                label: Text(
                  local.make_offline_payment_ucf,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.soft_accent_color,
                  foregroundColor: MyTheme.dark_font_grey,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () => _onPressReorder(details.id),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: MyTheme.accent_color,
                    ),
                    label: Text(
                      local.re_order_ucf,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.accent_color,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MyTheme.accent_color,
                      side: BorderSide(
                        color: MyTheme.accent_color.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: _isDownloadingInvoice
                        ? null
                        : () => _downloadInvoice(details.id),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MyTheme.dark_font_grey,
                      side: BorderSide(color: MyTheme.textfield_grey),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isDownloadingInvoice
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: MyTheme.accent_color,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.file_download_outlined,
                                size: 18,
                                color: MyTheme.dark_font_grey,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  local.invoice_ucf,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: MyTheme.dark_font_grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
