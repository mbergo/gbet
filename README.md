Gamebet
===

Gamebet private repo

Administration
===

The `/admin` and `/admin/resque` interfaces require HTTPS and HTTP Basic authentication.
Set `ADMIN_USERNAME` and `ADMIN_PASSWORD` in the environment of the web process.
Both variables must contain non-empty values before an administrator can authenticate.
The `ADMIN_USERNAME` value cannot contain a colon.
Requests over HTTP receive a 403 response.
