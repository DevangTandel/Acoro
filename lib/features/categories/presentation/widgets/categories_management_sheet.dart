import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';

Future<void> showCategoriesManagementSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const Padding(
      padding: EdgeInsets.all(16),
      child: CategoriesManagementPanel(),
    ),
  );
}

class CategoriesManagementPanel extends StatefulWidget {
  const CategoriesManagementPanel({super.key});

  @override
  State<CategoriesManagementPanel> createState() =>
      _CategoriesManagementPanelState();
}

class _CategoriesManagementPanelState extends State<CategoriesManagementPanel> {
  final TextEditingController _nameController = TextEditingController();
  CategoryType _newCategoryType = CategoryType.expense;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleAddCategory() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final success = await context.read<CategoryCubit>().createCategory(
      name: name,
      type: _newCategoryType,
    );
    if (success && mounted) {
      _nameController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (context, state) {
        final categories = state.visibleCategories;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text('Categories', style: textTheme.titleMedium),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<CategoryType?>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: null, label: Text('All')),
                      ButtonSegment(
                        value: CategoryType.expense,
                        label: Text('Expense'),
                      ),
                      ButtonSegment(
                        value: CategoryType.income,
                        label: Text('Income'),
                      ),
                    ],
                    selected: {state.filterType},
                    onSelectionChanged: (selection) {
                      context.read<CategoryCubit>().setFilter(selection.first);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('new_category_name_input'),
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'New category name...',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _handleAddCategory(),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                DropdownButton<CategoryType>(
                  value: _newCategoryType,
                  isDense: true,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _newCategoryType = value);
                    }
                  },
                  items: const [
                    DropdownMenuItem(
                      value: CategoryType.expense,
                      child: Text('Expense'),
                    ),
                    DropdownMenuItem(
                      value: CategoryType.income,
                      child: Text('Income'),
                    ),
                  ],
                ),
                FilledButton.tonalIcon(
                  key: const Key('add_category_button'),
                  onPressed: _handleAddCategory,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: categories.isEmpty
                  ? const Center(child: Text('No categories found'))
                  : ListView.separated(
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: Color(
                              category.colorValue,
                            ).withValues(alpha: 0.15),
                            child: Icon(
                              FinanceIconRegistry.fromKey(category.iconKey),
                              size: 18,
                              color: Color(category.colorValue),
                            ),
                          ),
                          title: Text(
                            category.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            category.type.isExpense ? 'Expense' : 'Income',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.archive_outlined, size: 18),
                            tooltip: 'Archive Category',
                            onPressed: () {
                              context.read<CategoryCubit>().archiveCategory(
                                category.id,
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
