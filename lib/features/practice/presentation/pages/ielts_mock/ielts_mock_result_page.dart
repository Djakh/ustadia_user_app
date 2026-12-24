import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/core/widgets/loading/primary_circular_progress_indicator.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_result_cubit.dart';
import 'package:ustadia_user_app/injection_container.dart';

/// Band, criteria and feedback of one answer; waits while it is being checked.
class IeltsMockResultPage extends StatefulWidget {
  final IeltsMockPart part;
  final IeltsMockSubmission submission;

  const IeltsMockResultPage({super.key, required this.part, required this.submission});

  @override
  State<IeltsMockResultPage> createState() => _IeltsMockResultPageState();
}

class _IeltsMockResultPageState extends State<IeltsMockResultPage> {
  late final IeltsMockResultCubit cubit = sl<IeltsMockResultCubit>(param1: widget.submission);

  /// In exam order, under their official names so students can look them up.
  static const criteriaNames = {
    'fluencyCoherence': 'Fluency & Coherence',
    'taskAchievement': 'Task Achievement',
    'taskResponse': 'Task Response',
    'coherenceCohesion': 'Coherence & Cohesion',
    'lexicalResource': 'Lexical Resource',
    'grammaticalRangeAccuracy': 'Grammatical Range & Accuracy',
  };

  bool get isSpeaking => widget.part == IeltsMockPart.speaking;

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  /// --- Widgets ---

  Widget waiting(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const PrimaryLoadingIndicator(),
        const SizedBox(height: 24),
        Text((isSpeaking ? 'Checking your answers...' : 'Checking your writing...').tr(),
            textAlign: TextAlign.center, style: Style.body2w6(context)),
        const SizedBox(height: 8),
        Text(
            'It usually takes less than a minute. You can leave: the result stays in My results.'
                .tr(),
            textAlign: TextAlign.center,
            style: Style.small3w4(context, color: TextColorRole.greyColor))
      ]));

  Widget notChecked(BuildContext context, IeltsMockResultState state) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, size: 48, color: AppColors.warning),
        const SizedBox(height: 16),
        Text(
            state.submission.isFailed
                ? (isSpeaking
                        ? 'Your answers could not be checked'
                        : 'Your writing could not be checked')
                    .tr()
                : 'This is taking longer than usual'.tr(),
            textAlign: TextAlign.center,
            style: Style.body2w6(context)),
        const SizedBox(height: 8),
        Text('Your answer is saved. Try checking it again.'.tr(),
            textAlign: TextAlign.center,
            style: Style.small3w4(context, color: TextColorRole.greyColor)),
        if (state.errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(state.errorMessage!.tr(),
              textAlign: TextAlign.center,
              style: Style.small3w4(context).copyWith(color: AppColors.error))
        ],
        const SizedBox(height: 24),
        Button.primary(onTap: cubit.retry, isLoading: state.isRetrying, text: 'Check again'.tr())
      ]));

  Widget bandCard(BuildContext context, IeltsMockSubmission submission) {
    final grey = Style.small3w4(context, color: TextColorRole.greyColor);
    return PrimaryBox(
        isTappable: false,
        width: double.infinity,
        child: Column(children: [
          Text('Estimated band'.tr(), style: grey),
          Text((submission.bandScore ?? 0).toStringAsFixed(1),
              style: Style.headline9w7(context, color: TextColorRole.primaryColor)),
          Text('{count} words'.tr(namedArgs: {'count': '${submission.wordCount}'}), style: grey),
          const SizedBox(height: 8),
          Text(
              (isSpeaking
                      ? 'Scored by AI without pronunciation. The real exam result may differ.'
                      : 'Scored by AI. The real exam result may differ.')
                  .tr(),
              textAlign: TextAlign.center,
              style: Style.small2w4(context, color: TextColorRole.greyColor))
        ]));
  }

  Widget criterion(BuildContext context, String name, double band) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(name, style: Style.small3w4(context))),
          const SizedBox(width: 12),
          Text(band.toStringAsFixed(1), style: Style.small3w7(context))
        ]),
        const SizedBox(height: 6),
        ClipRRect(
            borderRadius: Style.border4,
            child: LinearProgressIndicator(
                value: band / 9,
                minHeight: 6,
                color: AppColors.primary,
                backgroundColor: context.cs.secondaryContainer))
      ]));

  Widget criteriaCard(BuildContext context, Map<String, double> criteria) => PrimaryBox(
      isTappable: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(children: [
        for (final MapEntry(:key, value: name) in criteriaNames.entries)
          if (criteria[key] case final band?) criterion(context, name, band)
      ]));

  Widget section(BuildContext context, String title, Widget child) => PrimaryBox(
      isTappable: false,
      width: double.infinity,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(title, style: Style.bodyw6(context)), const SizedBox(height: 8), child]));

  Widget points(BuildContext context, List<String> items, IconData icon, Color color) =>
      Column(children: [
        for (final item in items)
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(icon, size: 18, color: color)),
                const SizedBox(width: 8),
                Expanded(child: Text(item, style: Style.small3w4(context)))
              ]))
      ]);

  /// The examiner's questions stand out from the answers.
  Widget transcript(BuildContext context, String text) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final line in text.split('\n').where((line) => line.trim().isNotEmpty))
          Padding(
              padding: EdgeInsets.only(bottom: line.startsWith('Examiner: ') ? 2 : 12),
              child: Text(line.replaceFirst(RegExp('^(Examiner|Candidate): '), ''),
                  style: line.startsWith('Examiner: ')
                      ? Style.small3w4(context, color: TextColorRole.greyColor)
                      : Style.small3w4(context)))
      ]);

  Widget result(BuildContext context, IeltsMockSubmission submission) => Column(children: [
        Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(vertical: 12), children: [
          bandCard(context, submission),
          const SizedBox(height: 10),
          criteriaCard(context, submission.criteria),
          if (submission.feedback.isNotEmpty) ...[
            const SizedBox(height: 10),
            section(
                context, 'Feedback'.tr(), Text(submission.feedback, style: Style.small3w4(context)))
          ],
          if (submission.strengths.isNotEmpty) ...[
            const SizedBox(height: 10),
            section(
                context,
                'Strengths'.tr(),
                points(
                    context, submission.strengths, Icons.check_circle_outline, AppColors.primary))
          ],
          if (submission.weaknesses.isNotEmpty) ...[
            const SizedBox(height: 10),
            section(context, 'What to improve'.tr(),
                points(context, submission.weaknesses, Icons.trending_up, AppColors.orange09))
          ],
          if (isSpeaking && submission.responseText.isNotEmpty) ...[
            const SizedBox(height: 10),
            section(context, 'What you said'.tr(), transcript(context, submission.responseText))
          ]
        ])),
        Button.primary(onTap: () => context.pop(), text: 'Back to the task'.tr())
      ]);

  Widget content(BuildContext context, IeltsMockResultState state) {
    if (state.submission.isEvaluated) return result(context, state.submission);
    if (state.submission.isFailed || state.isSlow) return notChecked(context, state);
    return waiting(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.cs.surface,
      body: PrimaryBackground(
          title: 'Result'.tr(),
          child: BlocBuilder<IeltsMockResultCubit, IeltsMockResultState>(
              bloc: cubit, builder: content)));
}
