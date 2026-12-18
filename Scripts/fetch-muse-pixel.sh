#!/usr/bin/env bash
# AUREA fork: muse_pixel.c is an original in-repo implementation
# (ThirdParty/MusePixel/muse_pixel.c, Apache-2.0). The upstream SDK avatar
# is outside the Apache-2.0 grant, so it is never fetched or bundled.
# This script only verifies the in-repo file exists.
set -euo pipefail
cd "$(dirname "$0")/.."
target="ThirdParty/MusePixel/muse_pixel.c"
if [ ! -f "$target" ]; then
    echo "missing in-repo renderer: $target" >&2
    exit 1
fi
echo "in-repo renderer present: $target (no SDK fetch)"
