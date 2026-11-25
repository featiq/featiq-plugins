#!/bin/sh
# ctx-loop launcher: runs the pinned ctx-loop binary, downloading and verifying it on first use.
CTX_LOOP_VERSION=0.3.1
CTX_LOOP_SHA256_darwin_arm64=3a1f8ea8663376b337595732c2a8d9d294db283c3671930461623c50bbaefc12
CTX_LOOP_SHA256_darwin_x64=5f534db5d47819993d93286547cf8a8833a92eb64bc09124f25722f3a7ff6400
CTX_LOOP_SHA256_linux_x64=3f895f99aebc5ecc6269847ffcd243ed7aa28d07939cc537a69f5c42a20bb475
CTX_LOOP_SHA256_linux_arm64=e75e264fc59d5c9836a4ef4ffbd734027ac0313de9e0ce1cd5331752a042c500
CTX_LOOP_MODE=install
# Codex only: where this launcher copies itself under the ctx-loop home, so skills can call one fixed path.
CTX_LOOP_SELF_COPY=

if [ "$CTX_LOOP_MODE" = run ] && [ -n "${CTX_LOOP_BIN:-}" ]; then
  exec "$CTX_LOOP_BIN" "$@"
fi

fail() {
  code=$1
  shift
  printf 'ctx-loop: %s\n' "$*" >&2
  exit "$code"
}

root=${CTX_LOOP_HOME:-$HOME/.ctx-loop}
bin=$root/bin
final=$bin/ctx-loop-$CTX_LOOP_VERSION

# Write-then-rename: a shell that is running the old copy keeps reading the old file.
if [ -n "$CTX_LOOP_SELF_COPY" ]; then
  copy=$root/$CTX_LOOP_SELF_COPY
  if [ "$0" != "$copy" ] && [ -f "$0" ] && ! cmp -s "$0" "$copy" 2>/dev/null; then
    (umask 077 && mkdir -p "${copy%/*}" && cp "$0" "$copy.tmp-$$" && chmod 0700 "$copy.tmp-$$" && mv -f "$copy.tmp-$$" "$copy") ||
      { rm -f "$copy.tmp-$$"; printf 'ctx-loop: could not copy the launcher to %s\n' "$copy" >&2; }
  fi
fi

install_done() {
  tmp=$bin/.ctx-loop.tmp-$$
  # shellcheck disable=SC2016
  printf '#!/bin/sh\nexec "%s" "$@"\n' "$final" >"$tmp"
  chmod 0755 "$tmp"
  mv "$tmp" "$bin/ctx-loop"
  answer=n
  if [ "${CTX_LOOP_ASSUME:-}" = yes ]; then
    answer=y
  elif (: </dev/tty) 2>/dev/null; then
    printf 'Link ctx-loop into ~/.local/bin so you can run it from any terminal? [y/N] ' >/dev/tty
    read -r answer </dev/tty || answer=n
  fi
  case $answer in
    y | Y | yes | Yes)
      mkdir -p "$HOME/.local/bin"
      ln -sf "$bin/ctx-loop" "$HOME/.local/bin/ctx-loop"
      printf 'ctx-loop: linked %s/.local/bin/ctx-loop\n' "$HOME" >&2
      ;;
  esac
  printf 'ctx-loop: installed. Run it as %s\n' "$bin/ctx-loop" >&2
}

start() {
  if [ "$CTX_LOOP_MODE" = install ]; then
    install_done
    exit 0
  fi
  exec "$final" "$@"
}

if [ -x "$final" ]; then
  start "$@"
fi

os=$(uname -s)
arch=$(uname -m)
case $arch in
  arm64 | aarch64) arch=arm64 ;;
  x86_64 | amd64) arch=x64 ;;
esac
case "$os-$arch" in
  Darwin-arm64) target=darwin-arm64 want=$CTX_LOOP_SHA256_darwin_arm64 ;;
  Darwin-x64) target=darwin-x64 want=$CTX_LOOP_SHA256_darwin_x64 ;;
  Linux-x64) target=linux-x64 want=$CTX_LOOP_SHA256_linux_x64 ;;
  Linux-arm64) target=linux-arm64 want=$CTX_LOOP_SHA256_linux_arm64 ;;
  *) fail 72 "unsupported platform $os/$arch; supported targets: darwin-arm64, darwin-x64, linux-arm64, linux-x64" ;;
esac

command -v curl >/dev/null 2>&1 || fail 71 "missing tool: curl"
if command -v shasum >/dev/null 2>&1; then
  sha256() { shasum -a 256 "$1" | awk '{print $1}'; }
elif command -v sha256sum >/dev/null 2>&1; then
  sha256() { sha256sum "$1" | awk '{print $1}'; }
else
  fail 71 "missing tool: shasum or sha256sum"
fi

if [ "$want" = "unreleased" ]; then
  fail 70 "this plugin build has no published ctx-loop $CTX_LOOP_VERSION binary (checksum is 'unreleased')"
fi

umask 077
mkdir -p "$bin"
lock=$bin/.download.lock
part=$bin/.ctx-loop-$CTX_LOOP_VERSION.part-$$

until mkdir "$lock" 2>/dev/null; do
  if [ -x "$final" ]; then
    start "$@"
  fi
  if [ -n "$(find "$lock" -prune -mmin +5 2>/dev/null)" ]; then
    rmdir "$lock" 2>/dev/null
    continue
  fi
  sleep 1
done
trap 'rm -f "$part"; rmdir "$lock" 2>/dev/null' EXIT
trap 'exit 1' HUP INT TERM

if [ ! -x "$final" ]; then
  url=${CTX_LOOP_DOWNLOAD_BASE:-https://github.com/featiq/featiq-plugins/releases/download/ctx-loop-v$CTX_LOOP_VERSION}/ctx-loop-$target
  size=$(curl -sIL "$url" 2>/dev/null | tr -d '\r' |
    awk 'tolower($1) == "content-length:" { n = $2 } END { print int((n + 524288) / 1048576) }')
  printf 'ctx-loop: downloading ctx-loop %s (%s MB) from github.com/featiq/featiq-plugins, then checking its SHA-256.\n' "$CTX_LOOP_VERSION" "$size" >&2
  # shellcheck disable=SC2086
  curl -fsSL ${CTX_LOOP_CURL_OPTS:-} -o "$part" "$url" || fail 73 "download failed: $url"
  got=$(sha256 "$part")
  if [ "$got" != "$want" ]; then
    fail 70 "SHA-256 mismatch for $url: expected $want, got $got"
  fi
  chmod 0755 "$part"
  mv "$part" "$final"
  printf 'ctx-loop: SHA-256 verified; installed to %s.\n' "$final" >&2
  (
    cd "$bin" &&
      printf '%s\n' ctx-loop-[0-9]* | sort -V |
      awk '{ a[NR] = $0 } END { for (i = 1; i <= NR - 2; i++) print a[i] }' |
      while IFS= read -r old; do
        # install.sh's wrapper execs one fixed version and cannot download it again: never prune that one.
        grep -qF "/$old\"" ctx-loop 2>/dev/null || rm -f "$old"
      done
  )
fi

trap - EXIT
rmdir "$lock" 2>/dev/null
start "$@"
