import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/refund_request_response.dart'
    as refund_model;
import 'package:active_ecommerce_cms_demo_app/helpers/main_helpers.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/system_config.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/refund_request_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

class RefundRequest extends StatefulWidget {
  const RefundRequest({super.key});

  @override
  _RefundRequestState createState() => _RefundRequestState();
}

class _RefundRequestState extends State<RefundRequest>
    with SafeSetStateMixin<RefundRequest> {
  final ScrollController _scrollController = ScrollController();
  final List<refund_model.RefundRequest> _list = [];

  bool _isInitial = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  int _page = 1;
  int _totalData = 0;
  int _requestToken = 0;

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
    if (_list.length >= _totalData) return;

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
        _list.clear();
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
      final refund_model.RefundRequestResponse response =
          await RefundRequestRepository()
              .getRefundRequestListResponse(page: _page);
      if (!mounted || token != _requestToken) return;

      final incoming =
          response.refund_requests ?? const <refund_model.RefundRequest>[];
      setState(() {
        _list.addAll(incoming);
        _totalData = response.meta?.total ?? _list.length;
        _isInitial = false;
        _isLoadingMore = false;
        _hasError = false;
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
              ? 'تعذر تحميل المزيد من الطلبات'
              : 'Could not load more refund requests',
          context: context,
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    await _fetchData(resetList: true);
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

  Color _statusColor(int? status) {
    if (status == 1) return MyTheme.green;
    if (status == 2) return MyTheme.brick_red;
    return MyTheme.accent_color;
  }

  IconData _statusIcon(int? status) {
    if (status == 1) return Icons.check_circle_rounded;
    if (status == 2) return Icons.cancel_outlined;
    return Icons.schedule_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context, local),
        body: _buildBody(context, local),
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
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              local.refund_status_ucf,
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
    );
  }

  Widget _buildBody(BuildContext context, AppLocalizations local) {
    if (_isInitial && _list.isEmpty) {
      return _buildShimmerList();
    }

    if (_hasError && _list.isEmpty) {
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
            title: _isArabic
                ? 'تعذر تحميل طلبات الاسترداد'
                : 'Unable to load refund requests',
            subtitle: _isArabic
                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
                : 'Please check your connection and try again.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: _onRefresh,
          ),
        ),
      );
    }

    if (_list.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: Icons.assignment_return_outlined,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: local.no_data_is_available,
            subtitle: _isArabic
                ? 'لا توجد طلبات استرداد مسجلة على حسابك حالياً.'
                : 'You have no refund requests at the moment.',
          ),
        ),
      );
    }

    final bool showFooter =
        _isLoadingMore || (_list.length >= _totalData && _totalData > 5);

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onRefresh,
      child: ListView.separated(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 105),
        itemCount: _list.length + (showFooter ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == _list.length) {
            return _buildListFooter(local);
          }
          return _buildItemCard(_list[index]);
        },
      ),
    );
  }

  Widget _buildItemCard(refund_model.RefundRequest item) {
    final statusColor = _statusColor(item.refund_status);
    final statusIcon = _statusIcon(item.refund_status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.product_name ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MyTheme.dark_font_grey,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  _formatAmount(item.product_price),
                  style: const TextStyle(
                    color: MyTheme.accent_color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if ((item.order_code ?? '').trim().isNotEmpty)
                Expanded(
                  child: Text(
                    item.order_code!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MyTheme.accent_color,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if ((item.date ?? '').trim().isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: MyTheme.grey_153,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.date!.trim(),
                      style: const TextStyle(
                        color: MyTheme.grey_153,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if ((item.refund_label ?? '').trim().isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 14, color: statusColor),
                  const SizedBox(width: 5),
                  Text(
                    item.refund_label!.trim(),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 5,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) {
        return Container(
          height: 104,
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
                Container(
                  height: 14,
                  width: 190,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 12,
                  width: 120,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const Spacer(),
                Container(
                  height: 22,
                  width: 90,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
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
    String? actionLabel,
    VoidCallback? onAction,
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
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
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
          if (actionLabel != null && onAction != null) ...[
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
                    local.loading_more_items_ucf,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: MyTheme.font_grey,
                    ),
                  ),
                ],
              )
            : Text(
                local.no_more_items_ucf,
                style: const TextStyle(
                  fontSize: 12,
                  color: MyTheme.grey_153,
                ),
              ),
      ),
    );
  }
}
