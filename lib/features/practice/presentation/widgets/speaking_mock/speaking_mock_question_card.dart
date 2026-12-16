import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';

/// The question on the screen; for Part 2 the whole cue card.
class SpeakingMockQuestionCard extends StatelessWidget {
  final SpeakingMockQuestion question;
  final List<String> cueCard;
  final int position;
  final int total;

  const SpeakingMockQuestionCard(
      {super.key,
      required this.question,
      this.cueCard = const [],
      required this.position,
      required this.total});

  String get caption => [
        if (total > 1)
          'Question {current} of {total}'
              .tr(namedArgs: {'current': '$position', 'total': '$total'}),
        if (question.topic?.isNotEmpty ?? false) question.topic!
      ].join(' · ');

  @override
  Widget build(BuildContext context) => PrimaryBox(
      isTappable: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (caption.isNotEmpty) ...[
          Text(caption, style: Style.small2w4(context, color: TextColorRole.greyColor)),
          const SizedBox(height: 6)
        ],
        Text(question.text, style: Style.bodyw6(context)),
        for (final line in cueCard) ...[
          const SizedBox(height: 6),
          Text(line, style: Style.small3w4(context))
        ]
      ]));
}
