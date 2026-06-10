import 'package:flutter/material.dart';

import '../../l10n/app_text.dart';
import '../../services/custom_plan_service.dart';
import '../../services/user_service.dart';
import 'create_custom_plan_screen.dart';
import 'plan_settings_screen.dart';

class CustomPlansListScreen extends StatefulWidget {
  const CustomPlansListScreen({super.key});

  @override
  State<CustomPlansListScreen> createState() => _CustomPlansListScreenState();
}

class _CustomPlansListScreenState extends State<CustomPlansListScreen> {
  final _planService = CustomPlanService.instance;
  final _userService = UserService();
  bool _loading = true;
  String? _userBackendCategory;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _planService.ensureLoaded();
    try {
      final me = await _userService.getMe();
      if (mounted) {
        setState(() {
          _userBackendCategory = me.plan?.category;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _setActive(String? planId) async {
    await _planService.setActivePlan(planId);
    
    // Update backend category if it's a custom plan.
    // If planId is null, we don't update backend here, the user can do it from Body Progress / Plan Settings.
    if (planId != null) {
      final plan = _planService.getPlan(planId);
      if (plan != null) {
        try {
          await _userService.updatePlan(category: plan.name, durationWeeks: plan.durationWeeks);
          _userBackendCategory = plan.name;
        } catch (_) {}
      }
    }

    setState(() {});
  }

  Future<void> _deletePlan(String planId) async {
    final t = AppText.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.tr('category.deleteTitle') ?? 'Delete Plan'),
        content: Text('Are you sure you want to delete this plan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.tr('common.cancel') ?? 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t.tr('common.delete') ?? 'Delete')),
        ],
      ),
    );
    if (ok != true) return;

    await _planService.removePlan(planId);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppText.of(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.tr('settings.planSettings') ?? 'My Plans')),
        body: Center(child: CircularProgressIndicator(color: theme.colorScheme.primary)),
      );
    }

    final activeId = _planService.activePlanId;
    final plans = _planService.plans;

    return Scaffold(
      appBar: AppBar(title: Text(t.tr('settings.planSettings') ?? 'My Plans')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: activeId == null ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
            child: ListTile(
              leading: Icon(Icons.star, color: activeId == null ? theme.colorScheme.primary : null),
              title: Text(t.isArabic ? 'الخطة الأساسية (تلقائية)' : 'Basic Plan (Built-in Categories)'),
              subtitle: Text(_userBackendCategory != null && activeId == null ? _userBackendCategory! : (t.isArabic ? 'لا توجد خطة أساسية نشطة' : 'No basic plan active')),
              trailing: activeId == null ? Icon(Icons.check_circle, color: theme.colorScheme.primary) : null,
              onTap: () => _setActive(null),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.photo_camera_front_outlined),
              title: Text(t.isArabic ? 'صور التقدم الجسدي' : 'Body Progress & Photos'),
              subtitle: Text(t.isArabic ? 'تابع تغيرات جسمك بمرور الوقت' : 'Track your body transformation over time'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlanSettingsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Custom Plans', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (plans.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'You have no custom plans yet.',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          for (final plan in plans)
            Card(
              color: activeId == plan.id ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
              child: ListTile(
                title: Text(plan.name),
                subtitle: Text('${plan.durationWeeks} weeks • ${plan.exercises.length} exercises'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activeId == plan.id)
                      Icon(Icons.check_circle, color: theme.colorScheme.primary),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deletePlan(plan.id),
                    ),
                  ],
                ),
                onTap: () => _setActive(plan.id),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateCustomPlanScreen()),
          );
          if (created == true) {
            setState(() {});
          }
        },
        icon: const Icon(Icons.add),
        label: Text('Create Plan'),
      ),
    );
  }
}
