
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

  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) return '';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  void _goToPage(int page, int totalPages) {
    if (page < 0 || page >= totalPages) return;

    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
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
        // HEADER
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
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AllArticlesScreen(
                      isDarkMode: isDarkMode,
                    ),
                  ),
                );
              },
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

        // DATA BERITA
        articlesAsync.when(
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
                    onPressed: () =>
                        ref.invalidate(publicArticlesProvider),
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
          data: (articles) {
            if (articles.isEmpty) {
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

            final totalPages =
                (articles.length / _articlesPerPage).ceil();

            if (_currentPage >= totalPages) {
              _currentPage = totalPages - 1;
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
                              const SizedBox(height: _cardSpacing),
                          ],
                        ],
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                _buildPagination(
                  totalPages: totalPages,
                  secondaryTextColor: secondaryTextColor,
                  primaryTextColor: primaryTextColor,
                  borderColor: borderColor,
                  cardSurfaceColor: cardSurfaceColor,
                ),
              ],
            );
          },
        ),
      ],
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
                                padding:
                                    const EdgeInsets.symmetric(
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

  // THUMBNAIL BERITA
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

  Widget _buildPagination({
    required int totalPages,
    required Color secondaryTextColor,
    required Color primaryTextColor,
    required Color borderColor,
    required Color cardSurfaceColor,
  }) {
    if (totalPages <= 1) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildPageArrow(
            icon: Icons.chevron_left_rounded,
            enabled: _currentPage > 0,
            onTap: () => _goToPage(
              _currentPage - 1,
              totalPages,
            ),
            secondaryTextColor: secondaryTextColor,
            borderColor: borderColor,
            cardSurfaceColor: cardSurfaceColor,
          ),

          const SizedBox(width: 14),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.blueNight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${_currentPage + 1} / $totalPages',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),

          const SizedBox(width: 14),

          _buildPageArrow(
            icon: Icons.chevron_right_rounded,
            enabled: _currentPage < totalPages - 1,
            onTap: () => _goToPage(
              _currentPage + 1,
              totalPages,
            ),
            secondaryTextColor: secondaryTextColor,
            borderColor: borderColor,
            cardSurfaceColor: cardSurfaceColor,
          ),
        ],
      ),
    );
  }

  Widget _buildPageArrow({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
    required Color secondaryTextColor,
    required Color borderColor,
    required Color cardSurfaceColor,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cardSurfaceColor,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: borderColor),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? secondaryTextColor
              : secondaryTextColor.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
