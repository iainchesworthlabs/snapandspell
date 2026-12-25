# Releasing

A `v*` tag on `develop` becomes a GitHub Release. `release.yml` builds, tests and packages the
files; the shared release workflow of `icl-common-infra` checks the tag, signs, attests, publishes
and moves `main`. Nothing here runs on a pull request or in the merge queue, and none of it is a
required check. The iOS and Android builds are described in [CI](ci.md#ios).

## Cutting a release

1. Merge pull requests into `develop`. Each user-visible change brings a changelog fragment.
2. In one pull request set `project(... VERSION x.y.z)` in `CMakeLists.txt` and `"version"` in
   `vcpkg.json`, and assemble the changelog:
   `python3 <icl-common-infra>/scripts/changelog_tool.py assemble --version x.y.z --date YYYY-MM-DD`.
   A final release needs the `## [x.y.z]` section this creates. A pre-release (`v0.1.0-rc.1`) can
   skip the assembly: its notes are the fragments still in `changelog.d/`, which stay for the final
   release. `changelog_tool.py notes --version x.y.z --allow-pending` prints what a release would say.
3. Optional, and worth doing for the first release: tag `v0.1.0-rc.1` on `develop`. It takes the real
   path (the real key, attestations, a published pre-release) without making a final release.
4. Tag the merge commit and push the tag:

   ```sh
   git tag -s v0.1.0 -m "Snap and Spell 0.1.0"
   git push origin v0.1.0
   ```

5. The `Publish` job waits for your approval in the `release` environment. When it is green the release
   is public and, for a final release, `main` has been fast-forwarded to the tag. The push to `main`
   publishes the documentation site, and the release bot moves `site`, which publishes
   [the website](#the-website) with the game of this release.

A packaging fix after a tag is a new tag (`v0.1.1`). The `tags` ruleset refuses moving or deleting a
`v*` tag, and a moved tag would make the signatures and attestations of the first describe something
that is no longer there.

## What a release holds

| Platform | Built on | Packages |
| --- | --- | --- |
| Windows x64 | `windows-2025-vs2026`, MSVC, Qt 6.12.0 | `SnapAndSpell-<v>-win64<s>.zip`, `...-win64<s>.exe` (NSIS installer): the application and `sns-cli`. `<s>` is `-unsigned`, `-testsigned` or nothing ([Windows signing](#windows-signing)) |
| Linux x64, the application | `ubuntu-24.04`, GCC 16, Qt 6.12.0 | `SnapAndSpell-<v>-x86_64.AppImage`, with Qt inside |
| Linux x64, the solver | `ubuntu-26.04`, GCC | `.zip`, `.tar.gz`, `.deb`, `.rpm` of `sns-cli` only |
| macOS arm64 | `macos-26`, AppleClang, Qt 6.12.0 | `SnapAndSpell-<v>-Darwin.dmg`: the application bundle and `sns-cli`; signed and notarised when the Apple secrets are set |
| Web | `ubuntu-24.04`, Emscripten, Qt 6.12.0's WebAssembly kit | `SnapAndSpell-<v>-web.zip`: the static files of the page ([Playing in a browser](web.md)); GPL-3.0-only, because the page carries Qt's `qtloader.js` |
| iPhone / iPad | `macos-26`, Xcode, Qt's iOS kit | no file: the build goes to TestFlight, when `SIGN_IOS_UPLOAD` is true ([iOS](ci.md#ios)) |
| Android arm64 | `ubuntu-26.04`, Qt's Android kit | `...-android-arm64.apk` and `.aab`, when the four keystore secrets are set ([Android](ci.md#android)) |
| Any | the tagged commit | `SnapAndSpell-<v>-source.tar.gz` (`git archive`, so `.gitattributes` decides what stays out) |

Beside them: `SnapAndSpell-<v>.cdx.json` (the CycloneDX 1.6 SBOM, [below](#the-sbom)),
`SHA512SUMS`, and a detached `.asc` signature for every file. A pre-release's files carry its version
(`...-0.1.0-rc.1-...`, a deb `0.1.0~rc.1`, an rpm release `0.rc.1`).

Release builds have Tracy off: the Release presets turn it off (`tests/profiling/check_presets.cmake`
holds that), and every build job fails if `CMakeCache.txt` has it on or a package it can list holds a
file with Tracy or a sanitizer runtime in its name.

Linux packages start on the oldest system the project supports, Ubuntu 24.04 (glibc 2.39). The application
is built on that system: an AppImage carries libraries of the system it is made on, and those of
`ubuntu-26.04` (glib and mp3lame, and the program itself) need glibc 2.43. GCC 16 comes from `setup-gcc`;
the program needs nothing of its C++ library that Ubuntu 24.04's does not have. The solver is built on
`ubuntu-26.04`, and carries no library. Two checks hold the promise. `Start the Linux packages on Ubuntu
24.04` runs every package on a runner that had no part in the build. Both Linux legs also run the shared
`check-glibc-floor` action: the command-line leg on the install tree its deb, rpm and archives are made
from, the application leg on the unpacked AppImage. It fails, naming the file and the symbol, when a program
or library needs more than 2.39. To raise the floor, pass `allowed` to the action and give the reason here.

Not built: a deb or rpm of the application (it needs a Qt 6.12 that no distribution packages; the
AppImage is the application), a production Authenticode signature on the Windows files (SmartScreen
warns on first run; the GPG signature and the attestation prove who built a file; see
[Windows signing](#windows-signing)), Intel macOS and Linux arm64 (no hosted runner in the matrix). Releasing to a public store is a separate licensing decision (D2).

## The jobs

| Job | What it does |
| --- | --- |
| `Prepare the release` | Decides the mode. For a tag, `tools/release/check_release_ref.sh` requires `vMAJOR.MINOR.PATCH[-prerelease]` and the same version in `CMakeLists.txt` and `vcpkg.json`. |
| `Build ...` (Windows, Linux solver, Linux application, macOS) | Configures the Release preset, builds, runs all of ctest, packages, smoke-tests what it packaged and checks what is in it (`check_release_build.ps1`: Tracy and sanitizers off, the expected packages present). |
| `Start the Linux packages on Ubuntu 24.04` | Solves a board with `sns-cli` from each solver package and runs the AppImage's `--smoke 10`, on a new `ubuntu-24.04` runner without the build's compiler or Qt kit. |
| `Build the iOS App Store IPA for TestFlight`, `Build the signed Android packages` | A tag, or a manual run unless its input is unticked (the iOS one only when `SIGN_IOS_UPLOAD` is true; a manual run uploads to TestFlight only with `upload_testflight`). |
| `Web bundle` | `web-build.yml`, called by the release: builds the page with Emscripten and Qt's WebAssembly kit, checks what is in it (`verify_web.sh`), starts it in Chrome (`smoke_web.sh`) and uploads the zip as `package-web`. The weekly rehearsal builds it too. |
| `Source archive and SBOM` | Downloads the packages, archives the source, writes the SBOM. A rehearsal ends here. |
| `Publish` | The shared workflow. `Verify tag`: semver, on `develop`, the release has notes. `Sign and publish` (the `release` environment): `SHA512SUMS`, signatures checked against `docs/signing-key.asc`, attestations, the GitHub Release. `Fast-forward release branch`: for a final release, the release bot moves `main`. |
| `Move the site branch` | For a final release only: the shared `site-move.yml` moves `site` to the tag, and `docs.yml` publishes the website from it. |
| `Add the install notes` | Appends the iPhone and Android install sections to the notes, when those files exist. |

A tag-triggered run uses the workflow file at the tagged commit, so a release is built by the
pipeline that was reviewed with it.

## Rehearsal

```sh
gh workflow run release.yml --ref develop
```

The same workflow, started by hand or weekly (Sunday 03:23 UTC), builds, tests, packages and writes the
SBOM, and signs and publishes nothing. The files are the run's `package-*` artifacts for 14 days. The
`ios` and `android` inputs (default true, by hand only) also build those packages with the real
secrets; untick them to rehearse the desktop packages alone. Unpack each package on its platform and
run it: `sns-cli`, and `SnapAndSpell --smoke 10` for the application. The weekly run exists so
that a Release build that has quietly stopped working is found on a Sunday, not on the day of a release.

## The website

<https://iainchesworthlabs.com/snap-and-spell/> is published by two kinds of release. Neither builds the game for the
site: `play/` is always the web bundle that the latest final code release attached
(`SnapAndSpell-<version>-web.zip`, checked against `SHA512SUMS`, its signature and its attestation), so an unreleased
game never reaches the public through the site. Before the first final release `play/` holds a "coming soon" page.

### A code release

The `v*` tag flow above, with the owner's approval of the `release` environment. After `Publish`, the job
`Move the site branch` moves `site` to the tag and `docs.yml` builds the pages of that tag, takes the game from the
release that has just been published, and deploys both: check that run. A pre-release (`v1.0.0-rc.1`) does not move
`site` and is not the game the site serves.

### A site release

Publishes the current pages of `develop` (the files in `tools/docs/site_paths.json`: the three pages, `theme.css`,
`icl-app.json`, `docs/assets/`, the copy deck, `mkdocs.yml`, the page checks and `tools/docs/`) without a code release
and **without anyone's approval**. Anyone who can run workflows in this repository can start one:

```sh
gh workflow run site-release.yml --ref develop
gh run watch
```

It checks the pages first (the strict build, the kit and page checks, the wiring tests), then puts one commit with
only the site files on `site`; the run of `docs.yml` on that push deploys it. It does not touch the game: the site
keeps serving the latest release's. The next code release makes a merge commit on `site` that has the tag's tree, and
`site` is never moved backwards. A merge to `develop` does not publish by itself. Before the first code release the run
creates `site` itself and the pages go up with the "coming soon" page for the game.

A page section that describes something the released game does not have yet can be held until a release with
`<!-- held-until X.Y.Z -->` markers ([CI](ci.md#holding-a-section-of-a-page)). Writing the markers is a manual step.

### What the owner sets up once

1. In `iainchesworthlabs/icl-site`: register the app `snap-and-spell` in `infra/lib/apps.ts` with `publishRef: 'site'`,
   and deploy the infrastructure (its `deploy-infra.yml` workflow), which creates the production and preview deploy
   roles.
2. Give this repository's OIDC subject claim the keys the roles' trust policy expects:
   `gh api -X PUT repos/iainchesworthlabs/snapandspell/actions/oidc/customization/sub -F use_default=false -F use_immutable_subject=true -f "include_claim_keys[]=repo" -f "include_claim_keys[]=context" -f "include_claim_keys[]=event_name"`
3. Set the repository secrets `DOCS_ROLE_ARN`, `DOCS_PREVIEW_ROLE_ARN`, `DOCS_BUCKET` and `DOCS_DISTRIBUTION_ID`
   (values from the deployed stack). The organisation's `RELEASE_BOT_APP_ID` and `RELEASE_BOT_PRIVATE_KEY` already
   reach this repository.
4. Environments. `site-publish` (used by a site release): create it with **no required reviewers** and no wait timer.
   Optionally limit its deployment branches to `develop`. GitHub also creates it on the first run, unprotected, if it
   is absent. The environment `site-release` (the shared workflow's default name, used by the previous design) is no
   longer used: delete it, or leave it. If a reviewer is added to `site-publish`, a site release waits for approval
   again. The `release` environment is untouched and keeps the approval of a code release.
5. Add `refs/heads/site` to the excluded names of the `branch-names` ruleset, or the release bot cannot create the
   branch.
6. Add the ruleset in `.github/rulesets/site-publish-only.json`, with the release bot's App ID in place of
   `__RELEASE_BOT_APP_ID__`: only the bot creates or moves `site`.
7. Nothing else is needed for the first site release. Run it once from `develop` with `gh workflow run site-release.yml
   --ref develop` and check the run of `docs.yml` that follows (see "Trying it" below).

Trying it for the first time: nothing here has run on GitHub. The safe order is (a) open a pull request that touches
`docs/` and see the preview deploy, which exercises the build and the preview role; (b) run the site release once while
no code release exists, which creates `site` and publishes the pages with the placeholder under `play/`, and read the
page at `/snap-and-spell/` and `/snap-and-spell/play/`; (c) cut `v0.1.0-rc.1` (a rehearsal that does not move `site`),
then the first final release, and read `play/` again.

## What the author sets up once

The organisation holds the release secrets (`REPO_GPG_PRIVATE_KEY`, `REPO_GPG_PASSPHRASE`,
`RELEASE_BOT_APP_ID`, `RELEASE_BOT_PRIVATE_KEY`), the `release` environment and the `tags` and
`main-release-only` rulesets. `admin/apply.sh` in `icl-common-infra` applies the environment and the
rulesets; the secrets are in its `docs/secrets.md`. The public key is `docs/signing-key.asc` and its
fingerprint is in [SECURITY.md](https://github.com/iainchesworthlabs/snapandspell/blob/develop/SECURITY.md#verifying-a-release).
Replacing the key means a new `docs/signing-key.asc` and a new fingerprint in `SECURITY.md` and the
README in the same commit; old releases keep verifying against the old key, which stays in the history.

This repository adds:

- **iOS** (TestFlight): the organisation's `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`,
  `APPSTORE_API_KEY_ID`, `APPSTORE_API_ISSUER_ID` and `APPSTORE_API_PRIVATE_KEY` (they must reach this
  repository), one repository secret, `IOS_PROVISIONING_PROFILE_BASE64` (an App Store profile, no devices; it
  lasts until the certificate expires, 2027-07-16), and the repository variable `SIGN_IOS_UPLOAD=true`
  ([Installing on an iPhone or iPad](ios-install.md#for-the-owner)). There is no iOS file on a release: a
  build that installs from a file would list its devices' identifiers, and the repository is public.
- **Android**: four repository secrets for the upload keystore, made with
  `tools/release/new_android_keystore.sh` ([Android](ci.md#android)). With none set the release has no
  Android file; with some set and not all, the job fails. The job does not upload to Google Play:
  the `.aab` is on the release, and the owner adds it in Play Console
  ([Submitting to the stores](store/submission.md)). It has not been run with real keystore secrets (the iOS job has: TestFlight builds 20 to 32).
- **macOS signing** (optional): `MACOS_CERTIFICATE`, `MACOS_CERTIFICATE_PASSWORD`, `MACOS_SIGN_IDENTITY`,
  `NOTARY_APPLE_ID`, `NOTARY_TEAM_ID`, `NOTARY_PASSWORD`. Without them the disk image is unsigned and
  Gatekeeper warns.
- **The AppImage tools** are pinned by SHA-256 in `linuxdeploy.pins`. To bump one, change the tag in its
  URL, set its hash to `PENDING` and run `libs/platforms/linux/packaging/pin_linuxdeploy.sh` on a machine
  you trust.

## Windows signing

The Windows leg signs behind the repository variable `SIGN_WINDOWS` (standard section 13, D17), with the
shared `sign-windows` action of icl-common-infra:

| `SIGN_WINDOWS` | What the leg does | Package names |
| --- | --- | --- |
| `false` (the default; unset counts as `false`) | nothing is signed | `...-win64-unsigned.zip`, `...-win64-unsigned.exe` |
| `test` | `SnapAndSpell.exe` and `sns-cli.exe` are signed where they are built, so the ZIP and the installer carry the signed files; the installer is signed too; every signature has an RFC 3161 timestamp | `...-win64-testsigned.zip`, `...-win64-testsigned.exe` |
| `production` | the action fails until a signing service is chosen and wired (D17, open) | none |

`test` needs the organisation secrets `WIN_TESTSIGN_PFX_BASE64` and `WIN_TESTSIGN_PFX_PASSWORD`: the
leaf certificate of the owner's personal CA, never the CA's key. It is trusted only on a machine that has
the CA's root installed, so the release notes must say that a `-testsigned` file is a test signature
([test signing](https://github.com/iainchesworthlabs/icl-common-infra/blob/develop/docs/test-signing.md)).
Qt's own DLLs in the ZIP and the installer are not re-signed. A rehearsal signs and names the files the
same way, so the mode can be tried with a dispatch before a tag. Changing the variable is the owner's
(Settings, Secrets and variables, Actions, Variables).

## Checking a download

With the files in one folder:

```sh
gpg --import docs/signing-key.asc
gpg --fingerprint FD13CB8CAC8316648CD974D08149254C41894DBE   # compare with SECURITY.md
gpg --verify SHA512SUMS.asc SHA512SUMS
sha512sum -c SHA512SUMS
gh attestation verify SnapAndSpell-0.1.0-win64-unsigned.zip --repo iainchesworthlabs/snapandspell
```

## The SBOM

`tools/release/generate_sbom.ps1` writes a CycloneDX 1.6 document from what the repository already
records, not from a scan of the binaries:

- the application and `sns-cli` (both GPL-3.0-or-later), with the
  commit and the repository;
- Qt by module at the version in `.github/toolchain-versions.json`, under the licence it is used
  under, only if a ZIP in the release carries `Qt6Core.dll` or a package is an AppImage, a disk image
  or an iOS IPA (which carry Qt by construction); likewise the Microsoft Visual C++ runtime. The
  command-line packages claim no Qt;
- the data that ships: the ENABLE word list and each bundled font file, with SHA-256 hashes computed
  from the files in the tree;
- what only built or tested it, with `scope: excluded`: vcpkg, CMake, Ninja and every port vcpkg
  installed, read from the `vcpkg.spdx.json` files vcpkg writes;
- each release file as a `distribution` reference with its SHA-256.

It states that it is incomplete for third parties: Qt contains third-party code that the SPDX
documents of the Qt kit describe. The output is deterministic for a given tag and commit.
`release-tooling.yml` validates a generated SBOM against the CycloneDX 1.6 JSON Schema.

## When a release run goes red

| Message | Cause |
| --- | --- |
| `the tag ... is version X but CMakeLists.txt declares Y` | The release pull request did not change `project(VERSION)` or `vcpkg.json`, or the tag is on the wrong commit. Delete the tag (admin), fix, tag again. |
| `... has no release notes: CHANGELOG.md has no '## [x.y.z]' section` | Assemble the changelog in a pull request (step 2). |
| `... does not point at a commit on develop` | A tag is made on a commit that `develop` contains. For a try-out, use a `-rc` tag on `develop`. |
| `missing organisation secrets` | The organisation secrets are not available to this repository (`docs/secrets.md` in `icl-common-infra`). |
| `docs/signing-key.asc is missing`, or a signature does not verify against it | The committed key is not the key that signed. |
| `SNS_ENABLE_TRACY is 'ON'` / `contains the profiler` | A Release configuration or package has Tracy in it. The presets decide; `tests/profiling/check_presets.cmake` should have failed first. |
| `no package ending .rpm` (and similar) | CPack dropped a generator because its tool was missing at configure time. Read the configure log's `Packaging:` line. |
| `makensis.exe is not in ...` | The NSIS install failed. NSIS is pinned to 3.13.0 from Chocolatey. |

## Not verified until it runs on GitHub

`release.yml` has run on GitHub only as rehearsals (a manual run, and the weekly schedule), never as a tag: three manual runs on 2026-12-11 and 12 passed and uploaded TestFlight builds; the weekly runs on `develop` on 6 and 13 December and a manual run on 16 December failed in the application's tests (the size-matrix suites in the Release builds). The Release build, the whole ctest suite, the ZIP package check
and the SBOM against its schema have run (locally and in `Package (Windows, Release)` on every push).
Written, linted and reasoned, and not yet run: the Linux and macOS desktop Qt builds, the AppImage,
the macOS bundle checks and signing, the NSIS installer's branding and silent install, the iOS signing,
archive and export (only the unsigned compile has run), the Android signing, and the shared `Publish`
job in this repository. The first rehearsal is expected to need a fix or two; that is what it is for.
