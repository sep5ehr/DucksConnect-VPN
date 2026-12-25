import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import 'widgets.dart';

/// Per-launch DucksConnect access step. The credentials are used locally
/// only to derive the requested SHA-256 URL and are not persisted.
class DucksConnectLoginGate extends StatefulWidget {
  const DucksConnectLoginGate({super.key, required this.child});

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

  Future<void> _continue() async {
    if (_opening) return;
    final username = _username.text;
    final password = _password.text;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    if (username.trim().isEmpty || password.isEmpty) {
      setState(() => _error = isFa
          ? 'نام کاربری و رمز عبور را وارد کنید.'
          : 'Enter your username and password.');
      return;
    }

    final hash = sha256.convert(utf8.encode('$username$password')).toString();
    final url = 'https://ducks.gt.tc/vpn/$hash';
    setState(() {
      _opening = true;
      _error = null;
    });

    try {
      await openLink(context, url);
      if (!mounted) return;
      _password.clear();
      setState(() {
        _entered = true;
        _opening = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _opening = false;
        _error = isFa
            ? 'باز کردن صفحه ممکن نشد. اتصال اینترنت را بررسی کنید.'
            : 'Could not open the account page. Check your connection.';
      });
    }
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
                      const Icon(Icons.flutter_dash_rounded,
                          size: 62, color: _navy),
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
                      const SizedBox(height: 12),
                      Text(
                        isFa
                            ? 'صفحه حساب در مرورگر باز می‌شود. ورود به حساب سرویس را خودتان انجام دهید.'
                            : 'Your account page opens in the browser. Complete the service sign-in yourself.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF536575), fontSize: 12),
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
