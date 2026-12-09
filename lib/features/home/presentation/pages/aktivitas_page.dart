import 'package:flutter/material.dart';
import 'package:flutter_agrowisatajeruk/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/mdi.dart';

import '../../../booking/data/datasources/booking_service.dart';
import '../../../booking/domain/entities/booking.dart';

/// Warna kategori biru untuk badge "Workshop".
const Color _kBlue = Color(0xFF2563EB);

/// Item aktivitas pada daftar halaman Aktivitas.
class _AktivitasItem {
  const _AktivitasItem({
    required this.packageId,
    required this.nama,
    required this.badge,
    required this.badgeHijau,
    required this.chip,
    required this.chipHijau,
    required this.harga,
    required this.unitLabel,
    required this.ruteDetail,
  });

  final int? packageId;
  final String nama;
  final String badge;
  final bool badgeHijau;
  final String chip;
  final bool chipHijau;
  final int harga;
  final String unitLabel;
  final String ruteDetail;
}

const List<_AktivitasItem> _fallbackAktivitas = [
  _AktivitasItem(
    packageId: 1,
    nama: 'Petik Jeruk Langsung',
    badge: 'Fasilitas',
    badgeHijau: true,
    chip: 'Makan Sepuasnya',
    chipHijau: true,
    harga: 20000,
    unitLabel: '/org',
    ruteDetail: '/petik-jeruk',
  ),
  _AktivitasItem(
    packageId: 2,
    nama: 'Edukasi Wisata',
    badge: 'Workshop',
    badgeHijau: false,
    chip: 'Keluarga & Pelajar',
    chipHijau: false,
    harga: 35000,
    unitLabel: '/org',
    ruteDetail: '/edukasi',
  ),
  _AktivitasItem(
    packageId: 4,
    nama: 'Wawancara Petani',
    badge: 'Workshop',
    badgeHijau: false,
    chip: 'Tanya Petani',
    chipHijau: false,
    harga: 50000,
    unitLabel: '/sesi',
    ruteDetail: '/wawancara',
  ),
  _AktivitasItem(
    packageId: 5,
    nama: 'Penelitian Lapangan',
    badge: 'Riset',
    badgeHijau: true,
    chip: 'Pendampingan Kebun',
    chipHijau: true,
    harga: 200000,
    unitLabel: '/paket',
    ruteDetail: '/penelitian',
  ),
];

/// Halaman Aktivitas — daftar semua aktivitas kebun jeruk Solorejo (dinamis dari backend).
class AktivitasPage extends StatefulWidget {
  const AktivitasPage({super.key});

  @override
  State<AktivitasPage> createState() => _AktivitasPageState();
}

class _AktivitasPageState extends State<AktivitasPage> {
  List<_AktivitasItem> _items = _fallbackAktivitas;
  bool _loading = true;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _isOffline = false;
      });
    }
    try {
      final packages = await BookingService.instance.getPackages();
      if (!mounted) return;
      if (packages.isNotEmpty) {
        setState(() {
          _items = packages.map(_mapPackage).toList(growable: false);
          _loading = false;
          _isOffline = false;
        });
        return;
      }
    } catch (_) {
      // Tandai offline agar banner Muat Ulang tampil.
      if (mounted) {
        setState(() {
          _isOffline = true;
          _loading = false;
        });
        return;
      }
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  _AktivitasItem _mapPackage(PackageOption pkg) {
    final lower = pkg.name.toLowerCase();

    if (lower.contains('petik')) {
      return _AktivitasItem(
        packageId: pkg.id,
        nama: pkg.name,
        badge: 'Fasilitas',
        badgeHijau: true,
        chip: 'Makan Sepuasnya',
        chipHijau: true,
        harga: pkg.price,
        unitLabel: '/org',
        ruteDetail: '/petik-jeruk',
      );
    }

    if (lower.contains('edukasi')) {
      return _AktivitasItem(
        packageId: pkg.id,
        nama: pkg.name,
        badge: 'Workshop',
        badgeHijau: false,
        chip: 'Keluarga & Pelajar',
        chipHijau: false,
        harga: pkg.price,
        unitLabel: '/org',
        ruteDetail: '/edukasi',
      );
    }

    if (lower.contains('wawancara')) {
      return _AktivitasItem(
        packageId: pkg.id,
        nama: pkg.name,
        badge: 'Workshop',
        badgeHijau: false,
        chip: 'Tanya Petani',
        chipHijau: false,
        harga: pkg.price,
        unitLabel: '/sesi',
        ruteDetail: '/wawancara',
      );
    }

    if (lower.contains('penelitian') || lower.contains('riset')) {
      return _AktivitasItem(
        packageId: pkg.id,
        nama: pkg.name,
        badge: 'Riset',
        badgeHijau: true,
        chip: 'Pendampingan Kebun',
        chipHijau: true,
        harga: pkg.price,
        unitLabel: '/paket',
        ruteDetail: '/penelitian',
      );
    }

    return _AktivitasItem(
      packageId: pkg.id,
      nama: pkg.name,
      badge: 'Wisata',
      badgeHijau: true,
      chip: 'Paket Resmi',
      chipHijau: true,
      harga: pkg.price,
      unitLabel: '/org',
      ruteDetail: '/pesan-tiket',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      bottomNavigationBar: _buildFooter(context),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 8),
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: kPrimaryOrange,
              ),
            if (_isOffline)
              Container(
                margin: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: kPrimaryOrange.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 18,
                      color: kPrimaryOrange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tidak ada koneksi internet.',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _loading ? null : _loadPackages,
                      child: Text(
                        'Muat Ulang',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: kPrimaryOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadPackages,
                color: kPrimaryOrange,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _kartu(context, _items[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- HEADER ---
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back_ios,
              size: 20,
              color: Colors.black87,
            ),
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/beranda',
                (route) => false,
              );
            },
          ),
          Text(
            'Aktivitas',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const Spacer(),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.pushNamed(context, '/profile'),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: kPrimaryOrange.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Iconify(
                Mdi.account_outline,
                color: kPrimaryOrange,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- KARTU AKTIVITAS ---
  Widget _kartu(BuildContext context, _AktivitasItem item) {
    final warnaBadge = item.badgeHijau ? kPrimaryGreen : _kBlue;
    final warnaChip = item.chipHijau ? kPrimaryGreen : _kBlue;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pushNamed(
        context,
        item.ruteDetail,
        arguments: item.packageId,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _chip(item.badge, warnaBadge),
                const SizedBox(width: 6),
                _chip(item.chip, warnaChip),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nama,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          text: _rupiah(item.harga),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: kPrimaryOrange,
                          ),
                          children: [
                            TextSpan(
                              text: ' ${item.unitLabel}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w400,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Detail',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Chip kategori berwarna tint.
  Widget _chip(String label, Color warna) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: warna,
        ),
      ),
    );
  }

  // --- FOOTER HIJAU ---
  Widget _buildFooter(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: kPrimaryGreen,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Kebun Jeruk Selorejo • Kec. Dau, Malang',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pushNamed(context, '/pesan-tiket'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Pesan Tiket',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: kPrimaryGreen,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _rupiah(int n) {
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
