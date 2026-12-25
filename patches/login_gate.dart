import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'widgets.dart';

/// A lightweight per-launch DucksConnect access step. Credentials are only
/// used locally to derive the URL; neither value is persisted or transmitted
/// separately from the SHA-256 path.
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
    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = isFa
          ? 'نام کاربری و رمز عبور را وارد کنید.'
          : 'Enter your username and password.');
      return;
    }

    // The requested format is the exact concatenation, without a separator.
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

  @override
  Widget build(BuildContext context) {
    if (_entered) return widget.child;
    final theme = Theme.of(context);
    final isFa = Localizations.localeOf(context).languageCode == 'fa';
    final direction = isFa ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(Icons.egg_alt_rounded,
                            size: 58, color: theme.colorScheme.primary),
                        const SizedBox(height: 14),
                        Text(
                          'DucksConnect',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isFa
                              ? 'برای ادامه، با حساب DucksConnect وارد شوید.'
                              : 'Sign in with your DucksConnect account to continue.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _username,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            labelText: isFa ? 'نام کاربری' : 'Username',
                            prefixIcon: const Icon(Icons.person_outline),
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _password,
                          obscureText: !_showPassword,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _continue(),
                          decoration: InputDecoration(
                            labelText: isFa ? 'رمز عبور' : 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                  () => _showPassword = !_showPassword),
                              icon: Icon(_showPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(color: theme.colorScheme.error),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: _opening ? null : _continue,
                          icon: _opening
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.open_in_browser_rounded),
                          label: Text(isFa
                              ? 'ورود و باز کردن صفحه حساب'
                              : 'Sign in and open account page'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isFa
                              ? 'صفحه حساب در مرورگر باز می‌شود. ورود به Mozilla را خودتان انجام دهید.'
                              : 'The account page opens in your browser. Complete Mozilla sign-in yourself.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'DuckWorks',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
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
