import 'package:flutter/material.dart';

import '../l10n/app_text.dart';
import '../models/custom_category.dart';
import '../services/category_service.dart';

class CreateCategoryDialog extends StatefulWidget {
  const CreateCategoryDialog({super.key});

  static Future<CustomCategory?> show(BuildContext context) {
    return showDialog<CustomCategory>(
      context: context,
      builder: (_) => const CreateCategoryDialog(),
    );
  }

  @override
  State<CreateCategoryDialog> createState() => _CreateCategoryDialogState();
}

class _CreateCategoryDialogState extends State<CreateCategoryDialog> {
  final _nameCtrl = TextEditingController();
  final _focusCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _musclesCtrl = TextEditingController();
  String _template = CategoryService.builtInCategories.first;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _focusCtrl.dispose();
    _descCtrl.dispose();
    _musclesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final t = AppText.of(context);
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = t.tr('category.customNameTooShort'));
      return;
    }
    try {
      final muscles = _musclesCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final created = await CategoryService.instance.addCustom(
        CustomCategory(
          name: name,
          templateCategory: _template,
          focus: _focusCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          targetMuscles: muscles,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, created);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    return AlertDialog(
      title: Text(t.tr('category.createTitle')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: t.tr('category.customName'),
                hintText: t.tr('category.customNameHint'),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _template,
              decoration: InputDecoration(labelText: t.tr('category.baseTemplate')),
              items: CategoryService.builtInCategories
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(t.categoryLabel(e)),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _template = v ?? _template),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _focusCtrl,
              decoration: InputDecoration(
                labelText: t.tr('category.customFocus'),
                hintText: t.tr('category.customFocusHint'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: t.tr('category.customDescription'),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _musclesCtrl,
              decoration: InputDecoration(
                labelText: t.tr('category.targetMuscles'),
                hintText: t.tr('category.targetMusclesHint'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.tr('common.cancel')),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(t.tr('category.createSave')),
        ),
      ],
    );
  }
}
