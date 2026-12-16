import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';

/// Numbers of the questions; the answered ones are ticked.
class SpeakingMockQuestionPicker extends StatelessWidget {
  final List<SpeakingMockQuestion> questions;
  final int index;

  /// Null while an answer is being recorded or sent.
  final void Function(int index)? onSelect;

  const SpeakingMockQuestionPicker(
      {super.key, required this.questions, required this.index, this.onSelect});

  Widget item(BuildContext context, int position) {
    final question = questions[position];
    final isCurrent = position == index;
    final onSelect = this.onSelect;
    return Semantics(
        button: true,
        selected: isCurrent,
        label: '${question.number}',
        excludeSemantics: true,
        child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onSelect == null ? null : () => onSelect(position),
            child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: question.isAnswered
                        ? context.cs.primary.withValues(alpha: 0.12)
                        : context.cs.surface,
                    border: Border.all(
                        color: isCurrent ? context.cs.primary : AppColors.grayF4, width: 1.5)),
                child: question.isAnswered
                    ? Icon(Icons.check, size: 18, color: context.cs.primary)
                    : Text('${question.number}', style: Style.small3w5(context)))));
  }

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (var position = 0; position < questions.length; position++) item(context, position)
      ]);
}
