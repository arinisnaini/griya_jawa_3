import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/module_data.dart'; 

class BottomServicesSheet extends StatefulWidget {
  final bool isDarkMode;

  const BottomServicesSheet({super.key, required this.isDarkMode});

  static void show(BuildContext context, bool isDarkMode) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => BottomServicesSheet(isDarkMode: isDarkMode),
    );
  }

  @override
  State<BottomServicesSheet> createState() => _BottomServicesSheetState();
}

class _BottomServicesSheetState extends State<BottomServicesSheet> {
  bool _isGridView = true;

  void _showLoginPopup(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Akses Terbatas"),
        content: const Text(
            "Anda harus login melalui modul terkait atau fitur ini segera hadir."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),
        ],
      ),
    );
  }

  void _handleModuleTap(BuildContext context, dynamic item) {
    Navigator.of(context).pop(); 
    if (item.route != null) {
      context.push(item.route!);
    } else {
      _showLoginPopup(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayModules = appModules.where((m) => m.title != "Semua").toList();

    final primaryTextColor =
        widget.isDarkMode ? Colors.white : Colors.black87;
    final accentTextColor =
        widget.isDarkMode ? AppColors.khaki : AppColors.blueNight;
    final cardBorderColor = widget.isDarkMode
        ? Colors.white.withOpacity(0.1)
        : Colors.grey.shade200;

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: widget.isDarkMode ? AppColors.darkBg : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            child: CustomScrollView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(top: 16, bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                Icons.chevron_left,
                                color: primaryTextColor,
                              ),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Semua Layanan',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryTextColor,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: _isGridView
                                  ? 'Tampilan Daftar'
                                  : 'Tampilan Grid',
                              onPressed: () {
                                setState(() {
                                  _isGridView = !_isGridView;
                                });
                              },
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                        scale: animation, child: child),
                                child: Icon(
                                  _isGridView
                                      ? Icons.view_agenda_rounded
                                      : Icons.grid_view_rounded,
                                  key: ValueKey<bool>(_isGridView),
                                  color: accentTextColor,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                    ],
                  ),
                ),

                
                if (_isGridView)
                  _buildGridView(displayModules, accentTextColor)
                else
                  _buildListView(
                      displayModules, accentTextColor, cardBorderColor),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridView(List<dynamic> modules, Color textColor) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 16,
          mainAxisSpacing: 20,
          childAspectRatio: 0.82,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = modules[index];

            return GestureDetector(
              onTap: () => _handleModuleTap(context, item),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: item.imagePath != null
                          ? Image.asset(
                              item.imagePath!,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.contain,
                            )
                          : Center(
                              child: Icon(
                                item.icon,
                                size: 42,
                                color: textColor,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            );
          },
          childCount: modules.length,
        ),
      ),
    );
  }

  Widget _buildListView(
      List<dynamic> modules, Color textColor, Color borderColor) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = modules[index];

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => _handleModuleTap(context, item),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: widget.isDarkMode
                        ? Colors.white.withOpacity(0.04)
                        : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: item.imagePath != null
                              ? Image.asset(
                                  item.imagePath!,
                                  fit: BoxFit.contain,
                                )
                              : Icon(
                                  item.icon,
                                  size: 32,
                                  color: textColor,
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: widget.isDarkMode
                            ? Colors.grey.shade400
                            : Colors.grey.shade500,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          childCount: modules.length,
        ),
      ),
    );
  }
} 