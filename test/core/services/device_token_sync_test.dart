import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/core/services/device_token_sync.dart';

void main() {
  late StreamController<String> refreshes;
  late List<String> registered;
  late bool signedIn;
  late String? currentToken;
  late bool failNext;
  late DeviceTokenSync sync;

  setUp(() {
    refreshes = StreamController<String>.broadcast();
    registered = [];
    signedIn = true;
    currentToken = 'token_1';
    failNext = false;
    sync = DeviceTokenSync(
        currentToken: () async => currentToken,
        tokenRefreshes: refreshes.stream,
        deviceType: () => 'android',
        isSignedIn: () => signedIn,
        register: (token, deviceType) async {
          if (failNext) {
            failNext = false;
            throw Exception('offline');
          }
          registered.add('$token/$deviceType');
        })
      ..start();
  });

  tearDown(() async {
    await sync.dispose();
    await refreshes.close();
  });

  test('registers the current token once per session', () async {
    await sync.sync();
    await sync.sync();
    expect(registered, ['token_1/android']);
  });

  test('a refreshed token is registered while signed in', () async {
    await sync.sync();
    refreshes.add('token_2');
    await pumpEventQueue();
    expect(registered, ['token_1/android', 'token_2/android']);
  });

  test('nothing is sent while signed out or without a token', () async {
    signedIn = false;
    await sync.sync();
    refreshes.add('token_2');
    await pumpEventQueue();
    signedIn = true;
    currentToken = null;
    await sync.sync();
    expect(registered, isEmpty);
  });

  test('a failed registration is retried next time', () async {
    failNext = true;
    await sync.sync();
    expect(registered, isEmpty);
    await sync.sync();
    expect(registered, ['token_1/android']);
  });
}
