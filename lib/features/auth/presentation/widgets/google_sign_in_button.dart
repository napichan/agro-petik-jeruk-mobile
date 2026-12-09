import 'package:flutter/material.dart';

import 'google_sign_in_button_stub.dart'
    if (dart.library.js_interop) 'google_sign_in_button_web.dart';

/// Tombol autentikasi Google lintas platform.
/// - Di Web: merender tombol resmi Google Identity Services (anti popup-blocker).
/// - Di Mobile/Desktop: merender tombol OutlinedButton kustom.
/// Jika [onBlockedTap] diisi, klik pada tombol akan memanggil [onBlockedTap]
/// tanpa membuka popup Google (misalnya saat Syarat & Ketentuan belum dicentang).
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    required this.onWebIdToken,
    required this.onWebError,
    this.onBlockedTap,
    this.label = 'Masuk dengan Google',
    this.isSignUp = false,
    this.disabled = false,
  });

  final VoidCallback? onPressed;
  final ValueChanged<String?> onWebIdToken;
  final ValueChanged<String> onWebError;
  final VoidCallback? onBlockedTap;
  final String label;
  final bool isSignUp;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final button = buildPlatformGoogleSignInButton(
      onPressed: onPressed,
      onWebIdToken: onWebIdToken,
      onWebError: onWebError,
      label: label,
      isSignUp: isSignUp,
      disabled: disabled,
    );

    if (onBlockedTap == null) return button;

    return Stack(
      children: [
        Opacity(
          opacity: 0.6,
          child: AbsorbPointer(child: button),
        ),
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: disabled ? null : onBlockedTap,
          ),
        ),
      ],
    );
  }
}
