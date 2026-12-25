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
/// For a stopped subscription the page says «این کاربر غیر فعال است», for an
/// expired one «این کاربر منقضی شده است». Either, or removing the page,
/// revokes the user at the app's next start.
const accountPanel = 'https://ducks.gt.tc/vpn';

class AccountLogin {
  const AccountLogin(this.email, this.password);

  final String email;
  final String password;
}

/// What the panel says about a user.
enum PanelStatus { ok, notFound, inactive, expired }

/// A user's page, read: [login] is set exactly when [status] is ok.
class AccountPage {
  const AccountPage(this.status, [this.login]);

  final PanelStatus status;
  final AccountLogin? login;
}

Uri accountPageUri(String username, String password) {
  final hash = sha256.convert(utf8.encode('$username$password'));
  // The query keeps a cached copy from outliving a revoked page.
  return Uri.parse(
    '$accountPanel/$hash?t=${DateTime.now().millisecondsSinceEpoch}',
  );
}

/// Run in the page: 'inactive' or 'expired' when it says so, the two lines
/// when it holds them, 'none' when it has loaded without any of these, and ''
/// while there is nothing to tell yet.
@visibleForTesting
const readAccountScript = r'''
(function () {
  if (location.hostname !== 'ducks.gt.tc') return '';
  var body = document.body;
  // Spaces, half-spaces and the Arabic forms of two letters do not matter.
  var said = String((body && (body.innerText || body.textContent)) || '')
      .replace(/\u064a/g, '\u06cc')
      .replace(/\u0643/g, '\u06a9')
      .replace(/[\s\u200c]/g, '');
  if (said.indexOf('اینکاربرغیرفعالاست') >= 0) return 'inactive';
  if (said.indexOf('اینکاربرمنقضیشدهاست') >= 0) return 'expired';
  var lines = Array.prototype.map.call(
      document.querySelectorAll('#source-content .source-line'),
      function (el) { return String(el.textContent || '').trim(); })
      .filter(function (t) { return t; });
  if (lines.length >= 2 && lines[0].indexOf('@') > 0) {
    return encodeURIComponent(lines[0]) + '|' + encodeURIComponent(lines[1]);
  }
  return document.readyState === 'complete' ? 'none' : '';
})()
''';

/// What the script handed back; null while there is nothing to tell. 'none'
/// is left to the caller, which waits for it to last.
@visibleForTesting
AccountPage? parseAccountPage(Object? result) {
  // Android hands a JavaScript string back quoted, as JSON.
  var text = '$result';
  if (text.startsWith('"') && text.endsWith('"')) {
    text = text.substring(1, text.length - 1);
  }
  if (text == 'inactive') return const AccountPage(PanelStatus.inactive);
  if (text == 'expired') return const AccountPage(PanelStatus.expired);
  final parts = text.split('|');
  if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) return null;
  return AccountPage(
    PanelStatus.ok,
    AccountLogin(
      Uri.decodeComponent(parts[0]),
      Uri.decodeComponent(parts[1]),
    ),
  );
}

const _notFound = AccountPage(PanelStatus.notFound);

Future<AccountPage> _poll(Future<Object?> Function() run) async {
  final deadline = DateTime.now().add(const Duration(seconds: 25));
  // A free host's browser check loads a page of its own first, then moves
  // on: only a page that stays without an account for a while has none.
  var empty = 0;
  while (DateTime.now().isBefore(deadline) && empty < 8) {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    try {
      final result = await run();
      final page = parseAccountPage(result);
      if (page != null) return page;
      empty = '$result'.contains('none') ? empty + 1 : 0;
    } on Exception {
      // The page is still loading or reloading.
      empty = 0;
    }
  }
  return _notFound;
}

/// Reads the user's page. It is not found with a wrong username or password,
/// a removed page, or a panel that did not answer in time.
///
/// A hidden web view is used because free hosts may answer a plain request
/// with a script that only a browser can pass.
Future<AccountPage> readAccountPage(Uri page) async {
  if (Platform.isAndroid || Platform.isMacOS) {
    final view = wf.WebViewController();
    await view.setJavaScriptMode(wf.JavaScriptMode.unrestricted);
    await view.loadRequest(page);
    try {
      return await _poll(() => view.runJavaScriptReturningResult(readAccountScript));
    } finally {
      await view.loadRequest(Uri.parse('about:blank'));
    }
  }
  if (Platform.isWindows) {
    final view = ww.WebviewController();
    await view.initialize();
    try {
      await view.loadUrl('$page');
      return await _poll(() => view.executeScript(readAccountScript));
    } finally {
      await view.dispose();
    }
  }
  return _readPlain(page);
}

/// Linux has no web view here: a plain request, reading the same.
Future<AccountPage> _readPlain(Uri page) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final response = await (await client.getUrl(page)).close();
    if (response.statusCode != 200) return _notFound;
    final html = await response.transform(utf8.decoder).join();
    final said = html
        .replaceAll('\u064a', '\u06cc')
        .replaceAll('\u0643', '\u06a9')
        .replaceAll(RegExp(r'<[^>]*>|[\s\u200c]|&zwnj;|&nbsp;'), '');
    if (said.contains('اینکاربرغیرفعالاست')) {
      return const AccountPage(PanelStatus.inactive);
    }
    if (said.contains('اینکاربرمنقضیشدهاست')) {
      return const AccountPage(PanelStatus.expired);
    }
    final lines = RegExp('class=["\']source-line["\'][^>]*>([^<]*)<')
        .allMatches(html)
        .map((m) => _unescape(m.group(1)!.trim()))
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.length < 2 || lines[0].indexOf('@') < 1) return _notFound;
    return AccountPage(PanelStatus.ok, AccountLogin(lines[0], lines[1]));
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
