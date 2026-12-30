import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/practice_detail_loader.dart';

void main() {
  setUpAll(() => EasyLocalization.logger.enableLevels = []);

  testWidgets('a reload after an error shows the loader, then the content', (tester) async {
    // The pencil repeats forever, so pumpAndSettle would never settle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var request = Completer<String>();
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => PracticeDetailLoader<String>(
              title: 'Set', load: () => request.future, builder: (text) => Text(text)))
    ]);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    request.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Reload'), findsOneWidget);

    request = Completer<String>();
    await tester.tap(find.text('Reload'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Reload'), findsNothing);

    request.complete('loaded');
    await tester.pumpAndSettle();
    expect(find.text('loaded'), findsOneWidget);
  });
}
