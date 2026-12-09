import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/mdi.dart';
import 'package:file_selector/file_selector.dart';

import '../../../../core/network/api_client.dart';
import '../../../booking/data/datasources/booking_service.dart';
import '../../../booking/domain/entities/booking.dart';

class PembayaranPage extends StatefulWidget {
  const PembayaranPage({super.key, required this.booking});

  /// Booking yang baru dibuat di halaman Pesan Tiket.
  final Booking booking;

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  final Color primaryGreen = const Color(0xFF006D44);
  final Color bgColor = const Color(0xFFF9F9FB);
  final Color borderColor = Colors.grey.shade200;

  int _selectedPayment = 0; // 0: BRI, 1: QRIS, 2: Tunai

  static const List<({String code, String label})> _metode = [
    (code: 'transfer', label: 'Transfer Bank BRI'),
    (code: 'qris', label: 'QRIS'),
    (code: 'tunai', label: 'Bayar Tunai di Loket'),
  ];

  // Bukti transfer yang dipilih lewat file explorer perangkat.
  Uint8List? _buktiTransfer;
  String? _buktiNama;
  bool _memilihBukti = false;
  bool _mengirim = false;

  // Jenis file yang diterima untuk bukti transfer.
  static const XTypeGroup _buktiTypeGroup = XTypeGroup(
    label: 'Gambar',
    extensions: <String>['jpg', 'jpeg', 'png', 'webp'],
    mimeTypes: <String>['image/jpeg', 'image/png', 'image/webp'],
    uniformTypeIdentifiers: <String>[
      'public.jpeg',
      'public.png',
      'org.webmproject.webp',
    ],
  );

  Booking get _booking => widget.booking;

  int get _total => _booking.totalAmount;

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

  static const List<String> _bulanPendek = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  String _formatTanggal(DateTime d) =>
      '${d.day} ${_bulanPendek[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 20),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              // Buka halaman Profile.
              onTap: () => Navigator.pushNamed(context, '/profile'),
              child: const Iconify(Mdi.account_outline, color: Colors.orange, size: 20),
            )
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Pembayaran", style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1A202C))),
            const SizedBox(height: 24),
            
            // Card Pesanan
            _buildOrderCard(),
            const SizedBox(height: 16),

            // Card Rincian Biaya
            _buildCostDetails(),
            const SizedBox(height: 24),

            // Metode Pembayaran
            Text("Metode Pembayaran", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF1A202C))),
            const SizedBox(height: 16),
            for (int i = 0; i < _metode.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _buildPaymentOption(i, _metode[i].label, isExpanded: i == 0),
            ],
            if (_selectedPayment == 1) ...[
              const SizedBox(height: 20),
              Center(
                child: Image.asset(
                  'assets/images/qris.jpg',
                  width: 240,
                  fit: BoxFit.contain,
                ),
              ),
            ],
            if (_selectedPayment == 0 || _selectedPayment == 1) ...[
              const SizedBox(height: 24),
              _buildBuktiTransfer(
                label: _selectedPayment == 1
                    ? 'Bukti Pembayaran QRIS'
                    : 'Bukti Transfer',
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildOrderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [                Expanded(
                child: Row(
                  children: [
                    Iconify(Mdi.ticket_confirmation_outline, color: primaryGreen, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _booking.packageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: primaryGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text("${_booking.visitorCount} Orang", style: GoogleFonts.inter(color: primaryGreen, fontSize: 12, fontWeight: FontWeight.w600)),
              )
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Jadwal", style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text("${_formatTanggal(_booking.visitDate)} •\n${_booking.session}", style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Pemesan", style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 11)),
                  const SizedBox(height: 4),
                  Text(_booking.contactName ?? '-', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12)),
                ],
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildCostDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Rincian Biaya", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(_booking.bookingCode, style: GoogleFonts.inter(color: Colors.grey.shade500, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 16),
          _detailRow(
            _booking.childCount > 0
                ? "Tiket Masuk (${_booking.adultCount}x dewasa, anak gratis)"
                : "Tiket Masuk (${_booking.adultCount}x)",
            _rupiah(_booking.totalAmount),
            isBoldText: true,
          ),
          const SizedBox(height: 8),
          _detailRow("Biaya Layanan", "Rp 0", valueColor: primaryGreen),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Total Tagihan", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(_rupiah(_booking.totalAmount), style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          )
        ],
      ),
    );
  }

  Widget _detailRow(String title, String value, {bool isBoldText = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 12)),
        Text(
          value, 
          style: GoogleFonts.inter(
            color: valueColor ?? Colors.black87, 
            fontSize: 12, 
            fontWeight: isBoldText ? FontWeight.bold : FontWeight.normal
          )
        ),
      ],
    );
  }

  Widget _buildPaymentOption(int index, String title, {bool isExpanded = false}) {
    bool isSelected = _selectedPayment == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedPayment = index),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: isSelected ? primaryGreen : borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 20, height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: isSelected ? primaryGreen : Colors.grey.shade400, width: 2),
                      ),
                      child: isSelected 
                        ? Center(child: Container(width: 10, height: 10, decoration: BoxDecoration(color: primaryGreen, shape: BoxShape.circle))) 
                        : null,
                    ),
                    const SizedBox(width: 12),
                    Text(title, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                if (index == 0) // Menyesuaikan dengan dummy desain
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: primaryGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                    child: Text("Manual", style: GoogleFonts.inter(color: primaryGreen, fontSize: 10, fontWeight: FontWeight.bold)),
                  )
              ],
            ),
            if (isSelected && isExpanded) ...[
              const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("0012-01-098765-53-0", style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.5)),
                      const SizedBox(height: 4),
                      Text("a.n. Agro Jeruk Solorejo", style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 12)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: primaryGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        Iconify(Mdi.content_copy, color: primaryGreen, size: 14),
                        const SizedBox(width: 4),
                        Text("Salin", style: GoogleFonts.inter(color: primaryGreen, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  )
                ],
              )
            ]
          ],
        ),
      ),
    );
  }

  // --- Bukti pembayaran (unggah gambar) ---
  Widget _buildBuktiTransfer({String label = 'Bukti Transfer'}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: const Color(0xFF1A202C))),
            Text("JPG / PNG", style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500)),
          ],
        ),
        const SizedBox(height: 10),
        if (_buktiTransfer == null) _buildDropZone() else _buildBuktiPreview(),
      ],
    );
  }

  Widget _buildDropZone() {
    return GestureDetector(
      onTap: _memilihBukti ? null : _pilihBuktiTransfer,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          color: const Color(0xFFF7F9FC),
          child: CustomPaint(
            painter: _DashedBorderPainter(color: const Color(0xFFCBD5E1)),
            child: SizedBox(
              height: 56,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _memilihBukti
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: primaryGreen),
                          )
                        : Icon(Icons.description_outlined, size: 18, color: primaryGreen),
                    const SizedBox(width: 8),
                    Text(
                      _memilihBukti ? "Membuka file..." : "Ketuk untuk unggah bukti pembayaran",
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: primaryGreen),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBuktiPreview() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: primaryGreen.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(_buktiTransfer!, width: 44, height: 44, fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _buktiNama ?? "Bukti transfer",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF1A202C)),
                ),
                const SizedBox(height: 2),
                Text("Gambar siap dikirim", style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade500)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() {
              _buktiTransfer = null;
              _buktiNama = null;
            }),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 18, color: Colors.grey.shade600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pilihBuktiTransfer() async {
    if (_memilihBukti) return;
    setState(() => _memilihBukti = true);
    try {
      final picked = await openFile(
        acceptedTypeGroups: const [_buktiTypeGroup],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _buktiTransfer = bytes;
        _buktiNama = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal mengambil gambar. Coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _memilihBukti = false);
    }
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("TOTAL BAYAR", style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black54)),
                Text(_rupiah(_total), style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
                Text(
                  "${_booking.visitorCount} Pengunjung (${_booking.adultCount} Dewasa${_booking.childCount > 0 ? ' + ${_booking.childCount} Anak' : ''})",
                  style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade500),
                ),
              ],
            ),
            ElevatedButton(
              onPressed: _mengirim ? null : _bayar,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: _mengirim
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      children: [
                        Text("Bayar", style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, color: Colors.white, size: 18),
                      ],
                    ),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _bayar() async {
    if (_mengirim) return;

    final metode = _metode[_selectedPayment];
    final butuhBukti = metode.code == 'transfer' || metode.code == 'qris';

    if (butuhBukti && _buktiTransfer == null) {
      _tampilkanPesan(
        metode.code == 'qris'
            ? 'Unggah bukti pembayaran QRIS dulu'
            : 'Unggah bukti transfer dulu',
      );
      return;
    }

    setState(() => _mengirim = true);

    try {
      var hasil = _booking;

      if (butuhBukti) {
        hasil = await BookingService.instance.uploadPaymentProof(
          bookingId: _booking.id,
          bytes: _buktiTransfer!,
          filename: _buktiNama ?? 'bukti-pembayaran.jpg',
          paymentMethod: metode.code,
        );
      } else {
        // Tunai di loket tidak punya bukti transfer; simpan pilihan metodenya.
        hasil = await BookingService.instance.setPaymentMethod(
          bookingId: _booking.id,
          paymentMethod: metode.code,
        );
      }

      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/pembayaran-berhasil',
        arguments: hasil,
      );
    } on ApiException catch (error) {
      _tampilkanPesan(error.message);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  void _tampilkanPesan(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

/// Garis putus-putus untuk kotak unggah bukti transfer.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );

    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}