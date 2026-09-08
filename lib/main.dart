import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'providers/data_provider.dart';
import 'pages/login_page.dart';
import 'pages/shell_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
            final mugutId = app.shopInfo?.mugutId ?? '';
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
        title: 'mugtgelsin Restoran',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const AppScrollBehavior(),
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2B0F6B),
            primary: const Color(0xFF2B0F6B),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF2B0F6B),
            foregroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Color(0xFF2B0F6B),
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
