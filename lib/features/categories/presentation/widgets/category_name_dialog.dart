import 'package:flutter/material.dart';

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
  return showDialog<CategoryNameDialogResult>(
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
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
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
      actions: [
        if (widget.allowArchive)
          TextButton(
            key: const Key('archive_category_button'),
            onPressed: () => Navigator.of(context).pop(
              const CategoryNameDialogResult(archive: true),
            ),
            child: const Text('Archive'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            CategoryNameDialogResult(name: _controller.text.trim()),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
