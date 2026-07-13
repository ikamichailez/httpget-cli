#!/usr/bin/env bash

http_set_defaults() {
  HTTP_TIMEOUT=10
  HTTP_CONNECT_TIMEOUT=3
  HTTP_USER_AGENT='httpget/0.1'
  HTTP_WRITE_FORMAT='%{http_code} %{time_total} %{url_effective}'
}

http_load_config() {
  local file=$1
  local key
  local value

  http_set_defaults
  [[ -r $file ]] || return 1

  while IFS= read -r key && IFS= read -r value; do
    case $key in
      timeout)
        HTTP_TIMEOUT=$value
        ;;
      connect_timeout)
        HTTP_CONNECT_TIMEOUT=$value
        ;;
      user_agent)
        HTTP_USER_AGENT=$value
        ;;
      *)
        ;;
    esac
  done < <(awk -F: '
    /^[[:space:]]*"[a-z_]+"[[:space:]]*:/ {
      key = $1
      val = $2
      gsub(/[",[:space:]]/, "", key)
      sub(/^[[:space:]]+/, "", val)
      sub(/[[:space:]]+$/, "", val)
      gsub(/[",]/, "", val)
      print key
      print val
    }
  ' "$file")
}

http_validate_url() {
  local url=$1
  [[ $url =~ ^https?://[^[:space:]]+$ ]]
}

http_run() {
  local url=$1
  local -a args

  command -v curl >/dev/null 2>&1 || {
    printf 'httpget: curl not found\n' >&2
    return 127
  }

  args=(
    --silent
    --show-error
    --location
    --max-time "$HTTP_TIMEOUT"
    --connect-timeout "$HTTP_CONNECT_TIMEOUT"
    --user-agent "$HTTP_USER_AGENT"
    --output /dev/null
    --write-out "$HTTP_WRITE_FORMAT"
  )

  curl "${args[@]}" "$url"
}
