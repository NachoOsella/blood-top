#!/usr/bin/env bash
# Installs or updates blood-top from the latest GitHub release.
#   BLOOD_TOP_BIN_DIR   where to put it (default ~/.local/bin)
set -euo pipefail

fail() { printf 'blood-top installer: %s\n' "$*" >&2; exit 1; }

# Run only after Bash has read the whole installer, including when piped from curl.
main() {
  [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || fail 'Only Linux x86_64 is supported.'

  local url=https://github.com/NachoOsella/blood-top/releases/latest/download
  local asset=blood-top-linux-x86_64
  local bin_dir=${BLOOD_TOP_BIN_DIR:-$HOME/.local/bin}
  local -a curl_opts=(--fail --silent --show-error --location --proto '=https')

  mkdir -p "$bin_dir"
  # Inside the target folder, so the final move is atomic and works while blood-top is running.
  tmp=$(mktemp -d "$bin_dir/.blood-top.XXXXXX")
  trap 'rm -r -- "$tmp"' EXIT

  curl "${curl_opts[@]}" --output "$tmp/$asset" "$url/$asset"
  curl "${curl_opts[@]}" --output "$tmp/SHA256SUMS" "$url/SHA256SUMS"
  (cd "$tmp" && sha256sum --check --strict --quiet SHA256SUMS) || fail 'Checksum failed.'
  chmod 755 "$tmp/$asset"
  local version
  version=$("$tmp/$asset" --version) || fail 'The binary does not run on this system.'
  mv -f "$tmp/$asset" "$bin_dir/blood-top"

  printf 'Installed %s in %s\n' "$version" "$bin_dir/blood-top"
  [[ :$PATH: == *":$bin_dir:"* ]] || printf 'Add %s to your PATH to run it as blood-top.\n' "$bin_dir"
}

main "$@"
