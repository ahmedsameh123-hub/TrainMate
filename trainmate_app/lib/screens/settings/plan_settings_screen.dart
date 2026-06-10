import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_text.dart';
import '../../services/api_service.dart';
import '../../services/category_service.dart';
import '../../services/user_service.dart';
import '../../widgets/category_picker.dart';
import '../progress/body_progress_screen.dart';

class PlanSettingsScreen extends StatefulWidget {
  const PlanSettingsScreen({super.key});

  @override
  State<PlanSettingsScreen> createState() => _PlanSettingsScreenState();
}

class _PlanSettingsScreenState extends State<PlanSettingsScreen> {
  final _user = UserService();
  final _picker = ImagePicker();
  String _category = CategoryService.builtInCategories.first;
  int _duration = 8;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _beforePhoto;
  String? _afterPhoto;

  @override
  void initState() {
    super.initState();
    CategoryService.instance.ensureLoaded();
    _primeCachedPlan();
    _load();
  }

  void _applyPlan(MeData me) {
    if (me.plan?.category != null && me.plan!.category!.trim().isNotEmpty) {
      _category = me.plan!.category!;
    }
    if (me.plan?.durationWeeks != null) _duration = me.plan!.durationWeeks!;
    _beforePhoto = me.plan?.beforePhotoBase64;
    _afterPhoto = me.plan?.afterPhotoBase64;
  }

  Future<void> _primeCachedPlan() async {
    final cached = await _user.getCachedMe();
    if (!mounted || cached == null) return;
    setState(() {
      _applyPlan(cached);
      _loading = false;
    });
  }

  Future<void> _load() async {
    try {
      final me = await _user.getMe().timeout(const Duration(seconds: 8));
      if (!mounted) return;
      setState(() {
        _applyPlan(me);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _user.updatePlan(
        category: _category,
        durationWeeks: _duration,
        beforePhotoBase64: _beforePhoto,
        afterPhotoBase64: _afterPhoto,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppText.of(context).tr('settings.planUpdated'))));
    } on ApiException catch (e) {
      setState(() => _error = e.toString());
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPhoto({required bool after}) async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (after) {
        _afterPhoto = base64Encode(bytes);
      } else {
        _beforePhoto = base64Encode(bytes);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final theme = Theme.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(t.tr('settings.planSettings'))),
        body: Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(t.tr('settings.planSettings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CategoryPicker(
            value: _category,
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 12),
          Text('${t.tr('settings.duration')}: $_duration'),
          Slider(
            value: _duration.toDouble(),
            min: 4,
            max: 12,
            divisions: 8,
            onChanged: (v) => setState(() => _duration = v.round()),
          ),
          OutlinedButton.icon(
            onPressed: () => _pickPhoto(after: false),
            icon: const Icon(Icons.photo_camera_back_outlined),
            label: Text(_beforePhoto == null ? t.tr('settings.uploadBeforePhoto') : t.tr('settings.changeBeforePhoto')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _pickPhoto(after: true),
            icon: const Icon(Icons.photo_camera_front_outlined),
            label: Text(_afterPhoto == null ? t.tr('settings.uploadAfterPhoto') : t.tr('settings.changeAfterPhoto')),
          ),
          if (_beforePhoto != null && _afterPhoto != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BodyProgressScreen(
                      category: _category,
                      beforePhotoBase64: _beforePhoto,
                      afterPhotoBase64: _afterPhoto,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.analytics_outlined),
              label: Text(t.tr('progress.analyze')),
            ),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? t.tr('common.saving') : t.tr('settings.savePlan')),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ],
      ),
    );
  }
}
