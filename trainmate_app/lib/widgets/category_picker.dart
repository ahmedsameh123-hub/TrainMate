import 'package:flutter/material.dart';

import '../core/category_info.dart';
import '../l10n/app_text.dart';
import '../services/category_service.dart';
import 'create_category_dialog.dart';

class CategoryPicker extends StatefulWidget {
  const CategoryPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.showInfo = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool showInfo;

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  List<String> _categories = CategoryService.builtInCategories;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final names = await CategoryService.instance.allCategoryNames();
    final current = widget.value.trim();
    if (current.isNotEmpty && !names.contains(current)) {
      names.add(current);
    }
    if (!mounted) return;
    setState(() {
      _categories = names;
      _loading = false;
    });
  }

  Future<void> _createCategory() async {
    final created = await CreateCategoryDialog.show(context);
    if (created == null) return;
    await _load();
    if (!mounted) return;
    widget.onChanged(created.name);
  }

  Future<void> _deleteCustom(String name) async {
    final t = AppText.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.tr('category.deleteTitle')),
        content: Text(t.tr('category.deleteConfirm', args: {'name': name})),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.tr('common.cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.tr('common.delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await CategoryService.instance.removeCustom(name);
    await _load();
    if (!mounted) return;
    if (widget.value == name) {
      widget.onChanged(CategoryService.builtInCategories.first);
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final theme = Theme.of(context);
    final selected = widget.value;
    final safeValue = _categories.contains(selected)
        ? selected
        : (_categories.isNotEmpty ? _categories.first : CategoryService.builtInCategories.first);
    final info = getCategoryInfo(selected, t);

    if (_loading) {
      return const SizedBox(
        height: 48,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey(safeValue),
          initialValue: safeValue,
          decoration: InputDecoration(labelText: t.tr('settings.category')),
          items: [
            ..._categories.map(
              (e) => DropdownMenuItem(
                value: e,
                child: Row(
                  children: [
                    Expanded(child: Text(t.categoryLabel(e))),
                    if (CategoryService.instance.isCustom(e))
                      Icon(Icons.person_outline, size: 16, color: theme.colorScheme.primary),
                  ],
                ),
              ),
            ),
            DropdownMenuItem(
              value: '__create__',
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline, size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(t.tr('category.createNew')),
                ],
              ),
            ),
          ],
          onChanged: (v) async {
            if (v == '__create__') {
              await _createCategory();
              return;
            }
            if (v != null) widget.onChanged(v);
          },
        ),
        if (CategoryService.instance.isCustom(selected)) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _deleteCustom(selected),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text(t.tr('category.deleteCustom')),
            ),
          ),
        ],
        if (widget.showInfo) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.focus, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(info.description),
                if (CategoryService.instance.isCustom(selected)) ...[
                  const SizedBox(height: 6),
                  Text(
                    t.tr('category.basedOnTemplate', args: {
                      'template': t.categoryLabel(
                        CategoryService.instance.templateFor(selected),
                      ),
                    }),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                ...info.bullets.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $b'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
