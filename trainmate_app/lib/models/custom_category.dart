class CustomCategory {
  CustomCategory({
    required this.name,
    required this.templateCategory,
    this.focus = '',
    this.description = '',
    this.targetMuscles = const [],
  });

  final String name;
  final String templateCategory;
  final String focus;
  final String description;
  final List<String> targetMuscles;

  Map<String, dynamic> toJson() => {
        'name': name,
        'templateCategory': templateCategory,
        'focus': focus,
        'description': description,
        'targetMuscles': targetMuscles,
      };

  factory CustomCategory.fromJson(Map<String, dynamic> j) {
    final muscles = j['targetMuscles'];
    return CustomCategory(
      name: (j['name'] as String? ?? '').trim(),
      templateCategory: (j['templateCategory'] as String? ?? 'Muscle Gain').trim(),
      focus: (j['focus'] as String? ?? '').trim(),
      description: (j['description'] as String? ?? '').trim(),
      targetMuscles: muscles is List
          ? muscles.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
          : const [],
    );
  }
}
