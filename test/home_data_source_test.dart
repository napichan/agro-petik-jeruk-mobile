import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_data_source.dart';
import 'package:flutter_agrowisatajeruk/features/auth/domain/entities/account.dart';
import 'package:flutter_agrowisatajeruk/features/auth/domain/entities/register_result.dart';
import 'package:flutter_agrowisatajeruk/features/booking/domain/entities/booking.dart';
import 'package:flutter_agrowisatajeruk/features/home/data/datasources/home_local_data_source.dart';
import 'package:flutter_agrowisatajeruk/features/home/data/repositories/home_repository_impl.dart';
import 'package:flutter_agrowisatajeruk/features/home/domain/usecases/get_home_content.dart';
import 'package:flutter_agrowisatajeruk/features/home/presentation/viewmodels/home_view_model.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource(this.user);

  final Account? user;

  @override
  Account? get currentUser => user;

  @override
  void logout() {}

  @override
  Future<RegisterResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async =>
      const RegisterFailure('unused');

  @override
  Future<RegisterResult> resendRegisterOtp({required String email}) async =>
      const RegisterFailure('unused');

  @override
  Future<RegisterResult> verifyRegisterOtp({
    required String email,
    required String otp,
  }) async =>
      const RegisterFailure('unused');
}

void main() {
  group('HomeLocalDataSource', () {
    test('memakai fallback Sobat Jeruk jika user belum login', () async {
      final dataSource = HomeLocalDataSource(_FakeAuthDataSource(null));
      final content = await dataSource.getHomeContent();

      expect(content.userFirstName, 'Sobat Jeruk');
      expect(content.activities, hasLength(4));
      expect(content.activities.last.harga, 200000);
    });

    test('memakai nama depan user jika sudah login', () async {
      final account = Account(
        id: '1',
        fullName: 'Dwiki Ilman Nafian',
        email: 'dwiki@example.com',
        phone: '081234567890',
        createdAt: DateTime(2026, 12, 1),
      );
      final dataSource = HomeLocalDataSource(_FakeAuthDataSource(account));
      final content = await dataSource.getHomeContent();

      expect(content.userFirstName, 'Dwiki');
    });

    test('memetakan paket backend ke aktivitas dengan unit & rute benar', () {
      const petik = PackageOption(
        id: 1,
        name: 'Petik Jeruk Langsung',
        description: 'Makan sepuasnya',
        price: 25000,
      );
      const wawancara = PackageOption(
        id: 4,
        name: 'Wawancara Petani',
        description: 'Tanya jawab petani',
        price: 60000,
      );
      const penelitian = PackageOption(
        id: 5,
        name: 'Penelitian Lapangan',
        description: 'Riset kebun',
        price: 250000,
      );

      final mappedPetik = HomeLocalDataSource.mapPackageToActivity(petik);
      final mappedWawancara =
          HomeLocalDataSource.mapPackageToActivity(wawancara);
      final mappedPenelitian =
          HomeLocalDataSource.mapPackageToActivity(penelitian);

      expect(mappedPetik.packageId, 1);
      expect(mappedPetik.harga, 25000);
      expect(mappedPetik.unitLabel, '/orang');
      expect(mappedPetik.detailRoute, '/petik-jeruk');

      expect(mappedWawancara.unitLabel, '/sesi');
      expect(mappedWawancara.detailRoute, '/wawancara');

      expect(mappedPenelitian.unitLabel, '/paket');
      expect(mappedPenelitian.detailRoute, '/penelitian');
    });
  });

  group('HomeViewModel', () {
    test('memuat konten beranda dari repository', () async {
      final viewModel = HomeViewModel(
        GetHomeContent(
          HomeRepositoryImpl(HomeLocalDataSource(_FakeAuthDataSource(null))),
        ),
      );

      await viewModel.load();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);
      expect(viewModel.content?.userFirstName, 'Sobat Jeruk');
      expect(viewModel.content?.activities.length, 4);
    });
  });
}
