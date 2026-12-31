import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../utils/data_refresh_bus.dart';

/// One shared, session-scoped copy of every member this account may see.
///
/// Before this existed, Home, Men, Women, Expiring, Expired (and, on a tap,
/// each of them again) fetched the whole member table independently - the
/// same request several times at launch and again after every change. Now
/// there is one load, one refresh path and one place that knows whether the
/// data is loading, failed, or stale, so no screen can sit on a spinner
/// forever.
///
/// Lifetime = the signed-in session: the app shell creates it and disposes
/// it, so nothing survives a logout into the next account.
///
/// Members are kept NEWEST FIRST (the order [MemberService.getMembers]
/// returns); screens rely on that for "recently added".
class MemberDirectory extends ChangeNotifier {
  MemberDirectory({required MemberService service, required DataRefreshBus bus})
      : _service = service,
        _bus = bus {
    _bus.addListener(_onBusChanged);
  }

  final MemberService _service;
  final DataRefreshBus _bus;

  List<Member> _members = const [];
  bool _hasLoaded = false;
  Object? _error;
  bool _disposed = false;
  Future<void>? _inFlight;
  bool _refreshQueued = false;

  List<Member> get members => _members;

  /// True once at least one load has succeeded.
  bool get hasLoaded => _hasLoaded;

  /// The last load's error, cleared by the next success. When [hasLoaded] is
  /// true this means "the data shown is stale, the last refresh failed".
  Object? get error => _error;

  /// Loads the first time; later calls are no-ops while data exists.
  Future<void> ensureLoaded() {
    if (_hasLoaded) return Future<void>.value();
    return refresh();
  }

  /// Re-fetches. NEVER throws (failures land in [error]).
  ///
  /// Requests are coalesced: while one is running, further calls share it,
  /// and if anything asked for a refresh in the meantime exactly ONE more
  /// load follows (the running one may have read data from before the
  /// change that triggered the request).
  Future<void> refresh() {
    final running = _inFlight;
    if (running != null) {
      _refreshQueued = true;
      return running;
    }
    return _inFlight = _load();
  }

  Future<void> _load() async {
    try {
      final result = await _service.getMembers();
      if (_disposed) return;
      _members = List.unmodifiable(result);
      _hasLoaded = true;
      _error = null;
    } catch (error, stack) {
      if (_disposed) return;
      _error = error;
      debugPrint('MemberDirectory: refresh failed: $error\n$stack');
    } finally {
      _inFlight = null;
      if (!_disposed) {
        notifyListeners();
        if (_refreshQueued) {
          _refreshQueued = false;
          unawaited(refresh());
        }
      }
    }
  }

  void _onBusChanged() {
    // Only react once the first load has been requested; before that the
    // initial ensureLoaded() will fetch fresh data anyway.
    if (_hasLoaded || _inFlight != null) unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    _bus.removeListener(_onBusChanged);
    super.dispose();
  }
}
