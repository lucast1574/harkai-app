#!/usr/bin/env bash
set -euo pipefail
cd /work/project
config=ios/Runner/GoogleService-Info.plist
python3 - "$config" <<'PY'
import plistlib, sys
with open(sys.argv[1], "rb") as source:
    config = plistlib.load(source)
if (config.get("BUNDLE_ID") != "com.lucast.harkai" or
        config.get("PROJECT_ID") != "harkai-acceso" or
        not config.get("IS_GCM_ENABLED") or not config.get("GOOGLE_APP_ID")):
    sys.exit("Missing or incorrect Harkai iOS Firebase configuration")
PY
bash /work/toolchain/flutter/build.sh /work/project
resource=Payload/Runner.app/GoogleService-Info.plist
install -m 644 "$config" "build/ios-linux/$resource"
(cd build/ios-linux && zip -q Runner.ipa "$resource")
unzip -p build/ios-linux/Runner.ipa "$resource" | cmp - "$config"
