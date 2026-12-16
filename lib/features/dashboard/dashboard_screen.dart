import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/widgets/cooperation_footer.dart';

import 'widgets/custom_search_bar.dart';
import 'widgets/hero_carousel.dart';
import 'widgets/tab_navigation.dart';
import 'widgets/service_grid.dart';
import 'widgets/bottom_services_sheet.dart';
import 'widgets/dashboard_bottom_nav.dart';
import 'widgets/banner_section.dart';
import 'widgets/video_section.dart';
import 'widgets/information_section.dart';
import 'widgets/help_button.dart';

import 'models/dashboard_models.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';

import 'providers/dashboard_providers.dart';
import 'providers/video_provider.dart';
import '../informasi/providers/information_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final ScrollController _scrollController = ScrollController();
  final PageController _pageController = PageController();

  Timer? _carouselTimer;

  bool _isScrolled = false;
  int _selectedTabIndex = 0;
  int _bottomNavIndex = 0;

  void _startCarouselTimer(int totalHeroes) {
    _stopCarouselTimer();

    if (totalHeroes <= 1 || _bottomNavIndex != 0) {
      return;
    }

    _carouselTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (!mounted || _bottomNavIndex != 0) {
          _stopCarouselTimer();
          return;
        }

        if (!_pageController.hasClients) return;

        final currentPage =
            _pageController.page?.round() ?? 0;

        final nextPage = (currentPage + 1) % totalHeroes;

        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
        );
      },
    );
  }

  void _stopCarouselTimer() {
    _carouselTimer?.cancel();
    _carouselTimer = null;
  }

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;

    final shouldScroll = _scrollController.offset > 50;

    if (shouldScroll != _isScrolled && mounted) {
      setState(() {
        _isScrolled = shouldScroll;
      });
    }
  }

  @override
  void dispose() {
    _stopCarouselTimer();

    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();

    _pageController.dispose();

    super.dispose();
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      ref.refresh(heroProvider.future),
      ref.refresh(bannerProvider.future),
      ref.refresh(latestVideosProvider.future),
      ref.refresh(publicArticlesProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    final bgColor = isDarkMode
        ? AppColors.darkBg
        : AppColors.lightBg;

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: bgColor,
      appBar: _buildNavbar(isDarkMode),
      body: _buildBodyContent(
        isDarkMode,
        bgColor,
      ),
      floatingActionButton: _bottomNavIndex == 0
          ? FloatingHelpButton(
              isDarkMode: isDarkMode,
              onTap: () {

              },
            )
          : null,
      bottomNavigationBar: DashboardBottomNav(
        isDarkMode: isDarkMode,
        selectedIndex: _bottomNavIndex,
        onPortalSelected: _onBottomNavSelected,
      ),
    );
  }

  void _onBottomNavSelected(int index) {
    setState(() {
      _bottomNavIndex = index;
    });

    if (index != 0) {
      _stopCarouselTimer();
    } else {
      final heroes = ref.read(heroProvider).valueOrNull;

      if (heroes != null && heroes.length > 1) {
        _startCarouselTimer(heroes.length);
      }
    }
  }

  Widget _buildBodyContent(
    bool isDarkMode,
    Color bgColor,
  ) {
    return IndexedStack(
      index: _bottomNavIndex,
      children: [
        _buildBerandaContent(
          isDarkMode,
          bgColor,
        ),

        SafeArea(
          bottom: false,
          child: PortalNotificationView(
            isDarkMode: isDarkMode,
          ),
        ),

        SafeArea(
          bottom: false,
          child: Center(
            child: PortalProfile(
              isDarkMode: isDarkMode,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBerandaContent(
    bool isDarkMode,
    Color bgColor,
  ) {
    final heroesAsync = ref.watch(heroProvider);

    return RefreshIndicator(
      color: isDarkMode
          ? AppColors.goldAccent
          : AppColors.blueNight,
      backgroundColor: bgColor,
      edgeOffset: 80,
      onRefresh: _handleRefresh,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            _buildHeroSection(
              heroesAsync,
              isDarkMode,
            ),

            Transform.translate(
              offset: const Offset(0, -24),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.of(context).size.height * 0.7,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(26),
                    topRight: Radius.circular(26),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    24,
                    22,
                    24,
                    24,
                  ),
                  child: _buildDashboardSections(isDarkMode),
                ),
              ),
            ),

            const CooperationFooter(),

            const SizedBox(height: 110),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardSections(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        CustomSearchBar(
          onChanged: (value) {},
        ),

        const SizedBox(height: 28),

        TabNavigation(
          selectedIndex: _selectedTabIndex,
          onTabSelected: (index) {
            setState(() {
              _selectedTabIndex = index;
            });
          },
          isDarkMode: isDarkMode,
        ),

        const SizedBox(height: 24),

        if (_selectedTabIndex == 0) ...[

          ServicesGrid(
            isDarkMode: isDarkMode,
            onShowAllServices: () {
              BottomServicesSheet.show(
                context,
                isDarkMode,
              );
            },
          ),

          const SizedBox(height: 32),

          BannerSection(
            isDarkMode: isDarkMode,
          ),

          const SizedBox(height: 28),

          const VideoSection(),

        ] else ...[

          InformationSection(
            isDarkMode: isDarkMode,
          ),
        ],
      ],
    );
  }

  Widget _buildHeroSection(
    AsyncValue<List<HeroModel>> heroesAsync,
    bool isDarkMode,
  ) {
    final placeholderColor = isDarkMode
        ? AppColors.darkPlaceholder
        : AppColors.lightPlaceholder;

    return SizedBox(
      height: 294,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [

          heroesAsync.when(
            loading: () {
              return Container(
                color: placeholderColor,
                child: Center(
                  child: CircularProgressIndicator(
                    color: isDarkMode
                        ? AppColors.goldAccent
                        : AppColors.blueNight,
                    strokeWidth: 2,
                  ),
                ),
              );
            },
            error: (error, stackTrace) {
              return Container(
                color: placeholderColor,
                child: Center(
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    size: 36,
                    color: isDarkMode
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              );
            },
            data: (heroes) {
              if (heroes.length > 1 &&
                  _carouselTimer == null &&
                  _bottomNavIndex == 0) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted ||
                      _carouselTimer != null ||
                      _bottomNavIndex != 0) {
                    return;
                  }

                  _startCarouselTimer(heroes.length);
                });
              } else if (heroes.length <= 1) {
                _stopCarouselTimer();
              }

              return Positioned.fill(
                child: HeroCarousel(
                  pageController: _pageController,
                  heroes: heroes,
                  onPageChanged: (index) {
                  },
                  isDarkMode: isDarkMode,
                ),
              );
            },
          ),

          const Positioned(
            left: 24,
            bottom: 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, Selamat Datang!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Akses berbagai layanan Griya Jawa 3',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildNavbar(bool isDarkMode) {
    final bool isSolidBg = _isScrolled || _bottomNavIndex != 0;

    return AppBar(
      backgroundColor: isSolidBg
          ? (isDarkMode
              ? AppColors.darkNavbar
              : AppColors.lightBg)
          : Colors.transparent,
      elevation: isSolidBg ? 1 : 0,
      titleSpacing: 24,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo-pkp.png',
            width: 40,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox(),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/GRIYA_JAWA3.png',
            width: 100,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox(),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () {
              final currentMode = ref.read(themeProvider);

              ref.read(themeProvider.notifier).state =
                  currentMode == ThemeMode.light
                      ? ThemeMode.dark
                      : ThemeMode.light;
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              width: 56,
              height: 28,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? const Color(0xFF1B2B4D)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isDarkMode
                      ? Colors.white.withValues(alpha: 0.1)
                      : const Color(0xFFE5E7EB),
                ),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                alignment: isDarkMode
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? const Color(0xFF0F2044)
                        : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        isDarkMode
                            ? Icons.nightlight_round
                            : Icons.wb_sunny,
                        key: ValueKey(isDarkMode),
                        size: 12,
                        color: Colors.amber,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}