import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/ielts_mock/ielts_mock_band_badge.dart';

/// One earlier answer: attempt number, words, date and its band.
class IeltsMockSubmissionTile extends StatelessWidget {
  final IeltsMockSubmission submission;
  final VoidCallback onTap;

  const IeltsMockSubmissionTile({super.key, required this.submission, required this.onTap});

  String get details => [
        '{count} words'.tr(namedArgs: {'count': '${submission.wordCount}'}),
        if (submission.createdAt != null)
          DateFormat('dd.MM.yyyy, HH:mm').format(submission.createdAt!)
      ].join(' · ');

  Widget trailing(BuildContext context) => switch (submission.status) {
        IeltsMockSubmissionStatus.evaluated => IeltsMockBandBadge(band: submission.bandScore ?? 0),
        IeltsMockSubmissionStatus.pending =>
          Text('Checking...'.tr(), style: Style.small3w4(context, color: TextColorRole.greyColor)),
        IeltsMockSubmissionStatus.failed =>
          Text('Not checked'.tr(), style: Style.small3w4(context).copyWith(color: AppColors.error))
      };

  @override
  Widget build(BuildContext context) => PrimaryBox(
      onTap: onTap,
      child: Row(children: [
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Attempt {number}'.tr(namedArgs: {'number': '${submission.version}'}),
              style: Style.bodyw5(context)),
          const SizedBox(height: 2),
          Text(details, style: Style.small2w4(context, color: TextColorRole.greyColor))
        ])),
        const SizedBox(width: 12),
        trailing(context)
      ]));
}
