import 'package:ducks_connect/core/account_page.dart';
import 'package:ducks_connect/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the page is the SHA-256 of the username and password', () {
    // printf 'duck1pass1' | sha256sum
    final uri = accountPageUri('duck1', 'pass1');
    expect(uri.host, 'ducks.gt.tc');
    expect(uri.path, '/vpn/d8a5503c84734d85c9f7123b07c96da8d8056c05db617d769ef34af73a016c55');
    expect(uri.queryParameters['t'], isNotNull);
  });

  test('the account is read from what the script hands back', () {
    for (final result in [
      'a%40example.com|p%20%7C%22w',
      // Android quotes a string.
      '"a%40example.com|p%20%7C%22w"',
    ]) {
      final page = parseAccountPage(result)!;
      expect(page.status, PanelStatus.ok);
      expect(page.login!.email, 'a@example.com');
      expect(page.login!.password, 'p |"w');
    }
  });

  test('a stopped or expired user is told apart', () {
    expect(parseAccountPage('inactive')!.status, PanelStatus.inactive);
    expect(parseAccountPage('"expired"')!.status, PanelStatus.expired);
  });

  test('nothing to tell yet', () {
    for (final result in ['', '""', 'none', '"none"', 'a|', '|b', null]) {
      expect(parseAccountPage(result), isNull);
    }
  });

  test('the core\'s text is shown without the service\'s names', () {
    expect(
      debrand('Mozilla refused; GET https://vpn.mozilla.org/api'),
      'DucksConnect refused; GET https://account-server/api',
    );
  });
}
