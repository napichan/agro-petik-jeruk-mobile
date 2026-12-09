import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:flutter_agrowisatajeruk/features/auth/presentation/pages/login_page.dart';

import 'test_font_helpers.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AuthService forgot-password local validation', () {
    test('requestForgotPasswordOtp menolak email tidak valid', () async {
      await expectLater(
        AuthService.instance.requestForgotPasswordOtp(email: 'invalid-email'),
        throwsA(isA<ApiException>()),
      );
    });

    test('resetForgotPassword menolak OTP bukan 6 digit dan sandi lemah', () async {
      await expectLater(
        AuthService.instance.resetForgotPassword(
          email: 'user@example.com',
          otp: '123',
          newPassword: 'Password123',
        ),
        throwsA(isA<ApiException>()),
      );

      await expectLater(
        AuthService.instance.resetForgotPassword(
          email: 'user@example.com',
          otp: '123456',
          newPassword: 'passwordtanpaangka',
        ),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('LoginPage & ForgotPasswordPage UI', () {
    testWidgets('LoginPage memiliki link Lupa kata sandi? yang membuka ForgotPasswordPage', (
      tester,
    ) async {
      ignoreTestFontOverflow();

      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).first,
        'pengguna@example.com',
      );
      await tester.tap(find.text('Lupa kata sandi?'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(find.text('Reset Kata Sandi via Email'), findsOneWidget);
      expect(find.text('pengguna@example.com'), findsOneWidget);
    });

    testWidgets('ForgotPasswordPage memvalidasi email sebelum mengirim OTP', (
      tester,
    ) async {
      ignoreTestFontOverflow();

      await tester.pumpWidget(const MaterialApp(home: ForgotPasswordPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kirim Kode OTP'));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi'), findsOneWidget);
    });
  });
}
