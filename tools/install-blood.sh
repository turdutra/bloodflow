#!/bin/sh
# Installs the version of Blood the Dockerfile names, after checking its installer, and fetches packages.
set -eu
cd "$(dirname "$0")/.."
get() { sed -n "s/^ARG $1=//p" Dockerfile; }
V=$(get BLOOD_VERSION); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v$V/tools/install/install.sh" -o "$T/install.sh"
echo "$(get INSTALLER_SHA256)  $T/install.sh" | sha256sum -c -
sh "$T/install.sh" --version "$V" --root "$HOME/.blood"
"$HOME/.blood/bin/blood" pkg fetch
