import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../pages/legal_document_page.dart';

const Color _kOrange = Color(0xFFF97316);
const Color _kInk = Color(0xFF1A202C);
const Color _kMuted = Color(0xFF6B7280);

/// Checkbox persetujuan Syarat & Ketentuan + Kebijakan Privasi dengan
/// sorotan error visual dan navigasi ke halaman dokumen lengkap.
class TermsAgreementCheckbox extends StatefulWidget {
  const TermsAgreementCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.showError = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final bool showError;

  @override
  State<TermsAgreementCheckbox> createState() => _TermsAgreementCheckboxState();
}

class _TermsAgreementCheckboxState extends State<TermsAgreementCheckbox> {
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => _openLegalPage(LegalDocumentType.terms);

  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => _openLegalPage(LegalDocumentType.privacy);

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _openLegalPage(LegalDocumentType type) async {
    final agreed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LegalDocumentPage(type: type)),
    );

    if (agreed == true && mounted) {
      widget.onChanged(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.showError && !widget.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: hasError ? 10 : 0,
            vertical: hasError ? 8 : 0,
          ),
          decoration: BoxDecoration(
            color: hasError ? const Color(0xFFFEF2F2) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: hasError
                ? Border.all(color: const Color(0xFFFCA5A5))
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: widget.value,
                  activeColor: _kOrange,
                  side: BorderSide(
                    color: hasError
                        ? const Color(0xFFDC2626)
                        : Colors.grey.shade400,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  onChanged: (val) => widget.onChanged(val ?? false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => widget.onChanged(!widget.value),
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _kMuted,
                        height: 1.45,
                      ),
                      children: [
                        const TextSpan(text: 'Saya menyetujui '),
                        TextSpan(
                          text: 'Syarat & Ketentuan',
                          recognizer: _termsTap,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _kInk,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        const TextSpan(text: ' serta '),
                        TextSpan(
                          text: 'Kebijakan Privasi',
                          recognizer: _privacyTap,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700,
                            color: _kInk,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        const TextSpan(text: ' Agro Wisata Petik Jeruk.'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            'Wajib dicentang sebelum masuk atau daftar.',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFDC2626),
            ),
          ),
        ],
      ],
    );
  }
}
