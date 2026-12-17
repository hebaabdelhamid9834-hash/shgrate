import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/order_mini_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/order_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:one_context/one_context.dart';
import 'package:shimmer/shimmer.dart';

class PaymentStatus {
  String option_key;
  String name;

  PaymentStatus(this.option_key, this.name);

  static List<PaymentStatus> getPaymentStatusList([BuildContext? context]) {
    final ctx = context ?? OneContext().context;
    final local = ctx != null ? AppLocalizations.of(ctx) : null;
    final bool isAr = (app_language.$ ?? 'ar') == 'ar';
    return <PaymentStatus>[
      PaymentStatus('', local?.all_ucf ?? (isAr ? 'الجميع' : 'All')),
      PaymentStatus('paid', local?.paid_ucf ?? (isAr ? 'مدفوع' : 'Paid')),
      PaymentStatus(
        'unpaid',
        local?.unpaid_ucf ?? (isAr ? 'غير مدفوع' : 'Unpaid'),
      ),
    ];
  }
}

class DeliveryStatus {
  String option_key;
  String name;

  DeliveryStatus(this.option_key, this.name);

  static List<DeliveryStatus> getDeliveryStatusList([BuildContext? context]) {
    final ctx = context ?? OneContext().context;
    final local = ctx != null ? AppLocalizations.of(ctx) : null;
    final bool isAr = (app_language.$ ?? 'ar') == 'ar';
    return <DeliveryStatus>[
      DeliveryStatus('', local?.all_ucf ?? (isAr ? 'الجميع' : 'All')),
      DeliveryStatus(
        'confirmed',
        local?.confirmed_ucf ?? (isAr ? 'مؤكد' : 'Confirmed'),
      ),
      DeliveryStatus(
        'on_the_way',
        local?.on_the_way_ucf ?? (isAr ? 'في الطريق' : 'On The Way'),
      ),
      DeliveryStatus(
        'delivered',
        local?.delivered_ucf ?? (isAr ? 'تم التوصيل' : 'Delivered'),
      ),
    ];
  }
}

class OrderList extends StatefulWidget {
  const OrderList({super.key, this.from_checkout = false});
  final bool from_checkout;

  @override
  _OrderListState createState() => _OrderListState();
}

class _OrderListState extends State<OrderList>
    with SafeSetStateMixin<OrderList> {
  final ScrollController _scrollController = ScrollController();

  final List<Order> _orderList = [];
  bool _isInitial = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  int _page = 1;
  int _totalData = 0;
  int _requestToken = 0;

  String _selectedPaymentKey = '';
  String _selectedDeliveryKey = '';

  bool get _hasActiveFilters =>
      _selectedPaymentKey.isNotEmpty || _selectedDeliveryKey.isNotEmpty;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchData(resetList: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_isInitial || _isLoadingMore || _hasError) return;
    if (_orderList.length >= _totalData) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 140) {
      _page++;
      _fetchData(resetList: false);
    }
  }

  Future<void> _fetchData({required bool resetList}) async {
    final int token = resetList ? ++_requestToken : _requestToken;

    if (resetList) {
      setState(() {
        _orderList.clear();
        _isInitial = true;
        _isLoadingMore = false;
        _hasError = false;
        _page = 1;
        _totalData = 0;
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final OrderMiniResponse orderResponse =
          await OrderRepository().getOrderList(
        page: _page,
        payment_status: _selectedPaymentKey,
        delivery_status: _selectedDeliveryKey,
      );

      if (!mounted || token != _requestToken) return;

      final List<Order> incoming = orderResponse.orders ?? <Order>[];
      setState(() {
        _orderList.addAll(incoming);
        _isInitial = false;
        _isLoadingMore = false;
        _hasError = false;
        _totalData = orderResponse.meta?.total ?? _orderList.length;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      if (resetList) {
        setState(() {
          _isInitial = false;
          _isLoadingMore = false;
          _hasError = true;
        });
      } else {
        if (_page > 1) _page--;
        setState(() {
          _isLoadingMore = false;
        });
        AppSnackBar.error(
          _isArabic
              ? 'تعذر تحميل المزيد من الطلبات، حاول مرة أخرى'
              : 'Could not load more orders, please try again',
          context: context,
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    await _fetchData(resetList: true);
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPaymentKey = '';
      _selectedDeliveryKey = '';
    });
    _fetchData(resetList: true);
  }

  void _goToHome() {
    HapticFeedback.lightImpact();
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
    }
  }

  void _handleBackNavigation() {
    if (widget.from_checkout) {
      _goToHome();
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

  Future<void> _openFilterBottomSheet<T>({
    required String title,
    required List<T> items,
    required String selectedKey,
    required String Function(T item) keyOf,
    required String Function(T item) labelOf,
    required ValueChanged<String> onSelected,
  }) async {
    HapticFeedback.selectionClick();
    final bool isRtl = app_language_rtl.$ ?? true;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: const BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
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
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...items.map((item) {
                      final key = keyOf(item);
                      final label = labelOf(item);
                      final bool isSelected = key == selectedKey;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: isSelected
                              ? MyTheme.accent_color.withValues(alpha: 0.08)
                              : MyTheme.mainColor,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(sheetContext).pop();
                              if (key != selectedKey) {
                                onSelected(key);
                              }
                            },
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? MyTheme.accent_color
                                      : MyTheme.light_grey,
                                  width: isSelected ? 1.2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? MyTheme.accent_color
                                            : MyTheme.dark_font_grey,
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 20,
                                      color: MyTheme.accent_color,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);
    final paymentItems = PaymentStatus.getPaymentStatusList(context);
    final deliveryItems = DeliveryStatus.getDeliveryStatusList(context);

    final selectedPayment = paymentItems.firstWhere(
      (e) => e.option_key == _selectedPaymentKey,
      orElse: () => paymentItems.first,
    );
    final selectedDelivery = deliveryItems.firstWhere(
      (e) => e.option_key == _selectedDeliveryKey,
      orElse: () => deliveryItems.first,
    );

    return PopScope(
      canPop: !widget.from_checkout,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.from_checkout) {
          _goToHome();
        }
      },
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          appBar: _buildAppBar(context, local),
          body: Column(
            children: [
              _buildFiltersBar(
                context: context,
                local: local,
                paymentItems: paymentItems,
                deliveryItems: deliveryItems,
                selectedPayment: selectedPayment,
                selectedDelivery: selectedDelivery,
              ),
              Expanded(
                child: _buildBody(context, local, isRtl),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    AppLocalizations local,
  ) {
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
      title: Row(
        children: [
          Flexible(
            child: Text(
              local.purchase_history_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isInitial && _totalData > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$_totalData',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (_hasActiveFilters)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: TextButton(
              onPressed: _clearFilters,
              style: TextButton.styleFrom(
                foregroundColor: MyTheme.accent_color,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                _isArabic ? 'مسح الفلتر' : 'Reset',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFiltersBar({
    required BuildContext context,
    required AppLocalizations local,
    required List<PaymentStatus> paymentItems,
    required List<DeliveryStatus> deliveryItems,
    required PaymentStatus selectedPayment,
    required DeliveryStatus selectedDelivery,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: _buildFilterButton(
              label: local.payment_status_ucf,
              value: selectedPayment.name,
              icon: Icons.payments_outlined,
              isActive: _selectedPaymentKey.isNotEmpty,
              onTap: () => _openFilterBottomSheet<PaymentStatus>(
                title: local.payment_status_ucf,
                items: paymentItems,
                selectedKey: _selectedPaymentKey,
                keyOf: (item) => item.option_key,
                labelOf: (item) => item.name,
                onSelected: (key) {
                  setState(() {
                    _selectedPaymentKey = key;
                  });
                  _fetchData(resetList: true);
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildFilterButton(
              label: local.delivery_status_ucf,
              value: selectedDelivery.name,
              icon: Icons.local_shipping_outlined,
              isActive: _selectedDeliveryKey.isNotEmpty,
              onTap: () => _openFilterBottomSheet<DeliveryStatus>(
                title: local.delivery_status_ucf,
                items: deliveryItems,
                selectedKey: _selectedDeliveryKey,
                keyOf: (item) => item.option_key,
                labelOf: (item) => item.name,
                onSelected: (key) {
                  setState(() {
                    _selectedDeliveryKey = key;
                  });
                  _fetchData(resetList: true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterButton({
    required String label,
    required String value,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? MyTheme.accent_color : MyTheme.light_grey,
              width: isActive ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isActive
                      ? MyTheme.accent_color.withValues(alpha: 0.12)
                      : MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isActive ? MyTheme.accent_color : MyTheme.dark_grey,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: MyTheme.grey_153,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isActive
                            ? MyTheme.accent_color
                            : MyTheme.dark_font_grey,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: isActive ? MyTheme.accent_color : MyTheme.grey_153,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations local,
    bool isRtl,
  ) {
    if (_isInitial && _orderList.isEmpty) {
      return _buildShimmerList();
    }

    if (_hasError && _orderList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.wifi_off_rounded,
            iconColor: MyTheme.brick_red,
            iconBg: MyTheme.brick_red.withValues(alpha: 0.10),
            title: _isArabic ? 'تعذر تحميل الطلبات' : 'Unable to load orders',
            subtitle: _isArabic
                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
                : 'Please check your connection and try again.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: () => _fetchData(resetList: true),
          ),
        ),
      );
    }

    if (_orderList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: _hasActiveFilters
                ? Icons.filter_alt_off_outlined
                : Icons.receipt_long_outlined,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: _hasActiveFilters
                ? (_isArabic
                    ? 'لا توجد طلبات مطابقة للفلتر'
                    : 'No orders match these filters')
                : local.no_data_is_available,
            subtitle: _hasActiveFilters
                ? (_isArabic
                    ? 'جرّب تغيير حالة الدفع أو التوصيل أو مسح الفلاتر.'
                    : 'Try changing the payment or delivery filter.')
                : (_isArabic
                    ? 'ستظهر هنا جميع طلباتك فور إتمام أول عملية شراء.'
                    : 'Your completed orders will appear right here.'),
            actionLabel: _hasActiveFilters
                ? (_isArabic ? 'مسح الفلاتر' : 'Clear filters')
                : (_isArabic ? 'تصفح المنتجات' : 'Start shopping'),
            onAction: _hasActiveFilters ? _clearFilters : _goToHome,
          ),
        ),
      );
    }

    final bool showFooter =
        _isLoadingMore || (_orderList.length >= _totalData && _totalData > 4);

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onRefresh,
      child: ListView.separated(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: _orderList.length + (showFooter ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == _orderList.length) {
            return _buildListFooter(local);
          }
          return _buildOrderCard(
            context: context,
            local: local,
            order: _orderList[index],
            isRtl: isRtl,
          );
        },
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Shimmer.fromColors(
            baseColor: MyTheme.shimmer_base,
            highlightColor: MyTheme.shimmer_highlighted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 14,
                            width: 130,
                            decoration: BoxDecoration(
                              color: MyTheme.white,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 11,
                            width: 90,
                            decoration: BoxDecoration(
                              color: MyTheme.white,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 16,
                      width: 72,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      height: 26,
                      width: 90,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 26,
                      width: 105,
                      decoration: BoxDecoration(
                        color: MyTheme.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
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
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: iconColor),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: MyTheme.font_grey,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 46,
            child: ElevatedButton(
              onPressed: onAction,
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
                actionLabel,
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
    );
  }

  Widget _buildListFooter(AppLocalizations local) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: _isLoadingMore
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MyTheme.accent_color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    local.loading_more_orders_ucf,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: MyTheme.font_grey,
                    ),
                  ),
                ],
              )
            : Text(
                local.no_more_orders_ucf,
                style: const TextStyle(
                  fontSize: 12,
                  color: MyTheme.grey_153,
                ),
              ),
      ),
    );
  }

  Color _deliveryColor(String? status) {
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

  IconData _deliveryIcon(String? status) {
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
          Icon(icon, size: 13.5, color: color),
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

  Widget _buildOrderCard({
    required BuildContext context,
    required AppLocalizations local,
    required Order order,
    required bool isRtl,
  }) {
    final bool isPaid = order.payment_status == 'paid';
    final Color paymentColor = isPaid ? MyTheme.green : MyTheme.brick_red;
    final IconData paymentIcon =
        isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded;
    final Color deliveryColor = _deliveryColor(order.delivery_status);
    final IconData deliveryIcon = _deliveryIcon(order.delivery_status);

    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          HapticFeedback.lightImpact();
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetails(id: order.id),
            ),
          );
          if (mounted) {
            _fetchData(resetList: true);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 20,
                      color: MyTheme.accent_color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.code ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: MyTheme.dark_font_grey,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: MyTheme.grey_153,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                order.date ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MyTheme.grey_153,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          _formatAmount(order.grand_total),
                          style: const TextStyle(
                            color: MyTheme.accent_color,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Icon(
                        isRtl
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
                        size: 18,
                        color: MyTheme.grey_153,
                      ),
                    ],
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: MyTheme.light_grey,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildStatusPill(
                    icon: paymentIcon,
                    label:
                        '${local.payment_status_ucf}: ${order.payment_status_string ?? ''}',
                    color: paymentColor,
                  ),
                  _buildStatusPill(
                    icon: deliveryIcon,
                    label: order.delivery_status_string ?? '',
                    color: deliveryColor,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
