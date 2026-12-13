#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Gets the web version of the game from the latest final release, for the website (docs/ci.md, "The website").
#
#   tools/docs/fetch_released_game.sh <output-directory>
#
# The website never builds the game. It serves the bundle that a code release attached as SnapAndSpell-<version>-web.zip,
# so a site release cannot put a game on the site that no release has made. The release is the latest final one (a
# pre-release and a draft do not count). Before the first final release there is none: the script says so, writes
# found=false and exits 0, and the pages are published with a "coming soon" page under play/.
#
# What it checks before it trusts the zip: the zip's SHA-512 is in SHA512SUMS, SHA512SUMS has a good detached signature
# from the key committed as docs/signing-key.asc, and the zip's build attestation verifies for this repository.
#
# Needs: gh (GH_TOKEN set), gpg, sha512sum, GITHUB_REPOSITORY. Writes found, version and zip to $GITHUB_OUTPUT when set.
set -euo pipefail

out=${1:?usage: fetch_released_game.sh <output-directory>}
repo=${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}
emit() { if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1" >> "$GITHUB_OUTPUT"; fi; }

# `releases/latest` is the latest published release that is not a pre-release or a draft; 404 when there is none.
if ! tag=$(gh api "repos/$repo/releases/latest" --jq .tag_name 2>/dev/null) || [ -z "$tag" ]; then
  echo "There is no final release yet, so there is no web version of the game to serve."
  emit "found=false"
  exit 0
fi
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "::error::the latest release is '$tag', not vMAJOR.MINOR.PATCH"; exit 1; }
version=${tag#v}
zip="SnapAndSpell-$version-web.zip"

mkdir -p "$out"
gh release download "$tag" --repo "$repo" --dir "$out" --pattern "$zip" --pattern SHA512SUMS --pattern SHA512SUMS.asc
for name in "$zip" SHA512SUMS SHA512SUMS.asc; do
  [ -f "$out/$name" ] || { echo "::error::release $tag has no $name"; exit 1; }
done

gnupg=$(mktemp -d)
chmod 700 "$gnupg"
export GNUPGHOME=$gnupg
gpg --batch --quiet --import docs/signing-key.asc
gpg --batch --verify "$out/SHA512SUMS.asc" "$out/SHA512SUMS"
(cd "$out" && grep -F -- " $zip" SHA512SUMS | sha512sum -c -)
gh attestation verify "$out/$zip" --repo "$repo"
rm -rf "$gnupg"

echo "The website serves the game of release $tag ($zip)."
emit "found=true"
emit "version=$version"
emit "zip=$out/$zip"
