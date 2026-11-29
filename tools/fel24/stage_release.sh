#!/usr/bin/env bash
set -euo pipefail
export GIT_OPTIONAL_LOCKS=0

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
release_source="${FEL24_RELEASE_SOURCE:-$root/../release}"
release_commit="${FEL24_RELEASE_COMMIT:-3124de009fcb03810ed9e367958c0fa4b54b0a41}"
destination="${1:?Provide a new snapshot directory}"
entries=(project.godot addons assets data fonts scenes scripts shaders tests themes tools)
mkdir -p -- "$(dirname "$destination")"
mkdir -- "$destination"
if [[ "$(git -C "$release_source" rev-parse HEAD 2>/dev/null || true)" == "$release_commit" ]] &&
    [[ -z "$(git -C "$release_source" status --porcelain)" ]]; then
    for entry in .godot "${entries[@]}"; do
        cp -cR "$release_source/$entry" "$destination/$entry"
    done
    if [[ -d "$release_source/cel_look_variants" ]]; then cp -cR "$release_source/cel_look_variants" "$destination"; fi
else
    # The sibling release branch can advance during a comparison. Read the
    # pinned project files by object ID and seed only the generated import cache.
    git -C "$root" archive "$release_commit" -- "${entries[@]}" | tar -xf - -C "$destination"
    if [[ -d "$root/.godot" ]]; then cp -cR "$root/.godot" "$destination"; fi
    if [[ -d "$root/cel_look_variants" ]]; then cp -cR "$root/cel_look_variants" "$destination"; fi
fi
# Run the same driver and input paths against the untouched release runtime.
mkdir -p "$destination/tools/fel18"
cp "$root"/tools/fel18/*.gd "$destination/tools/fel18/"
cp "$root"/tools/fel18/*.gd.uid "$destination/tools/fel18/"
