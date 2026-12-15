
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../informasi/models/article_model.dart';
import '../../informasi/providers/information_provider.dart';
import '../../informasi/screens/all_articles_screen.dart';
import '../../informasi/screens/article_detail_screen.dart';

class InformationSection extends ConsumerStatefulWidget {
  final bool isDarkMode;

  const InformationSection({
    super.key,
    required this.isDarkMode,
  });

  @override
  ConsumerState<InformationSection> createState() =>
      _InformationSectionState();
}

class _InformationSectionState
    extends ConsumerState<InformationSection> {
  static const int _articlesPerPage = 5;
  static const double _cardHeight = 88;
  static const double _cardSpacing = 10;
  static const int _maxVisibleDots = 5;

  final PageController _pageController = PageController();

  int _currentPage = 0;

  bool get isDarkMode => widget.isDarkMode;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }


  void _openArticleDetail(ArticleModel article) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleDetailScreen(
          article: article,
          isDarkMode: isDarkMode,
        ),
      ),
    );
  }

  void _openAllArticles() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllArticlesScreen(
          isDarkMode: isDarkMode,
        ),
      ),
    );
  }

  void _goToPage(int page, int totalPages) {
    if (page < 0 || page >= totalPages) return;
    if (!_pageController.hasClients) return;

    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }


  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) return '';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }


  @override
  Widget build(BuildContext context) {
    final articlesAsync = ref.watch(publicArticlesProvider);

    final primaryTextColor = isDarkMode
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;

    final secondaryTextColor = isDarkMode
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    final cardSurfaceColor = isDarkMode
        ? AppColors.darkCardSurface
        : AppColors.lightCardSurface;

    final borderColor = isDarkMode
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
      

        Row(
          children: [
            Expanded(
              child: Text(
                'Berita & Artikel',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: _openAllArticles,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Lihat Semua',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode
                      ? AppColors.khaki
                      : AppColors.blueNight,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        articlesAsync.when(
          // LOADING
          loading: () {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: CircularProgressIndicator(
                  color: isDarkMode
                      ? AppColors.goldAccent
                      : AppColors.blueNight,
                  strokeWidth: 2,
                ),
              ),
            );
          },

          // ERROR
          error: (err, stack) {
            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardSurfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  Text(
                    'Gagal memuat informasi terbaru',
                    style: TextStyle(
                      fontSize: 13,
                      color: secondaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      ref.invalidate(publicArticlesProvider);
                    },
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                    ),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          },

          // DATA
          data: (articles) {
            if (articles.isEmpty) {
              return _buildEmptyState(
                primaryTextColor: primaryTextColor,
                secondaryTextColor: secondaryTextColor,
                borderColor: borderColor,
              );
            }

            final totalPages =
                (articles.length / _articlesPerPage).ceil();

           
            final safeCurrentPage =
                _currentPage.clamp(0, totalPages - 1);

            if (_currentPage != safeCurrentPage) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;

                setState(() {
                  _currentPage = safeCurrentPage;
                });

                if (_pageController.hasClients) {
                  _pageController.jumpToPage(safeCurrentPage);
                }
              });
            }

            final sectionHeight =
                (_cardHeight * _articlesPerPage) +
                (_cardSpacing * (_articlesPerPage - 1));

            return Column(
              children: [

                SizedBox(
                  height: sectionHeight,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: totalPages,
                    onPageChanged: (page) {
                      if (!mounted) return;

                      setState(() {
                        _currentPage = page;
                      });
                    },
                    itemBuilder: (context, pageIndex) {
                      final startIndex =
                          pageIndex * _articlesPerPage;

                      final endIndex = (startIndex +
                              _articlesPerPage)
                          .clamp(0, articles.length);

                      final pageArticles = articles.sublist(
                        startIndex,
                        endIndex,
                      );

                      return Column(
                        children: [
                          for (int i = 0;
                              i < pageArticles.length;
                              i++) ...[
                            _buildArticleCard(
                              article: pageArticles[i],
                              cardSurfaceColor: cardSurfaceColor,
                              borderColor: borderColor,
                              primaryTextColor: primaryTextColor,
                              secondaryTextColor: secondaryTextColor,
                            ),
                            if (i < pageArticles.length - 1)
                              const SizedBox(
                                height: _cardSpacing,
                              ),
                          ],
                        ],
                      );
                    },
                  ),
                ),

              

                if (totalPages > 1) ...[
                  const SizedBox(height: 18),
                  _buildPageIndicator(
                    totalPages: totalPages,
                    activeColor: isDarkMode
                        ? AppColors.goldAccent
                        : AppColors.blueNight,
                    inactiveColor: secondaryTextColor.withValues(
                      alpha: 0.35,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

 

  Widget _buildEmptyState({
    required Color primaryTextColor,
    required Color secondaryTextColor,
    required Color borderColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 32,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: isDarkMode
            ? AppColors.darkCardSurface
            : AppColors.gridLightBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Icon(
            Icons.newspaper_rounded,
            size: 40,
            color: secondaryTextColor,
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada berita terbaru',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: primaryTextColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Informasi dan berita kegiatan akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }

  

  Widget _buildArticleCard({
    required ArticleModel article,
    required Color cardSurfaceColor,
    required Color borderColor,
    required Color primaryTextColor,
    required Color secondaryTextColor,
  }) {
    final imageUrl = article.fullImageUrl;
    final formattedDate = _formatDate(article.effectiveDate);
    final categoryName = article.category?.name;

    return SizedBox(
      height: _cardHeight,
      child: Material(
        color: cardSurfaceColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openArticleDetail(article),
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                _buildLeadingThumbnail(imageUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: primaryTextColor,
                        ),
                      ),
                      if ((categoryName != null &&
                              categoryName.isNotEmpty) ||
                          formattedDate.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 7,
                          runSpacing: 3,
                          crossAxisAlignment:
                              WrapCrossAlignment.center,
                          children: [
                            if (categoryName != null &&
                                categoryName.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isDarkMode
                                      ? AppColors.gridDarkBg
                                      : AppColors.khakiSoft,
                                  borderRadius:
                                      BorderRadius.circular(6),
                                ),
                                child: Text(
                                  categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isDarkMode
                                        ? AppColors.khaki
                                        : AppColors.blueNight,
                                  ),
                                ),
                              ),
                            if (formattedDate.isNotEmpty)
                              Text(
                                formattedDate,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: secondaryTextColor,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: secondaryTextColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildLeadingThumbnail(String? imageUrl) {
    final fallbackBox = Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: isDarkMode
            ? AppColors.gridDarkBg
            : AppColors.gridLightBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        Icons.article_outlined,
        size: 25,
        color: isDarkMode
            ? AppColors.khaki
            : AppColors.blueNight,
      ),
    );

    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return fallbackBox;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallbackBox,
      ),
    );
  }


  Widget _buildPageIndicator({
    required int totalPages,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    if (totalPages <= 1) {
      return const SizedBox.shrink();
    }

    final visibleDots =
        totalPages.clamp(1, _maxVisibleDots);

    final maxStartIndex = totalPages - visibleDots;

    final startIndex = (_currentPage - visibleDots + 1)
        .clamp(0, maxStartIndex);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(visibleDots, (index) {
        final pageIndex = startIndex + index;
        final isActive = _currentPage == pageIndex;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _goToPage(pageIndex, totalPages),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 8,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubic,
              width: isActive ? 18 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: isActive ? activeColor : inactiveColor,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        );
      }),
    );
  }
}
