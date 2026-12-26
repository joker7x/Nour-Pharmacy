import 'dart:async';
import 'dart:io';

import 'sync/sync_client.dart';

/// What a person reads when something fails.
///
/// A socket error, a host name, a status code or a stack never reach the
/// screen: he is standing in front of a customer, not reading a log. Every
/// message says what happened and what he can do about it.
String plainError(Object? error) {
  if (error == null) return 'حصلت مشكلة — جرّب تاني';
  if (error is SyncException) {
    if (error.status == 401 || error.status == 403) {
      return 'الجلسة انتهت — ادخل برقمك وكلمة السر من الإعدادات';
    }
    if (error.retryable) return offlineMessage;
    final message = error.message.trim();
    // The server's own words are already Arabic and already about the shop.
    return message.isEmpty ? 'حصلت مشكلة — جرّب تاني' : message;
  }
  if (error is SocketException ||
      error is HttpException ||
      error is TimeoutException ||
      error is HandshakeException) {
    return offlineMessage;
  }
  if (error is FileSystemException) {
    return 'مش قادرين نقرا الملف ده — اتأكد من المساحة وجرّب تاني';
  }
  return 'حصلت مشكلة — جرّب تاني';
}
