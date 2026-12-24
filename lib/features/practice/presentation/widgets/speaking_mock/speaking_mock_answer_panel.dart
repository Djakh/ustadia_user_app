import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/speaking_section/speaking_section_page.dart';
import 'package:ustadia_user_app/features/learn/presentation/widgets/buttons/learn_speaking_mic_button.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/speaking_mock/speaking_mock_task_cubit.dart';

/// What the student can do with the current question: listen, prepare, answer.
class SpeakingMockAnswerPanel extends StatelessWidget {
  final SpeakingMockTaskState state;
  final SpeakingMockTaskCubit cubit;

  const SpeakingMockAnswerPanel({super.key, required this.state, required this.cubit});

  static String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  String hint(SpeakingMockTiming timing) {
    if (state.seconds < timing.encourage) return 'Keep talking...';
    if (state.seconds < timing.general) return 'Good. Add a reason or an example.';
    return 'You can finish your answer now.';
  }

  /// Recording again has begun, but nothing has replaced the saved answer.
  bool get canKeepAnswer =>
      (state.question?.isAnswered ?? false) &&
      state.isFree &&
      state.phase != SpeakingMockPhase.idle;

  /// --- Widgets ---

  Widget note(BuildContext context, String text) => Text(text.tr(),
      textAlign: TextAlign.center, style: Style.small3w4(context, color: TextColorRole.greyColor));

  Widget timer(BuildContext context, String text) =>
      Text(text, textAlign: TextAlign.center, style: Style.bodyw6(context));

  Widget mic(SpeakingSectionStage stage, VoidCallback onTap) =>
      Center(child: LearnSpeakingMicButton(stage: stage, onTap: onTap));

  Widget gap([double height = 12]) => SizedBox(height: height);

  List<Widget> idle(BuildContext context) {
    final isAnswered = state.question?.isAnswered ?? false;
    if (!isAnswered) {
      return [Button.primary(onTap: cubit.ask, text: 'Listen to the question'.tr())];
    }
    return [
      if (!state.flow.isDone) ...[
        Button.primary(onTap: cubit.next, text: 'Next question'.tr()),
        gap()
      ],
      Button.border(onTap: cubit.ask, isAvialable: state.isFree, text: 'Record again'.tr())
    ];
  }

  List<Widget> children(BuildContext context) => switch (state.phase) {
        SpeakingMockPhase.idle => idle(context),
        SpeakingMockPhase.asking => [
            note(context, 'The examiner is speaking...'),
            gap(),
            Button.border(
                onTap: cubit.skipAsking,
                // Part 2 goes on to the preparation time.
                text: (state.flow.timing.prepare > 0 ? 'Skip' : 'Answer now').tr())
          ],
        SpeakingMockPhase.preparing => [
            timer(context, _clock(state.seconds)),
            gap(4),
            note(context, 'Prepare your answer'),
            gap(),
            Button.primary(onTap: cubit.startRecording, text: 'Start answering'.tr())
          ],
        SpeakingMockPhase.ready => [
            mic(SpeakingSectionStage.ready, cubit.startRecording),
            gap(),
            note(context, 'Tap and answer in English')
          ],
        SpeakingMockPhase.recording => [
            timer(context, '${_clock(state.seconds)} / ${_clock(state.flow.timing.stop)}'),
            gap(4),
            note(context, hint(state.flow.timing)),
            gap(),
            mic(SpeakingSectionStage.listening, cubit.stopRecording),
            gap(),
            note(context, 'Tap to finish')
          ],
        SpeakingMockPhase.saving => [
            mic(SpeakingSectionStage.checking, () {}),
            gap(),
            note(context, 'Writing down your answer...')
          ],
        SpeakingMockPhase.unsent => [
            note(context, 'Your answer was not sent'),
            gap(),
            Button.primary(onTap: cubit.sendAgain, text: 'Send again'.tr()),
            gap(),
            Button.border(onTap: cubit.startRecording, text: 'Record again'.tr())
          ]
      };

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ...children(context),
        if (canKeepAnswer) ...[
          gap(),
          TextButton(onPressed: cubit.keepAnswer, child: Text('Keep my answer'.tr()))
        ]
      ]);
}
