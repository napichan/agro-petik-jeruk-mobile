import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/mdi.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../tickets/domain/entities/ticket.dart';

class DetailTiketPage extends StatelessWidget {
  const DetailTiketPage({super.key, required this.ticket});

  final Ticket ticket;

  final Color primaryGreen = const Color(0xFF006D44);
  final Color bgColor = const Color(0xFFF9F9FB);

  static const List<String> _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  String _formatTanggal(DateTime d) =>
      '${d.day} ${_bulan[d.month - 1]} ${d.year}';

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
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Tiket Saya",
          style: GoogleFonts.inter(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Iconify(
                                Mdi.alert_circle_outline,
                                color: Colors.deepOrange,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "TIKET MASUK & PETIK KEBUN",
                                style: GoogleFonts.inter(
                                  color: Colors.deepOrange,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Agro Wisata Jeruk Solorejo",
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1A202C),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Jl. Watu Gede, RT.010/RW.2, Selorejo, Kec. Dau,\nKabupaten Malang.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 15,
                        height: 30,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(30),
                          ),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Flex(
                              direction: Axis.horizontal,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                (constraints.constrainWidth() / 8).floor(),
                                (index) => Container(
                                  width: 4,
                                  height: 1.5,
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Container(
                        width: 15,
                        height: 30,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(30),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildRowInfo(
                          "Nama Pemesan",
                          ticket.contactName ?? "-",
                        ),
                        _buildRowInfo(
                          "Tanggal",
                          _formatTanggal(ticket.visitDate),
                        ),
                        _buildRowInfo(
                          "Waktu",
                          ticket.session.isEmpty ? "-" : ticket.session,
                        ),
                        _buildRowInfo(
                          "Jumlah Orang",
                          "${ticket.visitorCount} orang"
                          "${ticket.childCount > 0 ? ' (${ticket.childCount} anak)' : ''}",
                        ),
                        _buildRowInfo("Tujuan Kunjungan", ticket.packageName),
                        _buildRowInfo(
                          "Harga",
                          "${_rupiah(ticket.totalAmount)} total",
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Flex(
                          direction: Axis.horizontal,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            (constraints.constrainWidth() / 6).floor(),
                            (index) => Container(
                              width: 3,
                              height: 1,
                              color: Colors.grey.shade300,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildRowInfo(
                          "Kode Booking",
                          ticket.ticketCode,
                          isBoldValue: true,
                        ),
                        _buildRowInfo("Status", ticket.statusLabel),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total Harga",
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              _rupiah(ticket.totalAmount),
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Flex(
                          direction: Axis.horizontal,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                            (constraints.constrainWidth() / 6).floor(),
                            (index) => Container(
                              width: 3,
                              height: 1,
                              color: Colors.grey.shade300,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: 190,
                          height: 190,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ticket.qrToken == null
                              ? Center(
                                  child: Text(
                                    "QR belum tersedia.\nTunjukkan kode tiket ke petugas.",
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                )
                              : QrImageView(
                                  data: ticket.qrToken!,
                                  version: QrVersions.auto,
                                  backgroundColor: Colors.white,
                                ),
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            await Clipboard.setData(
                              ClipboardData(text: ticket.ticketCode),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Kode tiket disalin'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "#${ticket.ticketCode}",
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade700,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Iconify(
                                Mdi.content_copy,
                                color: Colors.grey.shade500,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: (ticket.isActive
                                    ? Colors.green
                                    : Colors.grey)
                                .shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: ticket.isActive
                                      ? primaryGreen
                                      : Colors.grey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                ticket.statusLabel,
                                style: GoogleFonts.inter(
                                  color: ticket.isActive
                                      ? primaryGreen
                                      : Colors.grey.shade700,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Tunjukkan kode QR ini kepada petugas di loket\npintu masuk kebun jeruk.",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: Colors.grey.shade500,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRowInfo(String label, String value, {bool isBoldValue = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(color: Colors.grey.shade500, fontSize: 12),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              color: const Color(0xFF2D3748),
              fontSize: 12,
              fontWeight: isBoldValue ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
