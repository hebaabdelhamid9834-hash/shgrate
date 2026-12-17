import 'package:active_ecommerce_cms_demo_app/custom/enum_classes.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/reg_ex_inpur_formatter.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/wallet_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/checkout/checkout.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Wallet extends StatefulWidget {
  const Wallet({super.key, this.from_recharge = false});
  final bool from_recharge;

  @override
  _WalletState createState() => _WalletState();
}

class _WalletState extends State<Wallet> with SafeSetStateMixin<Wallet> {
  final _amountValidator = RegExInputFormatter.withRegex(
    '^\$|^(0|([1-9][0-9]{0,}))(\\.[0-9]{0,})?\$',
  );
  final ScrollController _mainScrollController = ScrollController();
  final TextEditingController _amountController = TextEditingController();

  final GlobalKey appBarKey = GlobalKey();

  dynamic _balanceDetails;
  bool _isBalanceLoading = true;
  bool _balanceLoadError = false;

  final List<dynamic> _rechargeList = [];
  bool _rechargeListInit = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _historyLoadError = false;
  int _rechargePage = 1;
  int _totalRechargeData = 0;

  static const List<int> _quickAmounts = [5, 10, 25, 50];

  @override
  void initState() {
    super.initState();
    fetchAll();
    _mainScrollController.addListener(() {
      if (!_mainScrollController.hasClients) return;
      final position = _mainScrollController.position;
      if (position.pixels >= position.maxScrollExtent - 200) {
        if (!_rechargeListInit && !_isLoadingMore && _hasMore) {
          _rechargePage++;
          fetchRechargeList(isLoadMore: true);
        }
      }
    });
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> fetchAll() async {
    await Future.wait([
      fetchBalanceDetails(),
      fetchRechargeList(),
    ]);
  }

  Future<void> fetchBalanceDetails() async {
    try {
      var balanceDetailsResponse = await WalletRepository().getBalance();
      if (!mounted) return;
      setState(() {
        _balanceDetails = balanceDetailsResponse;
        _isBalanceLoading = false;
        _balanceLoadError = false;
      });
    } catch (e) {
      debugPrint('Failed to load wallet balance: $e');
      if (!mounted) return;
      setState(() {
        _isBalanceLoading = false;
        _balanceLoadError = true;
      });
    }
  }

  Future<void> fetchRechargeList({bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      var response = await WalletRepository().getRechargeList(
        page: _rechargePage,
      );
      if (!mounted) return;

      final List<dynamic> items =
          (response.result == true ? response.recharges : null) ?? [];
      final int total = response.meta?.total ?? items.length;
      final int lastPage = response.meta?.lastPage ?? _rechargePage;

      setState(() {
        _rechargeList.addAll(items);
        _totalRechargeData = total > 0 ? total : _rechargeList.length;
        _rechargeListInit = false;
        _isLoadingMore = false;
        _historyLoadError = false;
        if (items.isEmpty ||
            _rechargePage >= lastPage ||
            (_totalRechargeData > 0 &&
                _rechargeList.length >= _totalRechargeData)) {
          _hasMore = false;
        }
      });
    } catch (e) {
      debugPrint('Failed to load wallet recharge history: $e');
      if (!mounted) return;
      setState(() {
        _rechargeListInit = false;
        _isLoadingMore = false;
        if (isLoadMore && _rechargePage > 1) _rechargePage--;
        if (_rechargeList.isEmpty) {
          _historyLoadError = true;
        }
      });
    }
  }

  void reset() {
    setState(() {
      _balanceDetails = null;
      _isBalanceLoading = true;
      _balanceLoadError = false;
      _rechargeList.clear();
      _rechargeListInit = true;
      _isLoadingMore = false;
      _hasMore = true;
      _historyLoadError = false;
      _rechargePage = 1;
      _totalRechargeData = 0;
    });
  }

  Future<void> _onPageRefresh() async {
    reset();
    await fetchAll();
  }

  void _navigateBack() {
    if (widget.from_recharge) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => Main()),
      );
    } else {
      UsefulElements.safePop(context);
    }
  }

  void onPressProceed() {
    final amountString = _amountController.text.trim();
    final local = AppLocalizations.of(context);

    if (amountString.isEmpty) {
      ToastComponent.showDialog(local.amount_cannot_be_empty);
      return;
    }

    final amount = double.tryParse(amountString);
    if (amount == null || amount <= 0) {
      ToastComponent.showDialog(local.amount_is_invalid);
      return;
    }

    HapticFeedback.lightImpact();
    Navigator.of(context, rootNavigator: true).pop();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          return Checkout(
            paymentFor: PaymentFor.WalletRecharge,
            rechargeAmount: amount,
            title: local.recharge_wallet_ucf,
          );
        },
      ),
    );
  }

  String _formatLastRecharged(String? raw, bool isRtl) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'not available') {
      return isRtl ? 'لا توجد عمليات سابقة' : 'Not available yet';
    }
    return trimmed;
  }

  Color _statusColor(String statusText) {
    final normalized = statusText.toLowerCase();
    if (normalized.contains('approved') ||
        normalized.contains('paid') ||
        normalized.contains('موافق') ||
        normalized.contains('مكتمل') ||
        normalized.contains('تم')) {
      return MyTheme.green;
    }
    if (normalized.contains('reject') ||
        normalized.contains('cancel') ||
        normalized.contains('fail') ||
        normalized.contains('مرفوض') ||
        normalized.contains('ملغي')) {
      return MyTheme.brick_red;
    }
    return MyTheme.golden;
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return PopScope(
      canPop: !widget.from_recharge,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && widget.from_recharge) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Main()),
          );
        }
      },
      child: Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          appBar: buildAppBar(context),
          body: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: MyTheme.white,
            onRefresh: _onPageRefresh,
            child: CustomScrollView(
              controller: _mainScrollController,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // Top Hero Wallet Balance Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: _isBalanceLoading && _balanceDetails == null
                        ? ShimmerHelper().buildBasicShimmer(
                            height: 176.0,
                            radius: 22.0,
                          )
                        : _balanceLoadError && _balanceDetails == null
                            ? _buildBalanceErrorCard(isRtl)
                            : buildTopSection(context, isRtl),
                  ),
                ),

                // Section Title for Recharge History
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      22,
                      16,
                      12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: MyTheme.accent_color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  AppLocalizations.of(context)
                                      .wallet_recharge_history_ucf,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: MyTheme.dark_font_grey,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!_rechargeListInit &&
                                  _totalRechargeData > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: MyTheme.accent_color.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$_totalRechargeData',
                                    style: const TextStyle(
                                      color: MyTheme.accent_color,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // History Content Sliver
                ..._buildRechargeListSlivers(context, isRtl, bottomPad),
              ],
            ),
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    return AppBar(
      scrolledUnderElevation: 0.0,
      key: appBarKey,
      backgroundColor: MyTheme.mainColor,
      centerTitle: false,
      toolbarHeight: 54,
      leading: IconButton(
        icon: UsefulElements.backIcon(context),
        onPressed: _navigateBack,
      ),
      title: Text(
        AppLocalizations.of(context).my_wallet_ucf,
        style: TextStyle(
          fontSize: 16.5,
          color: MyTheme.dark_font_grey,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget _buildBalanceErrorCard(bool isRtl) {
    final local = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: MyTheme.brick_red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_rounded,
              color: MyTheme.brick_red,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              local.network_error,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: MyTheme.accent_color,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _onPageRefresh,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  isRtl ? 'إعادة المحاولة' : 'Try Again',
                  style: const TextStyle(
                    color: MyTheme.white,
                    fontSize: 12,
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

  List<Widget> _buildRechargeListSlivers(
    BuildContext context,
    bool isRtl,
    double bottomPad,
  ) {
    final local = AppLocalizations.of(context);

    if (_rechargeListInit && _rechargeList.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottomPad + 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ShimmerHelper().buildBasicShimmer(
                  height: 88.0,
                  radius: 16.0,
                ),
              ),
              childCount: 4,
            ),
          ),
        ),
      ];
    }

    if (_historyLoadError && _rechargeList.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad + 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              decoration: BoxDecoration(
                color: MyTheme.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: MyTheme.light_grey),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: MyTheme.brick_red.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_off_rounded,
                      color: MyTheme.brick_red,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    local.network_error,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 42,
                    child: Material(
                      color: MyTheme.accent_color,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _onPageRefresh,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.refresh_rounded,
                                color: MyTheme.white,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isRtl ? 'إعادة المحاولة' : 'Try Again',
                                style: const TextStyle(
                                  color: MyTheme.white,
                                  fontSize: 13,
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
              ),
            ),
          ),
        ),
      ];
    }

    if (_rechargeList.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 6, 16, bottomPad + 28),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
              decoration: BoxDecoration(
                color: MyTheme.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: MyTheme.light_grey),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.035),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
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
                      color: MyTheme.accent_color,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    local.no_recharges_yet,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: MyTheme.dark_font_grey,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 44,
                    child: Material(
                      color: MyTheme.accent_color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          buildShowAddFormDialog(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: MyTheme.accent_color.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.add_circle_outline_rounded,
                                color: MyTheme.accent_color,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                local.recharge_wallet_ucf,
                                style: const TextStyle(
                                  color: MyTheme.accent_color,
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
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          _isLoadingMore ? 12 : bottomPad + 28,
        ),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: buildRechargeListItemCard(index),
            ),
            childCount: _rechargeList.length,
          ),
        ),
      ),
      if (_isLoadingMore)
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad + 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      MyTheme.accent_color,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  local.loading_more_histories_ucf,
                  style: const TextStyle(
                    color: MyTheme.font_grey,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  Widget buildRechargeListItemCard(int index) {
    final item = _rechargeList[index];
    final local = AppLocalizations.of(context);
    final statusText = (item.approval_string ?? '').toString().trim();
    final statusColor = _statusColor(statusText);
    final paymentMethod = (item.payment_method ?? '').toString().trim();
    final date = (item.date ?? '').toString().trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Leading index & transaction icon badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: MyTheme.accent_color,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),

          // Payment method, index, date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        paymentMethod.isNotEmpty
                            ? paymentMethod
                            : local.payment_method_ucf,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      getFormattedRechargeListIndex(index),
                      style: const TextStyle(
                        color: MyTheme.grey_153,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                if (date.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12.5,
                        color: MyTheme.font_grey,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          date,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MyTheme.font_grey,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Amount + Approval status pill
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                convertPrice(item.amount ?? '0'),
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (statusText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String getFormattedRechargeListIndex(int index) {
    final num = index + 1;
    return num < 10 ? "#0$num" : "#$num";
  }

  Widget buildTopSection(BuildContext context, bool isRtl) {
    final local = AppLocalizations.of(context);
    final balanceText = convertPrice(_balanceDetails?.balance ?? '0');
    final lastRecharged = _formatLastRecharged(
      _balanceDetails?.last_recharged?.toString(),
      isRtl,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: MyTheme.accent_color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Subtle decorative highlight circle
            PositionedDirectional(
              top: -36,
              end: -28,
              child: Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.white.withValues(alpha: 0.09),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: -44,
              start: -24,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: MyTheme.white.withValues(alpha: 0.06),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: MyTheme.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: MyTheme.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              local.wallet_balance_ucf,
                              style: TextStyle(
                                color: MyTheme.white.withValues(alpha: 0.9),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "${local.last_recharged}: $lastRecharged",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: MyTheme.white.withValues(alpha: 0.78),
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    balanceText,
                    style: const TextStyle(
                      color: MyTheme.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Prominent Recharge Wallet CTA
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: Material(
                      color: MyTheme.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          buildShowAddFormDialog(context);
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              color: MyTheme.accent_color,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              local.recharge_wallet_ucf,
                              style: const TextStyle(
                                color: MyTheme.accent_color,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> buildShowAddFormDialog(BuildContext context) {
    _amountController.clear();
    final isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: MyTheme.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dialog header
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: MyTheme.accent_color.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.add_card_rounded,
                              color: MyTheme.accent_color,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              local.recharge_wallet_ucf,
                              style: TextStyle(
                                color: MyTheme.dark_font_grey,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Amount Label
                      Text(
                        local.amount_ucf,
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Amount TextField
                      TextField(
                        controller: _amountController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.done,
                        inputFormatters: [_amountValidator],
                        onChanged: (_) => setDialogState(() {}),
                        onSubmitted: (_) => onPressProceed(),
                        style: TextStyle(
                          color: MyTheme.dark_font_grey,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: MyTheme.mainColor,
                          hintText: local.enter_amount_ucf,
                          hintStyle: const TextStyle(
                            fontSize: 13.5,
                            color: MyTheme.grey_153,
                            fontWeight: FontWeight.w400,
                          ),
                          prefixIcon: const Icon(
                            Icons.payments_outlined,
                            color: MyTheme.font_grey,
                            size: 20,
                          ),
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
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Quick Amount Chips
                      Row(
                        children: _quickAmounts.map((preset) {
                          final selected =
                              _amountController.text.trim() == '$preset';
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: Material(
                                color: selected
                                    ? MyTheme.accent_color
                                    : MyTheme.mainColor,
                                borderRadius: BorderRadius.circular(10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _amountController.text = '$preset';
                                    _amountController.selection =
                                        TextSelection.fromPosition(
                                      TextPosition(
                                        offset: _amountController.text.length,
                                      ),
                                    );
                                    setDialogState(() {});
                                  },
                                  child: Container(
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? MyTheme.accent_color
                                            : MyTheme.light_grey,
                                      ),
                                    ),
                                    child: Text(
                                      '+$preset',
                                      style: TextStyle(
                                        color: selected
                                            ? MyTheme.white
                                            : MyTheme.dark_font_grey,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: MyTheme.mainColor,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.of(context, rootNavigator: true).pop();
                          },
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            child: Text(
                              local.close_ucf,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: MyTheme.dark_font_grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Material(
                        color: MyTheme.accent_color,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: onPressProceed,
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            child: Text(
                              local.proceed_ucf,
                              style: const TextStyle(
                                color: MyTheme.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
