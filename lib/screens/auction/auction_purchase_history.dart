import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/auction_products_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/orders/order_details.dart';
import 'package:flutter/material.dart';
import 'package:one_context/one_context.dart';

class PaymentStatus {
  String option_key;
  String name;

  PaymentStatus(this.option_key, this.name);

  static List<PaymentStatus> getPaymentStatusList([BuildContext? ctx]) {
    final targetContext = ctx ?? OneContext().context;
    if (targetContext == null) {
      return <PaymentStatus>[
        PaymentStatus('', 'All'),
        PaymentStatus('paid', 'Paid'),
        PaymentStatus('unpaid', 'Unpaid'),
      ];
    }
    final local = AppLocalizations.of(targetContext);
    return <PaymentStatus>[
      PaymentStatus('', local.all_ucf),
      PaymentStatus('paid', local.paid_ucf),
      PaymentStatus('unpaid', local.unpaid_ucf),
    ];
  }
}

class DeliveryStatus {
  String option_key;
  String name;

  DeliveryStatus(this.option_key, this.name);

  static List<DeliveryStatus> getDeliveryStatusList([BuildContext? ctx]) {
    final targetContext = ctx ?? OneContext().context;
    if (targetContext == null) {
      return <DeliveryStatus>[
        DeliveryStatus('', 'All'),
        DeliveryStatus('confirmed', 'Confirmed'),
        DeliveryStatus('on_the_way', 'On the way'),
        DeliveryStatus('delivered', 'Delivered'),
      ];
    }
    final local = AppLocalizations.of(targetContext);
    return <DeliveryStatus>[
      DeliveryStatus('', local.all_ucf),
      DeliveryStatus('confirmed', local.confirmed_ucf),
      DeliveryStatus('on_the_way', local.on_the_way_ucf),
      DeliveryStatus('delivered', local.delivered_ucf),
    ];
  }
}

class AuctionPurchaseHistory extends StatefulWidget {
  const AuctionPurchaseHistory({super.key});

  @override
  State<AuctionPurchaseHistory> createState() => _AuctionPurchaseHistoryState();
}

class _AuctionPurchaseHistoryState extends State<AuctionPurchaseHistory>
    with SafeSetStateMixin<AuctionPurchaseHistory> {
  final ScrollController _scrollController = ScrollController();

  int _page = 1;
  bool _isDataFetch = false;
  bool _hasError = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _filtersInitialized = false;
  List<dynamic> _purchaseList = [];

  List<PaymentStatus> _paymentStatusList = [];
  List<DeliveryStatus> _deliveryStatusList = [];
  PaymentStatus? _selectedPaymentStatus;
  DeliveryStatus? _selectedDeliveryStatus;

  void _initFilters(BuildContext context) {
    if (_filtersInitialized) return;
    _filtersInitialized = true;
    _paymentStatusList = PaymentStatus.getPaymentStatusList(context);
    _deliveryStatusList = DeliveryStatus.getDeliveryStatusList(context);
    _selectedPaymentStatus = _paymentStatusList.first;
    _selectedDeliveryStatus = _deliveryStatusList.first;
  }

  bool get _hasActiveFilters =>
      (_selectedPaymentStatus?.option_key.isNotEmpty ?? false) ||
      (_selectedDeliveryStatus?.option_key.isNotEmpty ?? false);

  Future<void> _onRefresh() async {
    cleanAll();
    if (_paymentStatusList.isNotEmpty) {
      _selectedPaymentStatus = _paymentStatusList.first;
    }
    if (_deliveryStatusList.isNotEmpty) {
      _selectedDeliveryStatus = _deliveryStatusList.first;
    }
    setState(() {});
    await fetchAll();
  }

  void cleanAll() {
    _isDataFetch = false;
    _hasError = false;
    _isLoadingMore = false;
    _hasMore = true;
    _purchaseList = [];
    _page = 1;
    setState(() {});
  }

  Future<void> getPurchaseList({bool isLoadMore = false}) async {
    if (isLoadMore && (_isLoadingMore || !_hasMore)) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final purchaseListResponse =
          await AuctionProductsRepository().getAuctionPurchaseHistory(
        page: _page,
        payment_status: _selectedPaymentStatus?.option_key ?? '',
        delivery_status: _selectedDeliveryStatus?.option_key ?? '',
      );
      if (!mounted) return;

      final fetched = purchaseListResponse.data ?? <dynamic>[];
      setState(() {
        if (_page == 1) {
          _purchaseList = List<dynamic>.from(fetched);
        } else {
          _purchaseList.addAll(fetched);
        }
        _isLoadingMore = false;
        _isDataFetch = true;
        _hasError = false;
        _hasMore = fetched.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Failed to load auction purchase history: $e');
      if (!mounted) return;
      if (isLoadMore && _page > 1) {
        _page--;
      }
      setState(() {
        _isLoadingMore = false;
        _isDataFetch = true;
        if (_purchaseList.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  void scrollControllerPosition() {
    _scrollController.addListener(() {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent - 180 &&
          !_isLoadingMore &&
          _isDataFetch &&
          _hasMore) {
        _page++;
        getPurchaseList(isLoadMore: true);
      }
    });
  }

  Future<void> fetchAll() async {
    await getPurchaseList();
  }

  @override
  void initState() {
    super.initState();
    scrollControllerPosition();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initFilters(context);
      setState(() {});
      fetchAll();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _initFilters(context);
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: Column(
          children: [
            buildFilterBar(context),
            Expanded(
              child: RefreshIndicator(
                color: MyTheme.accent_color,
                backgroundColor: MyTheme.white,
                onRefresh: _onRefresh,
                child: buildAuctionPurchaseList(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0.0,
      elevation: 0.0,
      centerTitle: false,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Text(
        AppLocalizations.of(context).auction_purchase_history_ucf,
        style: TextStyle(
          fontSize: 17,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget buildFilterBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: _buildFilterBox<PaymentStatus>(
              label: AppLocalizations.of(context).payment_status_ucf,
              value: _selectedPaymentStatus,
              items: _paymentStatusList
                  .map(
                    (item) => DropdownMenuItem<PaymentStatus>(
                      value: item,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (selectedFilter) {
                if (selectedFilter == null) return;
                setState(() => _selectedPaymentStatus = selectedFilter);
                cleanAll();
                fetchAll();
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildFilterBox<DeliveryStatus>(
              label: AppLocalizations.of(context).delivery_status_ucf,
              value: _selectedDeliveryStatus,
              items: _deliveryStatusList
                  .map(
                    (item) => DropdownMenuItem<DeliveryStatus>(
                      value: item,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (selectedFilter) {
                if (selectedFilter == null) return;
                setState(() => _selectedDeliveryStatus = selectedFilter);
                cleanAll();
                fetchAll();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBox<T>({
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: MyTheme.light_grey),
      ),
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
              color: MyTheme.font_grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isDense: true,
              isExpanded: true,
              dropdownColor: MyTheme.white,
              borderRadius: BorderRadius.circular(12),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: MyTheme.dark_font_grey,
                size: 18,
              ),
              value: value,
              items: items,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildAuctionPurchaseList(BuildContext context) {
    if (!_isDataFetch) {
      return buildOrderShimmer();
    }

    if (_hasError && _purchaseList.isEmpty) {
      return _buildErrorState(context);
    }

    if (_purchaseList.isEmpty) {
      return _buildEmptyState(context);
    }

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: _purchaseList.length + (_isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == _purchaseList.length) {
          return moreProductLoading();
        }
        return Material(
          color: MyTheme.white,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => OrderDetails(
                    id: _purchaseList[index].id,
                  ),
                ),
              );
            },
            child: buildOrderListItemCard(index),
          ),
        );
      },
    );
  }

  String _formatStatusLabel(dynamic rawStatus) {
    final text = (rawStatus ?? '').toString().trim();
    if (text.isEmpty) return '-';
    return text[0].toUpperCase() + text.substring(1);
  }

  Widget buildOrderListItemCard(int index) {
    final item = _purchaseList[index];
    final paymentStatusRaw = (item.paymentStatus ?? '').toString().trim();
    final isPaid = paymentStatusRaw.toLowerCase() == 'paid';
    final amountText =
        (item.amount ?? '').toString().isNotEmpty ? convertPrice(item.amount!) : '-';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.code ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                amountText,
                style: TextStyle(
                  color: MyTheme.dark_font_grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: MyTheme.font_grey,
              ),
              const SizedBox(width: 6),
              Text(
                item.date ?? '-',
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isPaid ? MyTheme.green : MyTheme.brick_red)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${AppLocalizations.of(context).payment_status_ucf}: ${_formatStatusLabel(paymentStatusRaw)}',
                  style: TextStyle(
                    color: isPaid ? MyTheme.green : MyTheme.brick_red,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: MyTheme.mainColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${AppLocalizations.of(context).delivery_status_ucf}: ${item.deliveryStatus ?? '-'}',
                  style: const TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 30,
                  color: MyTheme.accent_color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                LangText(context).local.no_data_is_available,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              if (_hasActiveFilters) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MyTheme.accent_color,
                    foregroundColor: MyTheme.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _onRefresh,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: Text(
                    isRtl ? 'إعادة ضبط الفلاتر' : 'Reset filters',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: MyTheme.brick_red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  size: 30,
                  color: MyTheme.brick_red,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).network_error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.dark_font_grey,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MyTheme.accent_color,
                  foregroundColor: MyTheme.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  isRtl ? 'إعادة المحاولة' : 'Retry',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget moreProductLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: MyTheme.accent_color,
          ),
        ),
      ),
    );
  }

  Widget buildOrderShimmer() {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ShimmerHelper().buildBasicShimmer(
          height: 100.0,
          width: double.infinity,
        ),
      ),
    );
  }
}
