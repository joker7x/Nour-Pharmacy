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
