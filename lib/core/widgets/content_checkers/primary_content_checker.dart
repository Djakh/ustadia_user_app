import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/widgets/connection/load_error_view.dart';
import 'package:ustadia_user_app/core/widgets/loading/primary_circular_progress_indicator.dart';
import 'package:easy_localization/easy_localization.dart';

class BlocStatusView<B extends StateStreamable<S>, S, T> extends StatelessWidget {
  final B? bloc;

  final Status Function(S state) statusOf;
  final String? Function(S state) errorOf;

  final T Function(S state) data;
  final bool Function(T data) isEmpty;
  final Widget Function(BuildContext context, T data) builder;
  final bool isCustomLoading;
  final Widget? loading;
  final Widget? empty;
  final Widget Function(String message)? errorBuilder;

  /// Adds a reload button to the default error view.
  final VoidCallback? onRetry;
  final Widget? invalid;
  final bool keepDataOnLoading;

  final void Function(BuildContext context, S state)? listener;

  final bool Function(S previous, S current)? listenWhen;

  final bool Function(S previous, S current)? buildWhen;

  const BlocStatusView({
    super.key,
    this.bloc,
    required this.statusOf,
    required this.errorOf,
    required this.data,
    required this.isEmpty,
    required this.builder,
    this.isCustomLoading = false,
    this.loading,
    this.empty,
    this.errorBuilder,
    this.onRetry,
    this.invalid,
    this.listener,
    this.listenWhen,
    this.buildWhen,
    this.keepDataOnLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<B, S>(
      bloc: bloc,
      listenWhen: listenWhen,
      buildWhen: buildWhen,
      listener: (context, state) => listener?.call(context, state),
      builder: (context, state) {
        if (invalid != null) return invalid!;

        final status = statusOf(state);

        if (status.isInitial || status.isLoading || isCustomLoading) {
          if (keepDataOnLoading) {
            final value = data(state);
            if (!isEmpty(value)) return builder(context, value);
          }
          return loading ?? const PrimaryLoadingIndicator(height: 30, width: 30);
        }

        if (status.isError) {
          final msg = errorOf(state) ?? 'Something went wrong';
          return errorBuilder?.call(msg) ?? LoadErrorView(message: msg, onRetry: onRetry);
        }

        final value = data(state);
        if (isEmpty(value)) {
          return empty ?? Center(child: Text('No data found'.tr()));
        }

        return builder(context, value);
      },
    );
  }
}
