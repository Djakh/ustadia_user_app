import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';

/// What went wrong while a page was loading, with a way to try again.
class LoadErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const LoadErrorView({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message.tr(),
                textAlign: TextAlign.center,
                style: Style.small3w4(context, color: TextColorRole.greyColor)),
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              Button.text(onTap: onRetry!, text: 'Reload'.tr())
            ]
          ])));
}
