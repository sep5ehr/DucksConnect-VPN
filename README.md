# DucksConnect

VPN client by DuckWorks. Sign in with the username and password you were given.

## Account pages

At every start the app opens `https://ducks.gt.tc/vpn/<hash>`, where the hash is
SHA-256 of the username followed by the password. The page holds:

```html
<main id="source-content">
  <div class="source-line">user@example.com</div>
  <div class="source-line">secret</div>
</main>
```

To revoke a user, remove the page and change the Mozilla account's password.

## License and origin

DucksConnect is a modified version of
[Arman VPN](https://github.com/armanlife/arman-vpn-client) (changed December 2026),
under the GPL-3.0 (see `LICENSE`). It is not affiliated with or endorsed by
Mozilla, Fastly or the Arman VPN authors.
