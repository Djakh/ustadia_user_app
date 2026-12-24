import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/assets/themes/style.dart';
import 'package:ustadia_user_app/core/extensions/build_context_extension.dart';
import 'package:ustadia_user_app/core/network/api_url_resolver.dart';
import 'package:ustadia_user_app/core/widgets/boxes/primary_box.dart';
import 'package:ustadia_user_app/core/widgets/cached_images/cached_images_primary/cached_image_primary.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';
import 'package:ustadia_user_app/injection_container.dart';

/// The question paper: instructions, then the chart or table of Task 1.
class WritingMockPromptCard extends StatelessWidget {
  final WritingMockTask task;

  const WritingMockPromptCard({super.key, required this.task});

  /// "You should spend..." and "Write at least..." are exam boilerplate; the
  /// rest is the question itself and stands out.
  static final _boilerplate =
      RegExp(r'^(You should spend|Write at least|Write about the following)', caseSensitive: false);

  String get imageUrl => resolveApiAssetUrl(task.imageUrl, baseUrl: apiBaseUrl);

  /// --- Methods ---

  void openImage(BuildContext context) => showDialog<void>(
      context: context,
      barrierColor: AppColors.black.withValues(alpha: 0.9),
      builder: (dialogContext) => Stack(children: [
            Positioned.fill(
                child: InteractiveViewer(
                    maxScale: 5,
                    child: Center(
                        child: CachedImagePrimary(imageUrl: imageUrl, fit: BoxFit.contain)))),
            SafeArea(
                child: Align(
                    alignment: Alignment.topRight,
                    child: Material(
                        color: Colors.transparent,
                        child: IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            tooltip: MaterialLocalizations.of(dialogContext).closeButtonTooltip,
                            icon: const Icon(Icons.close, color: AppColors.white)))))
          ]));

  /// --- Widgets ---

  /// Charts are drawn for white paper, so they stay on white in dark mode too.
  Widget image(BuildContext context) => GestureDetector(
      onTap: () => openImage(context),
      child: ClipRRect(
          borderRadius: Style.border12,
          child: ColoredBox(
              color: AppColors.white,
              child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 120, maxHeight: 320),
                  child: CachedImagePrimary(
                      imageUrl: imageUrl, width: double.infinity, fit: BoxFit.contain)))));

  Widget cell(BuildContext context, String text, {bool isHeader = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Text(text, style: isHeader ? Style.small2w5(context) : Style.small2w4(context)));

  Widget table(BuildContext context, WritingMockTable table) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (table.title?.isNotEmpty ?? false) ...[
          Text(table.title!, style: Style.small3w5(context)),
          const SizedBox(height: 8)
        ],
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder.all(
                    color: context.cs.onTertiary.withValues(alpha: 0.4),
                    borderRadius: Style.border8),
                children: [
                  TableRow(
                      decoration: BoxDecoration(color: context.cs.secondaryContainer),
                      children: [
                        for (final column in table.columns) cell(context, column, isHeader: true)
                      ]),
                  // Table needs rows of equal length.
                  for (final row in table.rows)
                    TableRow(children: [
                      for (var i = 0; i < table.columns.length; i++)
                        cell(context, i < row.length ? row[i] : '')
                    ])
                ]))
      ]);

  @override
  Widget build(BuildContext context) => PrimaryBox(
      isTappable: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (index, line) in task.prompt.indexed) ...[
          if (index > 0) const SizedBox(height: 8),
          Text(line,
              style: _boilerplate.hasMatch(line)
                  ? Style.small3w4(context, color: TextColorRole.greyColor)
                  : Style.bodyw5(context))
        ],
        if (task.imageUrl?.isNotEmpty ?? false) ...[const SizedBox(height: 16), image(context)],
        if (task.table != null && task.table!.columns.isNotEmpty) ...[
          const SizedBox(height: 16),
          table(context, task.table!)
        ]
      ]));
}
