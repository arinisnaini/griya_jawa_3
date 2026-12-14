
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import '../../../../core/theme/app_colors.dart';
import '../models/article_model.dart';

class ArticleDetailScreen extends StatelessWidget {
  final ArticleModel article;
  final bool isDarkMode;

  const ArticleDetailScreen({
    super.key,
    required this.article,
    required this.isDarkMode,
  });

  Color get _backgroundColor =>
      isDarkMode ? AppColors.darkBg : AppColors.lightBg;

  Color get _surfaceColor =>
      isDarkMode ? AppColors.darkCardSurface : AppColors.lightCardSurface;

  Color get _primaryTextColor =>
      isDarkMode ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

  Color get _secondaryTextColor =>
      isDarkMode ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

  Color get _borderColor =>
      isDarkMode ? AppColors.darkBorder : AppColors.lightBorder;

 @override
Widget build(BuildContext context) {
  return Scaffold(
    backgroundColor: _backgroundColor,
    appBar: AppBar(
      backgroundColor: _backgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 48,
      leadingWidth: 56,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_rounded,
          color: _primaryTextColor,
          size: 24,
        ),
        onPressed: () => Navigator.pop(context),
      ),
    ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildArticleImage(),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildArticleMetadata(),

                  const SizedBox(height: 16),

                  Text(
                    article.title,
                    style: TextStyle(
                      color: _primaryTextColor,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Divider(
                    color: _borderColor,
                    thickness: 1,
                  ),

                  const SizedBox(height: 20),

                  Html(
                    data: article.body,
                    style: {
                     "body": Style(
                       color: _primaryTextColor,
                       fontSize: FontSize(15),
                       textAlign: TextAlign.justify,
                     ),
                     "p": Style(
                      margin: Margins.only(bottom: 14),
                      lineHeight: LineHeight.number(1.8),
                     ),
                   },
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticleImage() {
    final imageUrl = article.fullImageUrl;

    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        width: double.infinity,
        height: 230,
        color: _surfaceColor,
        child: Icon(
          Icons.article_outlined,
          size: 65,
          color: _secondaryTextColor,
        ),
      );
    }

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: 250,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;

        return Container(
          width: double.infinity,
          height: 250,
          color: _surfaceColor,
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.khaki,
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded /
                      loadingProgress.expectedTotalBytes!
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: double.infinity,
          height: 230,
          color: _surfaceColor,
          child: Icon(
            Icons.broken_image_outlined,
            size: 55,
            color: _secondaryTextColor,
          ),
        );
      },
    );
  }

  Widget _buildArticleMetadata() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (article.category != null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: AppColors.khaki.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              article.category!.name,
              style: TextStyle(
                color: isDarkMode ? AppColors.khaki : AppColors.blueNight,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 13,
              color: _secondaryTextColor,
            ),
            const SizedBox(width: 6),
            Text(
              _formatDate(article.effectiveDate),
              style: TextStyle(
                color: _secondaryTextColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    if (date.millisecondsSinceEpoch == 0) {
      return '-';
    }

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
