import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/custom_plan.dart';

class CustomPlanService {
  CustomPlanService._();
  static final CustomPlanService instance = CustomPlanService._();

  static const _storageKey = 'trainmate_custom_plans_v1';
  static const _activePlanKey = 'trainmate_active_custom_plan_id';

  List<CustomPlan> _plans = [];
  String? _activePlanId;
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    
    // Load active plan ID
    _activePlanId = p.getString(_activePlanKey);

    // Load plans
    final raw = p.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      _plans = [];
      _loaded = true;
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _plans = list
          .whereType<Map<String, dynamic>>()
          .map(CustomPlan.fromJson)
          .where((c) => c.name.isNotEmpty && c.id.isNotEmpty)
          .toList();
    } catch (_) {
      _plans = [];
    }
    _loaded = true;
  }

  List<CustomPlan> get plans => List.unmodifiable(_plans);
  
  String? get activePlanId => _activePlanId;

  CustomPlan? get activePlan {
    if (_activePlanId == null) return null;
    return getPlan(_activePlanId!);
  }

  CustomPlan? getPlan(String id) {
    for (final p in _plans) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<CustomPlan> addPlan(String name, int durationWeeks, List<String> exercises) async {
    await ensureLoaded();
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Plan name cannot be empty');
    }
    final newPlan = CustomPlan(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: trimmedName,
      durationWeeks: durationWeeks,
      exercises: exercises,
    );
    _plans.add(newPlan);
    await _persist();
    return newPlan;
  }

  Future<void> updatePlan(String id, String name, int durationWeeks, List<String> exercises) async {
    await ensureLoaded();
    final index = _plans.indexWhere((p) => p.id == id);
    if (index == -1) throw ArgumentError('Plan not found');
    
    _plans[index] = CustomPlan(
      id: id,
      name: name.trim(),
      durationWeeks: durationWeeks,
      exercises: exercises,
    );
    await _persist();
  }

  Future<void> removePlan(String id) async {
    await ensureLoaded();
    _plans.removeWhere((p) => p.id == id);
    if (_activePlanId == id) {
      await setActivePlan(null);
    }
    await _persist();
  }

  Future<void> setActivePlan(String? id) async {
    await ensureLoaded();
    if (id != null && getPlan(id) == null) {
      throw ArgumentError('Plan not found');
    }
    _activePlanId = id;
    final p = await SharedPreferences.getInstance();
    if (id == null) {
      await p.remove(_activePlanKey);
    } else {
      await p.setString(_activePlanKey, id);
    }
  }

  Future<void> _persist() async {
    final p = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_plans.map((c) => c.toJson()).toList());
    await p.setString(_storageKey, encoded);
  }
}
