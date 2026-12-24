import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/ielts_mock/ielts_mock_submission_tile.dart';

/// Earlier attempts at the task, the newest first.
class IeltsMockSubmissionList extends StatelessWidget {
  final List<IeltsMockSubmission> submissions;
  final void Function(IeltsMockSubmission submission) onOpen;

  const IeltsMockSubmissionList({super.key, required this.submissions, required this.onOpen});

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 20),
        Text('My results'.tr(), style: Style.bodyw6(context)),
        for (final submission in submissions) ...[
          const SizedBox(height: 10),
          IeltsMockSubmissionTile(submission: submission, onTap: () => onOpen(submission))
        ]
      ]);
}
