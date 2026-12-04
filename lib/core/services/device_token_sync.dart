import 'dart:async';

/// Keeps this device's push token registered on the backend.
///
/// Login registers the token once, but Firebase rotates tokens (reinstall,
/// data clear, periodic refresh) and on iOS the token may not exist yet at
/// login time. Without re-registering, a student who stays signed in silently
/// stops receiving notifications.
class DeviceTokenSync {
  final Future<String?> Function() currentToken;
  final Stream<String> tokenRefreshes;
  final String Function() deviceType;
  final bool Function() isSignedIn;
  final Future<void> Function(String token, String deviceType) register;

  StreamSubscription<String>? _subscription;
  String? _lastRegistered;

  DeviceTokenSync(
      {required this.currentToken,
      required this.tokenRefreshes,
      required this.deviceType,
      required this.isSignedIn,
      required this.register});

  /// Starts listening for token refreshes. Safe to call more than once.
  void start() {
    _subscription ??= tokenRefreshes.listen((token) => sync(token: token));
  }

  /// Registers [token] (or the current one) when a student is signed in.
  /// The same token is sent at most once per app session.
  Future<void> sync({String? token}) async {
    if (!isSignedIn()) return;
    try {
      final value = token ?? await currentToken();
      if (value == null || value.isEmpty || value == _lastRegistered) return;
      await register(value, deviceType());
      _lastRegistered = value;
    } catch (_) {
      // No token yet or offline: retried on the next start or refresh.
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
