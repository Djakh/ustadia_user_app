import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/core/widgets/connection/reload_conntection_button.dart';
import 'package:ustadia_user_app/core/widgets/inputs/input_field.dart';
import 'package:ustadia_user_app/core/widgets/loading/primary_circular_progress_indicator.dart';
import 'package:ustadia_user_app/features/common/presentation/widgets/components/section_timer_badge.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/writing_mock/writing_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/writing_mock/writing_mock_prompt_card.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/writing_mock/writing_mock_submission_tile.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

/// Question, editor with a word count and a clock, earlier answers below.
class WritingMockTaskPage extends StatefulWidget {
  final WritingMockTaskRef taskRef;

  const WritingMockTaskPage({super.key, required this.taskRef});

  @override
  State<WritingMockTaskPage> createState() => _WritingMockTaskPageState();
}

class _WritingMockTaskPageState extends State<WritingMockTaskPage> with WidgetsBindingObserver {
  late final WritingMockTaskCubit cubit = sl<WritingMockTaskCubit>(param1: widget.taskRef);
  final TextEditingController controller = TextEditingController();

  /// Takes the focus from the editor for good. A plain unfocus is undone when
  /// the result page closes, and the keyboard would jump out.
  final FocusNode pageFocus = FocusNode(skipTraversal: true);

  /// --- Life cycle ---

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cubit.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) cubit.saveDraft();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cubit.close();
    controller.dispose();
    pageFocus.dispose();
    super.dispose();
  }

  /// --- Methods ---

  void showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<bool> confirmShortAnswer(int words, int minWords) async =>
      await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
                  title: Text('Your answer is short'.tr()),
                  content: Text(
                      'You wrote {count} words, the task asks for at least {min}. A short answer gets a lower band.'
                          .tr(namedArgs: {'count': '$words', 'min': '$minWords'})),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: Text('Keep writing'.tr())),
                    TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: Text('Submit anyway'.tr()))
                  ])) ??
      false;

  Future<void> submit() async {
    final task = cubit.state.task;
    if (task == null) return;
    pageFocus.requestFocus();
    final words = countWritingWords(controller.text);
    if (words < task.minWords && !await confirmShortAnswer(words, task.minWords)) return;
    final submission = await cubit.submit(controller.text.trim());
    if (submission != null && mounted) await openResult(submission);
  }

  Future<void> openResult(WritingMockSubmission submission) async {
    pageFocus.requestFocus();
    await context.push(writingMockResultRoute, extra: submission);
    if (mounted) await cubit.refresh();
  }

  /// --- Widgets ---

  Widget draftStatus(BuildContext context, WritingMockDraftStatus status) {
    final grey = Style.small2w4(context, color: TextColorRole.greyColor);
    return switch (status) {
      WritingMockDraftStatus.none => const SizedBox.shrink(),
      WritingMockDraftStatus.saving => Text('Saving...'.tr(), style: grey),
      WritingMockDraftStatus.saved => Text('Draft saved'.tr(), style: grey),
      WritingMockDraftStatus.failed =>
        Text('Draft not saved'.tr(), style: grey.copyWith(color: AppColors.error))
    };
  }

  Widget wordCount(BuildContext context, int minWords) => ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final words = countWritingWords(value.text);
        return Text('{count} / {min} words'.tr(namedArgs: {'count': '$words', 'min': '$minWords'}),
            style: Style.small3w5(context,
                color: words >= minWords ? TextColorRole.primaryColor : null));
      });

  Widget statusRow(BuildContext context, WritingMockTaskState state) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        SectionTimerBadge(
            key: ValueKey(state.attempt),
            timeRemainingSeconds: state.remainingSeconds,
            onExpired: () => showMessage('Time is up. You can still finish and submit.'.tr())),
        const SizedBox(width: 12),
        Expanded(child: draftStatus(context, state.draftStatus)),
        wordCount(context, state.task!.minWords)
      ]));

  Widget quotaNote(BuildContext context, WritingMockQuota quota) {
    final again = quota.availableAgainAt;
    final text = !quota.isAvailable && again != null
        ? 'All checks are used. The next one opens at {time}.'
            .tr(namedArgs: {'time': DateFormat('HH:mm').format(again)})
        : 'Checks left now: {count}'.tr(namedArgs: {'count': '${quota.left}'});
    return Text(text,
        textAlign: TextAlign.center,
        style: Style.small2w4(context, color: TextColorRole.greyColor));
  }

  Widget submissions(BuildContext context, List<WritingMockSubmission> items) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 20),
        Text('My results'.tr(), style: Style.bodyw6(context)),
        for (final submission in items) ...[
          const SizedBox(height: 10),
          WritingMockSubmissionTile(submission: submission, onTap: () => openResult(submission))
        ]
      ]);

  Widget submitBar(BuildContext context, WritingMockTaskState state) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (state.quota.limit > 0) ...[quotaNote(context, state.quota), const SizedBox(height: 8)],
        ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Button.primary(
                onTap: submit,
                isLoading: state.isSubmitting,
                isAvialable: state.quota.isAvailable &&
                    countWritingWords(value.text) >= WritingMockTaskCubit.minWordsToSubmit,
                text: 'Submit for checking'.tr()))
      ]));

  Widget taskView(BuildContext context, WritingMockTaskState state, {required bool isTyping}) =>
      Column(children: [
        statusRow(context, state),
        // Not a lazy list: the editor keeps its cursor and scroll position when
        // the student scrolls up to reread the question.
        Expanded(
            child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          WritingMockPromptCard(task: state.task!),
          const SizedBox(height: 12),
          InputField.textArea(
              controller: controller,
              onChanged: cubit.onTextChanged,
              readOnly: state.isSubmitting,
              maxLines: 12,
              inputBorderRadius: Style.border20,
              hint: 'Write your answer in English...'.tr()),
          if (state.submissions.isNotEmpty) submissions(context, state.submissions),
          const SizedBox(height: 16)
        ]))),
        if (!isTyping) submitBar(context, state)
      ]);

  Widget content(BuildContext context, WritingMockTaskState state, {required bool isTyping}) {
    if (state.task != null) return taskView(context, state, isTyping: isTyping);
    if (state.status.isError) {
      return Padding(
          padding: const EdgeInsets.only(top: 80),
          child: ReloadConntectionButton(onReloadConnection: cubit.load));
    }
    return const Center(child: PrimaryLoadingIndicator());
  }

  @override
  Widget build(BuildContext context) {
    // The keyboard leaves little room: the button comes back when it closes.
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
        backgroundColor: context.cs.surface,
        body: Focus(
            focusNode: pageFocus,
            child: PrimaryBackground(
                title:
                    'Writing Task {number}'.tr(namedArgs: {'number': '${widget.taskRef.taskPart}'}),
                child: MultiBlocListener(
                    listeners: [
                      BlocListener<WritingMockTaskCubit, WritingMockTaskState>(
                          bloc: cubit,
                          listenWhen: (before, after) => before.task == null && after.task != null,
                          listener: (_, state) => controller.text = state.initialText),
                      BlocListener<WritingMockTaskCubit, WritingMockTaskState>(
                          bloc: cubit,
                          listenWhen: (_, after) =>
                              after.task != null && after.errorMessage != null,
                          listener: (_, state) => showMessage(state.errorMessage!.tr()))
                    ],
                    child: BlocBuilder<WritingMockTaskCubit, WritingMockTaskState>(
                        bloc: cubit,
                        builder: (context, state) =>
                            content(context, state, isTyping: isTyping))))));
  }
}
