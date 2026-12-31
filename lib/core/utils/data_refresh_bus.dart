import 'dart:async';
import 'package:flutter/foundation.dart';

/// A single shared signal: "member/subscription data changed somewhere,
/// re-fetch." Without this, screens kept alive inside an [IndexedStack]
/// only fetch once in `initState` and never notice a mutation made from
/// another screen. Every mutating call (add member, renew, disable/enable,
/// role change) calls [bump] once it succeeds; every list screen listens
/// and re-fetches when it fires.
///
/// Bumps are COALESCED: several bumps in the same event-loop turn produce a
/// single notification. Every listening screen starts a full network fetch
/// per notification, so back-to-back bumps used to multiply the requests.
class DataRefreshBus extends ChangeNotifier {
  int _version = 0;
  int get version => _version;

  bool _notifyScheduled = false;
  bool _disposed = false;

  void bump() {
    if (_disposed) return;
    _version++;
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
