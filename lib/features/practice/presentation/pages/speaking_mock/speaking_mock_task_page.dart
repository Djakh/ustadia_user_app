import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/core/widgets/connection/reload_conntection_button.dart';
import 'package:ustadia_user_app/core/widgets/loading/primary_circular_progress_indicator.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/speaking_mock/speaking_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/ielts_mock/ielts_mock_quota_note.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/ielts_mock/ielts_mock_submission_list.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/speaking_mock/speaking_mock_answer_panel.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/speaking_mock/speaking_mock_question_card.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/speaking_mock/speaking_mock_question_picker.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

/// The examiner's questions one by one, the student's answers, earlier results
/// below.
class SpeakingMockTaskPage extends StatefulWidget {
  final IeltsMockTaskRef taskRef;

  const SpeakingMockTaskPage({super.key, required this.taskRef});

  @override
  State<SpeakingMockTaskPage> createState() => _SpeakingMockTaskPageState();
}

class _SpeakingMockTaskPageState extends State<SpeakingMockTaskPage> with WidgetsBindingObserver {
  late final SpeakingMockTaskCubit cubit = sl<SpeakingMockTaskCubit>(param1: widget.taskRef);

  /// --- Life cycle ---

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cubit.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) cubit.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cubit.close();
    super.dispose();
  }

  /// --- Methods ---

  void showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> submit() async {
    final submission = await cubit.submit();
    if (submission != null && mounted) await openResult(submission);
  }

  Future<void> openResult(IeltsMockSubmission submission) async {
    // The examiner must not talk over the result page.
    await cubit.pause();
    if (!mounted) return;
    await context.push(speakingMockResultRoute, extra: submission);
    if (mounted) await cubit.refresh();
  }

  Future<void> startOver() async {
    final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
                title: Text('Start over'.tr()),
                content: Text('Your answers to this part will be deleted. Your results stay.'.tr()),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text('Cancel'.tr())),
                  TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text('Start over'.tr()))
                ]));
    if (isConfirmed == true && mounted) await cubit.startOver();
  }

  /// --- Widgets ---

  Widget answer(BuildContext context, SpeakingMockQuestion question) => PrimaryBox(
      isTappable: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Your answer'.tr(), style: Style.small3w5(context, color: TextColorRole.greyColor)),
        const SizedBox(height: 6),
        Text(question.answer!, style: Style.bodyw5(context))
      ]));

  Widget submitBar(BuildContext context, SpeakingMockTaskState state) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (state.quota.limit > 0) ...[
          IeltsMockQuotaNote(quota: state.quota),
          const SizedBox(height: 8)
        ],
        Button.primary(
            onTap: submit,
            isLoading: state.isSubmitting,
            isAvialable: state.canSubmit,
            text: 'Submit for checking'.tr())
      ]));

  Widget taskView(BuildContext context, SpeakingMockTaskState state) {
    final question = state.question;
    final showsAnswer = question != null &&
        question.isAnswered &&
        (state.phase == SpeakingMockPhase.idle || state.phase == SpeakingMockPhase.asking);
    return Column(children: [
      const SizedBox(height: 12),
      Expanded(
          child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (state.flow.questions.length > 1) ...[
          SpeakingMockQuestionPicker(
              questions: state.flow.questions,
              index: state.index,
              onSelect: state.isFree ? cubit.select : null),
          const SizedBox(height: 12)
        ],
        if (question != null) ...[
          SpeakingMockQuestionCard(
              question: question,
              cueCard: state.flow.cueCard,
              position: state.index + 1,
              total: state.flow.questions.length),
          if (showsAnswer) ...[const SizedBox(height: 12), answer(context, question)],
          const SizedBox(height: 20),
          SpeakingMockAnswerPanel(state: state, cubit: cubit)
        ],
        if (state.flow.answeredCount > 0 && state.phase == SpeakingMockPhase.idle)
          TextButton(onPressed: state.isFree ? startOver : null, child: Text('Start over'.tr())),
        if (state.submissions.isNotEmpty)
          IeltsMockSubmissionList(submissions: state.submissions, onOpen: openResult),
        const SizedBox(height: 16)
      ]))),
      if (state.flow.isDone)
        submitBar(context, state)
      else
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Answer all the questions to get your band.'.tr(),
                textAlign: TextAlign.center,
                style: Style.small2w4(context, color: TextColorRole.greyColor)))
    ]);
  }

  Widget content(BuildContext context, SpeakingMockTaskState state) {
    if (state.status.isSuccess) return taskView(context, state);
    if (state.status.isError) {
      return Padding(
          padding: const EdgeInsets.only(top: 80),
          child: ReloadConntectionButton(onReloadConnection: cubit.load));
    }
    return const Center(child: PrimaryLoadingIndicator());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.cs.surface,
      body: PrimaryBackground(
          title: 'Speaking Part {number}'.tr(namedArgs: {'number': '${widget.taskRef.taskPart}'}),
          child: BlocConsumer<SpeakingMockTaskCubit, SpeakingMockTaskState>(
              bloc: cubit,
              listenWhen: (_, after) => after.status.isSuccess && after.errorMessage != null,
              listener: (_, state) => showMessage(state.errorMessage!.tr()),
              builder: content)));
}
