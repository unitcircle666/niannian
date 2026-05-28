#!/usr/bin/env bash
# Re-applies non-xcodegen scheme tweaks after `xcodegen generate`.
# Currently:
#   - Inserts StoreKitConfigurationFileReference into Niannian.xcscheme's LaunchAction.
# Idempotent.

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCHEME="$PROJECT_DIR/Niannian.xcodeproj/xcshareddata/xcschemes/Niannian.xcscheme"

if [ ! -f "$SCHEME" ]; then
    echo "Niannian.xcscheme not found at $SCHEME"
    echo "Did you run \`xcodegen generate\` first?"
    exit 1
fi

# Find the storekit file's pbxproj ID
PROJECT_PBX="$PROJECT_DIR/Niannian.xcodeproj/project.pbxproj"
STOREKIT_FILE_REF=$(grep -E 'isa = PBXFileReference.*Niannian\.storekit' "$PROJECT_PBX" | sed -E 's/[[:space:]]+([A-F0-9]+) .*/\1/' | head -1)

if [ -z "$STOREKIT_FILE_REF" ]; then
    # Try alternate grep pattern (different pbxproj format)
    STOREKIT_FILE_REF=$(grep "Niannian.storekit" "$PROJECT_PBX" | grep "PBXFileReference" | sed -E 's/.*\t([A-F0-9]+) .*/\1/' | head -1)
fi

if [ -z "$STOREKIT_FILE_REF" ]; then
    # Last resort: grab any line referencing Niannian.storekit and extract the leading hex ID
    STOREKIT_FILE_REF=$(grep "Niannian.storekit" "$PROJECT_PBX" | head -1 | sed -E 's/[[:space:]]*([A-F0-9]{24}) .*/\1/' | head -1)
fi

if [ -z "$STOREKIT_FILE_REF" ]; then
    echo "Niannian.storekit file reference not found in pbxproj"
    echo "Make sure project.yml lists Niannian.storekit under fileGroups."
    exit 1
fi

echo "Found StoreKit file reference: $STOREKIT_FILE_REF"

# If already injected, skip
if grep -q "StoreKitConfigurationFileReference" "$SCHEME"; then
    echo "StoreKit reference already present in xcscheme — skipping."
    exit 0
fi

# Insert the StoreKitConfigurationFileReference into the LaunchAction block
# Use a Python one-liner to do safe XML edit
python3 - <<PYEOF
import re

scheme_path = "$SCHEME"
file_ref = "$STOREKIT_FILE_REF"

with open(scheme_path, "r") as f:
    content = f.read()

# Find the <LaunchAction ...> opening tag and inject right after it.
sk_block = f'''
      <StoreKitConfigurationFileReference
         identifier = "{file_ref}">
      </StoreKitConfigurationFileReference>'''

pattern = re.compile(r'(<LaunchAction[^>]*>)', re.DOTALL)
new_content = pattern.sub(r'\1' + sk_block, content, count=1)

with open(scheme_path, "w") as f:
    f.write(new_content)

print("Injected StoreKit reference into LaunchAction")
PYEOF
