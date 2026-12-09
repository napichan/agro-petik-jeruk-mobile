import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agrowisatajeruk/features/notification/data/datasources/notification_local_data_source.dart';
import 'package:flutter_agrowisatajeruk/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/usecases/get_notifications.dart';
import 'package:flutter_agrowisatajeruk/features/notification/domain/usecases/mark_all_notifications_read.dart';
import 'package:flutter_agrowisatajeruk/features/notification/presentation/pages/notifikasi_page.dart';
import 'package:flutter_agrowisatajeruk/features/notification/presentation/viewmodels/notification_view_model.dart';
import 'package:google_fonts/google_fonts.dart';

import 'test_font_helpers.dart';

NotificationViewModel _createTestViewModel() {
  final repository = NotificationRepositoryImpl(NotificationLocalDataSource());
  return NotificationViewModel(
    GetNotifications(repository),
    MarkAllNotificationsRead(repository),
    repository: repository,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('NotificationViewModel', () {
    test('load, markAsRead, markAllAsRead, deleteNotification, deleteAll bekerja', () async {
      final vm = _createTestViewModel();
      await vm.load();

      expect(vm.notifications, hasLength(4));
      expect(vm.unreadCount, 2);

      await vm.markAsRead('n1');
      expect(vm.unreadCount, 1);

      await vm.markAllAsRead();
      expect(vm.unreadCount, 0);

      final removed = await vm.deleteNotification('n1');
      expect(removed, isTrue);
      expect(vm.notifications, hasLength(3));

      final cleared = await vm.deleteAll();
      expect(cleared, isTrue);
      expect(vm.notifications, isEmpty);
    });
  });

  group('NotifikasiPage UI', () {
    testWidgets('menampilkan daftar, tombol hapus per item, tandai dibaca, dan hapus semua', (
      tester,
    ) async {
      ignoreTestFontOverflow();
      final vm = _createTestViewModel();

      await tester.pumpWidget(MaterialApp(home: NotifikasiPage(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('2 Baru'), findsOneWidget);
      expect(find.text('E-Tiket Siap Digunakan!'), findsOneWidget);

      // Hapus satu notifikasi lewat tombol ikon tempat sampah
      await tester.tap(find.byKey(const ValueKey('delete-notif-n1')));
      await tester.pumpAndSettle();

      expect(find.text('E-Tiket Siap Digunakan!'), findsNothing);
      expect(find.text('1 Baru'), findsOneWidget);

      // Tandai semua dibaca
      await tester.tap(find.byKey(const ValueKey('notifikasi-tandai-dibaca')));
      await tester.pumpAndSettle();

      expect(find.text('0 Baru'), findsOneWidget);

      // Hapus semua lewat dialog konfirmasi
      await tester.tap(find.byKey(const ValueKey('notifikasi-hapus-semua')));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Semua Notifikasi?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Hapus Semua'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Notifikasi'), findsOneWidget);
    });
  });
}
