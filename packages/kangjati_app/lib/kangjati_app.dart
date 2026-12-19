library kang_jati;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'src/constants.dart';
import 'src/session.dart';
import 'src/screens/auth/login_screen.dart';
import 'src/screens/home_router.dart';

/// Widget pintu masuk modul Kang Jati.
class KangJatiModule extends StatefulWidget {
  const KangJatiModule({super.key});

  @override
  State<KangJatiModule> createState() => _KangJatiModuleState();
}

class _KangJatiModuleState extends State<KangJatiModule> {
  late final Future<void> _restoreSession;

  @override
  void initState() {
    super.initState();
    _restoreSession = Session.restore();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _restoreSession,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        return Theme(
          data: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: kGold,
              primary: kGold,
              secondary: kDarkBlue,
              surface: kOffWhite,
            ),
            scaffoldBackgroundColor: kOffWhite,
            textTheme: GoogleFonts.poppinsTextTheme(),
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),
          child: Session.isLoggedIn
              ? const HomeRouter()
              : const LoginScreen(),
        );
      },
    );
  }
}
