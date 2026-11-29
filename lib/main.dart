import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'providers/data_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pages/login_page.dart';
import 'pages/shell_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    BrowserContextMenu.disableContextMenu();
  }
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase initialization warning: $e");
  }
  runApp(const MyApp());
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProxyProvider<AppProvider, DataProvider>(
          create: (_) => DataProvider(shopMugutId: '', shopPhone: ''),
          update: (_, app, data) {
            final mugutId = (app.shopInfo?.mugutId != null && app.shopInfo!.mugutId.isNotEmpty)
                ? app.shopInfo!.mugutId
                : ((app.shopDocId != null && app.shopDocId!.isNotEmpty)
                    ? app.shopDocId!
                    : (app.shopInfo?.phone ?? ''));
            final phone = app.shopInfo?.phone ?? '';
            if (data == null || data.shopMugutId != mugutId || data.shopPhone != phone) {
              return DataProvider(
                shopMugutId: mugutId,
                shopPhone: phone,
              );
            }
            return data;
          },
        ),
      ],
      child: MaterialApp(
        title: 'gelsin Restoran',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const AppScrollBehavior(),
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: GoogleFonts.nunito().fontFamily,
          textTheme: GoogleFonts.nunitoTextTheme(),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF531ABF),
            primary: const Color(0xFF531ABF),
          ),
          appBarTheme: AppBarTheme(
            backgroundColor: const Color(0xFF531ABF),
            foregroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            titleTextStyle: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Color(0xFF531ABF),
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
          ),
          cardTheme: const CardThemeData(
            surfaceTintColor: Colors.transparent,
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
          ),
        ),
        home: const AuthSwitcher(),
      ),
    );
  }
}

class AuthSwitcher extends StatelessWidget {
  const AuthSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);

    if (!appProvider.isLoggedIn || appProvider.isWaitingApproval) {
      return const LoginPage();
    } else {
      return const ShellPage();
    }
  }
}
