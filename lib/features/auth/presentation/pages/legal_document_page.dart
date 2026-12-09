import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _kOrange = Color(0xFFF97316);
const Color _kOrangeSoft = Color(0xFFFFF7ED);
const Color _kInk = Color(0xFF111827);
const Color _kMuted = Color(0xFF6B7280);

enum LegalDocumentType { terms, privacy }

/// Halaman dokumen legal (Syarat & Ketentuan atau Kebijakan Privasi).
class LegalDocumentPage extends StatelessWidget {
  const LegalDocumentPage({super.key, required this.type});

  final LegalDocumentType type;

  bool get _isTerms => type == LegalDocumentType.terms;

  String get _title =>
      _isTerms ? 'Syarat & Ketentuan' : 'Kebijakan Privasi';

  String get _subtitle => _isTerms
      ? 'Ketentuan penggunaan layanan reservasi dan kunjungan wisata di Agro Wisata Petik Jeruk Selorejo.'
      : 'Komitmen kami dalam melindungi data pribadi pengunjung Agro Wisata Petik Jeruk Selorejo.';

  List<_LegalSection> get _sections => _isTerms
      ? const [
          _LegalSection(
            title: '1. Pendaftaran & Akun Pengguna',
            body:
                'Pengguna wajib mengisi data yang benar dan aktif saat mendaftar. '
                'Setiap akun baru wajib melalui proses verifikasi kode OTP email '
                'untuk menjaga keamanan akses dan keabsahan pemesanan tiket.',
          ),
          _LegalSection(
            title: '2. Pemesanan & Pembayaran Tiket',
            body:
                'Pemesanan tiket berlaku sesuai paket wisata, tanggal kunjungan, '
                'dan sesi waktu yang dipilih. Untuk pembayaran melalui transfer bank, '
                'pengunjung wajib mengunggah bukti transfer yang jelas agar dapat '
                'diverifikasi oleh admin kebun.',
          ),
          _LegalSection(
            title: '3. Penggunaan E-Tiket QR',
            body:
                'E-Tiket QR yang telah diterbitkan hanya dapat digunakan satu kali '
                'pada tanggal kunjungan yang tertera. Pengunjung wajib menunjukkan '
                'kode QR kepada petugas di pintu masuk kebun.',
          ),
          _LegalSection(
            title: '4. Pembatalan Pemesanan',
            body:
                'Pembatalan mandiri melalui aplikasi hanya dapat dilakukan selama '
                'pemesanan masih berstatus menunggu pembayaran/verifikasi. '
                'Pemesanan yang sudah terverifikasi tidak dapat dibatalkan secara mandiri.',
          ),
          _LegalSection(
            title: '5. Tata Tertib Kunjungan Kebun',
            body:
                'Pengunjung wajib menjaga kebersihan area perkebunan, tidak merusak '
                'tanaman atau fasilitas umum, serta mematuhi arahan petani dan '
                'pemandu wisata selama berada di area kebun.',
          ),
        ]
      : const [
          _LegalSection(
            title: '1. Data yang Kami Kumpulkan',
            body:
                'Kami mengumpulkan informasi yang Anda berikan saat mendaftar atau '
                'memesan tiket, meliputi nama lengkap, alamat email, nomor telepon, '
                'riwayat pemesanan, serta bukti pembayaran yang diunggah.',
          ),
          _LegalSection(
            title: '2. Penggunaan Informasi',
            body:
                'Data Anda digunakan secara eksklusif untuk keperluan autentikasi akun, '
                'pengiriman kode verifikasi OTP melalui email, penerbitan e-tiket QR, '
                'verifikasi pembayaran, serta layanan bantuan pengunjung.',
          ),
          _LegalSection(
            title: '3. Keamanan & Penyimpanan Data',
            body:
                'Kata sandi dan kode verifikasi OTP disimpan dalam bentuk hash terenkripsi. '
                'Bukti pembayaran disimpan di penyimpanan privat yang hanya dapat '
                'diakses oleh admin terautentikasi untuk proses verifikasi.',
          ),
          _LegalSection(
            title: '4. Pembagian Data ke Pihak Ketiga',
            body:
                'Kami tidak menjual atau membagikan data pribadi Anda kepada pihak ketiga '
                'untuk kepentingan komersial. Layanan eksternal hanya digunakan sebatas '
                'autentikasi Google Sign-In dan pengiriman email OTP.',
          ),
          _LegalSection(
            title: '5. Hak Pengguna',
            body:
                'Anda dapat melihat dan memperbarui informasi profil Anda kapan saja '
                'melalui menu Profil di aplikasi, atau menghubungi pengelola kebun '
                'jika memerlukan bantuan terkait akun Anda.',
          ),
        ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kInk),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Text(
          _title,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _kInk,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _kOrangeSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _kOrange.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                _isTerms
                                    ? Icons.description_outlined
                                    : Icons.verified_user_outlined,
                                color: _kOrange,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Agro Wisata Petik Jeruk Selorejo',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _kInk,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _subtitle,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        height: 1.5,
                                        color: _kMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        ..._sections.map(
                          (section) => Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  section.title,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _kInk,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  section.body,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    height: 1.6,
                                    color: _kMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kOrange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Saya Mengerti & Setujui',
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalSection {
  const _LegalSection({required this.title, required this.body});

  final String title;
  final String body;
}
