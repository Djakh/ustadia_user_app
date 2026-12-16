import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/cards/primary_background.dart';
import 'package:ustadia_user_app/core/widgets/connection/reload_conntection_button.dart';
import 'package:ustadia_user_app/core/widgets/loading/shimmer_list.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_tests_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/ielts_mock/ielts_mock_band_badge.dart';
import 'package:ustadia_user_app/injection_container.dart';
import 'package:ustadia_user_app/router.dart';

/// Writing or Speaking mock: every published test with its tasks and the
/// student's bands.
class IeltsMockTestsPage extends StatefulWidget {
  final IeltsMockPart part;

  const IeltsMockTestsPage({super.key, required this.part});

  @override
  State<IeltsMockTestsPage> createState() => _IeltsMockTestsPageState();
}

class _IeltsMockTestsPageState extends State<IeltsMockTestsPage> {
  late final IeltsMockTestsCubit cubit = sl<IeltsMockTestsCubit>(param1: widget.part);

  bool get isWriting => widget.part == IeltsMockPart.writing;

  /// --- Life cycle ---

  @override
  void initState() {
    super.initState();
    cubit.load();
  }

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  /// --- Methods ---

  Future<void> openTask(IeltsMockTaskRef ref) async {
    await context.push(isWriting ? writingMockTaskRoute : speakingMockTaskRoute, extra: ref);
    if (mounted) await cubit.load();
  }

  /// --- Widgets ---

  Widget taskRow(BuildContext context, IeltsMockTaskRef ref, double? band) => InkWell(
      onTap: () => openTask(ref),
      borderRadius: Style.border12,
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            Expanded(
                child: Text(
                    (isWriting ? 'Task {number}' : 'Part {number}')
                        .tr(namedArgs: {'number': '${ref.taskPart}'}),
                    style: Style.bodyw4(context))),
            if (band != null) IeltsMockBandBadge(band: band),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: context.cs.onTertiary)
          ])));

  Widget testCard(
      BuildContext context, IeltsMockSeries series, IeltsMockTest test, IeltsMockScores scores) {
    final overall = scores.moduleBand(series.taskRef(widget.part, test, 1));
    return PrimaryBox(
        isTappable: false,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('Test {number}'.tr(namedArgs: {'number': '${test.number}'}),
                    style: Style.body2w5(context))),
            if (overall != null)
              Text('Band {band}'.tr(namedArgs: {'band': overall.toStringAsFixed(1)}),
                  style: Style.small3w7(context, color: TextColorRole.primaryColor))
          ]),
          const SizedBox(height: 4),
          for (final part in test.taskParts)
            taskRow(context, series.taskRef(widget.part, test, part),
                scores.taskBand(series.taskRef(widget.part, test, part)))
        ]));
  }

  Widget list(BuildContext context, IeltsMockTestsState state) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final series in state.series) ...[
          Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
              child: Text(series.title, style: Style.bodyw6(context))),
          for (final test in series.tests)
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: testCard(context, series, test, state.scores))
        ]
      ]);

  Widget content(BuildContext context, IeltsMockTestsState state) {
    if (state.series.isNotEmpty) return list(context, state);
    if (state.status.isError) {
      return Padding(
          padding: const EdgeInsets.only(top: 80),
          child: ReloadConntectionButton(onReloadConnection: cubit.load));
    }
    if (state.status.isSuccess) {
      return Padding(
          padding: const EdgeInsets.only(top: 80),
          child: Center(
              child: Text((isWriting ? 'No writing tests yet' : 'No speaking tests yet').tr(),
                  style: Style.bodyw4(context, color: TextColorRole.greyColor))));
    }
    return const ShimmerList(
        itemCount: 4,
        itemHeight: 150,
        padding: EdgeInsets.symmetric(vertical: 12),
        borderRadius: BorderRadius.all(Radius.circular(20)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.cs.surface,
      body: PrimaryBackground(
          title: (isWriting ? 'Writing mock' : 'Speaking mock').tr(),
          child: RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
                const SizedBox(height: 8),
                BlocBuilder<IeltsMockTestsCubit, IeltsMockTestsState>(
                    bloc: cubit, builder: content),
                const SizedBox(height: 40)
              ]))));
}
