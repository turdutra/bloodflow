#!/bin/sh
# Puts ui/index.html and the icons into the binary. Run after changing them.
set -eu
cd "$(dirname "$0")/.."
! grep -q '"####' ui/index.html || { echo 'ui/index.html must not contain "####' >&2; exit 1; }
{ echo '/// Generated from ui/index.html by tools/embed-ui.sh. Do not edit.'; echo 'namespace bloodflow'; echo; printf 'pub const UI_PAGE: str = r####"'; cat ui/index.html; echo '"####'; echo; echo '/// Of the script in the page. The browser runs this one and no other.'; printf 'pub const UI_SCRIPT_SHA256: str = "%s"\n' "$(python3 -c 'import sys,hashlib,base64;t=open("ui/index.html",encoding="utf-8").read();s=t[t.index("<script>")+8:t.rindex("</script>")];print(base64.b64encode(hashlib.sha256(s.encode()).digest()).decode())')"; } > src/ui_page.blood
{ echo '/// Generated from ui/icons by tools/embed-ui.sh. Do not edit.'; echo 'namespace bloodflow'; for i in icon-192 icon-512 maskable-512 apple-180; do echo; printf 'pub const PNG_%s: str = "%s"\n' "$(echo "$i" | tr 'a-z-' 'A-Z_')" "$(base64 -w0 "ui/icons/$i.png")"; done; } > src/ui_icons.blood
