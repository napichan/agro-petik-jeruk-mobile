import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/features/home/domain/entities/home_content.dart';
import 'package:flutter_agrowisatajeruk/features/home/domain/repositories/home_repository.dart';
import 'package:flutter_agrowisatajeruk/features/home/domain/usecases/get_home_content.dart';
import 'package:flutter_agrowisatajeruk/features/home/presentation/viewmodels/home_view_model.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/entities/app_notification.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/repositories/notification_repository.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/usecases/get_notifications.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/usecases/mark_all_notifications_read.dart';
import 'package:flutter_agrowisatajeruk/features/notification/presentation/pages/notifikasi_page.dart';
import 'package:flutter_agrowisatajeruk/features/notification/presentation/viewmodels/notification_view_model.dart';
import 'package:flutter_agrowisatajeruk/features/tickets/presentation/pages/riwayat_page.dart';
import 'package:flutter_agrowisatajeruk/features/tickets/presentation/pages/tiket_saya_page.dart';

import 'test_font_helpers.dart';

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository(this._handler);

  final Future<HomeContent> Function() _handler;

  @override
  Future<HomeContent> getHomeContent() => _handler();
}

class _FlakyNotificationRepository implements NotificationRepository {
  int attempts = 0;

  @override
  Future<List<AppNotification>> getNotifications() async {
    attempts += 1;
    if (attempts == 1) {
      throw ApiException('Tidak ada koneksi internet. Periksa jaringan lalu muat ulang.');
    }
    return const [
      AppNotification(
        id: 'n-retry',
        type: NotificationType.ticket,
        title: 'Koneksi Pulih',
        description: 'Data berhasil dimuat ulang.',
        timeLabel: 'Baru saja',
        isRead: false,
      ),
    ];
  }

  @override
  Future<void> markAsRead(String id) async {}

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> deleteNotification(String id) async {}

  @override
  Future<void> deleteAll() async {}
}

class _OfflineHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    throw const SocketException('Tidak ada koneksi internet');
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    AuthService.instance.currentUser = null;
    await ApiClient.instance.clearToken();
  });

  group('HomeViewModel offline validation', () {
    test('menandai isOffline = true saat fallback offline dan pulih saat load ulang', () async {
      var offline = true;
      final repo = _FakeHomeRepository(() async {
        return HomeContent(
          userFirstName: 'Pengunjung',
          activities: const [],
          isOffline: offline,
        );
      });
      final vm = HomeViewModel(GetHomeContent(repo));

      await vm.load();
      expect(vm.content?.isOffline, isTrue);

      offline = false;
      await vm.load();
      expect(vm.content?.isOffline, isFalse);
    });
  });

  group('NotifikasiPage Muat Ulang', () {
    testWidgets('menampilkan tombol Muat Ulang saat gagal lalu berhasil saat diketuk', (
      tester,
    ) async {
      ignoreTestFontOverflow();
      final repo = _FlakyNotificationRepository();
      final vm = NotificationViewModel(
        GetNotifications(repo),
        MarkAllNotificationsRead(repo),
        repository: repo,
      );

      await tester.pumpWidget(MaterialApp(home: NotifikasiPage(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat notifikasi.'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
      expect(repo.attempts, 1);

      await tester.tap(find.text('Muat Ulang'));
      await tester.pumpAndSettle();

      expect(repo.attempts, 2);
      expect(find.text('Koneksi Pulih'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsNothing);
    });
  });

  group('TiketPage & RiwayatPage validasi offline vs 401', () {
    testWidgets('TiketPage menampilkan Masuk saat belum login', (tester) async {
      ignoreTestFontOverflow();
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        await ApiClient.instance.ensureInitialized();
        await ApiClient.instance.clearToken();
      });
      AuthService.instance.currentUser = null;

      await tester.pumpWidget(const MaterialApp(home: TiketPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Masuk'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text('Muat Ulang'), findsNothing);
    });

    testWidgets('TiketPage menampilkan Muat Ulang dan ikon offline saat jaringan gagal', (
      tester,
    ) async {
      ignoreTestFontOverflow();
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({'auth_token': 'dummy-token'});
        await ApiClient.instance.ensureInitialized();
        await ApiClient.instance.saveToken('dummy-token');
      });
      AuthService.instance.currentUser = Account(
        id: '1',
        fullName: 'Penguji',
        email: 'penguji@example.com',
        phone: '08123456789',
        createdAt: DateTime(2026, 1, 1),
      );

      final previousOverrides = HttpOverrides.current;
      HttpOverrides.global = _OfflineHttpOverrides();
      try {
        await tester.pumpWidget(const MaterialApp(home: TiketPage()));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      } finally {
        HttpOverrides.global = previousOverrides;
      }

      expect(find.text('Muat Ulang'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(find.text('Masuk'), findsNothing);
    });

    testWidgets('RiwayatPage menampilkan Muat Ulang dan ikon offline saat jaringan gagal', (
      tester,
    ) async {
      ignoreTestFontOverflow();
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({'auth_token': 'dummy-token'});
        await ApiClient.instance.ensureInitialized();
        await ApiClient.instance.saveToken('dummy-token');
      });
      AuthService.instance.currentUser = Account(
        id: '1',
        fullName: 'Penguji',
        email: 'penguji@example.com',
        phone: '08123456789',
        createdAt: DateTime(2026, 1, 1),
      );

      final previousOverrides = HttpOverrides.current;
      HttpOverrides.global = _OfflineHttpOverrides();
      try {
        await tester.pumpWidget(const MaterialApp(home: RiwayatPage()));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      } finally {
        HttpOverrides.global = previousOverrides;
      }

      expect(find.text('Muat Ulang'), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(find.text('Masuk'), findsNothing);
    });
  });
}
