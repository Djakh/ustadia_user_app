import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';

/// How many checks are left, or when the next one opens.
class IeltsMockQuotaNote extends StatelessWidget {
  final IeltsMockQuota quota;

  const IeltsMockQuotaNote({super.key, required this.quota});

  @override
  Widget build(BuildContext context) {
    final again = quota.availableAgainAt;
    final text = !quota.isAvailable && again != null
        ? 'All checks are used. The next one opens at {time}.'
            .tr(namedArgs: {'time': DateFormat('HH:mm').format(again)})
        : 'Checks left now: {count}'.tr(namedArgs: {'count': '${quota.left}'});
    return Text(text,
        textAlign: TextAlign.center,
        style: Style.small2w4(context, color: TextColorRole.greyColor));
  }
}
