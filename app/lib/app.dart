import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'features/home/home_screen.dart';
import 'features/purchase/purchase_screen.dart';
import 'features/sale/sale_screen.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/sale', builder: (_, __) => const SaleScreen()),
    GoRoute(path: '/purchase', builder: (_, __) => const PurchaseScreen()),
  ],
);

class PharmacyApp extends StatelessWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'صيدلية النور',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      routerConfig: _router,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
