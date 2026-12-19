import 'package:flutter/material.dart';
import '../session.dart';
import 'worker/worker_dashboard_screen.dart';
import 'customer/customer_home_screen.dart';

/// Sends a logged-in user to the right dashboard for their role.
class HomeRouter extends StatelessWidget {
  const HomeRouter({super.key});

  @override
  Widget build(BuildContext context) {
    if (Session.isWorker) return const WorkerDashboardScreen();
    return const CustomerHomeScreen();
  }
}
