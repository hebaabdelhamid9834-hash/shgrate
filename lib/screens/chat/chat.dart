import 'dart:async';

import 'package:active_ecommerce_cms_demo_app/custom/app_snackbar.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/message_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/chat_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

class Chat extends StatefulWidget {
  const Chat({
    super.key,
    this.conversation_id,
    this.messenger_name,
    this.messenger_title,
    this.messenger_image,
  });

  final int? conversation_id;
  final String? messenger_name;
  final String? messenger_title;
  final String? messenger_image;

  @override
  _ChatState createState() => _ChatState();
}

class _ChatState extends State<Chat> with SafeSetStateMixin<Chat> {
  final TextEditingController _chatTextController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();

  final List<Message> _messages = [];
  bool _isInitial = true;
  bool _hasError = false;
  bool _isSending = false;
  bool _isPolling = false;
  bool _isLoadingOlder = false;
  bool _hasMoreOlder = true;
  bool _hasInputText = false;

  int _page = 1;
  int _lastId = 0;
  Timer? _pollingTimer;

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    _chatTextController.addListener(_onInputChanged);
    _chatScrollController.addListener(_onScroll);
    _fetchInitialMessages();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _chatTextController.removeListener(_onInputChanged);
    _chatTextController.dispose();
    _chatScrollController.removeListener(_onScroll);
    _chatScrollController.dispose();
    super.dispose();
  }

  void _onInputChanged() {
    final hasText = _chatTextController.text.trim().isNotEmpty;
    if (hasText != _hasInputText) {
      setState(() {
        _hasInputText = hasText;
      });
    }
  }

  void _onScroll() {
    if (!_chatScrollController.hasClients) return;
    if (_isInitial || _isLoadingOlder || !_hasMoreOlder) return;
    final position = _chatScrollController.position;
    if (position.pixels >= position.maxScrollExtent - 120) {
      _loadOlderMessages();
    }
  }

  void _startPolling() {
    if (!mounted) return;
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) {
        _pollingTimer?.cancel();
        return;
      }
      _pollNewMessages();
    });
  }

  void _syncLastId() {
    int maxId = _lastId;
    for (final msg in _messages) {
      final id = msg.id ?? 0;
      if (id > maxId) maxId = id;
    }
    _lastId = maxId;
  }

  void _prependUniqueMessages(List<Message> incoming) {
    if (incoming.isEmpty) return;
    final existingIds = _messages.map((m) => m.id).whereType<int>().toSet();
    final fresh = incoming.where((m) {
      final id = m.id;
      return id == null || !existingIds.contains(id);
    }).toList();
    if (fresh.isEmpty) return;
    _messages.insertAll(0, fresh);
    _syncLastId();
  }

  void _appendUniqueOlderMessages(List<Message> incoming) {
    if (incoming.isEmpty) return;
    final existingIds = _messages.map((m) => m.id).whereType<int>().toSet();
    final older = incoming.where((m) {
      final id = m.id;
      return id == null || !existingIds.contains(id);
    }).toList();
    if (older.isEmpty) return;
    _messages.addAll(older);
    _syncLastId();
  }

  Future<void> _fetchInitialMessages() async {
    _pollingTimer?.cancel();
    setState(() {
      _isInitial = true;
      _hasError = false;
      _page = 1;
      _hasMoreOlder = true;
      _lastId = 0;
    });

    try {
      final MessageResponse response = await ChatRepository().getMessageResponse(
        conversation_id: widget.conversation_id,
        page: 1,
      );
      if (!mounted) return;

      final data = response.data ?? const <Message>[];
      setState(() {
        _messages
          ..clear()
          ..addAll(data);
        _isInitial = false;
        _hasError = false;
        _hasMoreOlder = data.length >= 10;
        _syncLastId();
      });
      _startPolling();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitial = false;
        _hasError = true;
      });
    }
  }

  Future<void> _loadOlderMessages() async {
    if (_isLoadingOlder || !_hasMoreOlder) return;
    setState(() {
      _isLoadingOlder = true;
    });

    final nextPage = _page + 1;
    try {
      final MessageResponse response = await ChatRepository().getMessageResponse(
        conversation_id: widget.conversation_id,
        page: nextPage,
      );
      if (!mounted) return;

      final data = response.data ?? const <Message>[];
      setState(() {
        if (data.isEmpty) {
          _hasMoreOlder = false;
        } else {
          _page = nextPage;
          _appendUniqueOlderMessages(data);
          _hasMoreOlder = data.length >= 10;
        }
        _isLoadingOlder = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingOlder = false;
      });
    }
  }

  Future<void> _pollNewMessages() async {
    if (!mounted || _isPolling || _isSending || widget.conversation_id == null) {
      return;
    }
    _isPolling = true;
    try {
      final MessageResponse response =
          await ChatRepository().getNewMessageResponse(
        conversation_id: widget.conversation_id,
        last_message_id: _lastId,
      );
      if (!mounted) return;

      final incoming = response.data ?? const <Message>[];
      if (incoming.isNotEmpty) {
        setState(() {
          _prependUniqueMessages(incoming);
        });
      }
    } catch (_) {
      // Silently skip transient polling failures; next tick will retry.
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _onRefresh() async {
    HapticFeedback.selectionClick();
    await _fetchInitialMessages();
  }

  Future<void> _onTapSendMessage() async {
    final text = _chatTextController.text.trim();
    if (text.isEmpty || _isSending) return;

    HapticFeedback.lightImpact();
    _chatTextController.clear();
    setState(() {
      _isSending = true;
      _hasInputText = false;
    });

    try {
      final MessageResponse response =
          await ChatRepository().getInserMessageResponse(
        conversation_id: widget.conversation_id,
        message: text,
      );
      if (!mounted) return;

      final incoming = response.data ?? const <Message>[];
      setState(() {
        if (incoming.isNotEmpty) {
          _prependUniqueMessages(incoming);
        }
        _isSending = false;
      });

      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    } catch (_) {
      if (!mounted) return;
      if (_chatTextController.text.isEmpty) {
        _chatTextController.text = text;
        _chatTextController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
      }
      setState(() {
        _isSending = false;
        _hasInputText = _chatTextController.text.trim().isNotEmpty;
      });
      AppSnackBar.error(
        _isArabic
            ? 'تعذر إرسال الرسالة، حاول مرة أخرى'
            : 'Could not send message, please try again',
        context: context,
      );
    }
  }

  bool _hasValidUrl(String? url) {
    final trimmed = (url ?? '').trim();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  bool _shouldShowDateHeader(int index) {
    if (index == _messages.length - 1) return true;
    final current = _messages[index];
    final older = _messages[index + 1];
    if ((current.date ?? '').isNotEmpty && (older.date ?? '').isNotEmpty) {
      return current.date != older.date;
    }
    return current.year != older.year ||
        current.month != older.month ||
        current.dayOfMonth != older.dayOfMonth;
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: MyTheme.mainColor,
        resizeToAvoidBottomInset: true,
        appBar: _buildAppBar(context),
        body: Column(
          children: [
            Expanded(child: _buildMessagesArea(context, local)),
            _buildComposer(context, local, isRtl),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final name = (widget.messenger_name ?? '').trim();
    final title = (widget.messenger_title ?? '').trim();

    return AppBar(
      backgroundColor: MyTheme.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      leading: UsefulElements.backButton(context),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: MyTheme.mainColor,
              shape: BoxShape.circle,
              border: Border.all(color: MyTheme.light_grey),
            ),
            clipBehavior: Clip.antiAlias,
            child: _hasValidUrl(widget.messenger_image)
                ? FadeInImage.assetNetwork(
                    placeholder: 'assets/placeholder.png',
                    image: widget.messenger_image!.trim(),
                    fit: BoxFit.cover,
                    imageErrorBuilder: (_, __, ___) => const Icon(
                      Icons.storefront_rounded,
                      size: 19,
                      color: MyTheme.accent_color,
                    ),
                  )
                : const Icon(
                    Icons.storefront_rounded,
                    size: 19,
                    color: MyTheme.accent_color,
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isNotEmpty ? name : (_isArabic ? 'البائع' : 'Seller'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
                if (title.isNotEmpty)
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: MyTheme.grey_153,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: _isArabic ? 'تحديث' : 'Refresh',
          icon: Icon(
            Icons.refresh_rounded,
            color: MyTheme.dark_grey,
            size: 21,
          ),
          onPressed: _onRefresh,
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: MyTheme.light_grey),
      ),
    );
  }

  Widget _buildMessagesArea(BuildContext context, AppLocalizations local) {
    if (_isInitial) {
      return _buildChatShimmer();
    }

    if (_hasError && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: MyTheme.light_grey),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: MyTheme.brick_red.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    size: 28,
                    color: MyTheme.brick_red,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _isArabic
                      ? 'تعذر تحميل الرسائل'
                      : 'Unable to load messages',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isArabic
                      ? 'تحقق من الاتصال ثم أعد المحاولة.'
                      : 'Check your connection and try again.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: MyTheme.font_grey,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: _fetchInitialMessages,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: MyTheme.accent_color,
                      foregroundColor: MyTheme.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      _isArabic ? 'إعادة المحاولة' : 'Retry',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: MyTheme.white,
              borderRadius: BorderRadius.circular(20),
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
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 28,
                    color: MyTheme.accent_color,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _isArabic ? 'ابدأ المحادثة الآن' : 'Start the conversation',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: MyTheme.dark_font_grey,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  local.type_your_message_here,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: MyTheme.font_grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _chatScrollController,
        reverse: true,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        itemCount: _messages.length + (_isLoadingOlder ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _messages.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            );
          }

          final message = _messages[index];
          final bool showDate = _shouldShowDateHeader(index);
          final bool isCustomer = message.sendType == 'customer';

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDate && (message.date ?? '').trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: MyTheme.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: MyTheme.light_grey),
                        ),
                        child: Text(
                          message.date!.trim(),
                          style: const TextStyle(
                            fontSize: 11,
                            color: MyTheme.grey_153,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: isCustomer
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: _buildMessageBubble(
                    context: context,
                    message: message,
                    isCustomer: isCustomer,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble({
    required BuildContext context,
    required Message message,
    required bool isCustomer,
  }) {
    final maxBubbleWidth = MediaQuery.of(context).size.width * 0.76;
    final text = (message.message ?? '').trim();
    final time = (message.time ?? '').trim();

    return Container(
      constraints: BoxConstraints(
        minWidth: 72,
        maxWidth: maxBubbleWidth,
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        color: isCustomer ? MyTheme.accent_color : MyTheme.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(isCustomer ? 18 : 4),
          bottomRight: Radius.circular(isCustomer ? 4 : 18),
        ),
        border: isCustomer ? null : Border.all(color: MyTheme.light_grey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isCustomer ? MyTheme.white : MyTheme.dark_font_grey,
            ),
          ),
          if (time.isNotEmpty) ...[
            const SizedBox(height: 4),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: isCustomer
                      ? MyTheme.white.withValues(alpha: 0.80)
                      : MyTheme.grey_153,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComposer(
    BuildContext context,
    AppLocalizations local,
    bool isRtl,
  ) {
    final bool canSend = _hasInputText && !_isSending;

    return Container(
      decoration: BoxDecoration(
        color: MyTheme.white,
        border: Border(top: BorderSide(color: MyTheme.light_grey)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  decoration: BoxDecoration(
                    color: MyTheme.mainColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: MyTheme.light_grey),
                  ),
                  child: TextField(
                    controller: _chatTextController,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    style: TextStyle(
                      fontSize: 14,
                      color: MyTheme.dark_font_grey,
                    ),
                    decoration: InputDecoration(
                      hintText: local.type_your_message_here,
                      hintStyle: const TextStyle(
                        color: MyTheme.grey_153,
                        fontSize: 13.5,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: canSend ? MyTheme.accent_color : MyTheme.textfield_grey,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: canSend ? _onTapSendMessage : null,
                  child: SizedBox(
                    width: 46,
                    height: 46,
                    child: Center(
                      child: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: MyTheme.white,
                              ),
                            )
                          : Transform.flip(
                              flipX: isRtl,
                              child: const Icon(
                                Icons.send_rounded,
                                color: MyTheme.white,
                                size: 20,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatShimmer() {
    return ListView.builder(
      reverse: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      itemCount: 8,
      itemBuilder: (_, index) {
        final isRight = index.isOdd;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Align(
            alignment: isRight ? Alignment.centerRight : Alignment.centerLeft,
            child: Shimmer.fromColors(
              baseColor: MyTheme.shimmer_base,
              highlightColor: MyTheme.shimmer_highlighted,
              child: Container(
                height: 48,
                width: isRight ? 185 : 220,
                decoration: BoxDecoration(
                  color: MyTheme.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isRight ? 18 : 4),
                    bottomRight: Radius.circular(isRight ? 4 : 18),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
