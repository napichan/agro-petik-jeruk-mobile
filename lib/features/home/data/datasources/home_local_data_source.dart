import '../../../auth/data/datasources/auth_data_source.dart';
import '../../../booking/data/datasources/booking_service.dart';
import '../../../booking/domain/entities/booking.dart';
import '../../domain/entities/home_content.dart';
import '../../domain/entities/popular_activity.dart';

abstract class HomeDataSource {
  Future<HomeContent> getHomeContent();
}

/// Sumber data beranda lokal (dipakai sebagai fallback offline dan pengujian).
class HomeLocalDataSource implements HomeDataSource {
  const HomeLocalDataSource(this._authDataSource);

  final AuthDataSource _authDataSource;

  static const String _fallbackFirstName = 'Sobat Jeruk';

  static const List<PopularActivity> _activities = [
    PopularActivity(
      packageId: 1,
      nama: 'Petik Jeruk Langsung',
      rating: '4.7',
      deskripsi:
          'Bebas petik & makan sepuasnya langsung di Kebun keprok lereng sejuk Solorejo.',
      harga: 20000,
      image: 'assets/images/kebun_jeruk_solorejo.png',
      chipLabel: 'Makan Sepuasnya',
      unitLabel: '/orang',
      detailRoute: '/petik-jeruk',
    ),
    PopularActivity(
      packageId: 2,
      nama: 'Edukasi Wisata',
      rating: '4.8',
      deskripsi:
          'Belajar budidaya jeruk langsung dari petani berpengalaman, pulang 1 bibit.',
      harga: 35000,
      image: 'assets/images/edukasi.png',
      chipLabel: 'Bawa Bibit',
      unitLabel: '/orang',
      detailRoute: '/edukasi',
    ),
    PopularActivity(
      packageId: 4,
      nama: 'Wawancara Petani',
      rating: '4.8',
      deskripsi:
          'Wawancara dan tanya jawab langsung dengan petani, lengkap dengan data budidaya serta sejarah kebun.',
      harga: 50000,
      image: 'assets/images/wawancara.png',
      chipLabel: 'Tanya Petani',
      unitLabel: '/sesi',
      detailRoute: '/wawancara',
    ),
    PopularActivity(
      packageId: 5,
      nama: 'Penelitian Lapangan',
      rating: '4.9',
      deskripsi:
          'Pengambilan sampel dan observasi kebun untuk kebutuhan riset, didampingi teknisi kebun.',
      harga: 200000,
      image: 'assets/images/penelitian.png',
      chipLabel: 'Riset Lapangan',
      unitLabel: '/paket',
      detailRoute: '/penelitian',
    ),
  ];

  String resolveFirstName() {
    final first = _authDataSource.currentUser?.firstName.trim() ?? '';
    return first.isNotEmpty ? first : _fallbackFirstName;
  }

  /// Memetakan paket resmi dari backend ke kartu aktivitas di Beranda.
  static PopularActivity mapPackageToActivity(PackageOption pkg) {
    final lower = pkg.name.toLowerCase();

    if (lower.contains('petik')) {
      return PopularActivity(
        packageId: pkg.id,
        nama: pkg.name,
        rating: '4.7',
        deskripsi: pkg.description.isNotEmpty
            ? pkg.description
            : 'Bebas petik & makan sepuasnya langsung di kebun Solorejo.',
        harga: pkg.price,
        image: 'assets/images/kebun_jeruk_solorejo.png',
        chipLabel: 'Makan Sepuasnya',
        unitLabel: '/orang',
        detailRoute: '/petik-jeruk',
      );
    }

    if (lower.contains('edukasi')) {
      return PopularActivity(
        packageId: pkg.id,
        nama: pkg.name,
        rating: '4.8',
        deskripsi: pkg.description.isNotEmpty
            ? pkg.description
            : 'Belajar budidaya jeruk langsung dari petani berpengalaman.',
        harga: pkg.price,
        image: 'assets/images/edukasi.png',
        chipLabel: 'Bawa Bibit',
        unitLabel: '/orang',
        detailRoute: '/edukasi',
      );
    }

    if (lower.contains('wawancara')) {
      return PopularActivity(
        packageId: pkg.id,
        nama: pkg.name,
        rating: '4.8',
        deskripsi: pkg.description.isNotEmpty
            ? pkg.description
            : 'Wawancara langsung dengan petani & pengelola kebun.',
        harga: pkg.price,
        image: 'assets/images/wawancara.png',
        chipLabel: 'Tanya Petani',
        unitLabel: '/sesi',
        detailRoute: '/wawancara',
      );
    }

    if (lower.contains('penelitian') || lower.contains('riset')) {
      return PopularActivity(
        packageId: pkg.id,
        nama: pkg.name,
        rating: '4.9',
        deskripsi: pkg.description.isNotEmpty
            ? pkg.description
            : 'Observasi dan penelitian lapangan didampingi teknisi kebun.',
        harga: pkg.price,
        image: 'assets/images/penelitian.png',
        chipLabel: 'Riset Lapangan',
        unitLabel: '/paket',
        detailRoute: '/penelitian',
      );
    }

    return PopularActivity(
      packageId: pkg.id,
      nama: pkg.name,
      rating: '4.8',
      deskripsi: pkg.description,
      harga: pkg.price,
      image: 'assets/images/kebun_jeruk_solorejo.png',
      chipLabel: 'Paket Wisata',
      unitLabel: '/orang',
      detailRoute: '/pesan-tiket',
    );
  }

  @override
  Future<HomeContent> getHomeContent() async {
    return HomeContent(
      userFirstName: resolveFirstName(),
      activities: _activities,
    );
  }
}

/// Sumber data beranda dinamis dari backend (`/api/packages`) dengan
/// fallback otomatis ke [HomeLocalDataSource] jika jaringan gagal.
class HomeRemoteDataSource extends HomeLocalDataSource {
  const HomeRemoteDataSource(super.authDataSource);

  @override
  Future<HomeContent> getHomeContent() async {
    try {
      final packages = await BookingService.instance.getPackages();
      if (packages.isNotEmpty) {
        return HomeContent(
          userFirstName: resolveFirstName(),
          activities: packages
              .map(HomeLocalDataSource.mapPackageToActivity)
              .toList(growable: false),
        );
      }
    } catch (_) {
      // Tandai offline agar Beranda menampilkan tombol "Muat Ulang".
      final fallback = await super.getHomeContent();
      return HomeContent(
        userFirstName: fallback.userFirstName,
        activities: fallback.activities,
        isOffline: true,
      );
    }

    return super.getHomeContent();
  }
}
