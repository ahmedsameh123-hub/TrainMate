import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

class UserProfileData {
  UserProfileData({
    this.age,
    this.sex,
    this.heightCm,
    this.weightKg,
    this.profileImageBase64,
  });

  final int? age;
  final String? sex;
  final double? heightCm;
  final double? weightKg;
  final String? profileImageBase64;

  bool get isComplete =>
      age != null && sex != null && heightCm != null && weightKg != null;
}

class UserPlanData {
  UserPlanData({
    this.category,
    this.durationWeeks,
    this.beforePhotoBase64,
    this.afterPhotoBase64,
    this.onboardingCompleted = false,
  });

  final String? category;
  final int? durationWeeks;
  final String? beforePhotoBase64;
  final String? afterPhotoBase64;
  final bool onboardingCompleted;

  bool get isComplete =>
      category != null &&
      category!.trim().isNotEmpty &&
      durationWeeks != null &&
      durationWeeks! >= 4 &&
      durationWeeks! <= 12 &&
      beforePhotoBase64 != null &&
      beforePhotoBase64!.trim().isNotEmpty &&
      onboardingCompleted;
}

class MeData {
  MeData({required this.email, required this.name, this.profile, this.plan});

  final String email;
  final String? name;
  final UserProfileData? profile;
  final UserPlanData? plan;

  bool get needsProfileStep => profile == null || !profile!.isComplete;
  bool get needsPlanStep => plan == null || !plan!.isComplete;
  bool get needsOnboarding => needsProfileStep || needsPlanStep;
}

class UserService {
  static const _meCacheKey = 'trainmate_me_cache_v1';

  static Future<void> clearCachedMe() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_meCacheKey);
  }

  Future<void> _saveCachedMe(MeData me) async {
    final p = await SharedPreferences.getInstance();
    final body = <String, dynamic>{
      'email': me.email,
      'name': me.name,
      'profile': me.profile == null
          ? null
          : {
              'age': me.profile!.age,
              'sex': me.profile!.sex,
              'height_cm': me.profile!.heightCm,
              'weight_kg': me.profile!.weightKg,
              'profile_image_base64': me.profile!.profileImageBase64,
            },
      'plan': me.plan == null
          ? null
          : {
              'category': me.plan!.category,
              'duration_weeks': me.plan!.durationWeeks,
              'before_photo_base64': me.plan!.beforePhotoBase64,
              'after_photo_base64': me.plan!.afterPhotoBase64,
              'onboarding_completed': me.plan!.onboardingCompleted,
            },
    };
    await p.setString(_meCacheKey, jsonEncode(body));
  }

  Future<MeData?> getCachedMe() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_meCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final profileMap = j['profile'] as Map<String, dynamic>?;
      final planMap = j['plan'] as Map<String, dynamic>?;
      return MeData(
        email: (j['email'] as String?) ?? '',
        name: j['name'] as String?,
        profile: profileMap == null
            ? null
            : UserProfileData(
                age: profileMap['age'] as int?,
                sex: profileMap['sex'] as String?,
                heightCm: (profileMap['height_cm'] as num?)?.toDouble(),
                weightKg: (profileMap['weight_kg'] as num?)?.toDouble(),
                profileImageBase64: profileMap['profile_image_base64'] as String?,
              ),
        plan: planMap == null
            ? null
            : UserPlanData(
                category: planMap['category'] as String?,
                durationWeeks: planMap['duration_weeks'] as int?,
                beforePhotoBase64: planMap['before_photo_base64'] as String?,
                afterPhotoBase64: planMap['after_photo_base64'] as String?,
                onboardingCompleted:
                    planMap['onboarding_completed'] as bool? ?? false,
              ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<MeData> getMe() async {
    final r = await ApiService.get('/api/users/me');
    if (r.statusCode != 200) {
      throw ApiException(r.statusCode, ApiService.parseErrorBody(r));
    }
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final u = j['user'] as Map<String, dynamic>;
    final p = j['profile'] as Map<String, dynamic>?;

    UserProfileData? prof;
    if (p != null) {
      prof = UserProfileData(
        age: p['age'] as int?,
        sex: p['sex'] as String?,
        heightCm: (p['height_cm'] as num?)?.toDouble(),
        weightKg: (p['weight_kg'] as num?)?.toDouble(),
        profileImageBase64: p['profile_image_base64'] as String?,
      );
    }
    final planMap = j['plan'] as Map<String, dynamic>?;
    UserPlanData? plan;
    if (planMap != null) {
      plan = UserPlanData(
        category: planMap['category'] as String?,
        durationWeeks: planMap['duration_weeks'] as int?,
        beforePhotoBase64: planMap['before_photo_base64'] as String?,
        afterPhotoBase64: planMap['after_photo_base64'] as String?,
        onboardingCompleted: planMap['onboarding_completed'] as bool? ?? false,
      );
    }
    final me = MeData(
      email: u['email'] as String,
      name: u['name'] as String?,
      profile: prof,
      plan: plan,
    );
    await _saveCachedMe(me);
    return me;
  }

  Future<UserProfileData> updateProfile({
    int? age,
    String? sex,
    double? heightCm,
    double? weightKg,
    String? profileImageBase64,
  }) async {
    final body = <String, dynamic>{};
    if (age != null) body['age'] = age;
    if (sex != null) body['sex'] = sex;
    if (heightCm != null) body['height_cm'] = heightCm;
    if (weightKg != null) body['weight_kg'] = weightKg;
    if (profileImageBase64 != null) body['profile_image_base64'] = profileImageBase64;

    final r = await ApiService.patch('/api/users/me/profile', body: body);
    if (r.statusCode != 200) {
      throw ApiException(r.statusCode, ApiService.parseErrorBody(r));
    }
    final p = jsonDecode(r.body) as Map<String, dynamic>;
    return UserProfileData(
      age: p['age'] as int?,
      sex: p['sex'] as String?,
      heightCm: (p['height_cm'] as num?)?.toDouble(),
      weightKg: (p['weight_kg'] as num?)?.toDouble(),
      profileImageBase64: p['profile_image_base64'] as String?,
    );
  }

  Future<UserPlanData> updatePlan({
    String? category,
    int? durationWeeks,
    String? beforePhotoBase64,
    String? afterPhotoBase64,
    bool? onboardingCompleted,
  }) async {
    final body = <String, dynamic>{};
    if (category != null) body['category'] = category;
    if (durationWeeks != null) body['duration_weeks'] = durationWeeks;
    if (beforePhotoBase64 != null) {
      body['before_photo_base64'] = beforePhotoBase64;
    }
    if (afterPhotoBase64 != null) body['after_photo_base64'] = afterPhotoBase64;
    if (onboardingCompleted != null) {
      body['onboarding_completed'] = onboardingCompleted;
    }

    final r = await ApiService.patch('/api/users/me/plan', body: body);
    if (r.statusCode != 200) {
      throw ApiException(r.statusCode, ApiService.parseErrorBody(r));
    }
    final p = jsonDecode(r.body) as Map<String, dynamic>;
    return UserPlanData(
      category: p['category'] as String?,
      durationWeeks: p['duration_weeks'] as int?,
      beforePhotoBase64: p['before_photo_base64'] as String?,
      afterPhotoBase64: p['after_photo_base64'] as String?,
      onboardingCompleted: p['onboarding_completed'] as bool? ?? false,
    );
  }

  Future<MeData> updateAccount({
    String? name,
    String? email,
    String? currentPassword,
    String? newPassword,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (email != null) body['email'] = email;
    if (currentPassword != null && currentPassword.isNotEmpty) {
      body['current_password'] = currentPassword;
    }
    if (newPassword != null && newPassword.isNotEmpty) {
      body['new_password'] = newPassword;
    }
    final r = await ApiService.patch('/api/users/me/account', body: body);
    if (r.statusCode != 200) {
      throw ApiException(r.statusCode, ApiService.parseErrorBody(r));
    }
    return getMe();
  }
}
