#!/bin/sh
# Builds the sandbox and runs every check and test. Options go to `blood test`.
set -eu
cd "$(dirname "$0")/.."
command -v blood >/dev/null || PATH="$HOME/.blood/bin:$PATH"
mkdir -p build
clang -O2 -Wall -Wextra -Werror -D_FORTIFY_SOURCE=2 -fstack-protector-strong -o build/bf-box sandbox/bf-box.c
PATH="$PWD/build:$PATH"; export PATH
# Python may live outside /usr on a developer's machine.
BF_BOX_SEE=$(python3 -c 'import sys,os;print(":".join({os.path.realpath(p) for p in (sys.prefix,sys.base_prefix)} | {sys.prefix}))'); export BF_BOX_SEE
sandbox/test.sh build/bf-box
blood check
blood test --timeout 180 "$@"
