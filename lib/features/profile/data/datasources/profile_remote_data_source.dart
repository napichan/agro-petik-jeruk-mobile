import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../../auth/data/datasources/auth_service.dart';
import '../../domain/entities/profile_update.dart';
import '../../domain/entities/user_profile.dart';
import 'profile_local_data_source.dart';

/// Profil pengguna dari backend.
///
/// Mengambil dan memperbarui data profil, statistik, serta reset kata sandi
/// berbasis OTP email langsung melalui API backend.
class ProfileRemoteDataSource extends ProfileLocalDataSource {
  ProfileRemoteDataSource(super.authService);

  UserProfile? _last;

  @override
  Future<UserProfile> getProfile() async {
    final response = await ApiClient.instance.getJson('/api/user/me');
    return _mapResponse(response, fallback: _last);
  }

  @override
  Future<UserProfile> updateProfile(ProfileUpdate update) async {
    final response = await ApiClient.instance.patchJson(
      '/api/user/me',
      body: {
        'name': update.fullName.trim(),
        'email': update.email.trim().toLowerCase(),
        'phone': update.phone.trim(),
      },
    );

    // Tanggal lahir & foto belum disimpan backend; pertahankan nilai lokal.
    return _mapResponse(
      response,
      fallback: _last,
      birthDate: update.birthDate,
      photoBytes: update.photoBytes,
    );
  }

  @override
  Future<bool> requestPasswordReset(String email) async {
    await authService.requestForgotPasswordOtp(email: email);
    return true;
  }

  @override
  Future<bool> resetPassword(
    String email,
    String newPassword, {
    String otp = '',
  }) async {
    await authService.resetForgotPassword(
      email: email,
      otp: otp,
      newPassword: newPassword,
    );

    final current = _last;
    if (current != null) {
      _last = UserProfile(
        fullName: current.fullName,
        email: current.email,
        phone: current.phone,
        memberLabel: current.memberLabel,
        stats: current.stats,
        birthDate: current.birthDate,
        memberSince: current.memberSince,
        photoBytes: current.photoBytes,
        passwordUpdatedLabel: 'Diubah hari ini',
      );
    }
    return true;
  }

  UserProfile _mapResponse(
    Map<String, dynamic> response, {
    UserProfile? fallback,
    DateTime? birthDate,
    List<int>? photoBytes,
  }) {
    final user = response['user'];

    if (user is! Map<String, dynamic>) {
      throw ApiException('Respons profil tidak dikenali.');
    }

    final stats = response['stats'];
    final statMap = stats is Map<String, dynamic> ? stats : const <String, dynamic>{};

    final profile = UserProfile(
      fullName: (user['name'] as String? ?? '').trim(),
      email: (user['email'] as String? ?? '').trim(),
      phone: (user['phone'] as String? ?? '').trim(),
      memberLabel: 'Member',
      memberSince:
          DateTime.tryParse(user['created_at'] as String? ?? '') ??
          fallback?.memberSince,
      birthDate: birthDate ?? fallback?.birthDate,
      photoBytes: photoBytes != null
          ? Uint8List.fromList(photoBytes)
          : fallback?.photoBytes,
      passwordUpdatedLabel:
          fallback?.passwordUpdatedLabel ??
          'Verifikasi kode OTP via email terdaftar',
      stats: [
        ProfileStat(
          label: 'Tiket Aktif',
          value: '${_asInt(statMap['active_tickets'])}',
        ),
        ProfileStat(
          label: 'Kunjungan',
          value: '${_asInt(statMap['total_visits'])}',
        ),
        ProfileStat(
          label: 'Total Belanja',
          value: _rupiah(_asInt(statMap['total_spent'])),
          isHighlighted: true,
        ),
      ],
    );

    // Selaraskan sesi agar sapaan di beranda ikut memakai nama terbaru.
    authService.currentUser = Account(
      id: '${user['id'] ?? authService.currentUser?.id ?? ''}',
      fullName: profile.fullName,
      email: profile.email,
      phone: profile.phone,
      createdAt: profile.memberSince ?? authService.currentUser?.createdAt ?? DateTime.now(),
    );

    _last = profile;
    return profile;
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse('${value ?? ''}'.split('.').first) ?? 0;
  }

  static String _rupiah(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final sisa = s.length - i - 1;
      if (sisa > 0 && sisa % 3 == 0) buf.write('.');
    }
    return 'Rp $buf';
  }
}
