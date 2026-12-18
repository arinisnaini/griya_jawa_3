
library warung_jati;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'src/constants.dart';
import 'src/screens/store_list_screen.dart';

/// Widget pintu masuk modul Warung Jati.
class WarungJatiModule extends StatelessWidget {
  const WarungJatiModule({super.key});

  @override
  Widget build(BuildContext context) {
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
      child: const StoreListScreen(),
    );
  }
}
