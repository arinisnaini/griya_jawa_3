import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'developer_dialog.dart';

class CooperationFooter extends StatelessWidget {
  const CooperationFooter({super.key});

  static const String _utdiUrl = 'https://www.utdi.ac.id';
  static const String _krsjawa3Url = 'https://www.krsjawa3.com';


  Future<void> _openWebsite(String url) async {
    final uri = Uri.parse(url);

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Gagal membuka website: $e');
    }
  }


  void _showDeveloperDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const DeveloperDialog(),
    );
  }


  Widget _buildPartnerLogo({
    required String imagePath,
    required String website,
  }) {
    return InkWell(
      onTap: () => _openWebsite(website),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 58,
        height: 48,
        child: Opacity(
          opacity: 0.85,
          child: Image.asset(
            imagePath,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(
        top: 20,
        bottom: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          Text(
            'Hasil Kerjasama:',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDarkMode
                  ? Colors.white70
                  : const Color(0xFF526174),
            ),
          ),

          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildPartnerLogo(
                imagePath: 'assets/partners/logo-utdi.png',
                website: _utdiUrl,
              ),

              const SizedBox(width: 18),

              _buildPartnerLogo(
                imagePath: 'assets/partners/logo-pkp2.png',
                website: _krsjawa3Url,
              ),
            ],
          ),

          const SizedBox(height: 8),

          TextButton(
            onPressed: () => _showDeveloperDialog(context),
            style: TextButton.styleFrom(
              foregroundColor: isDarkMode
                  ? const Color(0xFF9DB9E0)
                  : const Color(0xFF42699D),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Lihat Tim Pengembang',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}