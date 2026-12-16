import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class DeveloperDialog extends StatelessWidget {
  const DeveloperDialog({super.key});


  static const List<Map<String, String>> developers = [
    {
      'name': 'Arin Isnaini Kurniawati',
      'role': 'Frontend Developer',
      'linkedin': 'https://www.linkedin.com/in/arin-isnaini-kurniawati-385451296',
      'github': 'https://github.com/arinisnaini',
      'instagram': 'https://www.instagram.com/are_in.7',
    },
    {
      'name': 'Alda Geutrida Banoet',
      'role': 'Backend Developer',
      'linkedin': 'https://www.linkedin.com/in/alda-banoet-520b20263',
      'github': 'https://github.com/aldageutrida',
      'instagram': 'https://www.instagram.com/aldagtrd_',
    },
  ];


  Future<void> _openSocialMedia(String url) async {
    if (url.isEmpty) return;

    final uri = Uri.tryParse(url);

    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return;
    }

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      debugPrint('Gagal membuka akun developer: $e');
    }
  }


  @override
  Widget build(BuildContext context) {
    final isDarkMode =
        Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDarkMode
        ? const Color(0xFF1E293B)
        : Colors.white;

    final textColor = isDarkMode
        ? Colors.white
        : const Color(0xFF263445);

    final secondaryColor = isDarkMode
        ? Colors.white60
        : const Color(0xFF64748B);

    return Dialog(
      backgroundColor: backgroundColor,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // HEADER
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tim Pengembang',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close_rounded,
                    color: secondaryColor,
                  ),
                  tooltip: 'Tutup',
                ),
              ],
            ),

            const SizedBox(height: 2),

            ...List.generate(
              developers.length,
              (index) {
                final developer = developers[index];

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == developers.length - 1
                        ? 0
                        : 16,
                  ),
                  child: _buildDeveloperProfile(
                    context: context,
                    developer: developer,
                    textColor: textColor,
                    secondaryColor: secondaryColor,
                  ),
                );
              },
            ),

            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF233B63),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Tutup',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildDeveloperProfile({
    required BuildContext context,
    required Map<String, String> developer,
    required Color textColor,
    required Color secondaryColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF29384D)
            : const Color(0xFFF4F6FA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [

          Text(
            developer['name'] ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            developer['role'] ?? '',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: secondaryColor,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialButton(
                icon: FontAwesomeIcons.linkedinIn,
                url: developer['linkedin'] ?? '',
                color: const Color(0xFF0A66C2),
                tooltip: 'LinkedIn',
              ),

              const SizedBox(width: 22),

              _buildSocialButton(
                icon: FontAwesomeIcons.github,
                url: developer['github'] ?? '',
                color: textColor,
                tooltip: 'GitHub',
              ),

              const SizedBox(width: 22),

              _buildSocialButton(
                icon: FontAwesomeIcons.instagram,
                url: developer['instagram'] ?? '',
                color: const Color(0xFFE4405F),
                tooltip: 'Instagram',
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildSocialButton({
    required FaIconData icon,
    required String url,
    required Color color,
    required String tooltip,
  }) {
    return InkWell(
      onTap: url.isEmpty ? null : () => _openSocialMedia(url),
      borderRadius: BorderRadius.circular(10),
      child: Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: FaIcon(
            icon,
            size: 21,
            color: url.isEmpty
                ? color.withValues(alpha: 0.35)
                : color,
          ),
        ),
      ),
    );
  }
}
