import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/account_page.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import 'signin_dialog.dart';
import 'widgets.dart';

/// Asked at every start of the app: the username and password lead to the
/// user's page on the DucksConnect panel, and the Mozilla account on it is
/// signed in. The accounts of the start before are removed first, so a
/// revoked user is left with none.
class DucksConnectLoginGate extends StatefulWidget {
  const DucksConnectLoginGate({
    super.key,
    required this.core,
    required this.child,
  });

  final CoreController core;
  final Widget child;

  @override
  State<DucksConnectLoginGate> createState() => _DucksConnectLoginGateState();
}

class _DucksConnectLoginGateState extends State<DucksConnectLoginGate> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _opening = false;
  bool _entered = false;
  String? _error;

  static const _navy = Color(0xFF1A2B3C);
  static const _yellow = Color(0xFFFFD93D);
  static const _cream = Color(0xFFFFFDF5);

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _startLock = _lock()..ignore();
  }

  /// The lock of this start: a sign-in waits for it, so the two never
  /// remove accounts at once.
  late final Future<void> _startLock;

  /// The core, once it answers.
  Future<CoreApi> _api() async {
    for (var i = 0; i < 100; i++) {
      final api = widget.core.api;
      if (api != null) return api;
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    throw Exception('the core does not answer');
  }

  /// Turns the VPN off and forgets every account.
  Future<void> _lock() async {
    final api = await _api();
    await api.setPower(false);
    for (final account in (await api.accounts()).accounts) {
      await api.removeAccount(account.id);
    }
    await widget.core.refresh(accountsToo: true);
  }

  Future<bool> _signIn(MozillaLogin login) async {
    final api = await _api();
    var state = await api.startSignIn(login.email, login.password);
    while (!state.finished && state.step == SignInStep.working) {
      await Future<void>.delayed(const Duration(seconds: 1));
      state = await api.signInState(state.id);
    }
    if (!state.finished) {
      // Mozilla asks for a code or a CAPTCHA.
      if (!mounted) return false;
      await showSignInDialog(context, widget.core, started: state);
    }
    return (await api.accounts()).accounts.isNotEmpty;
  }

  Future<void> _continue() async {
    if (_opening) return;
    final username = _username.text.trim();
    final password = _password.text;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = isFa
          ? 'نام کاربری و رمز عبور را وارد کنید.'
          : 'Enter your username and password.');
      return;
    }
    setState(() {
      _opening = true;
      _error = null;
    });

    String? error;
    try {
      await _startLock.catchError((Object _) {});
      await _lock();
      final login = await readAccountPage(accountPageUri(username, password));
      if (login == null) {
        error = isFa
            ? 'ورود ممکن نشد. نام کاربری و رمز را بررسی کنید.'
            : 'Sign-in failed. Check your username and password.';
      } else if (!await _signIn(login)) {
        error = isFa
            ? 'اتصال به حساب ناموفق بود. دوباره تلاش کنید.'
            : 'Could not sign in to the account. Try again.';
      } else {
        await widget.core.refresh(accountsToo: true);
      }
    } catch (_) {
      error = isFa
          ? 'خطا در اتصال. اینترنت را بررسی کنید.'
          : 'Connection error. Check your internet.';
    }
    if (!mounted) return;
    if (error == null) _password.clear();
    setState(() {
      _opening = false;
      _entered = error == null;
      _error = error;
    });
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: _navy),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
    constraints: const BoxConstraints(minHeight: 58, maxHeight: 58),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD8E1E8)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFD8E1E8)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _navy, width: 1.6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_entered) return widget.child;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    return Directionality(
      textDirection: isFa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _cream,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9E8),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFFFE7A0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppLogo(size: 72)),
                      const SizedBox(height: 12),
                      const Text(
                        'DucksConnect',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _navy,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isFa
                            ? 'برای ادامه، با حساب DucksConnect وارد شوید.'
                            : 'Sign in with your DucksConnect account to continue.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _navy, fontSize: 14),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        height: 58,
                        child: TextField(
                          controller: _username,
                          maxLines: 1,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          style: const TextStyle(color: _navy),
                          decoration: _decoration(
                            label: isFa ? 'نام کاربری' : 'Username',
                            icon: Icons.person_outline_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 58,
                        child: TextField(
                          controller: _password,
                          maxLines: 1,
                          obscureText: !_showPassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _continue(),
                          style: const TextStyle(color: _navy),
                          decoration: _decoration(
                            label: isFa ? 'رمز عبور' : 'Password',
                            icon: Icons.lock_outline_rounded,
                            suffix: IconButton(
                              onPressed: () => setState(
                                  () => _showPassword = !_showPassword),
                              icon: Icon(_showPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              color: _navy,
                            ),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFE74C3C)),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _opening ? null : _continue,
                          icon: _opening
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.login_rounded),
                          label: Text(isFa ? 'ورود' : 'Sign in'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _yellow,
                            foregroundColor: _navy,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'DuckWorks',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF718096), fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
