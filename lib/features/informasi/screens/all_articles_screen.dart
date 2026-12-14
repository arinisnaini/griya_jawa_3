
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../models/article_model.dart';
import '../providers/information_provider.dart';
import 'article_detail_screen.dart';

enum ArticleViewMode {
  stack,
  grid,
}

class AllArticlesScreen extends ConsumerStatefulWidget {
  final bool isDarkMode;

  const AllArticlesScreen({
    super.key,
    required this.isDarkMode,
  });

  @override
  ConsumerState<AllArticlesScreen> createState() =>
      _AllArticlesScreenState();
}

class _AllArticlesScreenState extends ConsumerState<AllArticlesScreen> {
  ArticleViewMode _viewMode = ArticleViewMode.stack;

  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  int _gridColumns = 3;
  int _initialGridColumns = 3;

  bool get isDarkMode => widget.isDarkMode;

  @override
  void dispose() {
    _searchController.dispose();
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
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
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

    final surfaceColor = isDarkMode
        ? AppColors.darkCardSurface
        : AppColors.lightCardSurface;

    final borderColor = isDarkMode
        ? AppColors.darkBorder
        : AppColors.lightBorder;

    return Scaffold(
      backgroundColor: isDarkMode
          ? AppColors.darkBg
          : AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: isDarkMode
            ? AppColors.darkBg
            : AppColors.lightBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: primaryTextColor,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Semua Berita & Artikel',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: primaryTextColor,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim().toLowerCase();
                  });
                },
                style: TextStyle(
                  fontSize: 13,
                  color: primaryTextColor,
                ),
                decoration: InputDecoration(
                  hintText: 'Cari berita atau artikel...',
                  hintStyle: TextStyle(
                    fontSize: 13,
                    color: secondaryTextColor,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: secondaryTextColor,
                    size: 21,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: secondaryTextColor,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(
                      color: isDarkMode
                          ? AppColors.khaki
                          : AppColors.blueNight,
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daftar Artikel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryTextColor,
                      ),
                    ),
                  ),
                  _buildViewSwitcher(
                    borderColor: borderColor,
                    surfaceColor: surfaceColor,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Expanded(
              child: articlesAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(
                    color: isDarkMode
                        ? AppColors.goldAccent
                        : AppColors.blueNight,
                    strokeWidth: 2,
                  ),
                ),
                error: (error, stack) => _buildErrorState(
                  primaryTextColor,
                  secondaryTextColor,
                ),
                data: (articlesList) {
                  final articles = [...articlesList];

                  articles.sort(
                    (a, b) => b.effectiveDate.compareTo(
                      a.effectiveDate,
                    ),
                  );

                  final filteredArticles = articles.where((article) {
                    return article.title
                        .toLowerCase()
                        .contains(_searchQuery);
                  }).toList();

                  if (filteredArticles.isEmpty) {
                    return _buildEmptyState(
                      primaryTextColor,
                      secondaryTextColor,
                    );
                  }

                  return _viewMode == ArticleViewMode.stack
                      ? _buildStackView(
                          filteredArticles,
                          primaryTextColor,
                          secondaryTextColor,
                          surfaceColor,
                          borderColor,
                        )
                      : _buildGridView(
                          filteredArticles,
                          primaryTextColor,
                          secondaryTextColor,
                          surfaceColor,
                          borderColor,
                        );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SWITCH STACK DAN GRID
  Widget _buildViewSwitcher({
    required Color borderColor,
    required Color surfaceColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildViewButton(
            icon: Icons.view_agenda_outlined,
            mode: ArticleViewMode.stack,
          ),
          _buildViewButton(
            icon: Icons.grid_view_rounded,
            mode: ArticleViewMode.grid,
          ),
        ],
      ),
    );
  }

  Widget _buildViewButton({
    required IconData icon,
    required ArticleViewMode mode,
  }) {
    final selected = _viewMode == mode;

    return GestureDetector(
      onTap: () {
        setState(() {
          _viewMode = mode;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 36,
        height: 32,
        decoration: BoxDecoration(
          color: selected
              ? (isDarkMode
                  ? AppColors.khaki
                  : AppColors.blueNight)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          size: 19,
          color: selected
              ? (isDarkMode
                  ? AppColors.blueNight
                  : Colors.white)
              : (isDarkMode
                  ? AppColors.darkTextSecondary
                  : AppColors.lightTextSecondary),
        ),
      ),
    );
  }

  // STACK VIEW
  Widget _buildStackView(
    List<ArticleModel> articles,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color surfaceColor,
    Color borderColor,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: articles.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _buildStackCard(
          articles[index],
          primaryTextColor,
          secondaryTextColor,
          surfaceColor,
          borderColor,
        );
      },
    );
  }

  Widget _buildStackCard(
    ArticleModel article,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color surfaceColor,
    Color borderColor,
  ) {
    return Material(
      color: surfaceColor,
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
              _buildThumbnail(
                article.fullImageUrl,
                width: 92,
                height: 78,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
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
                    const SizedBox(height: 7),
                    _buildArticleMetadata(
                      article,
                      secondaryTextColor,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: secondaryTextColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridView(
    List<ArticleModel> articles,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color surfaceColor,
    Color borderColor,
  ) {
    return GestureDetector(
      onScaleStart: (_) {
        _initialGridColumns = _gridColumns;
      },
      onScaleUpdate: (details) {
        final columnChange = ((1 - details.scale) * 4).round();

        final newColumns =
            (_initialGridColumns + columnChange).clamp(2, 5);

        if (newColumns != _gridColumns) {
          setState(() {
            _gridColumns = newColumns;
          });
        }
      },
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        itemCount: articles.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _gridColumns,
          crossAxisSpacing: 9,
          mainAxisSpacing: 12,
          childAspectRatio: _gridColumns >= 4 ? 0.68 : 0.55,
        ),
        itemBuilder: (context, index) {
          return _buildGridCard(
            articles[index],
            primaryTextColor,
            secondaryTextColor,
            surfaceColor,
            borderColor,
          );
        },
      ),
    );
  }

  // GRID CARD
  Widget _buildGridCard(
    ArticleModel article,
    Color primaryTextColor,
    Color secondaryTextColor,
    Color surfaceColor,
    Color borderColor,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth;

        final titleFontSize =
            (cardWidth * 0.085).clamp(9.0, 13.0);
        final dateFontSize =
            (cardWidth * 0.065).clamp(7.5, 10.0);

        final cardPadding =
            (cardWidth * 0.06).clamp(4.0, 9.0);

        final imageAspectRatio = _gridColumns >= 4 ? 1.0 : 1.15;

        return Material(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),

            onTap: () => _openArticleDetail(article),

            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: imageAspectRatio,
                    child: _buildThumbnail(
                      article.fullImageUrl,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(cardPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            article.title,
                            maxLines: _gridColumns >= 4 ? 4 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: titleFontSize,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: primaryTextColor,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _formatDate(article.effectiveDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: dateFontSize,
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // THUMBNAIL
  Widget _buildThumbnail(
    String? imageUrl, {
    required double width,
    required double height,
  }) {
    final fallback = Container(
      width: width,
      height: height,
      color: isDarkMode
          ? AppColors.gridDarkBg
          : AppColors.gridLightBg,
      alignment: Alignment.center,
      child: Icon(
        Icons.article_outlined,
        size: 25,
        color: isDarkMode
            ? AppColors.khaki
            : AppColors.blueNight,
      ),
    );

    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return fallback;
    }

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }

  Widget _buildArticleMetadata(
    ArticleModel article,
    Color secondaryTextColor,
  ) {
    final category = article.category?.name;
    final date = _formatDate(article.effectiveDate);

    return Wrap(
      spacing: 7,
      runSpacing: 3,
      children: [
        if (category != null && category.isNotEmpty)
          Text(
            category,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isDarkMode
                  ? AppColors.khaki
                  : AppColors.blueNight,
            ),
          ),
        if (date.isNotEmpty)
          Text(
            date,
            style: TextStyle(
              fontSize: 10,
              color: secondaryTextColor,
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState(
    Color primaryTextColor,
    Color secondaryTextColor,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _searchQuery.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.newspaper_rounded,
              size: 42,
              color: secondaryTextColor,
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Artikel tidak ditemukan'
                  : 'Belum ada berita dan artikel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Coba gunakan kata kunci lainnya.'
                  : 'Artikel yang tersedia akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ERROR STATE
  Widget _buildErrorState(
    Color primaryTextColor,
    Color secondaryTextColor,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 40,
              color: secondaryTextColor,
            ),
            const SizedBox(height: 12),
            Text(
              'Gagal memuat berita dan artikel',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: primaryTextColor,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                ref.invalidate(publicArticlesProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}