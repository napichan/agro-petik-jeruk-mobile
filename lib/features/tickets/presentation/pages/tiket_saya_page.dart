import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/mdi.dart';

import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';
import 'package:flutter_agrowisatajeruk/features/auth/data/datasources/auth_service.dart';
import 'package:flutter_agrowisatajeruk/shared/widgets/app_bottom_nav.dart';

import '../../data/datasources/ticket_service.dart';
import '../../domain/entities/ticket.dart';

class TiketPage extends StatefulWidget {
  const TiketPage({super.key});

  @override
  State<TiketPage> createState() => _TiketPageState();
}

class _TiketPageState extends State<TiketPage> {
  final Color primaryOrange = const Color(0xFFFF7A00);
  final Color primaryGreen = const Color(0xFF1B8A44);
  final Color bgColor = const Color(0xFFF9F9F9);

  List<Ticket> _tickets = const [];
  bool _memuat = true;
  bool _isUnauthorized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muatTiket();
  }

  Future<void> _muatTiket() async {
    if (!AuthService.instance.isLoggedIn) {
      setState(() {
        _memuat = false;
        _isUnauthorized = true;
        _error = 'Masuk ke akun Anda untuk melihat tiket.';
      });
      return;
    }

    setState(() {
      _memuat = true;
      _isUnauthorized = false;
      _error = null;
    });

    try {
      final tickets = await TicketService.instance.getMyTickets();
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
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
        actions: [
          IconButton(
            onPressed: _memuat ? null : _muatTiket,
            icon: Icon(Icons.refresh, color: Colors.grey.shade600, size: 20),
          ),
          Container(
            margin: const EdgeInsets.only(right: 20),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryOrange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.pushNamed(context, '/profile'),
              child: Iconify(Mdi.account_outline, color: primaryOrange, size: 20),
            ),
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: const AppBottomNav(activeIndex: 1),
    );
  }

  Widget _buildBody() {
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
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isUnauthorized
                    ? () => Navigator.pushNamed(context, '/login')
                    : _muatTiket,
                style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
                child: Text(_isUnauthorized ? 'Masuk' : 'Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    if (_tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Iconify(
                Mdi.ticket_confirmation_outline,
                color: Colors.grey.shade400,
                size: 56,
              ),
              const SizedBox(height: 12),
              Text(
                'Belum ada tiket terbit.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tiket muncul di sini setelah pembayaran diverifikasi admin.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _muatTiket,
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _tickets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, index) => _buildTicketCard(_tickets[index]),
      ),
    );
  }

  Widget _buildTicketCard(Ticket ticket) {
    final active = ticket.isActive;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "#${ticket.ticketCode}",
                      style: GoogleFonts.inter(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (active ? primaryGreen : Colors.grey)
                            .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active ? primaryGreen : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            active ? "AKTIF" : ticket.statusLabel.toUpperCase(),
                            style: GoogleFonts.inter(
                              color: active ? primaryGreen : Colors.grey.shade600,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "PAKET KUNJUNGAN",
                            style: GoogleFonts.inter(
                              color: Colors.grey.shade500,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ticket.packageName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            "${ticket.adultCount} dewasa"
                            "${ticket.childCount > 0 ? ' + ${ticket.childCount} anak' : ''}",
                            style: GoogleFonts.inter(
                              color: primaryOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "JADWAL MASUK",
                          style: GoogleFonts.inter(
                            color: Colors.grey.shade500,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatTanggal(ticket.visitDate),
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          ticket.session,
                          style: GoogleFonts.inter(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                width: 10,
                height: 20,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(20),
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
                          height: 1,
                          color: Colors.grey.shade300,
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                width: 10,
                height: 20,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "TOTAL BAYAR",
                      style: GoogleFonts.inter(
                        color: Colors.grey.shade500,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _rupiah(ticket.totalAmount),
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/detail-tiket',
                    arguments: ticket,
                  ),
                  icon: const Iconify(Mdi.qrcode_scan, color: Colors.white, size: 16),
                  label: Text(
                    "Lihat E-Tiket",
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
