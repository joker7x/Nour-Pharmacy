import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:pharma_core/pharma_core.dart';

import 'features/chat/chat_screen.dart';
import 'features/home/home_screen.dart';
import 'features/inventory/inventory_screen.dart';
import 'features/inventory/item_edit_screen.dart';
import 'features/inventory/item_history_screen.dart';
import 'features/inventory/item_screen.dart';
import 'features/more/fast_movers_screen.dart';
import 'features/more/invoice_labels_screen.dart';
import 'features/more/label_setup_screen.dart';
import 'features/more/merge_screen.dart';
import 'features/more/stock_count_screen.dart';
import 'features/more/returns_screen.dart';
import 'features/more/customer_history_screen.dart';
import 'features/more/customers_screen.dart';
import 'features/more/dead_screen.dart';
import 'features/more/expiry_screen.dart';
import 'features/more/more_screen.dart';
import 'features/more/reports_screen.dart';
import 'features/more/settings_screen.dart';
import 'features/more/sync_screen.dart';
import 'features/boot/login_screen.dart';
import 'features/more/shift_screen.dart';
import 'features/more/shortages_screen.dart';
import 'features/more/suppliers_screen.dart';
import 'features/invoices/invoices_screen.dart';
import 'features/receipt/receipt_screen.dart';
import 'features/purchase/purchase_archive_screen.dart';
import 'features/purchase/purchase_screen.dart';
import 'features/sale/sale_screen.dart';
import 'theme/theme.dart';
import 'widgets/back_scope.dart';
import 'theme/tokens.dart';

/// The one router the app runs on. Exposed so a test that walks two flows in
/// a row starts each one on the counter instead of where the last one ended.
final appRouter = buildRouter();

/// A router of its own, starting wherever it is told. The audit walks every
/// route with a fresh one, so it reads the screen it asked for and not the one
/// the previous walk left behind.
GoRouter buildRouter({String initial = '/home'}) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: '/home',
      builder: (_, __) => BackScope(
        back: '/home',
        child: const HomeScreen(),
      ),
    ),
    GoRoute(
      path: '/sale',
      builder: (_, state) => BackScope(
        back: '/home',
        child: SaleScreen(
            ticket: state.extra is PosTicket ? state.extra as PosTicket : null),
      ),
    ),
    GoRoute(
      path: '/account',
      builder: (_, __) => const LoginScreen(
        embedded: true,
        reason: 'اربط الصيدلية بالسيرفر: نفس الرقم وكلمة السر تفتح نفس الصيدلية على أي موبايل، '
            'وداتا الموبايل ده تفضل زي ما هي.',
      ),
    ),
    GoRoute(
      path: '/sync',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const SyncScreen(),
      ),
    ),
    GoRoute(
      path: '/receipt',
      builder: (_, state) {
        final ticket = state.extra;
        if (ticket is! PosTicket) return const HomeScreen();
        return BackScope(
          back: '/home',
          child: ReceiptScreen(ticket: ticket),
        );
      },
    ),
    GoRoute(
      path: '/purchase',
      builder: (_, state) => BackScope(
        back: '/home',
        child: PurchaseScreen(
            invoice: state.extra is PurchaseInvoice
                ? state.extra as PurchaseInvoice
                : null),
      ),
    ),
    GoRoute(
      path: '/purchase-archive',
      builder: (_, __) => BackScope(
        back: '/purchase',
        child: const PurchaseArchiveScreen(),
      ),
    ),
    GoRoute(
      path: '/chat',
      builder: (_, __) => BackScope(
        back: '/purchase',
        child: const ChatScreen(),
      ),
    ),
    GoRoute(
      path: '/invoices',
      builder: (_, __) => BackScope(
        back: '/home',
        child: const InvoicesScreen(),
      ),
    ),
    GoRoute(
      path: '/inventory',
      builder: (_, __) => BackScope(
        back: '/home',
        child: const InventoryScreen(),
      ),
    ),
    GoRoute(
      path: '/item',
      builder: (_, state) {
        final item = state.extra;
        if (item is! Item) return const InventoryScreen();
        return BackScope(
          back: '/inventory',
          child: ItemScreen(item: item),
        );
      },
    ),
    GoRoute(
      path: '/item-history',
      builder: (_, state) {
        final item = state.extra;
        if (item is! Item) return const InventoryScreen();
        return BackScope(
          back: '/inventory',
          child: ItemHistoryScreen(item: item),
        );
      },
    ),
    GoRoute(
      path: '/item-edit',
      builder: (_, state) {
        final item = state.extra;
        return BackScope(
          back: '/inventory',
          child: ItemEditScreen(item: item is Item ? item : null),
        );
      },
    ),
    GoRoute(
      path: '/more',
      builder: (_, __) => BackScope(
        back: '/home',
        child: const MoreScreen(),
      ),
    ),
    GoRoute(
      path: '/shortages',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const ShortagesScreen(),
      ),
    ),
    GoRoute(
      path: '/expiry',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const ExpiryScreen(),
      ),
    ),
    GoRoute(
      path: '/dead',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const DeadScreen(),
      ),
    ),
    GoRoute(
      path: '/suppliers',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const SuppliersScreen(),
      ),
    ),
    GoRoute(
      path: '/customers',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const CustomersScreen(),
      ),
    ),
    GoRoute(
      path: '/shift',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const ShiftScreen(),
      ),
    ),
    GoRoute(
      path: '/reports',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const ReportsScreen(),
      ),
    ),
    GoRoute(
      path: '/settings',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const SettingsScreen(),
      ),
    ),
    GoRoute(
      path: '/customer',
      builder: (_, state) {
        final customer = state.extra;
        if (customer is! Customer) return const CustomersScreen();
        return BackScope(
          back: '/customers',
          child: CustomerHistoryScreen(customer: customer),
        );
      },
    ),
    GoRoute(
      path: '/returns',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const ReturnsScreen(),
      ),
    ),
    GoRoute(
      path: '/invoice-labels',
      builder: (_, state) {
        final invoice = state.extra;
        return BackScope(
          back: '/purchases',
          child: InvoiceLabelsScreen(
              invoice: invoice is PurchaseInvoice ? invoice : null),
        );
      },
    ),
    GoRoute(
      path: '/stock-count',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const StockCountScreen(),
      ),
    ),
    GoRoute(
      path: '/fast-movers',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const FastMoversScreen(),
      ),
    ),
    GoRoute(
      path: '/merge',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const MergeScreen(),
      ),
    ),
    GoRoute(
      path: '/label',
      builder: (_, __) => BackScope(
        back: '/more',
        child: const LabelSetupScreen(),
      ),
    ),
  ],
);

class PharmacyApp extends StatelessWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'BS Pharmacy',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(kPalette),
      routerConfig: appRouter,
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
