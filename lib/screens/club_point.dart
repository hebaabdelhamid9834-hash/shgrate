import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/clubpoint_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/wallet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Clubpoint extends StatefulWidget {
  const Clubpoint({super.key});

  @override
  _ClubpointState createState() => _ClubpointState();
}

class _ClubpointState extends State<Clubpoint> with SafeSetStateMixin<Clubpoint> {
  final ScrollController _xcrollController = ScrollController();

  final List<dynamic> _list = [];
  final Set<dynamic> _converted_ids = {};
  final Set<dynamic> _convertingIds = {};
  bool _isInitial = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  int _page = 1;
  int _totalData = 0;

  num _parsePoints(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? 0;
  }

  num get _convertibleTotalPoints {
    num sum = 0;
    for (final item in _list) {
      final isConverted =
          item.convert_status == 1 || _converted_ids.contains(item.id);
      if (!isConverted) {
        final pts = _parsePoints(item.convertible_club_point);
        if (pts > 0) sum += pts;
      }
    }
    return sum;
  }

  @override
  void initState() {
    super.initState();
    fetchData();
    _xcrollController.addListener(() {
      if (!_xcrollController.hasClients) return;
      final position = _xcrollController.position;
      if (position.pixels >= position.maxScrollExtent - 200) {
        if (!_isInitial && !_isLoadingMore && _hasMore) {
          _page++;
          fetchData(isLoadMore: true);
        }
      }
    });
  }

  @override
  void dispose() {
    _xcrollController.dispose();
    super.dispose();
  }

  Future<void> fetchData({bool isLoadMore = false}) async {
    if (isLoadMore) {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      var clubpointResponse =
          await ClubpointRepository().getClubPointListResponse(page: _page);
      if (!mounted) return;

      final List<dynamic> items = clubpointResponse.clubpoints ?? [];
      final int total = clubpointResponse.meta?.total ?? items.length;
      final int lastPage = clubpointResponse.meta?.lastPage ?? _page;

      setState(() {
        _list.addAll(items);
        _isInitial = false;
        _isLoadingMore = false;
        _errorMessage = null;
        _totalData = total > 0 ? total : _list.length;
        if (items.isEmpty ||
            _page >= lastPage ||
            (_totalData > 0 && _list.length >= _totalData)) {
          _hasMore = false;
        }
      });
    } catch (e) {
      debugPrint('Failed to load clubpoints: $e');
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _isLoadingMore = false;
        if (isLoadMore && _page > 1) _page--;
        if (_list.isEmpty) {
          _errorMessage = AppLocalizations.of(context).network_error;
        }
      });
    }
  }

  void reset() {
    setState(() {
      _list.clear();
      _converted_ids.clear();
      _convertingIds.clear();
      _isInitial = true;
      _isLoadingMore = false;
      _hasMore = true;
      _errorMessage = null;
      _totalData = 0;
      _page = 1;
    });
  }

  Future<void> _onRefresh() async {
    reset();
    await fetchData();
  }

  Future<void> onPressConvert(dynamic itemId) async {
    if (itemId == null || _convertingIds.contains(itemId)) return;

    HapticFeedback.lightImpact();
    setState(() {
      _convertingIds.add(itemId);
    });

    try {
      var clubpointToWalletResponse =
          await ClubpointRepository().getClubpointToWalletResponse(itemId);
      if (!mounted) return;

      if (clubpointToWalletResponse.result == false) {
        ToastComponent.showDialog(
          clubpointToWalletResponse.message?.toString() ?? '',
        );
      } else {
        setState(() {
          _converted_ids.add(itemId);
        });
        final local = AppLocalizations.of(context);
        AppSnackBar.success(
          local.points_converted_to_wallet,
          context: context,
          icon: Icons.account_balance_wallet_rounded,
          actionLabel: local.show_wallet_all_capital,
          onAction: () => _openWallet(),
        );
      }
    } catch (e) {
      debugPrint('Clubpoint conversion error: $e');
      if (mounted) {
        ToastComponent.showDialog(AppLocalizations.of(context).network_error);
      }
    } finally {
      if (mounted) {
        setState(() {
          _convertingIds.remove(itemId);
        });
      }
    }
  }

  void _openWallet() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Wallet()),
    ).then((value) {
      onPopped(value);
    });
  }

  Future<void> onPopped(dynamic value) async {
    reset();
    await fetchData();
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: buildAppBar(context),
        body: RefreshIndicator(
          color: MyTheme.accent_color,
          backgroundColor: MyTheme.white,
          onRefresh: _onRefresh,
          child: CustomScrollView(
            controller: _xcrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // Summary Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  child: _buildSummaryBanner(context),
                ),
              ),

              // Main list / states
              ..._buildListSlivers(context, isRtl, bottomPad),
            ],
          ),
        ),
      ),
    );
  }

  AppBar buildAppBar(BuildContext context) {
    final local = AppLocalizations.of(context);
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      scrolledUnderElevation: 0.0,
      centerTitle: false,
      toolbarHeight: 54,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              local.earned_points_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16.5,
                color: MyTheme.dark_font_grey,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (!_isInitial && _totalData > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$_totalData',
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
      elevation: 0.0,
      titleSpacing: 0,
    );
  }

  Widget _buildSummaryBanner(BuildContext context) {
    final local = AppLocalizations.of(context);
    final convertible = _convertibleTotalPoints;
    final formattedPoints = convertible == convertible.roundToDouble()
        ? convertible.toInt().toString()
        : convertible.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MyTheme.accent_color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: MyTheme.accent_color.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: MyTheme.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.stars_rounded,
              color: MyTheme.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  local.earned_points_ucf,
                  style: TextStyle(
                    color: MyTheme.white.withValues(alpha: 0.88),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _isInitial ? '...' : formattedPoints,
                  style: const TextStyle(
                    color: MyTheme.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _openWallet,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      color: MyTheme.accent_color,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      local.wallet_ucf,
                      style: const TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 12.5,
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
    );
  }

  List<Widget> _buildListSlivers(
    BuildContext context,
    bool isRtl,
    double bottomPad,
  ) {
    final local = AppLocalizations.of(context);

    if (_isInitial && _list.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad + 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ShimmerHelper().buildBasicShimmer(
                  height: 104.0,
                  radius: 16.0,
                ),
              ),
              childCount: 5,
            ),
          ),
        ),
      ];
    }

    if (_errorMessage != null && _list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, bottomPad + 28),
            child: _buildStateCard(
              icon: Icons.wifi_off_rounded,
              iconColor: MyTheme.brick_red,
              title: _errorMessage!,
              buttonLabel: isRtl ? 'إعادة المحاولة' : 'Try Again',
              onTap: _onRefresh,
            ),
          ),
        ),
      ];
    }

    if (_list.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, bottomPad + 28),
            child: _buildStateCard(
              icon: Icons.stars_outlined,
              iconColor: MyTheme.accent_color,
              title: local.no_data_is_available,
              buttonLabel: local.show_wallet_all_capital,
              buttonIcon: Icons.account_balance_wallet_outlined,
              onTap: _openWallet,
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          16,
          2,
          16,
          _isLoadingMore ? 12 : bottomPad + 28,
        ),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: buildItemCard(index),
            ),
            childCount: _list.length,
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
                  local.loading_more_items_ucf,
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

  Widget _buildStateCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String buttonLabel,
    IconData buttonIcon = Icons.refresh_rounded,
    required VoidCallback onTap,
  }) {
    return Container(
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
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: MyTheme.dark_font_grey,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 44,
            child: Material(
              color: MyTheme.accent_color,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.lightImpact();
                  onTap();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(buttonIcon, color: MyTheme.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        buttonLabel,
                        style: const TextStyle(
                          color: MyTheme.white,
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
    );
  }

  Widget buildItemCard(int index) {
    final item = _list[index];
    final local = AppLocalizations.of(context);
    final isConverted =
        item.convert_status == 1 || _converted_ids.contains(item.id);
    final isConverting = _convertingIds.contains(item.id);
    final pointsValue = _parsePoints(item.convertible_club_point);
    final isRefunded = !isConverted && pointsValue <= 0;
    final orderCode = (item.orderCode ?? '').toString().trim();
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Order code + points badge
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: MyTheme.accent_color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      orderCode.isNotEmpty ? orderCode : '#${item.id ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MyTheme.dark_font_grey,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (date.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 12,
                            color: MyTheme.font_grey,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              date,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: MyTheme.font_grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: MyTheme.accent_color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.stars_rounded,
                      size: 15,
                      color: MyTheme.accent_color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.convertible_club_point?.toString() ?? '0',
                      style: const TextStyle(
                        color: MyTheme.accent_color,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Divider(color: MyTheme.light_grey, height: 1),
          const SizedBox(height: 10),

          // Bottom row: Conversion status badge + Convert CTA
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (isConverted
                          ? MyTheme.green
                          : isRefunded
                              ? MyTheme.font_grey
                              : MyTheme.accent_color)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isConverted
                          ? Icons.check_circle_outline_rounded
                          : isRefunded
                              ? Icons.undo_rounded
                              : Icons.schedule_rounded,
                      size: 14,
                      color: isConverted
                          ? MyTheme.green
                          : isRefunded
                              ? MyTheme.font_grey
                              : MyTheme.accent_color,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isRefunded
                          ? local.refunded_ucf
                          : "${local.converted_ucf}: ${isConverted ? LangText(context).local.yes_ucf : LangText(context).local.no_ucf}",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isConverted
                            ? MyTheme.green
                            : isRefunded
                                ? MyTheme.font_grey
                                : MyTheme.accent_color,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (isConverted)
                Text(
                  local.done_all_capital,
                  style: TextStyle(
                    color: MyTheme.green,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else if (!isRefunded)
                SizedBox(
                  height: 36,
                  child: Material(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap:
                          isConverting ? null : () => onPressConvert(item.id),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Center(
                          child: isConverting
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      MyTheme.white,
                                    ),
                                  ),
                                )
                              : Text(
                                  local.convert_now_ucf,
                                  style: const TextStyle(
                                    color: MyTheme.white,
                                    fontSize: 12,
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
        ],
      ),
    );
  }
}
