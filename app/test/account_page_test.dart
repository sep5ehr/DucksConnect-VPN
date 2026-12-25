import 'package:ducks_connect/core/account_page.dart';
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
      final login = parseAccountPage(result)!;
      expect(login.email, 'a@example.com');
      expect(login.password, 'p |"w');
    }
  });

  test('no account is no account', () {
    for (final result in ['', '""', 'null', 'a|', '|b', null]) {
      expect(parseAccountPage(result), isNull);
    }
  });
}
