
import 'package:go_router/go_router.dart';
import 'package:warungjati_app/warungjati_app.dart';
import 'package:kangjati_app/kangjati_app.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),

    // Modul Warung Jati
    GoRoute(
      path: '/warung-jati',
      builder: (context, state) => const WarungJatiModule(),
    ),

  //Modul Kang Jati
   GoRoute(
    path: '/kang-jati',
    builder: (context, state) => const KangJatiModule(),
   ),
  ],
);
