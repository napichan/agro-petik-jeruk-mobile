import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';

void main() {
  setUp(() {
    AuthService.instance.reset();
  });

  // Register sekarang memanggil backend, jadi pengujian fokus pada validasi
  // lokal yang tidak memerlukan jaringan.
  group('AuthService.register (validasi lokal)', () {
    test('menolak password kurang dari 8 karakter', () async {
      final result = await AuthService.instance.register(
        fullName: 'Andi Wijaya',
        email: 'andi@example.com',
        phone: '081122334455',
        password: 'pendek',
      );

      expect(result, isA<RegisterFailure>());
      expect((result as RegisterFailure).message, contains('minimal 8'));
    });

    test('menolak nama terlalu pendek', () async {
      final result = await AuthService.instance.register(
        fullName: 'A',
        email: 'andi@example.com',
        phone: '081122334455',
        password: 'rahasia123',
      );

      expect(result, isA<RegisterFailure>());
      expect((result as RegisterFailure).message, contains('Nama lengkap'));
    });

    test('menolak No.Hp tidak valid', () async {
      final result = await AuthService.instance.register(
        fullName: 'Andi Wijaya',
        email: 'andi@example.com',
        phone: '123',
        password: 'rahasia123',
      );

      expect(result, isA<RegisterFailure>());
      expect((result as RegisterFailure).message, contains('No.Hp'));
    });

    test('menolak format email tidak valid', () async {
      final result = await AuthService.instance.register(
        fullName: 'Andi Wijaya',
        email: 'andi.example.com',
        phone: '081122334455',
        password: 'rahasia123',
      );

      expect(result, isA<RegisterFailure>());
      expect((result as RegisterFailure).message, contains('email'));
    });
  });
}
