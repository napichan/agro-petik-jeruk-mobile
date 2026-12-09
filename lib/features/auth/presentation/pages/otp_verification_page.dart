import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/datasources/auth_service.dart';
import 'verifikasi_page.dart';

const Color _kOrange = Color(0xFFF97316);
const Color _kOrangeDeep = Color(0xFFEA580C);
const Color _kOrangeSoft = Color(0xFFFFF7ED);
const Color _kInk = Color(0xFF111827);
const Color _kMuted = Color(0xFF6B7280);

/// Halaman input kode OTP 6 digit yang dikirim via email (Resend).
class OtpVerificationPage extends StatefulWidget {
  const OtpVerificationPage({
    super.key,
    required this.email,
    this.initialCooldownSeconds = 60,
    this.expiresInSeconds = 300,
  });

  final String email;
  final int initialCooldownSeconds;
  final int expiresInSeconds;

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
  static const int _otpLength = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  Timer? _cooldownTimer;
  Timer? _expiryTimer;
  int _cooldownSeconds = 0;
  int _expirySeconds = 0;
  bool _verifying = false;
  bool _resending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());
    _startCooldown(widget.initialCooldownSeconds);
    _startExpiryTimer(widget.expiresInSeconds);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNodes.first.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _expiryTimer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  bool get _isComplete => _otpCode.length == _otpLength;

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);

    if (seconds <= 0) return;

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  void _startExpiryTimer(int seconds) {
    _expiryTimer?.cancel();
    setState(() => _expirySeconds = seconds);

    if (seconds <= 0) return;

    _expiryTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_expirySeconds <= 1) {
        timer.cancel();
        setState(() => _expirySeconds = 0);
      } else {
        setState(() => _expirySeconds -= 1);
      }
    });
  }

  String _formatSeconds(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _onDigitChanged(int index, String rawValue) {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }

    final digits = rawValue.replaceAll(RegExp(r'\D'), '');

    // Dukungan tempel (paste) 6 digit sekaligus.
    if (digits.length > 1) {
      for (var i = 0; i < _otpLength; i++) {
        _controllers[i].text = i < digits.length ? digits[i] : '';
      }
      final targetIndex =
          digits.length >= _otpLength ? _otpLength - 1 : digits.length;
      _focusNodes[targetIndex].requestFocus();
      setState(() {});
      if (_isComplete) {
        unawaited(_onVerify());
      }
      return;
    }

    _controllers[index].text = digits;
    _controllers[index].selection = TextSelection.collapsed(
      offset: _controllers[index].text.length,
    );

    if (digits.isNotEmpty && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() {});

    if (_isComplete) {
      unawaited(_onVerify());
    }
  }

  KeyEventResult _onDigitKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _onVerify() async {
    if (_verifying) return;

    final code = _otpCode;
    if (code.length != _otpLength) {
      setState(() => _errorMessage = 'Masukkan 6 digit kode OTP terlebih dahulu.');
      return;
    }

    setState(() {
      _verifying = true;
      _errorMessage = null;
    });

    try {
      final result = await AuthService.instance.verifyRegisterOtp(
        email: widget.email,
        otp: code,
      );

      if (!mounted) return;

      if (result is RegisterFailure) {
        setState(() => _errorMessage = result.message);
        return;
      }

      if (result is RegisterSuccess) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => VerifikasiPage(account: result.account),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _onResend() async {
    if (_resending || _cooldownSeconds > 0) return;

    setState(() {
      _resending = true;
      _errorMessage = null;
    });

    try {
      final result = await AuthService.instance.resendRegisterOtp(
        email: widget.email,
      );

      if (!mounted) return;

      if (result is RegisterFailure) {
        setState(() => _errorMessage = result.message);
        return;
      }

      if (result is RegisterOtpSent) {
        for (final controller in _controllers) {
          controller.clear();
        }
        _focusNodes.first.requestFocus();
        _startCooldown(result.resendCooldown);
        _startExpiryTimer(result.expiresIn);

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Kode OTP baru telah dikirim ke email Anda.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kInk),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: _kOrangeSoft,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _kOrange.withValues(alpha: 0.25),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.mark_email_read_outlined,
                        size: 34,
                        color: _kOrange,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Verifikasi Email',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: _kInk,
                    ),
                  ),
                  const SizedBox(height: 10),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        height: 1.6,
                        color: _kMuted,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Kami telah mengirimkan kode OTP 6 digit ke\n',
                        ),
                        TextSpan(
                          text: widget.email,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _kInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _expirySeconds > 0
                        ? 'Kode berlaku ${_formatSeconds(_expirySeconds)}. Cek folder Inbox atau Spam.'
                        : 'Kode OTP kedaluwarsa. Silakan kirim ulang kode baru.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _expirySeconds > 0
                          ? _kMuted
                          : const Color(0xFFDC2626),
                      fontWeight: _expirySeconds > 0
                          ? FontWeight.w400
                          : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // 6 kotak input OTP
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(_otpLength, (index) {
                      final hasValue = _controllers[index].text.isNotEmpty;
                      return SizedBox(
                        width: 48,
                        height: 56,
                        child: Focus(
                          onKeyEvent: (_, event) =>
                              _onDigitKeyEvent(index, event),
                          child: TextField(
                            controller: _controllers[index],
                            focusNode: _focusNodes[index],
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            textInputAction: index == _otpLength - 1
                                ? TextInputAction.done
                                : TextInputAction.next,
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: _kInk,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              counterText: '',
                              contentPadding: EdgeInsets.zero,
                              filled: true,
                              fillColor: hasValue
                                  ? _kOrangeSoft
                                  : const Color(0xFFF9FAFB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE5E7EB),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: hasValue
                                      ? _kOrange.withValues(alpha: 0.6)
                                      : const Color(0xFFE5E7EB),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _kOrange,
                                  width: 1.8,
                                ),
                              ),
                            ),
                            onChanged: (value) => _onDigitChanged(index, value),
                            onSubmitted: (_) {
                              if (_isComplete) _onVerify();
                            },
                          ),
                        ),
                      );
                    }),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: (_verifying || _resending)
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        'Salah email? Ganti email',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 18,
                            color: Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: const Color(0xFFDC2626),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Tombol Verifikasi
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: (_verifying || !_isComplete) ? null : _onVerify,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kOrange,
                        disabledBackgroundColor: _kOrange.withValues(alpha: 0.45),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _verifying
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Verifikasi & Aktifkan Akun',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Kirim Ulang OTP
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Belum menerima kode? ',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: _kMuted,
                        ),
                      ),
                      if (_cooldownSeconds > 0)
                        Text(
                          'Kirim ulang (${_formatSeconds(_cooldownSeconds)})',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: _resending ? null : _onResend,
                          child: Text(
                            _resending ? 'Mengirim...' : 'Kirim Ulang',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _kOrangeDeep,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: (_verifying || _resending)
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        'Salah email? Ganti email',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
