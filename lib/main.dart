import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/localization_service.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalizationService.initialize();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const CocoDetectApp());
}

class CocoDetectApp extends StatefulWidget {
  const CocoDetectApp({super.key});

  @override
  State<CocoDetectApp> createState() => _CocoDetectAppState();
}

class _CocoDetectAppState extends State<CocoDetectApp> {
  @override
  void initState() {
    super.initState();
    LocalizationService.languageNotifier.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    LocalizationService.languageNotifier.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Strings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      locale: Locale(LocalizationService.currentLanguage.code),
      supportedLocales: const [
        Locale('en'),
        Locale('si'),
        Locale('ta'),
      ],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
    );
  }

  ThemeData _buildTheme() {
    const Color primary    = Color(0xFF1B5E20);   // deep forest green
    const Color secondary  = Color(0xFF4CAF50);   // medium green
    const Color accent     = Color(0xFF69F0AE);   // bright mint
    const Color surface    = Color(0xFF0F1F10);   // very dark green-black
    const Color card       = Color(0xFF1A2E1B);   // dark green card
    const Color onSurface  = Color(0xFFE8F5E9);   // light green-white

    return ThemeData(
      useMaterial3: true,
      colorScheme: const ColorScheme.dark(
        primary:          primary,
        secondary:        secondary,
        tertiary:         accent,
        surface:          surface,
        onSurface:        onSurface,
        primaryContainer: Color(0xFF2E7D32),
        onPrimaryContainer: Color(0xFFA5D6A7),
      ),
      scaffoldBackgroundColor: surface,
      cardColor: card,
      textTheme: GoogleFonts.outfitTextTheme(
        ThemeData.dark().textTheme,
      ).apply(
        bodyColor: onSurface,
        displayColor: onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: onSurface),
        titleTextStyle: GoogleFonts.outfit(
          color: onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
