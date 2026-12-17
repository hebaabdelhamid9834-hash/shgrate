import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/conversation_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/chat_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/chat/chat.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shimmer/shimmer.dart';

class MessengerList extends StatefulWidget {
  const MessengerList({super.key});

  @override
  _MessengerListState createState() => _MessengerListState();
}

class _MessengerListState extends State<MessengerList>
    with SafeSetStateMixin<MessengerList> {
  final ScrollController _scrollController = ScrollController();

  final List<ConversationItem> _list = [];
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
      final ConversationResponse response =
          await ChatRepository().getConversationResponse(page: _page);
      if (!mounted || token != _requestToken) return;

      final incoming =
          response.conversation_item_list ?? const <ConversationItem>[];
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
              ? 'تعذر تحميل المزيد من المحادثات'
              : 'Could not load more conversations',
          context: context,
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    await _fetchData(resetList: true);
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

  bool _hasValidUrl(String? url) {
    final trimmed = (url ?? '').trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  String _formatConversationDate(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) {
      return DateFormat('hh:mm a').format(date);
    }
    return DateFormat('dd/MM/yyyy').format(date);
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
        body: _buildBody(context, local, isRtl),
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
              local.messages_ucf,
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

  Widget _buildBody(
    BuildContext context,
    AppLocalizations local,
    bool isRtl,
  ) {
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
                ? 'تعذر تحميل المحادثات'
                : 'Unable to load messages',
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
            icon: Icons.forum_outlined,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: _isArabic
                ? 'لا توجد محادثات حتى الآن'
                : 'No messages yet',
            subtitle: _isArabic
                ? 'يمكنك مراسلة أي بائع مباشرة من صفحة المنتج وستظهر محادثاتك هنا.'
                : 'Start a conversation from any product page and it will appear here.',
            actionLabel: _isArabic ? 'تصفح المنتجات' : 'Browse Products',
            onAction: _goToHome,
          ),
        ),
      );
    }

    final bool showFooter =
        _isLoadingMore || (_list.length >= _totalData && _totalData > 6);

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
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _list.length) {
            return _buildListFooter(local);
          }
          return _buildConversationCard(context, _list[index], isRtl);
        },
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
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
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: MyTheme.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 14,
                        width: 140,
                        decoration: BoxDecoration(
                          color: MyTheme.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 12,
                        width: 200,
                        decoration: BoxDecoration(
                          color: MyTheme.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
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

  Widget _buildConversationCard(
    BuildContext context,
    ConversationItem item,
    bool isRtl,
  ) {
    final bool isUnread = item.sender_viewed == 0;
    final String shopName = (item.shop_name ?? '').trim();
    final String title = (item.title ?? '').trim();
    final String formattedDate = _formatConversationDate(item.date);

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
              builder: (_) => Chat(
                conversation_id: item.id,
                messenger_name: shopName,
                messenger_title: title,
                messenger_image: item.shop_logo,
              ),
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
            border: Border.all(
              color: isUnread
                  ? MyTheme.accent_color.withValues(alpha: 0.35)
                  : MyTheme.light_grey,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MyTheme.mainColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: MyTheme.light_grey),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _hasValidUrl(item.shop_logo)
                        ? FadeInImage.assetNetwork(
                            placeholder: 'assets/placeholder.png',
                            image: item.shop_logo!.trim(),
                            fit: BoxFit.cover,
                            imageErrorBuilder: (_, __, ___) => Icon(
                              Icons.storefront_rounded,
                              size: 22,
                              color: MyTheme.accent_color,
                            ),
                          )
                        : const Icon(
                            Icons.storefront_rounded,
                            size: 22,
                            color: MyTheme.accent_color,
                          ),
                  ),
                  if (isUnread)
                    PositionedDirectional(
                      top: -1,
                      end: -1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: MyTheme.accent_color,
                          shape: BoxShape.circle,
                          border: Border.all(color: MyTheme.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            shopName.isNotEmpty
                                ? shopName
                                : (_isArabic ? 'متجر' : 'Store'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: MyTheme.dark_font_grey,
                              fontSize: 14.5,
                              fontWeight:
                                  isUnread ? FontWeight.w800 : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (formattedDate.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            formattedDate,
                            style: TextStyle(
                              color: isUnread
                                  ? MyTheme.accent_color
                                  : MyTheme.grey_153,
                              fontSize: 11,
                              fontWeight:
                                  isUnread ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (title.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isUnread
                              ? MyTheme.dark_font_grey
                              : MyTheme.font_grey,
                          fontSize: 13,
                          fontWeight:
                              isUnread ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                isRtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: MyTheme.grey_153,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
