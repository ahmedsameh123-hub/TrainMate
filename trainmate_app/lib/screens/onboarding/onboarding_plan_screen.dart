import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_text.dart';
import '../../services/api_service.dart';
import '../../services/category_service.dart';
import '../../services/user_service.dart';
import '../../widgets/category_picker.dart';

class OnboardingPlanScreen extends StatefulWidget {
  const OnboardingPlanScreen({super.key});

  @override
  State<OnboardingPlanScreen> createState() => _OnboardingPlanScreenState();
}

class _OnboardingPlanScreenState extends State<OnboardingPlanScreen> {
  final _user = UserService();
  final _picker = ImagePicker();
  String _category = CategoryService.builtInCategories.first;
  int _durationWeeks = 8;
  String? _beforePhotoBase64;
  bool _loading = false;
  bool _bootLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    CategoryService.instance.ensureLoaded();
    _primeCachedPlan();
    _loadCurrent();
  }

  void _applyPlan(MeData me) {
    final plan = me.plan;
    final category = plan?.category;
    if (category != null && category.trim().isNotEmpty) {
      _category = category;
    }
    final durationWeeks = plan?.durationWeeks;
    if (durationWeeks != null) {
      _durationWeeks = durationWeeks;
    }
    _beforePhotoBase64 = plan?.beforePhotoBase64;
  }

  Future<void> _primeCachedPlan() async {
    final cached = await _user.getCachedMe();
    if (!mounted || cached == null) return;
    setState(() {
      _applyPlan(cached);
      _bootLoading = false;
    });
  }

  Future<void> _loadCurrent() async {
    try {
      final me = await _user.getMe().timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _applyPlan(me);
        _bootLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _bootLoading = false);
    }
  }

  Future<void> _pickPhoto() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 75,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() => _beforePhotoBase64 = base64Encode(bytes));
  }

  Future<void> _complete() async {
    if (_beforePhotoBase64 == null || _beforePhotoBase64!.isEmpty) {
      final t = AppText.of(context);
      setState(() => _error = t.tr('onboarding.needPhoto'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _user.updatePlan(
        category: _category,
        durationWeeks: _durationWeeks,
        beforePhotoBase64: _beforePhotoBase64,
        onboardingCompleted: true,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false);
    } on ApiException catch (e) {
      setState(() => _error = e.toString());
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppText.of(context);
    Uint8List? preview;
    if (_beforePhotoBase64 != null && _beforePhotoBase64!.isNotEmpty) {
      preview = base64Decode(_beforePhotoBase64!);
    }
    if (_bootLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.tr('onboarding.step2Title'))),
        body: Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.tr('onboarding.step2Title'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            t.tr('onboarding.step2Desc'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CategoryPicker(
                    value: _category,
                    onChanged: (v) => setState(() => _category = v),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${t.tr('settings.duration')}: $_durationWeeks ${t.tr('common.weeks')} (${(_durationWeeks / 4).toStringAsFixed(1)} ${t.tr('common.months')})',
                  ),
                  Slider(
                    value: _durationWeeks.toDouble(),
                    min: 4,
                    max: 12,
                    divisions: 8,
                    label: '$_durationWeeks ${t.tr('common.weeks')}',
                    onChanged: (v) =>
                        setState(() => _durationWeeks = v.round()),
                  ),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _pickPhoto,
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: Text(
                      preview == null
                          ? t.tr('onboarding.captureBefore')
                          : t.tr('onboarding.retake'),
                    ),
                  ),
                  if (preview != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        preview,
                        height: 170,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _complete,
            icon: const Icon(Icons.check_circle_rounded),
            label: Text(
              _loading
                  ? t.tr('common.saving')
                  : t.tr('onboarding.completeSetup'),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ],
      ),
    );
  }
}
