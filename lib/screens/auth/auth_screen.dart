import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

enum _Mode { signIn, signUp }

/// Combined sign-in / sign-up screen.
///
/// Styled after a "sports schedule" hero pattern: a full-bleed dark hero with a
/// brand mark, a bold uppercase headline and a tilted preview card, fronted by
/// a white rounded bottom sheet that holds the form. The sheet is intentionally
/// always-light (it sits over the dark hero) regardless of app brightness.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // Sheet palette — fixed dark-on-white so contrast holds over the dark hero.
  static const Color _sheetBg = Color(0xFFFFFFFF);
  static const Color _sheetInk = Color(0xFF15131C);
  static const Color _sheetMuted = Color(0xFF6B6776);
  static const Color _sheetLine = Color(0xFFD9D5CD);
  static const Color _sheetHint = Color(0xFFB9B6C0);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  _Mode _mode = _Mode.signIn;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  bool get _isSignUp => _mode == _Mode.signUp;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _mode = _isSignUp ? _Mode.signIn : _Mode.signUp;
      _error = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_isSignUp) {
        await widget.auth.signUp(
          email: _email.text,
          password: _password.text,
          name: _name.text,
        );
      } else {
        await widget.auth.signIn(
          email: _email.text,
          password: _password.text,
        );
      }
      // On success the AuthGate stream swaps this screen out — nothing to do.
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF15131C),
      body: Stack(
        children: <Widget>[
          // Full-bleed dark hero gradient.
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0xFF2A2440),
                    Color(0xFF1C1928),
                    Color(0xFF15131C),
                  ],
                ),
              ),
            ),
          ),
          // Hero content (brand, headline, tilted preview) in the top region.
          const SafeArea(
            bottom: false,
            child: _Hero(),
          ),
          // Form sheet pinned to the bottom; rises above the keyboard.
          Align(
            alignment: Alignment.bottomCenter,
            child: _buildSheet(context),
          ),
        ],
      ),
    );
  }

  // ---- Bottom sheet ---------------------------------------------------------
  Widget _buildSheet(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final double safeBottom = MediaQuery.of(context).padding.bottom;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _sheetBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 30,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl + safeBottom + bottomInset,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  _isSignUp ? 'CREATE ACCOUNT' : 'WELCOME BACK',
                  style: const TextStyle(
                    color: _sheetInk,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _isSignUp
                      ? 'Manage tasks, focus and money — with an AI coach.'
                      : 'Sign in to continue to T-Manager.',
                  style: const TextStyle(
                    color: _sheetMuted,
                    fontSize: 16,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (_isSignUp) ...<Widget>[
                  _field(
                    label: 'Name',
                    child: TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      style: _inputStyle,
                      cursorColor: _sheetInk,
                      decoration: _decoration('Your name'),
                      validator: (String? v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Enter your name'
                              : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _field(
                  label: 'Email',
                  child: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const <String>[AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    style: _inputStyle,
                    cursorColor: _sheetInk,
                    decoration: _decoration('you@example.com'),
                    validator: _validateEmail,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _field(
                  label: 'Password',
                  child: TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    style: _inputStyle,
                    cursorColor: _sheetInk,
                    decoration: _decoration('••••••••').copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: _sheetMuted,
                          size: 20,
                        ),
                      ),
                    ),
                    validator: (String? v) => (v == null || v.length < 6)
                        ? 'At least 6 characters'
                        : null,
                  ),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  _ErrorBanner(message: _error!),
                ],
                const SizedBox(height: AppSpacing.xl),
                _ContinueButton(
                  label: _isSignUp ? 'Create account' : 'Continue',
                  busy: _busy,
                  onPressed: _busy ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      _isSignUp
                          ? 'Already have an account?'
                          : "Don't have an account?",
                      style: const TextStyle(
                        color: _sheetMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _toggleMode,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.brand,
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      child: Text(_isSignUp ? 'Sign in' : 'Sign up'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({required String label, required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: _sheetMuted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        child,
      ],
    );
  }

  static const TextStyle _inputStyle = TextStyle(
    color: _sheetInk,
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  String? _validateEmail(String? v) {
    final String value = (v ?? '').trim();
    final bool ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
    return ok ? null : 'Enter a valid email';
  }

  InputDecoration _decoration(String hint) {
    UnderlineInputBorder border(Color c, [double w = 1]) =>
        UnderlineInputBorder(borderSide: BorderSide(color: c, width: w));
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _sheetHint,
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      enabledBorder: border(_sheetLine),
      focusedBorder: border(_sheetInk, 2),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 2),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero
// ---------------------------------------------------------------------------
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, AppSpacing.xxl, AppSpacing.xl, 0),
      child: Column(
        children: <Widget>[
          // Brand lockup.
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: <Color>[AppColors.brand, AppColors.brandDark],
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Text(
                'T-Manager',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          // Bold uppercase headline.
          const Text(
            'MASTER\nYOUR DAY',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 46,
              fontWeight: FontWeight.w800,
              height: 0.95,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _PreviewCard(),
        ],
      ),
    );
  }
}

/// A tilted "what's next" preview card that peeks out from behind the sheet.
class _PreviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.06,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[AppColors.brand, AppColors.brandDark],
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x553B2BD0),
              blurRadius: 28,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(Icons.timer_outlined,
                  color: Colors.white, size: 24),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Deep Work',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Focus block · 25 min',
                    style: TextStyle(
                      color: Color(0xFFE7DEFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              'Now',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sheet widgets
// ---------------------------------------------------------------------------
class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF15131C),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF15131C),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(label),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: const Color(0xFFFBE6E7),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline_rounded,
              size: 18, color: AppColors.danger),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
