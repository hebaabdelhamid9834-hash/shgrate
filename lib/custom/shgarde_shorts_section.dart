import 'package:active_ecommerce_cms_demo_app/data_model/offer_short.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_cms_demo_app/helpers/shimmer_helper.dart';
import 'package:active_ecommerce_cms_demo_app/my_theme.dart';
import 'package:active_ecommerce_cms_demo_app/repositories/offers_repository.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ShgardeShortsSection extends StatefulWidget {
  const ShgardeShortsSection({super.key});

  @override
  State<ShgardeShortsSection> createState() => _ShgardeShortsSectionState();
}

class _ShgardeShortsSectionState extends State<ShgardeShortsSection> {
  late Future<List<OfferShort>> _shortsFuture;

  @override
  void initState() {
    super.initState();
    _shortsFuture = _loadShorts();
  }

  Future<List<OfferShort>> _loadShorts() async {
    try {
      final shorts = await OffersRepository().getShorts();
      debugPrint('========== HOME VIDEOS PARSED ==========', wrapWidth: 120);
      debugPrint('COUNT: ${shorts.length}', wrapWidth: 120);
      for (var index = 0; index < shorts.length; index++) {
        final short = shorts[index];
        debugPrint(
          '[$index] id=${short.id}, title=${short.title}, '
          'thumbnail=${short.thumbnailUrl}, video=${short.videoUrl}, web=${short.webUrl}',
          wrapWidth: 120,
        );
      }
      debugPrint('==========================================', wrapWidth: 120);
      return shorts;
    } catch (error, stackTrace) {
      debugPrint('========== HOME VIDEOS ERROR ==========', wrapWidth: 120);
      debugPrint('ERROR: $error', wrapWidth: 120);
      debugPrintStack(stackTrace: stackTrace);
      debugPrint('========================================', wrapWidth: 120);
      // The website is the fallback source while the mobile endpoint is empty
      // or temporarily unavailable.
      return const [];
    }
  }

  void _openShorts() {
    if (!mounted) return;
    context.push('/shorts');
  }

  void _openShort(OfferShort short) {
    // Open the offer page when it is available. A raw video URL does not
    // always render correctly inside a WebView and can result in a blank page.
    final url = short.webUrl ?? short.videoUrl;
    if (url == null) {
      _openShorts();
      return;
    }

    // Keep the page inside the GoRouter route so the app-level WhatsApp
    // floating button is not displayed over a website that already has its
    // own contact button.
    final shortsUrl = Uri(
      path: '/shorts',
      queryParameters: {
        'url': url,
        if (short.webUrl == null) 'video': '1',
      },
    ).toString();
    context.push(shortsUrl);
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = app_language_rtl.$ ?? true;
    final title = isRtl ? 'شورتس وعروض الفيديو' : 'Shorts & video offers';
    final seeAll = isRtl ? 'عرض الكل' : 'View all';

    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: MyTheme.accent_color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xff000000),
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: MyTheme.accent_color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openShorts,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 10, 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            seeAll,
                            style: const TextStyle(
                              color: MyTheme.accent_color,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: MyTheme.accent_color,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          FutureBuilder<List<OfferShort>>(
            future: _shortsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const _ShortsLoadingCard();
              }

              final shorts = snapshot.data ?? const <OfferShort>[];
              if (shorts.isEmpty) {
                return _EmptyShortsCard(onTap: _openShorts, isRtl: isRtl);
              }

              return SizedBox(
                height: 214,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  itemCount: shorts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, index) => _ShortCard(
                    short: shorts[index],
                    isRtl: isRtl,
                    onTap: () => _openShort(shorts[index]),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ShortCard extends StatelessWidget {
  const _ShortCard({
    required this.short,
    required this.isRtl,
    required this.onTap,
  });

  final OfferShort short;
  final bool isRtl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SizedBox(
        width: 142,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
                spreadRadius: 0,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ShortImage(url: short.thumbnailUrl),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.42, 0.78, 1.0],
                        colors: [
                          Color(0x26000000),
                          Colors.transparent,
                          Color(0x66000000),
                          Color(0xD9000000),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            isRtl ? 'فيديو' : 'Video',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.30),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                      child: Text(
                        short.title?.isNotEmpty == true ? short.title! : 'Shgarde',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortImage extends StatelessWidget {
  const _ShortImage({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null) return const _ShortPlaceholder();
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const _ShortPlaceholder(),
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : const _ShortPlaceholder(),
    );
  }
}

class _ShortPlaceholder extends StatelessWidget {
  const _ShortPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color.fromRGBO(11, 121, 191, .12),
      child: const Center(
        child: Icon(
          Icons.local_offer_outlined,
          color: MyTheme.accent_color,
          size: 42,
        ),
      ),
    );
  }
}

class _EmptyShortsCard extends StatelessWidget {
  const _EmptyShortsCard({required this.onTap, required this.isRtl});

  final VoidCallback onTap;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 136,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                colors: [Color(0xff0b79bf), Color(0xff075183)],
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 48,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRtl ? 'شاهد عروض شقردي بالفيديو' : 'Watch Shgarde video offers',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isRtl ? 'اضغط للمشاهدة' : 'Tap to watch',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortsLoadingCard extends StatelessWidget {
  const _ShortsLoadingCard();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 205,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, __) => ShimmerHelper().buildBasicShimmer(
          height: 205,
          width: 142,
          radius: 14,
        ),
      ),
    );
  }
}
