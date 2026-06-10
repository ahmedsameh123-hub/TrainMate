class CustomPlan {
  CustomPlan({
    required this.id,
    required this.name,
    required this.durationWeeks,
    this.exercises = const [],
  });

  final String id;
  final String name;
  final int durationWeeks;
  final List<String> exercises;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'durationWeeks': durationWeeks,
        'exercises': exercises,
      };

  factory CustomPlan.fromJson(Map<String, dynamic> j) {
    final exList = j['exercises'];
    return CustomPlan(
      id: (j['id'] as String? ?? '').trim(),
      name: (j['name'] as String? ?? '').trim(),
      durationWeeks: j['durationWeeks'] as int? ?? 4,
      exercises: exList is List
          ? exList.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
          : const [],
    );
  }
}
