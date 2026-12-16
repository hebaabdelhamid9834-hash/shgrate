import 'package:active_ecommerce_cms_demo_app/custom/checkout_step_indicator.dart';
import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/custom/whatsapp_floating_button.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/file_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/customer_package_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/file_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/offline_payment_repository.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/offline_wallet_recharge_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:active_ecommerce_cms_demo_app/screens/package/packages.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wallet.dart';
import 'package:active_ecommerce_cms_demo_app/ui_elements/html_content_webview.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class OfflineScreen extends StatefulWidget {
  final int? order_id;
  final String? paymentInstruction;
  final String? paymentMethod;
  final PaymentFor? offLinePaymentFor;
  final int? offline_payment_id;
  final double? rechargeAmount;
  final dynamic packageId;

  const OfflineScreen({
    super.key,
    this.order_id,
    this.paymentInstruction,
    this.offLinePaymentFor,
    this.offline_payment_id,
    this.packageId = '0',
    this.paymentMethod,
    this.rechargeAmount,
  });

  @override
  State<OfflineScreen> createState() => _OfflineState();
}

class _OfflineState extends State<OfflineScreen> with SafeSetStateMixin<OfflineScreen>{
  final ScrollController _mainScrollController = ScrollController();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _trxIdController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  XFile? _photoFile;
  String? _photoPath = '';
  int? _photoUploadId = 0;

  bool _isSubmitting = false;
  bool _isUploadingPhoto = false;
  BuildContext? _loadingDialogContext;

  @override
  void initState() {
    super.initState();
    final amount = widget.rechargeAmount;
    _amountController.text =
        (amount != null && amount > 0) ? amount.toString() : '';
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _amountController.dispose();
    _nameController.dispose();
    _trxIdController.dispose();
    super.dispose();
  }

  void _syncWhatsAppOffset() {
    if (WhatsAppFloatingButton.extraBottomOffsetNotifier.value == 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      WhatsAppFloatingButton.extraBottomOffsetNotifier.value = 0.0;
    });
  }

  Future<void> _onPageRefresh() async {
    reset();
  }

  void reset() {
    _amountController.clear();
    _nameController.clear();
    _trxIdController.clear();
    _photoPath = '';
    _photoUploadId = 0;
    setState(() {});
  }

  void _closeLoadingDialog() {
    final dialogCtx = _loadingDialogContext;
    _loadingDialogContext = null;
    if (dialogCtx != null && dialogCtx.mounted) {
      Navigator.of(dialogCtx).pop();
    }
  }

  Future<void> onPressSubmit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    final amount = _amountController.text.trim();
    final name = _nameController.text.trim();
    final trxId = _trxIdController.text.trim();

    if (amount.isEmpty || name.isEmpty || trxId.isEmpty) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).amount_name_and_transaction_id_are_necessary,
      );
      return;
    }

    if ((_photoPath ?? '').isEmpty || _photoUploadId == 0) {
      ToastComponent.showDialog(
        AppLocalizations.of(context).photo_proof_is_necessary,
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    loading();

    try {
      if (widget.offLinePaymentFor == PaymentFor.WalletRecharge) {
        final submitResponse = await OfflineWalletRechargeRepository()
            .getOfflineWalletRechargeResponse(
          amount: amount,
          name: name,
          trx_id: trxId,
          photo: _photoUploadId,
        );
        _closeLoadingDialog();
        if (!mounted) return;

        ToastComponent.showDialog(submitResponse.message);
        if (submitResponse.result == true) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Wallet(from_recharge: true)),
          );
        }
      } else if (widget.offLinePaymentFor == PaymentFor.ManualPayment) {
        final submitResponse = await OfflinePaymentRepository()
            .getOfflinePaymentSubmitResponse(
          order_id: widget.order_id,
          amount: amount,
          name: name,
          trx_id: trxId,
          photo: _photoUploadId,
        );
        _closeLoadingDialog();
        if (!mounted) return;

        ToastComponent.showDialog(submitResponse.message);
        if (submitResponse.result == true) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  OrderDetails(id: widget.order_id, go_back: false),
            ),
          );
        }
      } else if (widget.offLinePaymentFor == PaymentFor.PackagePay) {
        final submitResponse =
            await CustomerPackageRepository().offlinePackagePayment(
          packageId: widget.packageId,
          method: widget.paymentMethod,
          trx_id: trxId,
          photo: _photoUploadId,
        );
        _closeLoadingDialog();
        if (!mounted) return;

        ToastComponent.showDialog(submitResponse.message);
        if (submitResponse.result == true) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => UpdatePackage(goHome: true)),
          );
        }
      } else {
        _closeLoadingDialog();
      }
    } catch (_) {
      _closeLoadingDialog();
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

  Future<void> onPickPhoto(BuildContext context) async {
    if (_isUploadingPhoto) return;
    final l10n = AppLocalizations.of(context);
    try {
      _photoFile = await _picker.pickImage(source: ImageSource.gallery);
      if (!mounted) return;

      if (_photoFile == null) {
        ToastComponent.showDialog(
          l10n.no_file_is_chosen,
        );
        return;
      }

      setState(() {
        _isUploadingPhoto = true;
      });

      final String base64Image = FileHelper.getBase64FormateFile(_photoFile!.path);
      final String fileName = _photoFile!.path.split('/').last;

      final imageUpdateResponse =
          await FileRepository().getSimpleImageUploadResponse(
        base64Image,
        fileName,
      );
      if (!mounted) return;

      if (imageUpdateResponse.result == false) {
        ToastComponent.showDialog(imageUpdateResponse.message);
        return;
      }

      ToastComponent.showDialog(imageUpdateResponse.message);
      setState(() {
        _photoPath = imageUpdateResponse.path;
        _photoUploadId = imageUpdateResponse.upload_id;
      });
    } catch (_) {
      if (mounted) {
        ToastComponent.showDialog(l10n.network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.of(context)?.isCurrent ?? true) {
      _syncWhatsAppOffset();
    }

    final bool isRtl = app_language_rtl.$ ?? true;
    final bool isLoggedIn = is_logged_in.$ == true;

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
            AppLocalizations.of(context).make_offline_payment_ucf,
            style: TextStyle(
              fontSize: 16,
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        bottomNavigationBar: isLoggedIn
            ? CheckoutBottomActionBar(
                buttonLabel: AppLocalizations.of(context).submit_ucf,
                isLoading: _isSubmitting,
                onPressed: onPressSubmit,
              )
            : null,
        body: _buildBody(context, isLoggedIn),
      ),
    );
  }

  Widget _buildBody(BuildContext context, bool isLoggedIn) {
    if (!isLoggedIn) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: CheckoutStateCard(
          icon: Icons.lock_outline_rounded,
          title: AppLocalizations.of(context).you_need_to_log_in,
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onPageRefresh,
      displacement: 12,
      child: SingleChildScrollView(
        controller: _mainScrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 108),
        child: Column(
          children: [
            if ((widget.paymentInstruction ?? '').trim().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MyTheme.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MyTheme.light_grey, width: 1),
                ),
                child: HtmlContentWebView(
                  html: widget.paymentInstruction ?? '<p></p>',
                ),
              ),
              const SizedBox(height: 14),
            ],
            _buildProfileForm(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileForm(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bool hasUploadedPhoto = (_photoPath ?? '').isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.all_marked_fields_are_mandatory,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.correctly_fill_up_the_necessary_information,
            style: const TextStyle(
              color: MyTheme.font_grey,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          _buildLabel('${l10n.amount_ucf} *'),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.next,
            decoration: _buildDecoration('0.000'),
          ),
          const SizedBox(height: 14),
          _buildLabel('${l10n.name_ucf} *'),
          TextField(
            controller: _nameController,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            decoration: _buildDecoration(l10n.enter_your_name),
          ),
          const SizedBox(height: 14),
          _buildLabel('${l10n.transaction_id_ucf} *'),
          TextField(
            controller: _trxIdController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: _buildDecoration('TRX-123456'),
          ),
          const SizedBox(height: 14),
          _buildLabel(
            '${l10n.photo_proof_ucf} * (${l10n.only_image_file_allowed})',
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasUploadedPhoto
                    ? MyTheme.accent_color
                    : MyTheme.light_grey,
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _isUploadingPhoto ? null : () => onPickPhoto(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: MyTheme.accent_color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: _isUploadingPhoto
                            ? const Padding(
                                padding: EdgeInsets.all(8),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: MyTheme.accent_color,
                                ),
                              )
                            : Icon(
                                hasUploadedPhoto
                                    ? Icons.check_circle_rounded
                                    : Icons.cloud_upload_outlined,
                                size: 20,
                                color: MyTheme.accent_color,
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          hasUploadedPhoto
                              ? l10n.selected_ucf
                              : l10n.photo_proof_ucf,
                          style: TextStyle(
                            color: hasUploadedPhoto
                                ? MyTheme.accent_color
                                : MyTheme.dark_font_grey,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: MyTheme.grey_153,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          color: MyTheme.dark_font_grey,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  InputDecoration _buildDecoration(String hint) {
    return InputDecoration(
      filled: true,
      fillColor: MyTheme.mainColor,
      isDense: true,
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: MyTheme.grey_153),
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
