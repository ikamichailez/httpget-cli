#!/usr/bin/env bash
set -u

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
. "$ROOT_DIR/lib/http_helpers.sh"

failures=0
checks=0

assert_eq() {
  local expected=$1
  local actual=$2
  local label=$3

  checks=$((checks + 1))
  if [[ $expected != "$actual" ]]; then
    printf 'not ok - %s\n  expected: %s\n  actual:   %s\n' "$label" "$expected" "$actual" >&2
    failures=$((failures + 1))
  else
    printf 'ok - %s\n' "$label"
  fi
}

test_defaults() {
  http_set_defaults
  assert_eq '10' "$HTTP_TIMEOUT" 'default timeout'
  assert_eq 'httpget/0.1' "$HTTP_USER_AGENT" 'default agent'
}

test_config() {
  local dir
  local file

  dir=$(mktemp -d)
  file=$dir/httpget.json
  cat >"$file" <<'JSON'
{
  "timeout": 7,
  "connect_timeout": 2,
  "user_agent": "probe/2"
}
JSON
  http_load_config "$file"
  assert_eq '7' "$HTTP_TIMEOUT" 'config timeout'
  assert_eq '2' "$HTTP_CONNECT_TIMEOUT" 'config connect timeout'
  assert_eq 'probe/2' "$HTTP_USER_AGENT" 'config user agent'
  rm -rf "$dir"
}

test_url_validation() {
  if http_validate_url 'https://example.test/path'; then
    assert_eq 'valid' 'valid' 'https url accepted'
  else
    assert_eq 'valid' 'invalid' 'https url accepted'
  fi

  if http_validate_url 'ftp://example.test'; then
    assert_eq 'invalid' 'valid' 'ftp url rejected'
  else
    assert_eq 'invalid' 'invalid' 'ftp url rejected'
  fi
}

test_run_with_stub() {
  local dir
  local output

  dir=$(mktemp -d)
  output=$dir/out
  cat >"$dir/curl" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >"$STUB_LOG"
printf '204 0.012 https://example.test/ok\n'
STUB
  chmod +x "$dir/curl"

  (
    STUB_LOG=$output
    export STUB_LOG
    PATH="$dir:$PATH"
    export PATH
    http_run 'https://example.test/ok'
  ) >"$dir/result"

  assert_eq '204 0.012 https://example.test/ok' "$(cat "$dir/result")" 'stub output'
  assert_eq '1' "$(grep -c -- '--max-time 10' "$output")" 'timeout flag passed'
  rm -rf "$dir"
}

test_entrypoint_help() {
  local output

  if output=$("$ROOT_DIR/bin/httpget" --help); then
    case $output in
      usage:*) assert_eq 'usage' 'usage' 'help usage line' ;;
      *) assert_eq 'usage' 'other' 'help usage line' ;;
    esac
  else
    assert_eq '0' '1' 'help exits zero'
  fi
}

test_defaults
test_config
test_url_validation
test_run_with_stub
test_entrypoint_help

if ((failures > 0)); then
  printf '%s checks, %s failures\n' "$checks" "$failures" >&2
  exit 1
fi
printf '%s checks passed\n' "$checks"
