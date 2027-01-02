#!/bin/bash
# Put the locally built packages of one release into a checkout of the
# package repository (https://github.com/sailfish-on-beryllium/repo, served
# by GitHub Pages), as <release>/<arch>/ with fresh repodata. Devices find it
# through sparse/usr/share/ssu/repos.d/20-beryllium.ini; the image CI through
# its kickstart. Commit and push the checkout afterwards.
#
#   hybris/droid-configs/tools/publish-repo.sh <repo-checkout>
#
# Run from $ANDROID_ROOT in the Platform SDK (createrepo_c), after
# build-image.sh packages has passed its check. Replaces what the checkout
# held for this release, so no package of an earlier build stays behind.
set -euo pipefail

: "${DEVICE:=beryllium}" "${PORT_ARCH:=aarch64}" "${RELEASE:=5.2.0.23}"
dest=${1:?usage: publish-repo.sh <repo-checkout>}
src=droid-local-repo/$DEVICE

die() { echo "publish-repo: $*" >&2; exit 1; }
[ -d "$src" ] || die "no $src: run from \$ANDROID_ROOT after a build"
[ -d "$dest/.git" ] || die "$dest is not a git checkout"
ls "$src"/*.rpm >/dev/null 2>&1 || die "no packages in $src"

out=$dest/$RELEASE/$PORT_ARCH
rm -rf "$out"
mkdir -p "$out"
cp -p "$src"/*.rpm "$out"/
createrepo_c --quiet "$out"
echo "publish-repo: $(ls "$out"/*.rpm | wc -l) packages in $out"
