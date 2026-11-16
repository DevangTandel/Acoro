import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ispend/core/theme/app_theme.dart';
import 'package:ispend/core/widgets/finance_icon_registry.dart';
import 'package:ispend/core/widgets/surface_card.dart';
import 'package:ispend/features/categories/domain/entities/category.dart';
import 'package:ispend/features/categories/domain/services/category_usage_stats.dart';
import 'package:ispend/features/categories/presentation/cubit/category_cubit.dart';
import 'package:ispend/features/categories/presentation/cubit/category_state.dart';
import 'package:ispend/features/categories/presentation/widgets/category_name_dialog.dart';
import 'package:ispend/features/transactions/presentation/bloc/transaction_bloc.dart';

Future<void> showCategoriesManagementSheet(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => const CategoriesPage(),
    ),
  );
}

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _showAddCategoryDialog(CategoryType type) async {
    final result = await showCategoryNameDialog(
      context,
      title: 'Add New Category',
      confirmLabel: 'Add',
    );
    final name = result?.name?.trim() ?? '';
    if (name.isEmpty || !mounted) return;
    await context.read<CategoryCubit>().createCategory(name: name, type: type);
  }

  Future<void> _showEditCategoryDialog(Category category) async {
    final result = await showCategoryNameDialog(
      context,
      title: 'Edit Category',
      confirmLabel: 'Save',
      initialName: category.name,
      allowArchive: true,
    );
    if (result == null || !mounted) return;
    final cubit = context.read<CategoryCubit>();
    if (result.archive) {
      await cubit.archiveCategory(category.id);
      return;
    }
    final name = result.name?.trim() ?? '';
    if (name.isNotEmpty) {
      await cubit.updateCategory(category.copyWith(name: name));
    }
  }

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Scaffold(
      backgroundColor: financeColors.surface,
      appBar: AppBar(
        backgroundColor: financeColors.surface,
        leading: IconButton(
          key: const Key('categories_back_button'),
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: const Text('Categories'),
        actions: [
          IconButton(
            key: const Key('categories_search_button'),
            tooltip: 'Search',
            onPressed: () => _searchFocus.requestFocus(),
            icon: const Icon(Icons.search),
          ),
          PopupMenuButton<String>(
            key: const Key('categories_more_button'),
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'clear_search') {
                _searchController.clear();
                context.read<CategoryCubit>().setSearchQuery('');
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear_search',
                child: Text('Clear search'),
              ),
            ],
          ),
        ],
      ),
      body: BlocBuilder<CategoryCubit, CategoryState>(
        builder: (context, state) {
          final transactions =
              context.watch<TransactionBloc?>()?.state.allTransactions ??
                  const [];
          final categories = state.visibleCategories;
          final stats = CategoryUsageStats.forType(
            type: state.filterType,
            categories: categories,
            transactions: transactions,
          );
          final insight = CategoryUsageStats.insight(
            type: state.filterType,
            categories: state.categories
                .where((c) => c.type == state.filterType)
                .toList(),
            transactions: transactions,
          );

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        0,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('categories_search_field'),
                              controller: _searchController,
                              focusNode: _searchFocus,
                              decoration: InputDecoration(
                                hintText: 'Search categories...',
                                hintStyle: TextStyle(
                                  color: financeColors.onSurfaceVariant,
                                ),
                                prefixIcon: Icon(
                                  Icons.search,
                                  size: 20,
                                  color: financeColors.onSurfaceVariant,
                                ),
                                filled: true,
                                fillColor: financeColors.surfaceContainerLowest,
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusFull,
                                  ),
                                  borderSide: BorderSide(
                                    color: financeColors.outlineVariant,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusFull,
                                  ),
                                  borderSide: BorderSide(
                                    color: financeColors.outlineVariant,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusFull,
                                  ),
                                  borderSide: BorderSide(
                                    color: financeColors.primaryNavy,
                                  ),
                                ),
                              ),
                              onChanged: context
                                  .read<CategoryCubit>()
                                  .setSearchQuery,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _TypeSegmentedControl(
                              selected: state.filterType,
                              onChanged: context.read<CategoryCubit>().setFilter,
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                        ),
                      ),
                    ),
                    if (categories.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: Text('No categories found')),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        sliver: SliverReorderableList(
                          itemCount: categories.length,
                          onReorderItem: (oldIndex, newIndex) {
                            context
                                .read<CategoryCubit>()
                                .reorderVisibleCategories(oldIndex, newIndex);
                          },
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            final usage = stats[category.id];
                            return Padding(
                              key: ValueKey(category.id),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: _CategoryListCard(
                                category: category,
                                subtitle: usage?.subtitle ??
                                    '0 transactions • 0%',
                                onEdit: () =>
                                    _showEditCategoryDialog(category),
                                dragIndex: index,
                              ),
                            );
                          },
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.xl,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton.icon(
                              key: const Key('add_category_button'),
                              style: FilledButton.styleFrom(
                                backgroundColor: financeColors.primaryNavy,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusLg,
                                  ),
                                ),
                              ),
                              onPressed: () =>
                                  _showAddCategoryDialog(state.filterType),
                              icon: const Icon(Icons.add),
                              label: const Text('Add New Category'),
                            ),
                            if (insight != null) ...[
                              const SizedBox(height: AppSpacing.lg),
                              SurfaceCard(
                                tier: SurfaceCardTier.aiLayer,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI INSIGHT',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                        color: financeColors.aiAccent,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      '"$insight"',
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.45,
                                        fontStyle: FontStyle.italic,
                                        color: financeColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    TextButton(
                                      key: const Key(
                                        'categories_enable_smart_alert',
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: financeColors.aiAccent,
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Smart alerts coming soon.',
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Text('Enable Smart Alert >'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kept for any callers still importing the panel name.
class CategoriesManagementPanel extends StatelessWidget {
  const CategoriesManagementPanel({super.key});

  @override
  Widget build(BuildContext context) => const CategoriesPage();
}

class _TypeSegmentedControl extends StatelessWidget {
  const _TypeSegmentedControl({
    required this.selected,
    required this.onChanged,
  });

  final CategoryType selected;
  final ValueChanged<CategoryType> onChanged;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: financeColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentTab(
              key: const Key('categories_filter_expenses'),
              label: 'Expenses',
              selected: selected.isExpense,
              onTap: () => onChanged(CategoryType.expense),
            ),
          ),
          Expanded(
            child: _SegmentTab(
              key: const Key('categories_filter_income'),
              label: 'Income',
              selected: selected.isIncome,
              onTap: () => onChanged(CategoryType.income),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;

    return Material(
      color: selected
          ? financeColors.surfaceContainerLowest
          : Colors.transparent,
      elevation: selected ? 1 : 0,
      shadowColor: const Color.fromRGBO(15, 23, 42, 0.12),
      borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected
                  ? financeColors.onSurface
                  : financeColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryListCard extends StatelessWidget {
  const _CategoryListCard({
    required this.category,
    required this.subtitle,
    required this.onEdit,
    required this.dragIndex,
  });

  final Category category;
  final String subtitle;
  final VoidCallback onEdit;
  final int dragIndex;

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<FinanceColors>()!;
    final color = Color(category.colorValue);

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: dragIndex,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                Icons.drag_indicator,
                color: financeColors.onSurfaceVariant.withValues(alpha: 0.55),
              ),
            ),
          ),
          CircleAvatar(
            radius: 22,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(
              FinanceIconRegistry.fromKey(category.iconKey),
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: financeColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: financeColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('edit_category_${category.id}'),
            tooltip: 'Edit Category',
            onPressed: onEdit,
            icon: Icon(
              Icons.edit_outlined,
              color: financeColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

