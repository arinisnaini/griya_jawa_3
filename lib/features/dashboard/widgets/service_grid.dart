
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/module_data.dart';

class ServicesGrid extends StatelessWidget {
  final bool isDarkMode;
  final VoidCallback onShowAllServices;

  const ServicesGrid({
    super.key,
    required this.isDarkMode,
    required this.onShowAllServices,
  });

  void _showLoginPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Segera Hadir"),
        content: const Text(
          "Fitur sedang dalam tahap pengembangan dan akan segera hadir.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Mengerti"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final boxBgColor =
          AppColors.icon;

    final iconTextColor =
          AppColors.blueNight;

    final titleColor = 
          isDarkMode ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 5,
        childAspectRatio: 0.7,
      ),
      itemCount: appModules.length,
      itemBuilder: (context, index) {
        final item = appModules[index];

        return GestureDetector(
          onTap: () {
            if (item.route != null) {
              context.push(item.route!);
            } else if (item.title == 'Semua') {
              onShowAllServices();
            } else {
              _showLoginPopup(context);
            }
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: item.imagePath != null
                    ? Image.asset(
                        item.imagePath!,
                        width: 76,
                        height: 76,
                        fit: BoxFit.contain,
                      )
                    : Container(
                        decoration: BoxDecoration(
                          color: boxBgColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          item.icon,
                          size: 45,
                          color: iconTextColor,
                        ),
                      ),
              ),

              const SizedBox(height: 8),

              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: item.title == 'Semua'
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: titleColor,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
