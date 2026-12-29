Gamebet
===

Gamebet private repo

Administration
===

The `/admin` and `/admin/resque` interfaces use HTTP Basic authentication.
Set `ADMIN_USERNAME` and `ADMIN_PASSWORD` in the environment of the web process.
Both variables must contain non-empty values before an administrator can sign in.
Use HTTPS so that clients do not send administrator credentials without encryption.
