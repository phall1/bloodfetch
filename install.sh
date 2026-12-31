#!/bin/sh
# Install or update bloodfetch. Downloads a prebuilt static Linux binary.
# Blood is not required to run it.
#
#   curl -fsSL https://raw.githubusercontent.com/phall1/bloodfetch/main/install.sh | sh
#
# The binary lands in ~/.local/bin (or $BLOODFETCH_PREFIX/bin).
set -eu

REPO="${BLOODFETCH_REPO:-phall1/bloodfetch}"

say() { printf '%s\n' "bloodfetch: $*" >&2; }
die() { printf '%s\n' "bloodfetch: $*" >&2; exit 1; }

[ -n "${HOME:-}" ] || die "HOME is unset"
command -v curl >/dev/null 2>&1 || die "curl is required"

PREFIX="${BLOODFETCH_PREFIX:-$HOME/.local}"
[ -n "$PREFIX" ] || die "BLOODFETCH_PREFIX is empty"
case "$PREFIX" in
  *[!A-Za-z0-9._~/-]*) die "BLOODFETCH_PREFIX may contain only letters, digits, and . _ ~ / -" ;;
esac
BINDIR="$PREFIX/bin"
STATEDIR="${BLOODFETCH_STATE:-$HOME/.local/share/bloodfetch}"

is_sha() {
  printf '%s\n' "$1" | awk '/^[0-9a-f]{40}$/ { found = 1 } END { exit !found }'
}

is_repo_slug() {
  case "$1" in
    ""|*..*|*/*/*|*[!A-Za-z0-9._/-]*) return 1 ;;
    */*)
      owner=${1%%/*}
      name=${1#*/}
      [ -n "$owner" ] && [ -n "$name" ]
      ;;
    *) return 1 ;;
  esac
}

detect_host() {
  platform=$(uname -sm) || die "failed to detect host platform (uname -sm)"
  case "$platform" in
    "Linux x86_64") printf '%s\n' "linux-x86_64" ;;
    "Linux aarch64"|"Linux arm64") printf '%s\n' "linux-arm64" ;;
    *) die "no prebuilt bloodfetch for $platform (supported: Linux x86_64, Linux arm64)" ;;
  esac
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{ print tolower($1) }'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{ print tolower($1) }'
  else
    die "neither sha256sum nor shasum is available"
  fi
}

curl_get() {
  url=$1
  dest=$2
  limit=$3
  case "$url" in
    https://*)
      curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 30 --retry 3 --retry-delay 2 --max-time 180 --max-filesize "$limit" -o "$dest" -- "$url"
      ;;
    http://127.0.0.1:*|http://localhost:*)
      curl -fsSL --connect-timeout 5 --max-time 30 --max-filesize "$limit" -o "$dest" -- "$url"
      ;;
    *)
      die "refusing url: $url"
      ;;
  esac
}

parse_sha256sums() {
  sums_file=$1
  want_name=$2
  found=""
  while IFS= read -r raw_line || [ -n "$raw_line" ]; do
    line=$(printf '%s' "$raw_line" | tr -d '\r')
    case "$line" in
      ""|"#"*) continue ;;
    esac
    digest=$(printf '%s' "$line" | cut -c1-64)
    sep=$(printf '%s' "$line" | cut -c65-66)
    name=$(printf '%s' "$line" | cut -c67-)
    [ "${#digest}" -eq 64 ] || die "malformed SHA256SUMS.txt line"
    case "$digest" in
      *[!0-9a-fA-F]*) die "malformed SHA256SUMS.txt digest" ;;
    esac
    case "$sep" in
      "  "|" *") ;;
      *) die "malformed SHA256SUMS.txt separator" ;;
    esac
    case "$name" in
      ./*) name=${name#./} ;;
    esac
    [ "$name" = "$want_name" ] || continue
    lower=$(printf '%s' "$digest" | tr 'A-F' 'a-f')
    if [ -z "$found" ]; then
      found=$lower
    elif [ "$found" != "$lower" ]; then
      die "conflicting SHA-256 entries for $want_name"
    fi
  done < "$sums_file"
  [ -n "$found" ] || die "SHA256SUMS.txt has no entry for $want_name"
  printf '%s\n' "$found"
}

parse_release_tag_url() {
  url=${1%%[?#]*}
  case "$url" in
    https://github.com/*/releases/tag/*)
      cand=${url##*/releases/tag/}
      case "$cand" in
        ""|*/*) return 1 ;;
        v*) printf '%s\n' "$cand" ;;
        *) return 1 ;;
      esac
      ;;
    *) return 1 ;;
  esac
}

parse_release_tag_json() {
  printf '%s\n' "$1" | tr '\r\n' '  ' | awk '
    {
      if (match($0, /(^|[{, \t])"tag_name"[ \t]*:[ \t]*"v[^"]+"/)) {
        m = substr($0, RSTART, RLENGTH)
        sub(/^.*"tag_name"[ \t]*:[ \t]*"/, "", m)
        sub(/"$/, "", m)
        print m
        exit
      }
    }
  '
}

resolve_latest_tag() {
  r=$1
  tag=""
  latest_url="https://github.com/$r/releases/latest"
  if eff_url=$(curl -fsSLI --proto '=https' --tlsv1.2 --connect-timeout 30 --max-time 60 -o /dev/null -w '%{url_effective}' -- "$latest_url" 2>/dev/null) && [ -n "$eff_url" ]; then
    tag=$(parse_release_tag_url "$eff_url" || true)
  fi
  if [ -z "$tag" ]; then
    body=$(curl -fsSL --proto '=https' --tlsv1.2 --connect-timeout 30 --max-time 60 -H "Accept: application/vnd.github+json" -- "https://api.github.com/repos/$r/releases/latest" || true)
    tag=$(parse_release_tag_json "$body" || true)
  fi
  case "$tag" in
    v*) printf '%s\n' "$tag" ;;
    *) die "could not find a bloodfetch release (supported: Linux x86_64, Linux arm64)" ;;
  esac
}

magic_ok() {
  file=$1
  sig=$(od -An -tx1 -N 4 "$file" | tr -d ' \n' | tr 'A-F' 'a-f')
  [ "$sig" = "7f454c46" ]
}

ensure_on_path() {
  case ":${PATH:-}:" in
    *":$BINDIR:"*) return 0 ;;
  esac
  shell_name=$(basename "${SHELL:-sh}")
  case "$shell_name" in
    zsh) rc="$HOME/.zshrc" ;;
    bash) rc="$HOME/.bashrc" ;;
    *) rc="$HOME/.profile" ;;
  esac
  if [ -f "$rc" ] && grep -F "$BINDIR" "$rc" >/dev/null 2>&1; then
    say "open a new terminal so PATH includes $BINDIR"
    return 0
  fi
  printf '\n# bloodfetch\ncase ":%s:" in *":%s:"*) ;; *) export PATH="%s:$PATH" ;; esac\n' '$PATH' "$BINDIR" "$BINDIR" >> "$rc"
  say "added $BINDIR to PATH in $rc"
  say "open a new terminal, or run: export PATH=\"$BINDIR:\$PATH\""
}

is_repo_slug "$REPO" || die "invalid repository '$REPO': expected owner/repo"
host=$(detect_host)
asset="bloodfetch-$host"

if [ -n "${BLOODFETCH_RELEASE_URL:-}" ]; then
  case "$BLOODFETCH_RELEASE_URL" in
    https://*|http://127.0.0.1:*|http://localhost:*) ;;
    *) die "BLOODFETCH_RELEASE_URL must be https, or http on 127.0.0.1 / localhost" ;;
  esac
  base=${BLOODFETCH_RELEASE_URL%/}
else
  if [ -n "${BLOODFETCH_TAG:-}" ]; then
    case "$BLOODFETCH_TAG" in
      v*) tag=$BLOODFETCH_TAG ;;
      *) die "BLOODFETCH_TAG must look like v0.2.0" ;;
    esac
  else
    tag=$(resolve_latest_tag "$REPO")
  fi
  base="https://github.com/$REPO/releases/download/$tag"
fi

work=""
stage=""
cleanup() {
  if [ -n "$stage" ] && [ -f "$stage" ]; then
    rm -f "$stage"
  fi
  if [ -n "$work" ] && [ -d "$work" ]; then
    rm -rf "$work"
  fi
}
trap cleanup EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM

if [ -d "$BINDIR/bloodfetch" ]; then
  die "$BINDIR/bloodfetch is a directory"
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodfetch-install.XXXXXX")
say "checking $base"
curl_get "$base/revision" "$work/revision" 1000000
sha=$(tr -d '[:space:]' < "$work/revision")
is_sha "$sha" || die "release revision is not a commit sha"

if [ -z "${BLOODFETCH_FORCE:-}" ] && [ -x "$BINDIR/bloodfetch" ] && [ -f "$STATEDIR/revision" ]; then
  have=$(tr -d '[:space:]' < "$STATEDIR/revision")
  if [ "$have" = "$sha" ]; then
    say "already up to date ($sha)"
    exit 0
  fi
fi

mkdir -p "$BINDIR" "$STATEDIR"
stage="$BINDIR/bloodfetch.new.$$"
attempt=0
while [ "$attempt" -lt 2 ]; do
  attempt=$((attempt + 1))
  curl_get "$base/SHA256SUMS.txt" "$work/SHA256SUMS.txt" 1000000
  rm -f "$stage"
  if ! curl_get "$base/$asset" "$stage" 20000000; then
    rm -f "$stage"
    die "no prebuilt binary for $host at $base/$asset"
  fi
  expected=$(parse_sha256sums "$work/SHA256SUMS.txt" "$asset")
  actual=$(sha256_of "$stage")
  if [ "$actual" = "$expected" ]; then
    break
  fi
  if [ "$attempt" -eq 2 ]; then
    rm -f "$stage"
    die "checksum mismatch for $asset"
  fi
  say "checksum mismatch, retrying"
done

if ! magic_ok "$stage"; then
  rm -f "$stage"
  die "downloaded file is not a Linux ELF binary"
fi
chmod 755 "$stage"
smoke=$(env -i PATH="/usr/bin:/bin" HOME="$HOME" "$stage" -V 2>/dev/null || true)
case "$smoke" in
  "bloodfetch "*) ;;
  *)
    rm -f "$stage"
    die "downloaded binary did not run"
    ;;
esac

mv -f "$stage" "$BINDIR/bloodfetch"
stage=""
printf '%s\n' "$sha" > "$STATEDIR/revision"
say "installed $BINDIR/bloodfetch ($sha)"
ensure_on_path
