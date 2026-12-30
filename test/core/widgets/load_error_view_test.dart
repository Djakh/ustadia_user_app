import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:ustadia_user_app/core/widgets/connection/load_error_view.dart';

void main() {
  setUpAll(() => EasyLocalization.logger.enableLevels = []);

  Future<void> pumpView(WidgetTester tester, Widget view) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: view)));

  testWidgets('shows the pencil, the title and the message', (tester) async {
    await pumpView(tester, const LoadErrorView(message: 'Request failed. Please try again.'));

    expect(find.byType(LottieBuilder), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Request failed. Please try again.'), findsOneWidget);
    expect(find.text('Reload'), findsNothing);
  });

  testWidgets('does not repeat the title as the message', (tester) async {
    await pumpView(tester, const LoadErrorView(message: 'Something went wrong'));

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Check your internet connection and try again.'), findsOneWidget);
  });

  testWidgets('reload shows progress and ignores more taps until it ends', (tester) async {
    final request = Completer<void>();
    var retries = 0;
    await pumpView(tester, LoadErrorView(onRetry: () {
      retries++;
      return request.future;
    }));

    await tester.tap(find.text('Reload'));
    await tester.pump();
    expect(find.text('Reload'), findsNothing);
    await tester.tap(find.byType(ElevatedButton));
    expect(retries, 1);

    request.complete();
    await tester.pump();
    expect(find.text('Reload'), findsOneWidget);
  });

  testWidgets('fits a short page and a scrollable page', (tester) async {
    await pumpView(tester, SizedBox(height: 200, child: LoadErrorView(onRetry: () {})));
    expect(tester.takeException(), isNull);

    await pumpView(tester, SingleChildScrollView(child: LoadErrorView(onRetry: () {})));
    expect(tester.takeException(), isNull);
  });
}
