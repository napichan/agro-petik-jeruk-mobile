import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

import '../../data/datasources/auth_service.dart';

/// Implementasi tombol Google resmi Google Identity Services (GIS) untuk Web.
/// Menggunakan [web.renderButton] agar tidak pernah diblokir popup blocker browser.
Widget buildPlatformGoogleSignInButton({
  required VoidCallback? onPressed,
  required ValueChanged<String?> onWebIdToken,
  required ValueChanged<String> onWebError,
  required String label,
  required bool isSignUp,
  required bool disabled,
}) {
  return _WebGoogleSignInButton(
    onIdToken: onWebIdToken,
    onError: onWebError,
    isSignUp: isSignUp,
    disabled: disabled,
  );
}

class _WebGoogleSignInButton extends StatefulWidget {
  const _WebGoogleSignInButton({
    required this.onIdToken,
    required this.onError,
    required this.isSignUp,
    required this.disabled,
  });

  final ValueChanged<String?> onIdToken;
  final ValueChanged<String> onError;
  final bool isSignUp;
  final bool disabled;

  @override
  State<_WebGoogleSignInButton> createState() => _WebGoogleSignInButtonState();
}

class _WebGoogleSignInButtonState extends State<_WebGoogleSignInButton> {
  late final Future<void> _initFuture;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _initFuture = AuthService.instance.warmUpGoogleSignIn();
    _subscription = GoogleSignIn.instance.authenticationEvents.listen(
      _handleAuthenticationEvent,
      onError: (Object error) {
        if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
        if (error is GoogleSignInException &&
            (error.code == GoogleSignInExceptionCode.canceled ||
                error.code == GoogleSignInExceptionCode.interrupted)) {
          return;
        }
        widget.onError('Gagal masuk dengan Google: $error');
      },
    );
  }

  void _handleAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;

    if (event is GoogleSignInAuthenticationEventSignIn) {
      final idToken = event.user.authentication.idToken;
      widget.onIdToken(idToken);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 50,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final buttonWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth.clamp(220.0, 400.0)
                : 340.0;

            return IgnorePointer(
              ignoring: widget.disabled,
              child: Opacity(
                opacity: widget.disabled ? 0.55 : 1.0,
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: Center(
                    child: web.renderButton(
                      configuration: web.GSIButtonConfiguration(
                        type: web.GSIButtonType.standard,
                        theme: web.GSIButtonTheme.outline,
                        size: web.GSIButtonSize.large,
                        shape: web.GSIButtonShape.rectangular,
                        text: widget.isSignUp
                            ? web.GSIButtonText.signupWith
                            : web.GSIButtonText.continueWith,
                        minimumWidth: buttonWidth,
                        locale: 'id',
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
