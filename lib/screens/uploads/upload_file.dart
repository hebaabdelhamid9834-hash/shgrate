import 'dart:io';

import 'package:active_ecommerce_cms_demo_app/custom/lang_text.dart';
import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/toast_component.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/uploaded_file_list_response.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/upload_repository.dart';
import 'package:active_ecommerce_cms_demo_app/screens/classified_ads/classified_product_add.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class UploadFile extends StatefulWidget {
  const UploadFile({
    super.key,
    this.fileType = "",
    this.canSelect = false,
    this.canMultiSelect = false,
    this.prevData,
  });

  final String fileType;
  final bool canSelect;
  final bool canMultiSelect;
  final List<FileInfo>? prevData;

  @override
  State<UploadFile> createState() => _UploadFileState();
}

class _UploadFileState extends State<UploadFile>
    with SafeSetStateMixin<UploadFile> {
  final ScrollController mainScrollController = ScrollController();
  final TextEditingController searchEditingController = TextEditingController();
  String searchTxt = "";

  CommonDropDownItem? sortBy;
  final List<CommonDropDownItem> sortList = [
    CommonDropDownItem("newest", "الأحدث"),
    CommonDropDownItem("oldest", "الأقدم"),
    CommonDropDownItem("smallest", "الأصغر"),
    CommonDropDownItem("largest", "الأكبر"),
  ];

  List<FileInfo> _images = [];
  List<FileInfo> _selectedImages = [];
  bool _faceData = false;
  bool _hasError = false;
  bool _isLoadingMore = false;
  bool _isUploading = false;
  int currentPage = 1;
  int _lastPage = 1;

  bool _hasValidImageUrl(String? url) {
    if (url == null) return false;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  String _displayFileName(FileInfo file) {
    final ext = (file.extension ?? '').trim();
    final orig = (file.fileOriginalName ?? '').trim();
    if (orig.isNotEmpty && orig.toLowerCase() != 'null') {
      if (ext.isNotEmpty && !orig.toLowerCase().endsWith('.${ext.toLowerCase()}')) {
        return '$orig.$ext';
      }
      return orig;
    }

    final rawPath = (file.fileName ?? '').trim();
    if (rawPath.isNotEmpty && rawPath.toLowerCase() != 'null') {
      final base = rawPath.split('/').last.trim();
      if (base.isNotEmpty) {
        return base;
      }
    }

    final idLabel = file.id != null ? '#${file.id}' : 'file';
    return ext.isNotEmpty ? '$idLabel.$ext' : idLabel;
  }

  String _formatFileSize(dynamic rawSize) {
    if (rawSize == null) return '';
    final bytes = double.tryParse(rawSize.toString());
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '${bytes.toInt()} B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<FilePickerResult?> pickSingleFile() async {
    return await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        "jpg",
        "jpeg",
        "png",
        "svg",
        "webp",
        "gif",
        "mp4",
        "mpg",
        "mpeg",
        "webm",
        "ogg",
        "avi",
        "mov",
        "flv",
        "swf",
        "mkv",
        "wmv",
        "wma",
        "aac",
        "wav",
        "mp3",
        "zip",
        "rar",
        "7z",
        "doc",
        "txt",
        "docx",
        "pdf",
        "csv",
        "xml",
        "ods",
        "xlr",
        "xls",
        "xlsx",
      ],
    );
  }

  Future<void> chooseAndUploadFile(BuildContext ctx) async {
    if (_isUploading) return;

    try {
      final FilePickerResult? file = await pickSingleFile();
      if (!mounted) return;

      if (file == null ||
          file.paths.isEmpty ||
          file.paths.first == null ||
          file.paths.first!.isEmpty) {
        ToastComponent.showDialog(
          LangText(context).local.no_file_chosen_ucf,
        );
        return;
      }

      setState(() => _isUploading = true);
      final fileUploadResponse = await FileUploadRepository().fileUpload(
        File(file.paths.first!),
      );
      if (!mounted) return;

      ToastComponent.showDialog(fileUploadResponse.message);
      await resetData();
    } catch (e) {
      debugPrint('File upload failed: $e');
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> getImageList({bool isLoadMore = false}) async {
    if (isLoadMore && _isLoadingMore) return;
    if (isLoadMore) {
      setState(() => _isLoadingMore = true);
    }

    try {
      final response = await FileUploadRepository().getFiles(
        currentPage,
        searchTxt,
        widget.fileType,
        sortBy?.key ?? 'newest',
      );
      if (!mounted) return;

      final List<FileInfo> fetched = response.data ?? <FileInfo>[];
      final parsedLastPage =
          int.tryParse(response.meta?.lastPage?.toString() ?? '') ?? 1;

      setState(() {
        if (currentPage == 1) {
          _images = List<FileInfo>.from(fetched);
        } else {
          _images.addAll(fetched);
        }
        _lastPage = parsedLastPage < 1 ? 1 : parsedLastPage;
        _faceData = true;
        _hasError = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      debugPrint('Failed to load uploaded files: $e');
      if (!mounted) return;
      if (isLoadMore && currentPage > 1) {
        currentPage--;
      }
      setState(() {
        _faceData = true;
        _isLoadingMore = false;
        if (_images.isEmpty) {
          _hasError = true;
        }
      });
    }
  }

  Future<bool> fetchData() async {
    await getImageList();
    return true;
  }

  void _tabOption(int index, dynamic imageId, int listIndex) {
    switch (index) {
      case 0:
        _confirmDelete(imageId);
        break;
      default:
        break;
    }
  }

  void _confirmDelete(dynamic imageId) {
    final isRtl = app_language_rtl.$ ?? false;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: MyTheme.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            LangText(context).local.delete_ucf,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MyTheme.dark_font_grey,
            ),
          ),
          content: Text(
            isRtl
                ? 'هل أنت متأكد من حذف هذا الملف؟'
                : 'Are you sure you want to delete this file?',
            style: const TextStyle(
              fontSize: 14,
              color: MyTheme.font_grey,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                LangText(context).local.cancel_ucf,
                style: const TextStyle(
                  color: MyTheme.font_grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MyTheme.brick_red,
                foregroundColor: MyTheme.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                delete(imageId);
              },
              child: Text(
                LangText(context).local.delete_ucf,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> delete(dynamic id) async {
    try {
      final response = await FileUploadRepository().deleteFile(id);
      if (!mounted) return;

      ToastComponent.showDialog(response.message);
      if (response.result == true) {
        _selectedImages.removeWhere((element) => element.id == id);
        await resetData();
      }
    } catch (e) {
      debugPrint('Failed to delete uploaded file: $e');
      if (mounted) {
        ToastComponent.showDialog(LangText(context).local.network_error);
      }
    }
  }

  Future<bool> clearData() async {
    _images = [];
    _faceData = false;
    _hasError = false;
    _isLoadingMore = false;
    currentPage = 1;
    _lastPage = 1;
    setState(() {});
    return true;
  }

  void sorted() {
    resetData();
  }

  void search() {
    FocusScope.of(context).unfocus();
    searchTxt = searchEditingController.text.trim();
    resetData();
  }

  Future<bool> resetData() async {
    await clearData();
    await fetchData();
    return true;
  }

  Future<void> refresh() async {
    await resetData();
  }

  void scrollControllerPosition() {
    mainScrollController.addListener(() {
      if (!mounted || !mainScrollController.hasClients) return;
      final position = mainScrollController.position;
      if (position.pixels >= position.maxScrollExtent - 160 &&
          !_isLoadingMore &&
          currentPage < _lastPage) {
        currentPage++;
        getImageList(isLoadMore: true);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.prevData != null && widget.prevData!.isNotEmpty) {
      _selectedImages = List<FileInfo>.from(widget.prevData!);
    }
    sortBy = sortList.first;
    scrollControllerPosition();
    fetchData();
  }

  @override
  void dispose() {
    mainScrollController.dispose();
    searchEditingController.dispose();
    super.dispose();
  }

  void _popWithSelection() {
    Navigator.of(context).pop(_selectedImages);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope<List<FileInfo>>(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) {
            _popWithSelection();
          }
        },
        child: Scaffold(
          backgroundColor: MyTheme.mainColor,
          appBar: AppBar(
            backgroundColor: MyTheme.mainColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_rounded,
                color: MyTheme.dark_font_grey,
              ),
              onPressed: _popWithSelection,
            ),
            title: Text(
              LangText(context).local.upload_file_ucf,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: MyTheme.dark_font_grey,
              ),
            ),
            actions: [
              if (widget.canSelect && _selectedImages.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: Center(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _popWithSelection,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: MyTheme.green,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${LangText(context).local.select_ucf} (${_selectedImages.length})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: MyTheme.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              buildFilterSection(context),
              Expanded(
                child: RefreshIndicator(
                  color: MyTheme.accent_color,
                  backgroundColor: MyTheme.white,
                  onRefresh: refresh,
                  child: _buildBodyContent(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBodyContent(BuildContext context) {
    if (!_faceData) {
      return buildShimmerList(context);
    }
    if (_hasError && _images.isEmpty) {
      return _buildErrorState(context);
    }
    if (_images.isEmpty) {
      return _buildEmptyState(context);
    }
    return buildImageListView();
  }

  Widget _buildEmptyState(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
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
                  Icons.folder_open_rounded,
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
                onPressed: _isUploading ? null : () => chooseAndUploadFile(context),
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: Text(
                  LangText(context).local.upload_file_ucf,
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

  Widget _buildErrorState(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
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
                LangText(context).local.network_error,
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
                onPressed: resetData,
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

  Widget buildShimmerList(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.88,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ShimmerHelper().buildBasicShimmer(
            height: 180.0,
            width: double.infinity,
          ),
        );
      },
    );
  }

  Widget buildImageListView() {
    return CustomScrollView(
      controller: mainScrollController,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.86,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => buildImageItem(index),
              childCount: _images.length,
            ),
          ),
        ),
        if (_isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: MyTheme.accent_color,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  bool _isSelected(dynamic id) {
    return _selectedImages.any((element) => element.id == id);
  }

  void _toggleSelection(FileInfo item) {
    if (!widget.canSelect) return;
    if (widget.canMultiSelect) {
      if (_isSelected(item.id)) {
        _selectedImages.removeWhere((element) => element.id == item.id);
      } else {
        _selectedImages.add(item);
      }
    } else {
      if (_isSelected(item.id)) {
        _selectedImages.removeWhere((element) => element.id == item.id);
      } else {
        _selectedImages = [item];
      }
    }
    setState(() {});
  }

  Widget buildImageItem(int index) {
    final file = _images[index];
    final isSelected = _isSelected(file.id);
    final displayName = _displayFileName(file);
    final fileSizeLabel = _formatFileSize(file.fileSize);
    final extLabel = (file.extension ?? '').trim().toUpperCase();
    final isImage = file.type != "document" && _hasValidImageUrl(file.url);

    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.canSelect ? () => _toggleSelection(file) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? MyTheme.accent_color
                  : MyTheme.light_grey.withValues(alpha: 0.9),
              width: isSelected ? 2.0 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: MyTheme.mainColor,
                      child: isImage
                          ? FadeInImage.assetNetwork(
                              placeholder: 'assets/placeholder.png',
                              image: file.url!.trim(),
                              fit: BoxFit.cover,
                              imageErrorBuilder: (context, error, stackTrace) {
                                return _buildDocumentPlaceholder(extLabel);
                              },
                            )
                          : _buildDocumentPlaceholder(extLabel),
                    ),
                    if (isSelected)
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: buildCheckContainer(),
                      ),
                    if (!widget.canMultiSelect && !widget.canSelect)
                      PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: showOptions(
                          imageId: file.id,
                          listIndex: index,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: MyTheme.dark_font_grey,
                      ),
                    ),
                    if (extLabel.isNotEmpty || fileSizeLabel.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (extLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: MyTheme.accent_color
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                extLabel,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: MyTheme.accent_color,
                                ),
                              ),
                            ),
                          if (extLabel.isNotEmpty && fileSizeLabel.isNotEmpty)
                            const SizedBox(width: 6),
                          if (fileSizeLabel.isNotEmpty)
                            Expanded(
                              child: Text(
                                fileSizeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: MyTheme.font_grey,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentPlaceholder(String extLabel) {
    return Container(
      color: MyTheme.mainColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: MyTheme.accent_color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.insert_drive_file_outlined,
              size: 26,
              color: MyTheme.accent_color,
            ),
          ),
          if (extLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              extLabel,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: MyTheme.font_grey,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget buildUploadFileContainer(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Material(
        color: MyTheme.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _isUploading ? null : () => chooseAndUploadFile(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: MyTheme.accent_color.withValues(alpha: 0.45),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: _isUploading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: MyTheme.accent_color,
                            ),
                          )
                        : const Icon(
                            Icons.cloud_upload_outlined,
                            size: 24,
                            color: MyTheme.accent_color,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isUploading
                            ? (isRtl ? 'جاري رفع الملف...' : 'Uploading file...')
                            : LangText(context).local.upload_file_ucf,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: MyTheme.dark_font_grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isRtl
                            ? 'اضغط لاختيار صورة أو مستند من جهازك'
                            : 'Tap to choose an image or document',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: MyTheme.font_grey,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.add_circle_rounded,
                  color: MyTheme.accent_color,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildFilterSection(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        buildUploadFileContainer(context),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: MyTheme.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: MyTheme.light_grey,
                    width: 1,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<CommonDropDownItem>(
                    isDense: true,
                    dropdownColor: MyTheme.white,
                    borderRadius: BorderRadius.circular(12),
                    icon: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: MyTheme.dark_font_grey,
                      size: 20,
                    ),
                    value: sortBy,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => sortBy = value);
                      sorted();
                    },
                    items: sortList
                        .map(
                          (value) => DropdownMenuItem<CommonDropDownItem>(
                            value: value,
                            child: Text(
                              value.value ?? '',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: MyTheme.dark_font_grey,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: MyTheme.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: MyTheme.light_grey,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: buildFlatEditTextFiled()),
                      if (searchEditingController.text.isNotEmpty)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: MyTheme.font_grey,
                          ),
                          onPressed: () {
                            searchEditingController.clear();
                            search();
                          },
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: search,
                        child: const SizedBox(
                          width: 40,
                          height: 44,
                          child: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: MyTheme.accent_color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildFlatEditTextFiled() {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
      child: TextField(
        controller: searchEditingController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => search(),
        onChanged: (_) => setState(() {}),
        style: TextStyle(
          fontSize: 13,
          color: MyTheme.dark_font_grey,
        ),
        decoration: InputDecoration.collapsed(
          hintText: LangText(context).local.search_here_ucf,
          hintStyle: const TextStyle(
            fontSize: 13,
            color: MyTheme.font_grey,
          ),
        ),
      ),
    );
  }

  Widget buildCheckContainer() {
    return Container(
      height: 24,
      width: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: MyTheme.green,
        border: Border.all(color: MyTheme.white, width: 2),
      ),
      child: const Icon(Icons.check_rounded, color: MyTheme.white, size: 14),
    );
  }

  Widget showOptions({int? listIndex, dynamic imageId}) {
    return PopupMenuButton<MenuOptions>(
      color: MyTheme.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (MenuOptions result) {
        _tabOption(result.index, imageId, listIndex ?? 0);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<MenuOptions>>[
        PopupMenuItem<MenuOptions>(
          value: MenuOptions.Delete,
          child: Row(
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: MyTheme.brick_red,
              ),
              const SizedBox(width: 8),
              Text(
                LangText(context).local.delete_ucf,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: MyTheme.brick_red,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: MyTheme.white.withValues(alpha: 0.92),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 6,
            ),
          ],
        ),
        child: Icon(
          Icons.more_vert_rounded,
          size: 18,
          color: MyTheme.dark_font_grey,
        ),
      ),
    );
  }
}

enum MenuOptions { Delete }
