import 'package:flutter/material.dart';
import 'package:flutter_agrowisatajeruk/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/mdi.dart';

import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/features/booking/data/datasources/booking_service.dart';
import 'package:flutter_agrowisatajeruk/features/booking/domain/entities/booking.dart';
import 'package:flutter_agrowisatajeruk/shared/widgets/app_bottom_nav.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  int _selectedTab = 0;
  final List<String> _tabs = ['Semua', 'Selesai', 'Dibatalkan'];

  List<Booking> _bookings = const [];
  bool _memuat = true;
  bool _isUnauthorized = false;
  String? _error;
  int? _membatalkanId;

  @override
  void initState() {
    super.initState();
    _muatRiwayat();
  }

  Future<void> _muatRiwayat() async {
    if (!AuthService.instance.isLoggedIn) {
      setState(() {
        _memuat = false;
        _isUnauthorized = true;
        _error = 'Masuk ke akun Anda untuk melihat riwayat kunjungan.';
      });
      return;
    }

    setState(() {
      _memuat = true;
      _isUnauthorized = false;
      _error = null;
    });

    try {
      final bookings = await BookingService.instance.getMyBookings();
      if (!mounted) return;
      setState(() {
        _bookings = bookings;
        _memuat = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isUnauthorized = error.isUnauthorized;
        _error = error.message;
        _memuat = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUnauthorized = false;
        _error = 'Tidak ada koneksi internet. Periksa jaringan lalu muat ulang.';
        _memuat = false;
      });
    }
  }

  Future<void> _batalkan(Booking booking) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan pemesanan?'),
        content: Text(
          'Pemesanan ${booking.bookingCode} akan dibatalkan. '
          'Tindakan ini tidak bisa diurungkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => _membatalkanId = booking.id);

    try {
      await BookingService.instance.cancelBooking(booking.id);
      if (!mounted) return;
      _tampilkanPesan('Pemesanan berhasil dibatalkan');
      await _muatRiwayat();
    } on ApiException catch (error) {
      _tampilkanPesan(error.message);
    } finally {
      if (mounted) setState(() => _membatalkanId = null);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(pesan), behavior: SnackBarBehavior.floating),
      );
  }

  List<Booking> get _filtered {
    if (_selectedTab == 1) {
      return _bookings.where((b) => b.isConfirmed).toList(growable: false);
    }
    if (_selectedTab == 2) {
      return _bookings.where((b) => b.isCancelled).toList(growable: false);
    }
    return _bookings;
  }

  int _countFor(int tab) {
    if (tab == 1) return _bookings.where((b) => b.isConfirmed).length;
    if (tab == 2) return _bookings.where((b) => b.isCancelled).length;
    return _bookings.length;
  }

  static const List<String> _bulanPendek = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String _formatTanggal(DateTime d) =>
      '${d.day} ${_bulanPendek[d.month - 1]} ${d.year}';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgColor,
      appBar: AppBar(
        backgroundColor: kBgColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87, size: 20),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/beranda');
            }
          },
        ),
        title: Text(
          'Riwayat Kunjungan',
          style: GoogleFonts.inter(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _memuat ? null : _muatRiwayat,
            tooltip: 'Muat ulang',
            icon: Icon(Icons.refresh, color: Colors.grey.shade600, size: 20),
          ),
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kPrimaryOrange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pushNamed(context, '/profile'),
              child: const Iconify(Mdi.account_outline, color: kPrimaryOrange, size: 20),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // â”€â”€ Tab Filter â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final selected = _selectedTab == i;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedTab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.07),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _tabs[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: selected
                                      ? kPrimaryGreen
                                      : Colors.grey.shade500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? kPrimaryGreen.withValues(alpha: 0.12)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_countFor(i)}',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: selected
                                      ? kPrimaryGreen
                                      : Colors.grey.shade400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 20),

            // â”€â”€ Daftar kartu riwayat â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Expanded(child: _buildDaftar(context)),
          ],
        ),
      ),
      // Bottom navigation custom (item "Riwayat" sedang aktif).
      bottomNavigationBar: const AppBottomNav(activeIndex: 2),
    );
  }

  Widget _buildDaftar(BuildContext context) {
    if (_memuat) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isUnauthorized ? Icons.lock_outline : Icons.wifi_off_rounded,
                size: 48,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isUnauthorized
                    ? () => Navigator.pushNamed(context, '/login')
                    : _muatRiwayat,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryGreen,
                  foregroundColor: Colors.white,
                ),
                child: Text(_isUnauthorized ? 'Masuk' : 'Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    if (_filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _selectedTab == 2
                  ? Icons.cancel_outlined
                  : Icons.history,
              size: 48,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 12),
            Text(
              _selectedTab == 2
                  ? 'Tidak ada riwayat dibatalkan'
                  : 'Belum ada riwayat kunjungan',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muatRiwayat,
      child: ListView.separated(
        itemCount: _filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _buildRiwayatCard(context, _filtered[index]),
      ),
    );
  }

  void _showBookingDetail(BuildContext context, Booking booking) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Detail Pemesanan',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${booking.bookingCode} • ${booking.statusLabel}',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${booking.packageName} (${booking.visitorCount} Tiket • ${booking.session})',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 6),
              Text(
                'Tanggal Kunjungan: ${_formatTanggal(booking.visitDate)}',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
              ),
              if (booking.payment != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Pembayaran: ${booking.payment!.method} (${booking.payment!.statusLabel})',
                  style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
                ),
                if (booking.payment!.rejectionReason != null &&
                    booking.payment!.rejectionReason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Alasan ditolak: ${booking.payment!.rejectionReason!}',
                    style: GoogleFonts.inter(fontSize: 12, color: Colors.red.shade600),
                  ),
                ],
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryGreen,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRiwayatCard(BuildContext context, Booking booking) {
    final Color statusColor = booking.isConfirmed
        ? kPrimaryGreen
        : (booking.isCancelled ? Colors.red.shade400 : Colors.orange.shade700);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Baris ID pesanan + status ──────────────────────────
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          booking.bookingCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: Colors.grey.shade600,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '•  ${_formatTanggal(booking.visitDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: Colors.grey.shade500,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Badge Status
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    booking.statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // â”€â”€ Nama & detail paket â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Text(
            booking.packageName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${booking.visitorCount} Tiket • ${booking.session}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: Colors.grey.shade200, thickness: 1),
          ),

          // ── Total harga + tombol aksi ────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Total Pembayaran
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Pembayaran',
                      style: GoogleFonts.inter(
                        color: Colors.grey.shade500,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _rupiah(booking.totalAmount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Tombol aksi
              Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (booking.status == 'pending')
                    TextButton(
                      onPressed: _membatalkanId == booking.id
                          ? null
                          : () => _batalkan(booking),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade400,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _membatalkanId == booking.id
                            ? 'Membatalkan...'
                            : 'Batalkan',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (booking.isConfirmed)
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/tiket'),
                      style: TextButton.styleFrom(
                        foregroundColor: kPrimaryGreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Lihat Tiket',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else if (booking.isCancelled)
                    TextButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/pesan-tiket'),
                      style: TextButton.styleFrom(
                        foregroundColor: kPrimaryGreen,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Pesan Lagi',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    TextButton(
                      onPressed: () => _showBookingDetail(context, booking),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Detail',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

}



