import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart' as wf;
import 'package:webview_windows/webview_windows.dart' as ww;

/// The DucksConnect panel. Each user has a page at `<panel>/<hash>`, where
/// hash is SHA-256(username + password), with no separator. The page holds
/// the account in two lines, the email and then the password:
///
///     <main id="source-content">
///       <div class="source-line">user@example.com</div>
///       <div class="source-line">secret</div>
///     </main>
///
/// Removing the page (or the lines) revokes the user at the app's next start.
const accountPanel = 'https://ducks.gt.tc/vpn';

class AccountLogin {
  const AccountLogin(this.email, this.password);

  final String email;
  final String password;
}

Uri accountPageUri(String username, String password) {
  final hash = sha256.convert(utf8.encode('$username$password'));
  // The query keeps a cached copy from outliving a revoked page.
  return Uri.parse(
    '$accountPanel/$hash?t=${DateTime.now().millisecondsSinceEpoch}',
  );
}

const _readScript = '''
(function () {
  if (location.hostname !== 'ducks.gt.tc') return '';
  var lines = Array.prototype.map.call(
      document.querySelectorAll('#source-content .source-line'),
      function (el) { return String(el.textContent || '').trim(); })
      .filter(function (t) { return t; });
  if (lines.length < 2 || lines[0].indexOf('@') < 1) return '';
  return encodeURIComponent(lines[0]) + '|' + encodeURIComponent(lines[1]);
})()
''';

/// The account in what the page's script handed back; null for none.
@visibleForTesting
AccountLogin? parseAccountPage(Object? result) {
  // Android hands a JavaScript string back quoted, as JSON.
  var text = '$result';
  if (text.startsWith('"') && text.endsWith('"')) {
    text = text.substring(1, text.length - 1);
  }
  final parts = text.split('|');
  if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) return null;
  return AccountLogin(
    Uri.decodeComponent(parts[0]),
    Uri.decodeComponent(parts[1]),
  );
}

Future<AccountLogin?> _poll(Future<Object?> Function() run) async {
  final deadline = DateTime.now().add(const Duration(seconds: 25));
  while (DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    try {
      final login = parseAccountPage(await run());
      if (login != null) return login;
    } on Exception {
      // The page is still loading or reloading.
    }
  }
  return null;
}

/// Reads the user's page; null when it holds no account (wrong username or
/// password, access revoked, or the panel did not answer in time).
///
/// A hidden web view is used because free hosts may answer a plain request
/// with a script that only a browser can pass.
Future<AccountLogin?> readAccountPage(Uri page) async {
  if (Platform.isAndroid || Platform.isMacOS) {
    final view = wf.WebViewController();
    await view.setJavaScriptMode(wf.JavaScriptMode.unrestricted);
    await view.loadRequest(page);
    try {
      return await _poll(() => view.runJavaScriptReturningResult(_readScript));
    } finally {
      await view.loadRequest(Uri.parse('about:blank'));
    }
  }
  if (Platform.isWindows) {
    final view = ww.WebviewController();
    await view.initialize();
    try {
      await view.loadUrl('$page');
      return await _poll(() => view.executeScript(_readScript));
    } finally {
      await view.dispose();
    }
  }
  return _readPlain(page);
}

/// Linux has no web view here: a plain request, reading the two lines.
Future<AccountLogin?> _readPlain(Uri page) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final response = await (await client.getUrl(page)).close();
    if (response.statusCode != 200) return null;
    final html = await response.transform(utf8.decoder).join();
    final lines = RegExp('class=["\']source-line["\'][^>]*>([^<]*)<')
        .allMatches(html)
        .map((m) => _unescape(m.group(1)!.trim()))
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.length < 2 || lines[0].indexOf('@') < 1) return null;
    return AccountLogin(lines[0], lines[1]);
  } finally {
    client.close(force: true);
  }
}

String _unescape(String text) => text
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#039;', "'")
    .replaceAll('&amp;', '&');
