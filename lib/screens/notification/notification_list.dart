import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/loading.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/presenter/unRead_notification_counter.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/notification_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/notification/models/all_notification_list_response.dart';
import 'package:active_ecommerce_cms_demo_app/screens/notification/widgets/notification_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';

class NotificationList extends StatefulWidget {
  const NotificationList({super.key});

  @override
  State<NotificationList> createState() => _NotificationListState();
}

class _NotificationListState extends State<NotificationList> with SafeSetStateMixin<NotificationList>{
  final List<Datum> _notificationList = [];
  final Set<String> _selectedIds = {};
  bool _isFetching = true;
  bool _isSelectionMode = false;
  bool _isDeleting = false;
  String? _errorMessage;

  bool get _isAllSelected =>
      _notificationList.isNotEmpty &&
      _selectedIds.length ==
          _notificationList.where((n) => n.id != null).length;

  Future<void> fetch({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() {
        _isFetching = true;
        _errorMessage = null;
      });
    }

    try {
      final notificationResponse =
          await NotificationRepository().getAllNotification();
      if (!mounted) return;
      final List<Datum> fetched = notificationResponse.data ?? [];
      for (final item in fetched) {
        item.isChecked = false;
      }
      setState(() {
        _notificationList
          ..clear()
          ..addAll(fetched);
        _selectedIds.clear();
        _isSelectionMode = false;
        _isFetching = false;
        _errorMessage = null;
      });
      try {
        Provider.of<UnReadNotificationCounter>(context, listen: false)
            .getCount();
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isFetching = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _toggleSelectionMode({String? initialSelectId}) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_isSelectionMode && initialSelectId == null) {
        _isSelectionMode = false;
        _selectedIds.clear();
        for (final n in _notificationList) {
          n.isChecked = false;
        }
      } else {
        _isSelectionMode = true;
        if (initialSelectId != null) {
          _selectedIds.add(initialSelectId);
          for (final n in _notificationList) {
            if (n.id == initialSelectId) {
              n.isChecked = true;
            }
          }
        }
      }
    });
  }

  void _toggleSelectAll(bool selectAll) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIds.clear();
      for (final notification in _notificationList) {
        notification.isChecked = selectAll;
        if (selectAll && notification.id != null) {
          _selectedIds.add(notification.id!);
        }
      }
    });
  }

  void _onSelectItem(int index, String id, bool isChecked) {
    setState(() {
      _notificationList[index].isChecked = isChecked;
      if (isChecked) {
        _selectedIds.add(id);
      } else {
        _selectedIds.remove(id);
      }
    });
  }

  Future<void> _confirmAndDeleteSelected() async {
    if (_isDeleting) return;
    if (_selectedIds.isEmpty) {
      ToastComponent.showDialog(LangText(context).local.nothing_selected);
      return;
    }

    final bool isRtl = app_language_rtl.$ ?? true;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LangText(context).local.delete_selection,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: MyTheme.dark_font_grey,
          ),
        ),
        content: Text(
          isRtl
              ? 'هل تريد حذف الإشعارات المحددة (${_selectedIds.length})؟'
              : 'Delete ${_selectedIds.length} selected notification(s)?',
          style: const TextStyle(
            fontSize: 13.5,
            color: MyTheme.font_grey,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              LangText(context).local.cancel_ucf,
              style: const TextStyle(
                color: MyTheme.font_grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              LangText(context).local.delete_ucf,
              style: const TextStyle(
                color: MyTheme.brick_red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
    });
    Loading.show(context);

    try {
      final notificationResponse = await NotificationRepository()
          .notificationBulkDelete(_selectedIds.toList());
      Loading.close();
      if (!mounted) return;

      ToastComponent.showDialog(notificationResponse.message);
      if (notificationResponse.result == true) {
        await fetch(showLoader: true);
      }
    } catch (_) {
      Loading.close();
      if (!mounted) return;
      ToastComponent.showDialog(
        isRtl
            ? 'تعذر حذف الإشعارات حالياً، يرجى المحاولة مرة أخرى'
            : 'Unable to delete notifications right now, please try again',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    fetch();
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        appBar: _buildAppBar(context, isRtl),
        body: SafeArea(
          top: false,
          child: _buildBody(isRtl),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, bool isRtl) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      scrolledUnderElevation: 0.0,
      elevation: 0.0,
      centerTitle: false,
      titleSpacing: 0,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Flexible(
            child: Text(
              LangText(context).local.notification_ucf,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
          ),
          if (_notificationList.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_notificationList.length}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: MyTheme.accent_color,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (_notificationList.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: TextButton(
              onPressed: () => _toggleSelectionMode(),
              child: Text(
                _isSelectionMode
                    ? LangText(context).local.cancel_ucf
                    : (isRtl ? 'تحديد' : 'Select'),
                style: const TextStyle(
                  color: MyTheme.accent_color,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBody(bool isRtl) {
    if (_isFetching && _notificationList.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ShimmerHelper().buildListShimmer(
          item_count: 8,
          item_height: 78.0,
        ),
      );
    }

    if (_errorMessage != null && _notificationList.isEmpty) {
      return _buildStateCard(
        icon: Icons.wifi_off_rounded,
        message: isRtl
            ? 'تعذر تحميل الإشعارات، يرجى المحاولة مرة أخرى'
            : 'Unable to load notifications, please try again',
        actionLabel: isRtl ? 'إعادة المحاولة' : 'Retry',
        onAction: () => fetch(showLoader: true),
      );
    }

    if (_notificationList.isEmpty) {
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: Colors.white,
        onRefresh: () => fetch(showLoader: false),
        child: ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: [
            _buildStateCard(
              icon: Icons.notifications_none_rounded,
              message: LangText(context).local.no_notification_ucf,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (_isSelectionMode) _buildSelectionToolbar(isRtl),
        Expanded(
          child: RefreshIndicator(
            color: MyTheme.accent_color,
            backgroundColor: Colors.white,
            onRefresh: () => fetch(showLoader: false),
            displacement: 16,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: _notificationList.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final Datum item = _notificationList[index];
                return NotificationListCard(
                  id: item.id,
                  type: item.type,
                  status: item.data?.status,
                  orderId: item.data?.orderId,
                  orderCode: item.data?.orderCode,
                  notificationText: item.notificationText,
                  link: item.data?.link,
                  dateTime: item.date,
                  image: item.image,
                  isChecked: item.isChecked ?? false,
                  selectionMode: _isSelectionMode,
                  onLongPress: item.id == null
                      ? null
                      : () => _toggleSelectionMode(initialSelectId: item.id),
                  onSelect: (String id, bool isChecked) {
                    _onSelectItem(index, id, isChecked);
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionToolbar(bool isRtl) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MyTheme.light_grey),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => _toggleSelectAll(!_isAllSelected),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Checkbox(
                      activeColor: MyTheme.accent_color,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      value: _isAllSelected,
                      onChanged: (value) => _toggleSelectAll(value ?? false),
                    ),
                  ),
                  Text(
                    LangText(context).local.select_all,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: MyTheme.dark_font_grey,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Material(
            color: _selectedIds.isNotEmpty
                ? MyTheme.brick_red
                : MyTheme.light_grey,
            borderRadius: BorderRadius.circular(10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _selectedIds.isNotEmpty ? _confirmAndDeleteSelected : null,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: _selectedIds.isNotEmpty
                          ? Colors.white
                          : MyTheme.font_grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _selectedIds.isNotEmpty
                          ? '${LangText(context).local.delete_ucf} (${_selectedIds.length})'
                          : LangText(context).local.delete_ucf,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _selectedIds.isNotEmpty
                            ? Colors.white
                            : MyTheme.font_grey,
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

  Widget _buildStateCard({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 48, 16, 100),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MyTheme.light_grey),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: MyTheme.accent_color.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: MyTheme.accent_color, size: 28),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: MyTheme.dark_font_grey,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              Material(
                color: MyTheme.accent_color,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onAction();
                  },
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: 44, minWidth: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
