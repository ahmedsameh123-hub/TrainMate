import 'package:flutter/material.dart';

import '../../core/exercise_data.dart';
import '../../l10n/app_text.dart';
import '../../services/custom_plan_service.dart';

class CreateCustomPlanScreen extends StatefulWidget {
  const CreateCustomPlanScreen({super.key});

  @override
  State<CreateCustomPlanScreen> createState() => _CreateCustomPlanScreenState();
}

class _CreateCustomPlanScreenState extends State<CreateCustomPlanScreen> {
  final _nameController = TextEditingController();
  int _durationWeeks = 4;
  final List<String> _selectedExercises = [];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a plan name.');
      return;
    }
    if (_selectedExercises.isEmpty) {
      setState(() => _error = 'Please select at least one exercise.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await CustomPlanService.instance.addPlan(name, _durationWeeks, _selectedExercises);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleExercise(String ex) {
    setState(() {
      if (_selectedExercises.contains(ex)) {
        _selectedExercises.remove(ex);
      } else {
        _selectedExercises.add(ex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppText.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(t.tr('settings.createNewPlan') ?? 'Create Custom Plan')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: t.tr('settings.planName') ?? 'Plan Name',
                  ),
                ),
                const SizedBox(height: 16),
                Text('${t.tr('settings.duration') ?? 'Duration'}: $_durationWeeks ${t.tr('common.weeks') ?? 'weeks'}'),
                Slider(
                  value: _durationWeeks.toDouble(),
                  min: 4,
                  max: 12,
                  divisions: 8,
                  onChanged: (v) => setState(() => _durationWeeks = v.round()),
                ),
                const SizedBox(height: 16),
                Text(
                  t.tr('settings.selectExercises') ?? 'Select Exercises',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ExerciseData.allExercises.map((ex) {
                    final selected = _selectedExercises.contains(ex);
                    return FilterChip(
                      label: Text(ex),
                      selected: selected,
                      onSelected: (_) => _toggleExercise(ex),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
              child: Text(_saving ? t.tr('common.saving') ?? 'Saving...' : t.tr('common.save') ?? 'Save Plan'),
            ),
          ),
        ],
      ),
    );
  }
}
