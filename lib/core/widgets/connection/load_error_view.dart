import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/tutorial/tutorial_mascot.dart';
import 'package:ustadia_user_app/core/tutorial/tutorial_models.dart';
import 'package:ustadia_user_app/core/widgets/buttons/button.dart';

/// The full-page error: the confused pencil, what went wrong and a way to try again.
///
/// Use `ReloadConntectionButton` where there is no room for the pencil (forms, bottom sheets).
class LoadErrorView extends StatefulWidget {
  static const defaultTitle = 'Something went wrong';
  static const defaultMessage = 'Check your internet connection and try again.';

  final String? message;
  final FutureOr<void> Function()? onRetry;

  /// For pages with a dark background.
  final bool isOnDark;

  const LoadErrorView({super.key, this.message, this.onRetry, this.isOnDark = false});

  @override
  State<LoadErrorView> createState() => _LoadErrorViewState();
}

class _LoadErrorViewState extends State<LoadErrorView> {
  bool isRetrying = false;

  /// The title already says "Something went wrong", so it is not repeated below it.
  String get message {
    final message = widget.message?.trim() ?? '';
    return message.isEmpty || message == LoadErrorView.defaultTitle
        ? LoadErrorView.defaultMessage
        : message;
  }

  Future<void> retry() async {
    if (isRetrying) return;
    setState(() => isRetrying = true);
    try {
      await widget.onRetry!();
    } finally {
      if (mounted) setState(() => isRetrying = false);
    }
  }

  /// --- Widgets ---

  @override
  Widget build(BuildContext context) => Center(
      child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const ExcludeSemantics(
                    child: TutorialMascot(size: 180, mood: TutorialMascotMood.confused)),
                const SizedBox(height: 8),
                Text(LoadErrorView.defaultTitle.tr(),
                    textAlign: TextAlign.center,
                    style: Style.body3w7(context,
                        color: widget.isOnDark ? TextColorRole.whiteColor : null)),
                const SizedBox(height: 8),
                Text(message.tr(),
                    textAlign: TextAlign.center,
                    style: Style.small3w4(context,
                        color:
                            widget.isOnDark ? TextColorRole.whiteColor : TextColorRole.greyColor)),
                if (widget.onRetry != null) ...[
                  const SizedBox(height: 24),
                  Button.primary(onTap: retry, isLoading: isRetrying, text: 'Reload'.tr())
                ]
              ]))));
}
