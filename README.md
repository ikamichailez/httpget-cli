# httpget-cli

Tiny curl wrappers for status and timing checks. `bin/httpget` reads `config/httpget.json`, sends one request, and prints `status time_total url_effective`.

```sh
./bin/httpget https://httpbin.org/status/204
```

Example output:

```text
204 0.123 https://httpbin.org/status/204
```

Exit codes: `0` success, `2` usage or config error.
