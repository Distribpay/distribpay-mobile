import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

import 'package:distribpay/core/auth/session_guard.dart';
import 'package:distribpay/features/dashboard/dashboard_screen.dart';
import 'package:distribpay/features/funds/vault/vault_service.dart';
import 'package:distribpay/features/group/presentation/pages/group_home_page.dart';
import 'package:distribpay/features/notifications/push_notification_service.dart';
import 'package:distribpay/features/referral/referral_service.dart';
import 'package:distribpay/features/admin/referrals/admin_referrals_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await PushNotificationService.instance.initialize();

  runApp(
    const ProviderScope(
      child: _AppProviders(),
    ),
  );
}

class _AppProviders extends StatelessWidget {
  const _AppProviders();

  @override
  Widget build(BuildContext context) {
    return provider.MultiProvider(
      providers: [
        provider.ChangeNotifierProvider<VaultService>(
          create: (_) => VaultService(),
        ),
        provider.ChangeNotifierProvider<ReferralService>(
          create: (_) => ReferralService(),
        ),
      ],
      child: const DistribPayApp(),
    );
  }
}

class DistribPayApp extends StatelessWidget {
  const DistribPayApp({super.key});

  static const String dashboardRoute = '/dashboard';
  static const String groupHomeRoute = '/group';
  static const String adminReferralsRoute = '/admin/referrals';

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF5F9CFF);
    final baseDark = ThemeData.dark(useMaterial3: true);

    final lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: Colors.white,
    );

    final darkTheme = baseDark.copyWith(
      brightness: Brightness.dark,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF0F0F12),
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F0F12),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 52,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 15.2,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
        iconTheme: IconThemeData(
          color: Colors.white,
          size: 20,
        ),
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF1C1C1E),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: const Color(0xFF1C1C1E),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        labelStyle: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        hintStyle: const TextStyle(
          color: Colors.white54,
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: seed,
            width: 1.1,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1.1,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: seed,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          minimumSize: const Size(0, 42),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.10),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.1,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: seed,
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: const TextStyle(
            fontSize: 12.8,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: seed,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: CircleBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF2C2C2E),
        contentTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 12.8,
          fontWeight: FontWeight.w400,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerColor: Colors.white.withValues(alpha: 0.06),
      listTileTheme: const ListTileThemeData(
        dense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 2,
        ),
        minLeadingWidth: 20,
        horizontalTitleGap: 10,
        minVerticalPadding: 2,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 13.6,
          fontWeight: FontWeight.w500,
          height: 1.15,
        ),
        subtitleTextStyle: TextStyle(
          color: Colors.white70,
          fontSize: 12.1,
          fontWeight: FontWeight.w400,
          height: 1.3,
        ),
        iconColor: Colors.white,
      ),
      textTheme: baseDark.textTheme.copyWith(
        displayLarge: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 28,
          height: 1.1,
        ),
        displayMedium: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 24,
          height: 1.1,
        ),
        titleLarge: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 17,
          height: 1.15,
        ),
        titleMedium: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 15,
          height: 1.15,
        ),
        titleSmall: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
          height: 1.15,
        ),
        bodyLarge: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w400,
          fontSize: 14,
          height: 1.3,
        ),
        bodyMedium: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w400,
          fontSize: 12.8,
          height: 1.3,
        ),
        bodySmall: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w400,
          fontSize: 11.8,
          height: 1.3,
        ),
        labelLarge: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          height: 1.1,
        ),
        labelMedium: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w500,
          fontSize: 11.8,
          height: 1.1,
        ),
        labelSmall: const TextStyle(
          color: Colors.white60,
          fontWeight: FontWeight.w500,
          fontSize: 10.8,
          height: 1.1,
        ),
      ),
    );

    return MaterialApp(
      navigatorKey: PushNotificationService.navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'DistribPay',
      themeMode: ThemeMode.dark,
      theme: lightTheme,
      darkTheme: darkTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const SessionGuard(
              child: DashboardScreen(),
            ),
        dashboardRoute: (_) => const SessionGuard(
              child: DashboardScreen(),
            ),
        groupHomeRoute: (_) => const SessionGuard(
              child: GroupHomePage(),
            ),
        adminReferralsRoute: (_) => const SessionGuard(
              child: AdminReferralsScreen(),
            ),
      },
      onUnknownRoute: (_) => MaterialPageRoute(
        builder: (_) => const SessionGuard(
          child: DashboardScreen(),
        ),
      ),
    );
  }
}
