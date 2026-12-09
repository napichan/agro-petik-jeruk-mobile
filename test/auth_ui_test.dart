import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/legal_document_page.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/otp_verification_page.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/register_page.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/splash_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import 'test_font_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('SplashScreen menampilkan tombol daftar dan tombol login', (
    tester,
  ) async {
    ignoreTestFontOverflow();
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pump();

    expect(find.text('Mulai Petualangan'), findsOneWidget);
    expect(find.text('Sudah Punya Akun? Masuk'), findsOneWidget);
  });

  testWidgets(
    'LoginPage menolak login & tombol Google jika Syarat & Ketentuan belum dicentang',
    (tester) async {
      ignoreTestFontOverflow();
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();

      await tester.ensureVisible(find.text('Masuk dengan Google'));
      await tester.tap(find.text('Masuk dengan Google'));
      await tester.pump();

      expect(
        find.text('Wajib dicentang sebelum masuk atau daftar.'),
        findsOneWidget,
      );
      expect(
        find.text('Centang persetujuan Syarat & Ketentuan terlebih dahulu'),
        findsOneWidget,
      );

      // Centang checkbox -> pesan error inline hilang
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      expect(
        find.text('Wajib dicentang sebelum masuk atau daftar.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'RegisterPage menampilkan checkbox Syarat & Ketentuan dan tombol Google',
    (tester) async {
      ignoreTestFontOverflow();
      await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
      await tester.pump();

      expect(find.text('Daftar Akun'), findsOneWidget);
      expect(find.text('Daftar dengan Google'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);
    },
  );

  testWidgets(
    'LegalDocumentPage menampilkan dokumen lengkap dan mengembalikan true saat disetujui',
    (tester) async {
      ignoreTestFontOverflow();
      bool? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          const LegalDocumentPage(type: LegalDocumentType.terms),
                    ),
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('Syarat & Ketentuan'), findsOneWidget);
      expect(find.text('1. Pendaftaran & Akun Pengguna'), findsOneWidget);

      await tester.tap(find.text('Saya Mengerti & Setujui'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
    },
  );

  testWidgets(
    'OtpVerificationPage menampilkan 6 kotak OTP, timer kirim ulang, dan tombol ganti email',
    (tester) async {
      ignoreTestFontOverflow();
      await tester.pumpWidget(
        const MaterialApp(
          home: OtpVerificationPage(
            email: 'tester@example.com',
            initialCooldownSeconds: 45,
            expiresInSeconds: 300,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(TextField), findsNWidgets(6));
      expect(find.textContaining('Kirim ulang (00:45)'), findsOneWidget);
      expect(find.text('Salah email? Ganti email'), findsOneWidget);

      // Tombol verifikasi nonaktif sebelum 6 digit terisi
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    },
  );
}
