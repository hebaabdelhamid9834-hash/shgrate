import 'package:active_ecommerce_cms_demo_app/custom/safe_state_mixin.dart';
import 'package:active_ecommerce_cms_demo_app/custom/useful_elements.dart';
import 'package:active_ecommerce_cms_demo_app/data_model/blog_mode.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/l10n/l10n.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/providers/blog_provider.dart';
import 'package:active_ecommerce_cms_demo_app/screens/blog_detail_screen.dart';
import 'package:active_ecommerce_cms_demo_app/screens/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

class BlogListScreen extends StatefulWidget {
  const BlogListScreen({super.key});

  @override
  State<BlogListScreen> createState() => _BlogListScreenState();
}

class _BlogListScreenState extends State<BlogListScreen>
    with SafeSetStateMixin<BlogListScreen> {
  bool _showSearchBar = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  bool get _isArabic => (app_language.$ ?? 'ar') == 'ar';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<BlogProvider>(context, listen: false).fetchBlogs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await Provider.of<BlogProvider>(context, listen: false).fetchBlogs();
  }

  void _clearSearch() {
    HapticFeedback.selectionClick();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _showSearchBar = false;
    });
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

  List<BlogModel> _filteredBlogs(List<BlogModel> allBlogs) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return allBlogs;
    return allBlogs.where((blog) {
      return blog.title.toLowerCase().contains(query) ||
          blog.category.toLowerCase().contains(query) ||
          blog.shortDescription.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bool isRtl = app_language_rtl.$ ?? true;
    final local = AppLocalizations.of(context);

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Consumer<BlogProvider>(
        builder: (context, blogProvider, _) {
          final filtered = _filteredBlogs(blogProvider.blogs);
          return Scaffold(
            backgroundColor: MyTheme.mainColor,
            appBar: _buildAppBar(context, local, blogProvider, filtered.length),
            body: _buildBody(context, local, blogProvider, filtered),
          );
        },
      ),
    );
  }

  AppBar _buildAppBar(
    BuildContext context,
    AppLocalizations local,
    BlogProvider blogProvider,
    int visibleCount,
  ) {
    return AppBar(
      backgroundColor: MyTheme.mainColor,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      leading: UsefulElements.backButton(context),
      title: _showSearchBar
          ? Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Container(
                height: 42,
                decoration: BoxDecoration(
                  color: MyTheme.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: MyTheme.light_grey),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  onChanged: (txt) {
                    setState(() {
                      _searchQuery = txt;
                    });
                  },
                  textInputAction: TextInputAction.search,
                  style: TextStyle(
                    fontSize: 14,
                    color: MyTheme.dark_font_grey,
                  ),
                  decoration: InputDecoration(
                    hintText: _isArabic
                        ? 'ابحث في المدونة...'
                        : 'Search in blogs...',
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      color: MyTheme.grey_153,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    suffixIcon: IconButton(
                      onPressed: _clearSearch,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: MyTheme.grey_153,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : Row(
              children: [
                Flexible(
                  child: Text(
                    local.all_blogs_ucf,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      color: MyTheme.dark_font_grey,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!blogProvider.isLoading && visibleCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: MyTheme.accent_color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$visibleCount',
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
        if (!_showSearchBar && blogProvider.blogs.isNotEmpty)
          IconButton(
            tooltip: _isArabic ? 'بحث' : 'Search',
            icon: Icon(
              Icons.search_rounded,
              color: MyTheme.dark_font_grey,
              size: 22,
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showSearchBar = true;
              });
            },
          ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations local,
    BlogProvider blogProvider,
    List<BlogModel> filtered,
  ) {
    if (blogProvider.isLoading && blogProvider.blogs.isEmpty) {
      return _buildShimmerGrid();
    }

    if (blogProvider.hasError && blogProvider.blogs.isEmpty) {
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
                ? 'تعذر تحميل المدونة'
                : 'Unable to load blog posts',
            subtitle: _isArabic
                ? 'تحقق من اتصالك بالإنترنت ثم أعد المحاولة.'
                : 'Please check your connection and try again.',
            actionLabel: _isArabic ? 'إعادة المحاولة' : 'Retry',
            onAction: _onRefresh,
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      final bool isSearching = _searchQuery.trim().isNotEmpty;
      return RefreshIndicator(
        color: MyTheme.accent_color,
        backgroundColor: MyTheme.white,
        onRefresh: _onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
          child: _buildStateCard(
            icon: isSearching
                ? Icons.search_off_rounded
                : Icons.article_outlined,
            iconColor: MyTheme.accent_color,
            iconBg: MyTheme.accent_color.withValues(alpha: 0.10),
            title: isSearching
                ? (_isArabic
                    ? 'لا توجد مقالات مطابقة للبحث'
                    : 'No matching articles')
                : (_isArabic
                    ? 'لا توجد مقالات متاحة حالياً'
                    : 'No blog articles available yet'),
            subtitle: isSearching
                ? (_isArabic
                    ? 'جرّب كلمات بحث أخرى أو امسح البحث لعرض كل المقالات.'
                    : 'Try different keywords or clear your search.')
                : (_isArabic
                    ? 'ستظهر هنا أحدث المقالات والأدلة والنصائح فور نشرها.'
                    : 'Latest articles and shopping tips will appear here soon.'),
            actionLabel: isSearching
                ? (_isArabic ? 'مسح البحث' : 'Clear search')
                : (_isArabic ? 'تصفح المنتجات' : 'Browse Products'),
            onAction: isSearching ? _clearSearch : _goToHome,
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: MyTheme.accent_color,
      backgroundColor: MyTheme.white,
      onRefresh: _onRefresh,
      child: MasonryGridView.count(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 105),
        crossAxisCount: 2,
        itemCount: filtered.length,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        itemBuilder: (context, index) => _buildBlogCard(filtered[index]),
      ),
    );
  }

  Widget _buildBlogCard(BlogModel blog) {
    final category = blog.category.trim();
    final shortDesc = blog.shortDescription.trim();

    return Material(
      color: MyTheme.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BlogDetailsScreen(blog: blog),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MyTheme.light_grey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: _hasValidUrl(blog.banner)
                    ? FadeInImage.assetNetwork(
                        placeholder: 'assets/placeholder_rectangle.png',
                        image: blog.banner.trim(),
                        fit: BoxFit.cover,
                        imageErrorBuilder: (_, __, ___) => Image.asset(
                          'assets/placeholder_rectangle.png',
                          fit: BoxFit.cover,
                        ),
                      )
                    : Image.asset(
                        'assets/placeholder_rectangle.png',
                        fit: BoxFit.cover,
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (category.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: MyTheme.accent_color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: MyTheme.accent_color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      blog.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: MyTheme.dark_font_grey,
                        height: 1.35,
                      ),
                    ),
                    if (shortDesc.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        shortDesc,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: MyTheme.font_grey,
                          height: 1.4,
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
    );
  }

  Widget _buildShimmerGrid() {
    return MasonryGridView.count(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      crossAxisCount: 2,
      itemCount: 6,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (_, __) {
        return Container(
          decoration: BoxDecoration(
            color: MyTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: MyTheme.light_grey),
          ),
          clipBehavior: Clip.antiAlias,
          child: Shimmer.fromColors(
            baseColor: MyTheme.shimmer_base,
            highlightColor: MyTheme.shimmer_highlighted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 108,
                  width: double.infinity,
                  color: MyTheme.white,
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 14,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: MyTheme.white,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 11,
                        width: 100,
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
}
