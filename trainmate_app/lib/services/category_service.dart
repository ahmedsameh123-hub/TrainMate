import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/custom_category.dart';

class CategoryService {
  CategoryService._();
  static final CategoryService instance = CategoryService._();

  static const builtInCategories = [
    'Strength',
    'Muscle Gain',
    'Weight Loss',
    'Endurance',
    'Mobility',
  ];

  static const _storageKey = 'trainmate_custom_categories_v1';

  List<CustomCategory> _custom = [];
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      _custom = [];
      _loaded = true;
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _custom = list
          .whereType<Map<String, dynamic>>()
          .map(CustomCategory.fromJson)
          .where((c) => c.name.isNotEmpty)
          .toList();
    } catch (_) {
      _custom = [];
    }
    _loaded = true;
  }

  Future<List<String>> allCategoryNames() async {
    await ensureLoaded();
    final names = <String>[...builtInCategories];
    for (final c in _custom) {
      if (!names.contains(c.name)) names.add(c.name);
    }
    return names;
  }

  bool isBuiltIn(String name) => builtInCategories.contains(name);

  bool isCustom(String name) {
    return _custom.any((c) => c.name == name);
  }

  CustomCategory? getCustom(String name) {
    for (final c in _custom) {
      if (c.name == name) return c;
    }
    return null;
  }

  /// Maps any category (built-in or custom) to a workout/AI template.
  String templateFor(String category) {
    if (isBuiltIn(category)) return category;
    final custom = getCustom(category);
    if (custom != null && builtInCategories.contains(custom.templateCategory)) {
      return custom.templateCategory;
    }
    return 'Muscle Gain';
  }

  Future<CustomCategory> addCustom(CustomCategory category) async {
    await ensureLoaded();
    final name = category.name.trim();
    if (name.length < 2) {
      throw ArgumentError('Category name must be at least 2 characters');
    }
    if (builtInCategories.contains(name)) {
      throw ArgumentError('This name is reserved for a built-in category');
    }
    final next = CustomCategory(
      name: name,
      templateCategory: builtInCategories.contains(category.templateCategory)
          ? category.templateCategory
          : 'Muscle Gain',
      focus: category.focus.trim(),
      description: category.description.trim(),
      targetMuscles: category.targetMuscles,
    );
    _custom.removeWhere((c) => c.name.toLowerCase() == name.toLowerCase());
    _custom.add(next);
    await _persist();
    return next;
  }

  Future<void> removeCustom(String name) async {
    await ensureLoaded();
    _custom.removeWhere((c) => c.name == name);
    await _persist();
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_custom.map((c) => c.toJson()).toList());
    await p.setString(_storageKey, encoded);
  }
}
