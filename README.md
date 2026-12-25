# DucksConnect

VPN client by DuckWorks for Android and Windows. Sign in with the username and
password you were given.

## Account pages

At every start the app opens `https://ducks.gt.tc/vpn/<hash>`, where the hash is
SHA-256 of the username followed by the password. The page holds:

```html
<main id="source-content">
  <div class="source-line">account email</div>
  <div class="source-line">account password</div>
</main>
```

To revoke a user, remove the page and change that account's password.

License: GPL-3.0, see `LICENSE` and `NOTICE`.
