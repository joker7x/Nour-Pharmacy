import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import 'features/home/home_screen.dart';
import 'features/placeholder/placeholder_screen.dart';
import 'features/receipt/receipt_screen.dart';
import 'features/purchase/purchase_screen.dart';
import 'features/sale/sale_screen.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(path: '/sale', builder: (_, __) => const SaleScreen()),
    GoRoute(
      path: '/receipt',
      builder: (_, state) {
        final ticket = state.extra;
        if (ticket is! PosTicket) return const HomeScreen();
        return ReceiptScreen(ticket: ticket);
      },
    ),
    GoRoute(path: '/purchase', builder: (_, __) => const PurchaseScreen()),
    GoRoute(
      path: '/invoices',
      builder: (_, __) => const PlaceholderScreen(
        title: 'الفواتير',
        note: 'فواتير اليوم والأرشيف\nمن نفس البيانات المحفوظة',
        active: 1,
      ),
    ),
    GoRoute(
      path: '/inventory',
      builder: (_, __) => const PlaceholderScreen(
        title: 'المخازن',
        note: 'الأصناف والأرصدة والصلاحية\nبتتبني على نفس البيانات المحفوظة',
        active: 2,
      ),
    ),
    GoRoute(
      path: '/more',
      builder: (_, __) => const PlaceholderScreen(
        title: 'المزيد',
        note: 'نواقص الأدوية والصلاحية والأصناف الواقفة\nالموردون والعملاء والورديات والتقارير والباركود',
        active: 4,
      ),
    ),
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
