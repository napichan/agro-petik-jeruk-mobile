import 'dart:async';

import 'package:flutter/gestures.dart'; // untuk TapGestureRecognizer
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/network/api_client.dart';
import '../../data/datasources/auth_service.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/terms_agreement_checkbox.dart';
import 'forgot_password_page.dart';
import 'otp_verification_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Kunci untuk mengakses state Form (dipakai memanggil validate()).
  final _formKey = GlobalKey<FormState>();

  // Controller untuk membaca teks yang diketik pengguna.
  final _emailCtrl = TextEditingController();
  final _sandiCtrl = TextEditingController();

  bool _isAgreed = false;
  bool _showTermsError = false;
  bool _obscure = true;
  bool _memproses = false;

  // Pendeteksi ketukan untuk teks "Daftar di sini" (TextSpan tidak bisa
  // di-tap tanpa recognizer).
  late final TapGestureRecognizer _daftarTap = TapGestureRecognizer()
    ..onTap = _keRegister;

  void _keRegister() {
    // pushReplacement, sama seperti register -> login, supaya tumpukan
    // halaman tidak menumpuk bolak-balik.
    Navigator.pushReplacementNamed(context, '/register');
  }
  final Color primaryOrange = const Color(0xFFE8550D);

  @override
  void initState() {
    super.initState();
    unawaited(AuthService.instance.warmUpGoogleSignIn());
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _sandiCtrl.dispose();
    _daftarTap.dispose();
    super.dispose();
  }

  // ---- Validator: return String = pesan error, return null = valid ----
  String? _validasiEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  String? _validasiSandi(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < 8) {
      return 'Kata sandi minimal 8 karakter';
    }
    return null;
  }

  bool _ensureTermsAgreed() {
    if (_isAgreed) return true;

    setState(() => _showTermsError = true);
    _showSnackBar('Centang persetujuan Syarat & Ketentuan terlebih dahulu');
    return false;
  }

  Future<void> _onMasuk() async {
    if (_memproses) return;

    // Jalankan semua validator; berhenti kalau ada yang tidak valid.
    if (!_formKey.currentState!.validate()) return;

    if (!_ensureTermsAgreed()) return;

    setState(() => _memproses = true);

    try {
      await AuthService.instance.login(
        email: _emailCtrl.text,
        password: _sandiCtrl.text,
      );

      if (!mounted) return;
      // Login berhasil -> ke Beranda dan bersihkan tumpukan halaman auth.
      Navigator.of(context).pushNamedAndRemoveUntil('/beranda', (route) => false);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Terjadi kesalahan saat masuk. Coba lagi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _handleGoogleResult(RegisterResult result) async {
    if (!mounted) return;

    if (result is RegisterOtpSent) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationPage(
            email: result.email,
            initialCooldownSeconds: result.resendCooldown,
            expiresInSeconds: result.expiresIn,
          ),
        ),
      );
      return;
    }

    if (result is RegisterFailure) {
      _showSnackBar(result.message);
      return;
    }

    Navigator.of(context).pushNamedAndRemoveUntil('/beranda', (route) => false);
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _onGoogleSignIn() async {
    if (_memproses || !_ensureTermsAgreed()) return;

    setState(() => _memproses = true);

    try {
      final result = await AuthService.instance.signInWithGoogle();
      if (!mounted || result == null) return;
      await _handleGoogleResult(result);
    } on ApiException catch (error) {
      _showSnackBar(error.message);
    } catch (_) {
      _showSnackBar('Terjadi kesalahan saat masuk dengan Google.');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  Future<void> _onWebGoogleIdToken(String? idToken) async {
    if (_memproses || !_ensureTermsAgreed()) return;
    if (idToken == null || idToken.isEmpty) {
      _showSnackBar('Token autentikasi Google tidak tersedia.');
      return;
    }

    setState(() => _memproses = true);

    try {
      final result = await AuthService.instance.submitGoogleTokens(
        idToken: idToken,
      );
      await _handleGoogleResult(result);
    } on ApiException catch (error) {
      _showSnackBar(error.message);
    } catch (_) {
      _showSnackBar('Terjadi kesalahan saat masuk dengan Google.');
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.black87),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Form(
            key: _formKey,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Masuk ke Akun Anda",
                style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1A202C),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Masuk untuk memesan tiket, melihat e-tiket QR, dan riwayat kunjungan di Kebun Solorejo.",
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: Colors.grey.shade600,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              
              // Field Email
              _buildInputField(
                label: "Email",
                hint: "Masukkan email anda",
                icon: Icons.email_outlined,
                controller: _emailCtrl,
                validator: _validasiEmail,
              ),
              const SizedBox(height: 16),

              // Field Kata Sandi
              _buildInputField(
                label: "Kata sandi",
                hint: "Masukkan sandi anda",
                icon: Icons.lock_outline,
                isObscure: _obscure,
                controller: _sandiCtrl,
                validator: _validasiSandi,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _memproses
                      ? null
                      : () async {
                          final resetEmail = await Navigator.push<String>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ForgotPasswordPage(
                                initialEmail: _emailCtrl.text.trim(),
                              ),
                            ),
                          );
                          if (!mounted ||
                              resetEmail == null ||
                              resetEmail.isEmpty) {
                            return;
                          }
                          _emailCtrl.text = resetEmail;
                        },
                  style: TextButton.styleFrom(
                    foregroundColor: primaryOrange,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Lupa kata sandi?',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Pembatas / Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      "atau masuk lebih cepat",
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),
              const SizedBox(height: 16),

              // Tombol Google
              GoogleSignInButton(
                label: 'Masuk dengan Google',
                isSignUp: false,
                disabled: _memproses,
                onBlockedTap: _isAgreed ? null : _ensureTermsAgreed,
                onPressed: _onGoogleSignIn,
                onWebIdToken: _onWebGoogleIdToken,
                onWebError: _showSnackBar,
              ),
              const SizedBox(height: 20),

              // Checkbox Persetujuan
              TermsAgreementCheckbox(
                value: _isAgreed,
                showError: _showTermsError,
                onChanged: (val) {
                  setState(() {
                    _isAgreed = val;
                    if (val) _showTermsError = false;
                  });
                },
              ),
              const SizedBox(height: 20),

              // Tombol Utama (Masuk)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _memproses ? null : _onMasuk,
                  child: _memproses
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          "Masuk",
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Footer Link
              Center(
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                    children: [
                      const TextSpan(text: "Belum punya akun? "),
                      TextSpan(
                        text: "Daftar di sini",
                        recognizer: _daftarTap,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: primaryOrange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required String? Function(String?) validator,
    bool isObscure = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A202C),
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          obscureText: isObscure,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
            hintStyle: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade400),
            prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryOrange),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }
}