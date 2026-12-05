#!/usr/bin/env bash
set -euo pipefail
repo='CyberPatcher/CP-Tunnel'
version='v1.0.1'
fingerprint='3cc3ca28c9931e499ceb2d5f4a8166a7203e96d7d14431c8377823d57f3bfa10'
case "$(uname -s):$(uname -m)" in Linux:x86_64) arch=amd64;; Linux:aarch64|Linux:arm64) arch=arm64;; *) echo "Use a Linux AMD64 or ARM64 host." >&2; exit 1;; esac
for tool in curl openssl sha256sum tar awk; do command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }; done
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
base="https://github.com/$repo/releases/download/$version"
asset="cp-tunnel-linux-$arch.tar.gz"
for file in release-public.pem SHA256SUMS SHA256SUMS.sig "$asset"; do
 curl --proto '=https' --proto-redir '=https' --fail --silent --show-error --location --retry 2 "$base/$file" -o "$tmp/$file"
done
test "$(openssl pkey -pubin -in "$tmp/release-public.pem" -outform DER | sha256sum | awk '{print $1}')" = "$fingerprint"
openssl dgst -sha256 -verify "$tmp/release-public.pem" -signature "$tmp/SHA256SUMS.sig" "$tmp/SHA256SUMS"
(cd "$tmp"; awk -v file="$asset" '$2==file' SHA256SUMS | sha256sum -c -)
tar -xzf "$tmp/$asset" -C "$tmp"
bin="$tmp/cp-tunnel-linux-$arch"
case "${1:-}" in
 verify) "$bin/cptunnel" version;;
 init) shift; "$bin/cptunnel" init "$@" </dev/tty;;
 install) shift; bash "$bin/install.sh" "$@" </dev/tty;;
 *) echo "Use init on one host, then install ROLE_FOLDER FULLCHAIN PRIVATE_KEY on each host."; exit 2;;
esac
