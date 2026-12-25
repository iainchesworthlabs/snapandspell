#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Self-test of the release tooling (tools/release) and of the release workflow's
# pins, with no build and no network: the release pipeline is mostly scripts, and
# a script that has only ever run on a tag day is a script that fails on one.
#
#   tests/package/test_release_tools.sh
#
# Covers: the tag and version checks, the SBOM's structure, the committed public
# release key, and that release.yml stays within the repository's workflow rules
# (pinned actions, toolchain pins equal to .github/toolchain-versions.json, no
# Tracy on, no ${{ }} in a run block). Signing and publishing are the shared
# workflow's, tested in icl-common-infra. Run in CI by
# .github/workflows/release-tooling.yml.
#
# Needs bash, git, jq and pwsh (7+); gpg is used for the key check when present.
# Everything it makes is in a temporary directory; nothing leaves the machine.
# shellcheck disable=SC2015,SC2012  # `A && ok || bad` is deliberate: ok cannot fail
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tools="$repo/tools/release"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

failures=0
checks=0
ok() { checks=$((checks + 1)); echo "  ok    $1"; }
bad() { checks=$((checks + 1)); failures=$((failures + 1)); echo "  FAIL  $1" >&2; }
expect_status() {  # description expected-status command...
  local description="$1" expected="$2"; shift 2
  local status=0
  "$@" >"$work/out.txt" 2>&1 || status=$?
  if [ "$status" -eq "$expected" ]; then ok "$description"; else bad "$description (exit $status, expected $expected): $(head -c 300 "$work/out.txt")"; fi
}
expect_output() {  # description pattern  (against the last command's output)
  if grep -Eq -- "$2" "$work/out.txt"; then ok "$1"; else bad "$1 (no match for '$2' in: $(head -c 300 "$work/out.txt"))"; fi
}

for tool in git jq pwsh; do
  command -v "$tool" >/dev/null 2>&1 || { echo "test_release_tools.sh: $tool is needed" >&2; exit 2; }
done

# --- a miniature repository for the ref checks --------------------------------
echo "check_release_ref.sh"
fixture="$work/fixture"
mkdir -p "$fixture"
printf 'project(SnapAndSpell\n    VERSION 1.2.3\n    LANGUAGES CXX)\n' > "$fixture/CMakeLists.txt"
printf '{\n  "name": "x",\n  "version": "1.2.3"\n}\n' > "$fixture/vcpkg.json"
(
  cd "$fixture" || exit 1
  git init -q -b main . && git -c user.name=t -c user.email=t@example.invalid add -A \
    && git -c user.name=t -c user.email=t@example.invalid commit -q -m "a"
) >/dev/null 2>&1
main_sha="$(git -C "$fixture" rev-parse HEAD)"

ref() { "$tools/check_release_ref.sh" --root "$fixture" "$@"; }
expect_status "v1.2.3 is a release" 0 ref --tag v1.2.3
expect_output "  and reports prerelease=false" '^prerelease=false$'
expect_status "v1.2.3-rc.1 is a prerelease" 0 ref --tag v1.2.3-rc.1
expect_output "  and reports prerelease=true" '^prerelease=true$'
expect_output "  and reports its suffix" '^suffix=rc\.1$'
expect_status "a tag that disagrees with CMakeLists.txt is refused" 1 ref --tag v1.2.4
expect_output "  and names both versions" 'declares 1\.2\.3'
expect_status "a tag without the v is refused" 1 ref --tag 1.2.3
expect_status "a leading zero is refused" 1 ref --tag v01.2.3
expect_status "a bare prerelease dash is refused" 1 ref --tag v1.2.3-
expect_status "a dry run takes its version from the tree" 0 ref --dry-run dryrun.9
expect_output "  and its stand-in tag is a prerelease" '^tag=v1\.2\.3-dryrun\.9$'
printf '{\n  "version": "9.9.9"\n}\n' > "$fixture/vcpkg.json"
expect_status "a vcpkg.json version that disagrees is refused" 1 ref --tag v1.2.3
printf '{\n  "version": "1.2.3"\n}\n' > "$fixture/vcpkg.json"

# --- the committed public release key ------------------------------------------------
# Every signature of a release is checked against docs/signing-key.asc by the shared
# workflow; the fingerprint a reader trusts is the one in SECURITY.md.
echo "docs/signing-key.asc"
key="$repo/docs/signing-key.asc"
if head -n 1 "$key" | grep 'BEGIN PGP PUBLIC KEY BLOCK' > /dev/null && ! grep -q 'PRIVATE KEY' "$key"; then ok "it is a public key block and holds no private key"; else bad "docs/signing-key.asc is not a public key block, or holds a private key"; fi
if command -v gpg >/dev/null 2>&1; then
  mkdir -m 700 "$work/gnupg"
  fingerprint="$(GNUPGHOME="$work/gnupg" gpg --batch --quiet --show-keys --with-colons "$key" 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')"
  if [ -n "$fingerprint" ] && grep -q "$fingerprint" "$repo/SECURITY.md" && grep -q "$fingerprint" "$repo/README.md"; then ok "SECURITY.md and the README quote its fingerprint"; else bad "the fingerprint of docs/signing-key.asc ($fingerprint) is not in SECURITY.md and the README"; fi
else
  echo "  skip  the fingerprint check (no gpg)"
fi

# --- the SBOM ---------------------------------------------------------------------
echo "generate_sbom.ps1"
pkgs="$work/pkgs"
mkdir -p "$pkgs/stage/bin"
: > "$pkgs/stage/bin/Qt6Core.dll"
: > "$pkgs/stage/bin/vcruntime140.dll"
(cd "$pkgs/stage" && pwsh -NoProfile -Command 'Compress-Archive -Path bin -DestinationPath ../SnapAndSpell-1.2.3-win64.zip') >/dev/null 2>&1
rm -rf "$pkgs/stage"
printf 'deb\n' > "$pkgs/snapandspell_1.2.3_amd64.deb"
mkdir -p "$work/spdx"
cat > "$work/spdx/vcpkg.spdx.json" <<'EOF'
{"spdxVersion":"SPDX-2.2","packages":[{"name":"catch2","versionInfo":"3.0.0","licenseConcluded":"BSL-1.0"}]}
EOF
sbom="$work/out.cdx.json"
expect_status "an SBOM is generated" 0 pwsh -NoProfile -File "$tools/generate_sbom.ps1" -Tag v1.2.3-rc.1 -Commit "$main_sha" -Repository example/repo -PackagesDir "$pkgs" -VcpkgSpdxDir "$work/spdx" -Output "$sbom" -Root "$repo" -Timestamp 2026-01-01T00:00:00Z
if [ -s "$sbom" ] && jq -e '.bomFormat == "CycloneDX" and .specVersion == "1.6" and (.serialNumber | test("^urn:uuid:[0-9a-f-]{36}$"))' "$sbom" >/dev/null; then ok "  it is a CycloneDX 1.6 document with a serial number"; else bad "  not a CycloneDX 1.6 document"; fi
jq -e '.metadata.component.version == "1.2.3-rc.1" and .metadata.component.purl == "pkg:github/example/repo@v1.2.3-rc.1"' "$sbom" >/dev/null && ok "  it names the release by its tag" || bad "  wrong version or purl"
jq -e '[.components[].name] | (index("qtbase") != null) and (index("Microsoft Visual C++ Runtime") != null)' "$sbom" >/dev/null && ok "  Qt and the C++ runtime are there when a ZIP carries them" || bad "  Qt or the runtime missing"
jq -e '[.components[] | select(.name == "catch2")] | length == 1 and .[0].scope == "excluded"' "$sbom" >/dev/null && ok "  vcpkg's port is there, excluded from the product" || bad "  catch2 missing or in scope"
jq -e '.metadata.component.externalReferences | map(select(.type == "distribution" and (.hashes[0].content | test("^[0-9a-f]{64}$")))) | length == 2' "$sbom" >/dev/null && ok "  both release files are referenced with their SHA-256" || bad "  distribution references wrong"
jq -e '[.components[] | select(.type == "data" and .name == "ENABLE word list (enable1.txt)")][0].hashes[0].content | test("^[0-9a-f]{64}$")' "$sbom" >/dev/null && ok "  the word list carries a computed hash" || bad "  word list hash missing"
pwsh -NoProfile -File "$tools/generate_sbom.ps1" -Tag v1.2.3-rc.1 -Commit "$main_sha" -Repository example/repo -PackagesDir "$pkgs" -VcpkgSpdxDir "$work/spdx" -Output "$work/again.cdx.json" -Root "$repo" -Timestamp 2026-01-01T00:00:00Z >/dev/null 2>&1
cmp -s "$sbom" "$work/again.cdx.json" && ok "  the same inputs give the same bytes" || bad "  the output is not deterministic"
# Against the specification's own schema, when the caller has fetched it
# (release-tooling.yml does): SNS_CDX_SCHEMA_DIR names the folder, SNS_PYTHON a
# python with jsonschema and referencing.
if [ -n "${SNS_CDX_SCHEMA_DIR:-}" ]; then
  expect_status "  it validates against the CycloneDX 1.6 JSON Schema" 0 "${SNS_PYTHON:-python3}" -I "$repo/tests/package/validate_sbom.py" "$sbom" "$SNS_CDX_SCHEMA_DIR"
else
  echo "  skip  the CycloneDX schema check (set SNS_CDX_SCHEMA_DIR and SNS_PYTHON)"
fi
rm -rf "$pkgs"; mkdir -p "$pkgs"; printf 'deb\n' > "$pkgs/p.deb"
pwsh -NoProfile -File "$tools/generate_sbom.ps1" -Tag v1.2.3 -Commit "$main_sha" -PackagesDir "$pkgs" -Output "$work/cli.cdx.json" -Root "$repo" >/dev/null 2>&1
jq -e '[.components[].name] | index("qtbase") == null' "$work/cli.cdx.json" >/dev/null && ok "  a command-line-only release does not claim Qt" || bad "  Qt claimed without a Qt package"

# --- the package check's refusal of development leftovers ---------------------------
echo "check_package.ps1"
expect_status "a Release package must not carry Tracy, an ASan runtime or a pdb" 0 pwsh -NoProfile -File "$repo/tests/package/test_check_package_forbid.ps1"

# --- every shell script is executable in the repository ---------------------------------
# A script committed from a machine without file modes (Windows) lands as 100644,
# and a workflow that runs it by path then fails with "Permission denied".
echo "executable bits"
not_executable="$(git -C "$repo" ls-files -s -- '*.sh' | awk '$1 != "100755" {print $4}')"
if [ -z "$not_executable" ]; then ok "every tracked *.sh is mode 100755"; else bad "not executable in git (git update-index --chmod=+x): $not_executable"; fi

# --- the release workflow ---------------------------------------------------------
echo "release.yml"
workflow="$repo/.github/workflows/release.yml"
versions="$repo/.github/toolchain-versions.json"
cmake_pin="$(jq -r .cmake "$versions")"
ninja_pin="$(jq -r .ninja "$versions")"
qt_version="$(jq -r .qt.version "$versions")"
qt_modules="$(jq -r .qt.modules "$versions")"
qt_action="$(jq -r .qt.action "$versions")"
aqt_source="$(jq -r .qt.aqtsource "$versions")"
grep -q "cmakeVersion: \"$cmake_pin\"" "$workflow" && ok "CMake is the pinned $cmake_pin" || bad "CMake pin differs from toolchain-versions.json"
grep -q "ninjaVersion: \"$ninja_pin\"" "$workflow" && ok "Ninja is the pinned $ninja_pin" || bad "Ninja pin differs from toolchain-versions.json"
grep -q "uses: $qt_action" "$workflow" && ok "Qt is installed by the pinned action" || bad "install-qt-action differs from toolchain-versions.json"
grep -q "version: \"$qt_version\"" "$workflow" && grep -q "modules: \"$qt_modules\"" "$workflow" && grep -q "aqtsource: \"$aqt_source\"" "$workflow" \
  && ok "Qt's version, modules and aqtsource are the pinned ones" || bad "Qt settings differ from toolchain-versions.json"
for platform in windows linux macos; do
  kit_host="$(jq -r ".qt.kits.$platform.host" "$versions")"
  kit_arch="$(jq -r ".qt.kits.$platform.arch" "$versions")"
  kit_dir="$(jq -r ".qt.kits.$platform.dir" "$versions")"
  if grep -q "qt-host: $kit_host" "$workflow" && grep -q "qt-arch: $kit_arch" "$workflow" && grep -q "qt-dir: $kit_dir" "$workflow"; then
    ok "the $platform Qt kit is $kit_arch on $kit_host, as pinned"
  else
    bad "the $platform Qt kit in release.yml differs from toolchain-versions.json ($kit_host $kit_arch $kit_dir)"
  fi
done
if grep -E '^\s*(-\s*)?uses:\s*[^./ ]' "$workflow" | grep -Ev '@[0-9a-f]{40}( |$)' | grep . > /dev/null; then
  bad "an action in release.yml is not pinned to a full commit SHA"
else
  ok "every action is pinned to a full commit SHA"
fi
if grep -q 'release-publish.yml@[0-9a-f]\{40\} # v' "$workflow" && grep -q 'artifact-pattern: "package-\*"' "$workflow" && grep -q 'public-key: docs/signing-key.asc' "$workflow" && grep -q 'generate-sbom: false' "$workflow"; then
  ok "Publish is the shared release workflow, pinned, over package-* and docs/signing-key.asc"
else
  bad "release.yml does not call the shared release-publish.yml as expected"
fi
grep -q 'SNS_ENABLE_TRACY' "$workflow" && bad "release.yml mentions SNS_ENABLE_TRACY; the presets decide" || ok "release.yml leaves Tracy to the presets"
grep -Eq '^permissions: \{\}$' "$workflow" && ok "no permissions at the top level" || bad "release.yml has top-level permissions"
if awk '/^\s*run:/{r=1} r && /\$\{\{ *(github\.event|inputs|github\.head_ref)/ {print; bad=1} END{exit bad}' "$workflow" >/dev/null; then ok "no event or input data is interpolated into a run block"; else bad "event or input data in a run block"; fi
grep -q 'persist-credentials: false' "$workflow" && ok "checkouts do not persist credentials" || bad "a checkout persists credentials"
ios_secrets='IOS_DIST_CERT_P12_BASE64|IOS_DIST_CERT_PASSWORD|IOS_PROVISIONING_PROFILE_BASE64|APPSTORE_API_KEY_ID|APPSTORE_API_ISSUER_ID|APPSTORE_API_PRIVATE_KEY'
android_secrets='ANDROID_KEYSTORE_BASE64|ANDROID_KEYSTORE_PASSWORD|ANDROID_KEY_ALIAS|ANDROID_KEY_PASSWORD'
windows_secrets='WIN_TESTSIGN_PFX_BASE64|WIN_TESTSIGN_PFX_PASSWORD'
if grep -E 'secrets\.' "$workflow" | grep -Ev "REPO_GPG_PRIVATE_KEY|REPO_GPG_PASSPHRASE|RELEASE_BOT_APP_ID|RELEASE_BOT_PRIVATE_KEY|MACOS_CERTIFICATE|MACOS_SIGN_IDENTITY|NOTARY_APPLE_ID|NOTARY_TEAM_ID|NOTARY_PASSWORD|$ios_secrets|$android_secrets|$windows_secrets" | grep . > /dev/null; then bad "release.yml uses a secret other than the organisation's release secrets and the macOS, iOS, Android and Windows signing secrets"; else ok "the only secrets are the organisation's four release secrets, the macOS ones, the six iOS ones (the Apple certificate, its profile and the App Store Connect key), the four Android ones and the two Windows test-signing ones"; fi
# Windows signing (docs/releasing.md, "Windows signing"): the test-signing certificate reaches the
# shared sign-windows action and nothing else, and every use of the mode is the repository variable,
# read as false when it is unset.
if awk '/^[ \t]*- /{u=""} /^[ \t]*(-[ \t]*)?uses:/{u=$0} /secrets\.WIN_TESTSIGN/ && u !~ /actions\/sign-windows@[0-9a-f][0-9a-f]*/ {print; bad=1} END{exit bad}' "$workflow" >/dev/null; then ok "the Windows test-signing secrets go only to the sign-windows action"; else bad "a Windows test-signing secret is used outside the sign-windows action"; fi
sign_uses="$(grep -c 'actions/sign-windows@' "$workflow" || true)"
# shellcheck disable=SC2016 # the ${{ }} is the workflow's expression, searched for as text
sign_modes="$(grep -Fc 'mode: ${{ vars.SIGN_WINDOWS || '"'"'false'"'"' }}' "$workflow" || true)"
if [ "$sign_uses" -ge 1 ] && [ "$sign_uses" = "$sign_modes" ]; then ok "every sign-windows step takes its mode from SIGN_WINDOWS, false when unset"; else bad "a sign-windows step does not take its mode from vars.SIGN_WINDOWS || 'false' ($sign_uses steps, $sign_modes with the mode)"; fi

# --- the Linux glibc floor (standard 13.2) --------------------------------------------
# A build leg starts the program on the runner that built it, so only a check of the symbol versions
# sees there that a package needs more glibc than the oldest system it is for. Both Linux legs run it.
glibc_legs="$(awk '/^[ \t]*- /{c=""} /if: matrix.leg ==/{c=$NF} /uses:.*actions\/check-glibc-floor@/{print c}' "$workflow" | LC_ALL=C sort | tr '
' ' ')"
if [ "$glibc_legs" = "'linux' 'linux-app' " ]; then ok "both Linux legs check the glibc floor of their package with the shared action"; else bad "the Linux legs do not both check the glibc floor (found: ${glibc_legs:-none})"; fi
# The AppImage carries libraries of the system it is made on, so that system is the oldest one it is for;
# and a job starts every Linux package on a runner that did not build it.
job() { awk -v job="  $1:" '$0 == job {f=1; next} f && /^  [a-z]/ {exit} f' "$workflow"; }
app_os="$(awk '/- leg: linux-app$/{f=1} f && /^ *os:/{print $2; exit}' "$workflow")"
if [ "$app_os" = ubuntu-24.04 ]; then ok "the AppImage is made on Ubuntu 24.04"; else bad "the AppImage is made on ${app_os:-an unknown runner}, not on Ubuntu 24.04"; fi
floor_job="$(job linux-floor)"
assemble_job="$(job assemble)"
if grep -q 'runs-on: ubuntu-24.04' <<< "$floor_job" && grep -q 'tools/release/smoke_package.sh dist/' <<< "$floor_job" && grep -q -- '--smoke 10' <<< "$floor_job" \
  && grep -q "needs.linux-floor.result == 'success'" <<< "$assemble_job"; then ok "the Linux packages start on Ubuntu 24.04 before the release files are assembled"; else bad "no job starts the Linux packages on Ubuntu 24.04 before the release files are assembled"; fi

# --- the web bundle: web-build.yml's own job, called by the release, handed on as package-web -----
web_workflow="$repo/.github/workflows/web-build.yml"
if grep -q 'uses: ./.github/workflows/web-build.yml' "$workflow" && grep -q 'artifact-name: package-web' "$workflow" \
  && grep -q '^  workflow_call:' "$web_workflow"; then ok "the release calls web-build.yml, which can be called, and names its artifact package-web"; else bad "the release does not call web-build.yml as package-web"; fi
if awk '/^  assemble:/{f=1} f && /needs:/{print; exit}' "$workflow" | grep '\bweb\b' > /dev/null; then ok "the assemble job waits for the web bundle"; else bad "the assemble job does not wait for the web bundle"; fi

# --- the iOS job: its secrets, its kit and what it hands to the assemble job ---------
echo "release.yml, iOS"
for secret in IOS_DIST_CERT_P12_BASE64 IOS_DIST_CERT_PASSWORD IOS_PROVISIONING_PROFILE_BASE64 APPSTORE_API_KEY_ID APPSTORE_API_ISSUER_ID APPSTORE_API_PRIVATE_KEY; do
  if [ "$(grep -c "secrets\.$secret" "$workflow")" -ge 2 ] && grep -q "\[ -n \"\$$secret\" \] || missing=" "$workflow"; then
    ok "$secret is required by name before anything is built, and used"
  else
    bad "$secret is not both checked for by the early step and used by a later one in release.yml"
  fi
done
require_line="$(grep -n 'name: Require the Apple signing secrets' "$workflow" | cut -d: -f1)"
qt_line="$(grep -n 'name: Install Qt (iOS kit and macOS host kit)' "$workflow" | cut -d: -f1)"
if [ -n "$require_line" ] && [ -n "$qt_line" ] && [ "$require_line" -lt "$qt_line" ]; then ok "the missing-secret step comes before Qt is installed"; else bad "no 'Require the Apple signing secrets' step before the Qt install"; fi
ios_kit_host="$(jq -r .qt.kits.ios.host "$versions")"
ios_kit_arch="$(jq -r .qt.kits.ios.arch "$versions")"
ios_kit_dir="$(jq -r .qt.kits.ios.dir "$versions")"
ios_host_dir="$(jq -r .qt.kits.ios.hostdir "$versions")"
for file in "$workflow" "$repo/.github/workflows/ios-build.yml"; do
  name="$(basename "$file")"
  if grep -q "host: $ios_kit_host" "$file" && grep -q 'target: ios' "$file" && grep -q "arch: $ios_kit_arch" "$file" \
    && grep -q "Qt/$qt_version/$ios_kit_dir" "$file" && grep -q "Qt/$qt_version/$ios_host_dir" "$file"; then
    ok "$name installs the pinned iOS kit ($ios_kit_arch on $ios_kit_host, with the $ios_host_dir host kit)"
  else
    bad "$name's iOS Qt kit differs from toolchain-versions.json (qt.kits.ios)"
  fi
  grep -q "cmakeVersion: \"$cmake_pin\"" "$file" && grep -q "ninjaVersion: \"$ninja_pin\"" "$file" && grep -q "uses: $qt_action" "$file" \
    && grep -q "version: \"$qt_version\"" "$file" && grep -q "modules: \"$qt_modules\"" "$file" && grep -q "aqtsource: \"$aqt_source\"" "$file" \
    && ok "$name pins CMake, Ninja and Qt as toolchain-versions.json does" || bad "$name's toolchain pins differ from toolchain-versions.json"
  if grep -E '^\s*(-\s*)?uses:\s*[^./ ]' "$file" | grep -Ev '@[0-9a-f]{40}( |$)' | grep . > /dev/null; then bad "an action in $name is not pinned to a full commit SHA"; else ok "$name pins every action to a full commit SHA"; fi
  grep -Eq '^permissions: \{\}$' "$file" && ok "$name has no permissions at the top level" || bad "$name has top-level permissions"
done
# The iOS signing, export and upload are icl-common-infra's actions, and the key reaches nothing else.
grep -q 'actions/import-ios-signing@[0-9a-f]\{40\}' "$workflow" && grep -q 'actions/export-ios-ipa@[0-9a-f]\{40\}' "$workflow" \
  && ok "the iOS job signs with the shared import-ios-signing and export-ios-ipa actions" || bad "the iOS job does not use the shared signing actions"
if awk '/^[ \t]*- /{u=""} /^[ \t]*(-[ \t]*)?uses:/{u=$0} /secrets\.IOS_/ && u !~ /import-ios-signing@/ && !/IOS_[A-Z0-9_]*:/ {print; bad=1} END{exit bad}' "$workflow" >/dev/null; then ok "the iOS secrets go to the shared import action and to the check of their names"; else bad "an iOS secret is used outside the shared action"; fi
if awk '/^[ \t]*- /{u=""} /^[ \t]*(-[ \t]*)?uses:/{u=$0} /secrets\.APPSTORE_/ && u !~ /upload-testflight@/ && !/APPSTORE_[A-Z0-9_]*:/ {print; bad=1} END{exit bad}' "$workflow" >/dev/null; then ok "the App Store Connect key goes only to the shared upload action and to the check of its names"; else bad "an App Store Connect secret is used outside the shared upload action"; fi
if grep -E 'secrets\.' "$repo/.github/workflows/ios-build.yml" | grep . > /dev/null; then bad "ios-build.yml (the unsigned check) uses a secret"; else ok "ios-build.yml uses no secret"; fi
# What App Store Connect and TestFlight need of the iOS build (docs/ios-install.md): the build number is a
# cache variable the workflow gives the number of the run, the property list says it uses no encryption of
# its own, the iPad is available in all four orientations (so UIRequiresFullScreen is not needed), and the
# 1024 pixel icon has no alpha channel (colour type 2, RGB: the byte at offset 25 of a PNG).
grep -q 'SNS_IOS_BUILD_NUMBER' "$repo/libs/platforms/ios/platform.cmake" && grep -q 'SNS_IOS_BUILD_NUMBER=' "$workflow" \
  && ok "the iOS build number is a cache variable, and the release job gives it the number of the run" || bad "the iOS build number is not wired from the release job"
grep -A1 'ITSAppUsesNonExemptEncryption' "$repo/libs/platforms/ios/packaging/Info.plist.in" | grep '<false/>' > /dev/null \
  && ok "Info.plist says the program uses no encryption of its own" || bad "Info.plist does not set ITSAppUsesNonExemptEncryption to false"
[ "$(grep -c 'UIInterfaceOrientation' "$repo/libs/platforms/ios/packaging/Info.plist.in")" -ge 7 ] \
  && ok "the iPad is available in every orientation, so the app does not need UIRequiresFullScreen" || bad "the iPad orientations changed: does the app now need UIRequiresFullScreen?"
icon="$repo/libs/platforms/ios/packaging/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
[ "$(od -An -tu1 -j25 -N1 "$icon" | tr -d ' ')" = 2 ] && ok "the 1024 pixel app icon has no alpha channel" || bad "the app icon has an alpha channel, which App Store Connect refuses"
# iOS is distributed through TestFlight only: an IPA that lists devices would publish them in a public repository.
if grep -n 'ad-hoc\|ad hoc\|itms-services\|manifest.plist\|IOS_IPA_ON_RELEASE\|RELEASE_WITHOUT_IOS\|package-ios' "$workflow" | grep -v '^[0-9]*: *#' | grep . > /dev/null; then bad "release.yml still has an ad-hoc iOS path"; else ok "release.yml has no ad-hoc iOS path (no manifest, no itms-services link, no IPA on the release)"; fi
if grep -q 'upload-artifact' <(sed -n '/^  ios:/,/^  android:/p' "$workflow") && sed -n '/^  ios:/,/^  android:/p' "$workflow" | grep 'name: ios-adhoc\|name: package-ios' > /dev/null; then bad "the iOS job keeps an IPA that could list devices"; else ok "the iOS job keeps no IPA that lists devices"; fi
grep -q 'method: app-store' "$workflow" && grep -q 'actions/upload-testflight@[0-9a-f]\{40\}' "$workflow" && grep -q "vars.SIGN_IOS_UPLOAD == 'true'" "$workflow" \
  && ok "the iOS job exports for the App Store, uploads with the shared action and runs only when SIGN_IOS_UPLOAD is true" || bad "the iOS job is not the TestFlight job"

# One bundle identifier everywhere (it is the App ID the profile was made for).
bundle_id="com.iainchesworthlabs.snapandspell"
for file in "$workflow" "$repo/libs/platforms/ios/platform.cmake" "$repo/libs/platforms/macos/platform.cmake" "$repo/libs/platforms/ios/packaging/verify_ipa.sh"; do
  grep -q "$bundle_id" "$file" && ok "$(basename "$file") says $bundle_id" || bad "$(basename "$file") does not say $bundle_id"
done
grep -q 'NSCameraUsageDescription' "$repo/libs/platforms/ios/packaging/Info.plist.in" \
  && [ "$(grep -A1 NSCameraUsageDescription "$repo/libs/platforms/ios/packaging/Info.plist.in" | sed -n 2p | sed 's/^ *//')" = "$(grep -A1 NSCameraUsageDescription "$repo/libs/platforms/macos/packaging/Info.plist.in" | sed -n 2p | sed 's/^ *//')" ] \
  && ok "the iOS camera usage text is the macOS one" || bad "the iOS camera usage text differs from the macOS one"
# Every language either bundle claims has the camera question in it, and no other is left over.
for platform in ios macos; do
  "${SNS_PYTHON:-python3}" -I - "$repo" "$platform" <<'PY' && ok "the $platform camera usage text is there in every language" || bad "the $platform camera usage text is missing a language (assets/apple)"
import pathlib, plistlib, re, sys
root = pathlib.Path(sys.argv[1])
plist = (root / "libs/platforms" / sys.argv[2] / "packaging/Info.plist.in").read_text(encoding="utf-8")
listed = re.search(r"<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>", plist, re.S).group(1)
claimed = set(re.findall(r"<string>([^<]+)</string>", listed)) - {"en"}
texts = {p.parent.name.removesuffix(".lproj"): plistlib.loads(p.read_bytes()).get("NSCameraUsageDescription", "")
         for p in (root / "assets/apple").glob("*.lproj/InfoPlist.strings")}
sys.exit(claimed != set(texts) or not all("Snap and Spell" in text for text in texts.values()))
PY
done

# --- the Android build: the unsigned check's pins and the release job's secrets ----------
# (tests/platform/check_android.cmake holds the rest: the kit, the NDK, the secrets by name.)
echo "android-build.yml"
file="$repo/.github/workflows/android-build.yml"
grep -q "cmakeVersion: \"$cmake_pin\"" "$file" && grep -q "ninjaVersion: \"$ninja_pin\"" "$file" && grep -q "uses: $qt_action" "$file"   && ok "android-build.yml pins CMake, Ninja and the Qt action as toolchain-versions.json does" || bad "android-build.yml's toolchain pins differ from toolchain-versions.json"
if grep -E '^\s*(-\s*)?uses:\s*[^./ ]' "$file" | grep -Ev '@[0-9a-f]{40}( |$)' | grep . > /dev/null; then bad "an action in android-build.yml is not pinned to a full commit SHA"; else ok "android-build.yml pins every action to a full commit SHA"; fi
grep -Eq '^permissions: \{\}$' "$file" && ok "android-build.yml has no permissions at the top level" || bad "android-build.yml has top-level permissions"
if grep -E 'secrets\.' "$file" | grep . > /dev/null; then bad "android-build.yml (the debug-signed build) uses a secret"; else ok "android-build.yml uses no secret"; fi
grep -q 'name: package-android' "$workflow" && ok "the Android packages are uploaded as package-android, which the assemble job downloads with the other packages" || bad "package-android is not uploaded by release.yml"

echo
if [ "$failures" -eq 0 ]; then
  echo "release tooling: $checks check(s) passed"
else
  echo "release tooling: $failures of $checks check(s) FAILED" >&2
  exit 1
fi
