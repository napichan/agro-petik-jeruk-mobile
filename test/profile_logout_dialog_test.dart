import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:flutter_agrowisatajeruk/core/di/dependencies.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/features/profile/data/datasources/profile_local_data_source.dart';
import 'package:flutter_agrowisatajeruk/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:flutter_agrowisatajeruk/features/profile/presentation/pages/profile_page.dart';

import 'test_font_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    AppDependencies.instance.overrideProfileRepositoryForTest(
      ProfileRepositoryImpl(ProfileLocalDataSource(AuthService.instance)),
    );
  });

  testWidgets('ProfilePage menampilkan dialog konfirmasi saat klik Keluar Akun', (
    tester,
  ) async {
    ignoreTestFontOverflow();

    await tester.pumpWidget(
      MaterialApp(
        home: const ProfilePage(),
        routes: {
          '/login': (_) => const Scaffold(body: Text('HalamanLogin')),
        },
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final logoutFinder = find.text('Keluar Akun');
    await tester.ensureVisible(logoutFinder);
    await tester.tap(logoutFinder);
    await tester.pumpAndSettle();

    expect(find.text('Keluar Akun?'), findsOneWidget);
    expect(find.text('Apakah Anda yakin ingin keluar dari akun ini?'), findsOneWidget);

    // Pilih Batal -> tetap di ProfilePage
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar Akun?'), findsNothing);
    expect(find.text('HalamanLogin'), findsNothing);

    // Ketuk lagi dan pilih Ya, Keluar -> pindah ke /login
    await tester.ensureVisible(logoutFinder);
    await tester.tap(logoutFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('HalamanLogin'), findsOneWidget);
  });
}
