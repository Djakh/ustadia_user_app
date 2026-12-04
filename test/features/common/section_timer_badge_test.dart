import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/features/common/presentation/widgets/components/section_timer_badge.dart';

void main() {
  testWidgets('time spent in the background is counted', (tester) async {
    var expired = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SectionTimerBadge(timeRemainingSeconds: 90, onExpired: () => expired++))));
    expect(find.text('01:30'), findsOneWidget);

    final state = tester.state<SectionTimerBadgeState>(find.byType(SectionTimerBadge));
    final start = DateTime.now();

    // A minute passes while timers are suspended; the next tick catches up.
    state.now = () => start.add(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:30'), findsOneWidget);
    expect(expired, 0);

    state.now = () => start.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:00'), findsOneWidget);
    expect(expired, 1);

    await tester.pump(const Duration(seconds: 3));
    expect(expired, 1);
  });
}
