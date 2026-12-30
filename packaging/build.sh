#!/usr/bin/env bash
# Build the RPM of the last commit in packaging/out: ./packaging/build.sh
# silverblue-rpms runs this script at the pinned commit.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

here=$(cd "$(dirname "$0")" && pwd)
cd "$here/.."
git diff --quiet HEAD || die "commit your changes first, because the RPM has only what is committed"
version=$(sed -n "s/^  version: '\([0-9.]*\)',$/\1/p" meson.build)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "meson.build has no version"

echo "==> Preparing the build image. This takes a few minutes the first time"
image=$(podman build --quiet - <"$here/Containerfile")

work=$(mktemp -d -p /var/tmp lamplight-build.XXXXXX)
trap 'rm -rf "$work"' EXIT
mkdir "$work/in" "$work/top" "$work/rpm"
git archive --prefix="lamplight-$version/" --output="$work/in/lamplight-$version.tar" HEAD
cp "$here/lamplight.spec" "$work/in/"

# The container has no network, no capabilities and no view of the home folder. The time and the
# host of the build come from the commit, so two builds of one commit give the same bytes.
echo "==> Building Lamplight $version"
podman run --rm --init --network=none --cap-drop=all --security-opt=no-new-privileges \
  --volume "$work/in:/in:ro,Z" --volume "$work/top:/top:Z" --volume "$work/rpm:/rpm:Z" \
  --env SOURCE_DATE_EPOCH="$(git log -1 --format=%ct)" \
  "$image" rpmbuild -bb --define "lamplight_version $version" \
  --define "use_source_date_epoch_as_buildtime 1" --define "clamp_mtime_to_source_date_epoch 1" \
  --define "source_date_epoch_from_changelog 0" --define "_buildhost localhost" \
  --define "_sourcedir /in" --define "_topdir /top" --define "_rpmdir /rpm" \
  /in/lamplight.spec >"$work/build.log" 2>&1 ||
  { tail -n 40 "$work/build.log"; cp "$work/build.log" /var/tmp/lamplight-build.log
    die "the build failed. The log is /var/tmp/lamplight-build.log"; }

rpm=$(cd "$work/rpm/x86_64" && echo "lamplight-$version-"*.rpm)
[ -f "$work/rpm/x86_64/$rpm" ] || die "expected one RPM and got: $rpm"
mkdir -p "$here/out"
rm -f "$here/out"/lamplight-*.rpm
mv "$work/rpm/x86_64/$rpm" "$here/out/"
echo "==> Built packaging/out/$rpm"
