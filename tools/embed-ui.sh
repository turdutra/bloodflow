#!/bin/sh
# Puts ui/index.html into the binary. Run after changing it.
set -eu
cd "$(dirname "$0")/.."
! grep -q '"####' ui/index.html || { echo 'ui/index.html must not contain "####' >&2; exit 1; }
{ echo '/// Generated from ui/index.html by tools/embed-ui.sh. Do not edit.'; echo 'namespace bloodflow'; echo; printf 'pub const UI_PAGE: str = r####"'; cat ui/index.html; echo '"####'; echo; echo '/// Of the script in the page. The browser runs this one and no other.'; printf 'pub const UI_SCRIPT_SHA256: str = "%s"\n' "$(python3 -c 'import sys,hashlib,base64;t=open("ui/index.html",encoding="utf-8").read();s=t[t.index("<script>")+8:t.rindex("</script>")];print(base64.b64encode(hashlib.sha256(s.encode()).digest()).decode())')"; } > src/ui_page.blood
