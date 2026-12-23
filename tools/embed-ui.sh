#!/bin/sh
# Puts ui/index.html into the binary. Run after changing it.
set -eu
cd "$(dirname "$0")/.."
! grep -q '"####' ui/index.html || { echo 'ui/index.html must not contain "####' >&2; exit 1; }
{ echo '/// Generated from ui/index.html by tools/embed-ui.sh. Do not edit.'; echo 'namespace bloodflow'; echo; printf 'pub const UI_PAGE: str = r####"'; cat ui/index.html; echo '"####'; } > src/ui_page.blood
