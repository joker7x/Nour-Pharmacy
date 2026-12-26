import 'package:flutter/foundation.dart';

/// True while a screen is holding an invoice he is writing: the sale, a
/// supplier invoice, a return.
///
/// The background sync asks this before every page and stops where it is when
/// the answer is yes, keeping its cursor for the next launch. The counter comes
/// first, always.
///
/// It is one flag for the whole app rather than a provider value because the
/// boot screen builds its own container and never sees the one the screens use.
final ValueNotifier<bool> invoiceOpen = ValueNotifier<bool>(false);
