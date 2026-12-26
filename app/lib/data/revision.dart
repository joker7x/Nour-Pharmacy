import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One counter for "the books changed".
///
/// Every screen that shows numbers it does not itself write — the archive, the
/// home cards, المزيد, the drawer, the shelf — reads them once and then only
/// ever sees its own writes. A return made from another screen left the
/// archive showing a live invoice that was no longer live. This is the signal
/// that closes that hole: whoever writes bumps it, whoever reads listens.
class BooksRevision extends ChangeNotifier {
  int _value = 0;
  int get value => _value;

  void bump() {
    _value++;
    notifyListeners();
  }
}

final booksRevisionProvider =
    ChangeNotifierProvider<BooksRevision>((ref) => BooksRevision());

/// One counter for "what the header says changed": the shop's own name, and
/// which shift is open.
///
/// Home and المزيد both print the name and the shift number. The name is typed
/// in الإعدادات and the shift number moves when a shift is closed, and both
/// screens are usually still mounted behind those actions - so they read once
/// and then never see the change. This is the signal that closes that hole.
///
/// Separate from the books counter on purpose: a sale bumps the books on every
/// save, and the name and the shift number do not change with a sale.
class HeaderRevision extends ChangeNotifier {
  int _value = 0;
  int get value => _value;

  void bump() {
    _value++;
    notifyListeners();
  }
}

final headerRevisionProvider =
    ChangeNotifierProvider<HeaderRevision>((ref) => HeaderRevision());
