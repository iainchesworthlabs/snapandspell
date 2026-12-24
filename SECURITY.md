# Security policy

## Reporting a vulnerability

Report a security vulnerability **privately**. Do not use a public issue or a pull request.

1. Open the **Security** tab of the repository on GitHub.
2. Choose **Report a vulnerability**. GitHub opens a private advisory that only you and the maintainer can see.

Give this information:

- The version (`sns-cli --version` shows it) and the platform.
- The part that has the problem: `sns-cli`, the Qt Quick window or the library.
- The steps to cause the problem: the board, the word list and the command line. A small word list is best.
- The effect that an attacker can cause.

Do not attach a picture of a person or a room.

If you cannot use the form, open an issue that says only that you have a security matter. Do not give the details. The
maintainer will reply in the issue and arrange a private channel.

### What counts

The programs read the files and arguments that you give them. The application also reads a camera picture and its
own store file. The programs write to the console, a window and the store file. The project's own code does not open
network connections. These problems are vulnerabilities:

- A crash, a hang or a memory-safety fault that a board, a word list, a command line or a **store file** can cause.
- The same type of fault from a **camera frame**. A frame is untrusted input. The board reader (`libs/scan`) checks
  the size and the format of a frame before it reads a pixel. Tests use drawn frames,
  malformed frames and fuzzed input ([docs/fuzzing.md](docs/fuzzing.md)). There are no tests with hostile frames from a
  real camera.
- A camera frame that the application writes to disk or sends to a different place. The application must process each
  frame only in memory.
- A fault in the build files or the workflow files of this repository.

### What does not count

A *profiling* build is not a release. The Debug and profiling presets add the Tracy profiler to the programs. While
such a program runs, Tracy **opens a TCP listener on port 8086 on every interface** and answers discovery broadcasts
([docs/profiling.md](docs/profiling.md#the-profiler-listens-on-the-network)). This behaviour is not a vulnerability.

The release presets do not include Tracy. `cpack` does not make a package from a Tracy build, and
`tools/package/check_package.ps1` rejects a package that contains a Tracy client. But the CI artefact of a Debug
build has the open port, and so does your own Debug build. Do not run a Debug build on an untrusted network.

### What to expect

One person maintains Snap and Spell. Thus we cannot promise a response time or a date for a fix. Do not publish the
details immediately. Agree on a publication date with the maintainer in the advisory.

## Verifying a release

We sign each release. Each file of a release has a detached GPG signature (`.asc`), and `SHA512SUMS` lists all the
files. The signing key belongs to the organisation:

```text
Iain Chesworth Labs Releases <iain.chesworth@gmail.com>
Ed25519, created 2026-10-22, expires 2028-10-21
Fingerprint: FD13 CB8C AC83 1664 8CD9  74D0 8149 254C 4189 4DBE
             (FD13CB8CAC8316648CD974D08149254C41894DBE)
```

Trust the fingerprint on this page. Do not trust a key file that comes with a download. If the key and the file come
from the same place, a good signature shows only that the two agree. The public key is
[`docs/signing-key.asc`](docs/signing-key.asc).

To check a download, put the files in one folder and run these commands:

```sh
gpg --import docs/signing-key.asc
gpg --fingerprint FD13CB8CAC8316648CD974D08149254C41894DBE   # compare with the line above
gpg --verify SHA512SUMS.asc SHA512SUMS
sha512sum -c SHA512SUMS
```

Builds also have GitHub build-provenance attestations and a CycloneDX software bill of materials. To check the
attestation of a file, run this command:

```sh
gh attestation verify <file> --repo iainchesworthlabs/snapandspell
```

If we replace or revoke this key, one commit changes both this section and `docs/signing-key.asc`.

## Supported versions

There is no release yet. Until the first release, we support only the `develop` branch. After the first release, this
section will show which versions get fixes.
