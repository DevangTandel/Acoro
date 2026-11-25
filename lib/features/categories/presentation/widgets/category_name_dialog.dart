import 'package:flutter/material.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/form_bottom_sheet.dart';

class CategoryNameDialogResult {
  const CategoryNameDialogResult({this.name, this.archive = false});

  final String? name;
  final bool archive;
}

Future<CategoryNameDialogResult?> showCategoryNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initialName = '',
  bool allowArchive = false,
}) {
  return showFormBottomSheet<CategoryNameDialogResult>(
    context: context,
    builder: (_) => CategoryNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      allowArchive: allowArchive,
    ),
  );
}

class CategoryNameDialog extends StatefulWidget {
  const CategoryNameDialog({
    required this.title,
    required this.confirmLabel,
    this.initialName = '',
    this.allowArchive = false,
    super.key,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final bool allowArchive;

  @override
  State<CategoryNameDialog> createState() => _CategoryNameDialogState();
}

class _CategoryNameDialogState extends State<CategoryNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return FormBottomSheetScaffold(
      title: widget.title,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('new_category_name_input'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Category name',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              Navigator.of(context).pop(
                CategoryNameDialogResult(name: value.trim()),
              );
            },
          ),
          if (widget.allowArchive) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('archive_category_button'),
                onPressed: () => Navigator.of(context).pop(
                  const CategoryNameDialogResult(archive: true),
                ),
                child: const Text('Archive category'),
              ),
            ),
          ],
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: financeColors.brandCoral,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(
            CategoryNameDialogResult(name: _controller.text.trim()),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
