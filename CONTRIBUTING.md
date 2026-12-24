# Contributing

Thank you for your interest in Snap and Spell. This guide tells you the rules that you cannot see in the code.

## Before you start

For a change that is larger than a spelling correction, open an issue first and describe your idea. We can then
agree on the solution before you do the work. Do not open an issue for a security problem. Report it privately, as
the [security policy](SECURITY.md) tells you. All contributors must obey the
[code of conduct](CODE_OF_CONDUCT.md).

Read [docs/roadmap.md](docs/roadmap.md) for the plan. Read [docs/architecture.md](docs/architecture.md) for the
parts that we do not plan to build yet.

## Branching model

The project is trunk-based:

- **`develop`** is the trunk and the default branch. Send your pull request to this branch. The branch is protected,
  and you cannot push to it directly ([docs/branch-protection.md](docs/branch-protection.md)).
- **`main`** contains only published releases. A release is a `v*` tag on a `develop` commit, and the release
  workflow moves `main` to that commit. Do not open a pull request into `main`.
- The name of a work branch starts with `feature/`, `bugfix/`, `docs/`, `chore/` or `agent/`. After the prefix, use
  only lower-case letters, digits and `-`. The Policy check refuses all other names. The `pre-push` hook in
  `tools/hooks` finds an incorrect name before you push.
- The merge queue squashes each pull request into one commit on `develop`.

## Set up your build

[docs/building.md](docs/building.md) gives the requirements, the presets and the options. On Windows, use these
commands:

```sh
git clone https://github.com/iainchesworthlabs/snapandspell
cd snapandspell
# VCPKG_ROOT must point at a clone of the labs' vcpkg fork (docs/building.md)
cmake --preset windows-msvc-debug
cmake --build --preset windows-msvc-debug
ctest --preset windows-msvc-debug
```

On Linux, use `linux-gcc-debug`. On macOS, use `macos-clang-debug`. CI builds and tests all three. If you find a
problem with a different compiler or system, tell us about it.

Some checks are PowerShell 7 scripts (`pwsh`). If PowerShell 7 is not installed, your build does not run these
checks, but CI does.

## Tests are not optional

Add a test for each new behaviour. For a bug fix, add a test that fails without the fix.
[docs/testing.md](docs/testing.md) tells you where to put each type of test and how to add it. Debug builds use
AddressSanitizer. The build stops at each compiler warning in the project's own code. Correct the cause of the
warning, and do not hide the warning.

## Platform code

CMake selects the operating system, not the source code. Put code that is different between systems in
`libs/platforms/<name>/`, behind a header in `libs/platforms/interfaces/`. Add the new files to the `platform.cmake`
file of that platform. Do not use these items outside `libs/platforms/` and `tests/platform/`:

- `#if`, `#ifdef`, `#else`, `#endif`, `#define` or `#undef` in the project's own C++ code
- an operating system header (`<windows.h>`, `<unistd.h>`, `<sys/...>`)
- a call that gets the name of the system (`QSysInfo`, `Q_OS_*`, `Qt.platform`)
- a test of `WIN32`, `APPLE`, `UNIX` or `CMAKE_SYSTEM_NAME` in a CMake file. Only `cmake/Platform.cmake` and the
  platform fragments can have these tests.

The `platform.isolation` test makes sure that the code obeys this rule. To run the check directly, use this command:

```sh
pwsh ./tools/checks/check_platform_isolation.ps1
```

[docs/platform-isolation.md](docs/platform-isolation.md) gives the reasons, the alternatives to `#ifdef` and the
steps to add a platform.

## Code style

- Use C++23 without compiler extensions. Use `std::expected` for a failure that you expect, and do not throw an
  exception for it. Follow the style of the code near your change.
- Run `clang-format` before you commit. The rules are in [`.clang-format`](.clang-format).
- [`.clang-tidy`](.clang-tidy) contains the configuration for static analysis.
- Do not put GUI code or platform code in the library. Use Qt only in `apps/app`.

## Text style

Write text for users and contributors in Simplified Technical English (ASD-STE100):

- Use a maximum of 20 words in an instruction and 25 words in a description.
- Put one idea in each sentence. Use the active voice and simple tenses.
- Do not use contractions or semicolons.
- Use one name for each thing. For example, always write "parent area", "board", "tile" and "grown-up".

Pip, the mascot, can use short friendly phrases such as "Ooh, look inside!". A sentence from Pip has a maximum of
eight words.

## Commits and pull requests

- Start the commit message with a short summary in the imperative ("Add ...", "Fix ..."). If the reason is not
  clear, explain it in the body.
- Sign off each commit with `git commit -s`. See "Developer Certificate of Origin" below. Do not add other trailers
  to a commit message. A CI check reads each commit of a pull request ([docs/ci.md](docs/ci.md)).
- To use the hooks, run this command one time in each clone:

  ```sh
  git config core.hooksPath tools/hooks
  ```

  | Hook | What it checks | Necessary tool |
  | --- | --- | --- |
  | `pre-commit` | The format of staged C++ files | `clang-format` |
  | `commit-msg` | The text of the commit message | PowerShell 7 |
  | `pre-push` | The name of the branch | None |

  If the necessary tool is not installed, the hook tells you and permits the commit. CI does the same checks.

- Before you push, run `python3 tools/ci/precheck.py`. It runs the static checks on your commits and shows what CI
  will build. It must have a clone of `icl-common-infra` beside this clone, or `ICL_INFRA` set to its location.
- Put only one subject in a pull request. Do not add an unrelated refactor to a bug fix.
- If a user can see the effect of your change, add a fragment to [changelog.d](changelog.d/README.md). Do not edit
  [CHANGELOG.md](CHANGELOG.md) in a pull request.
- If you change a requirement, or rename or remove a test, correct the related row in
  [docs/requirements/](docs/requirements.md). The `requirements.matrix` test finds rows that refer to a missing test.
- CI builds the documentation in strict mode, so a broken link or heading causes a failure. To check the
  documentation before you push, run these commands:

  ```sh
  pip install -r .github/requirements/docs.txt
  mkdocs build --strict --config-file mkdocs-dev.yml   # the developer pages
  mkdocs build --strict                                # the pages of the website
  ```

- Do not commit these items:
  - a word list, if `data/README.md` does not give its source and licence
    ([docs/licensing.md](docs/licensing.md#the-word-list))
  - a picture of a person
  - a trained model
  - build output.

  The `.gitignore` file excludes camera captures, model files and build output. Do not bypass it.

## Opening a pull request

1. Push your branch and open a pull request against `develop`.
2. Describe the change and its reason. Tell us which tests you did, and on which system.
3. Make sure that all the checks pass. [docs/ci.md](docs/ci.md) describes the checks.
4. When the checks pass, the merge queue merges the pull request.

## Licence of contributions

We accept contributions under the licence of the project. Source files are GPL-3.0-or-later. See [LICENSE](LICENSE)
and [docs/licensing.md](docs/licensing.md).

### Developer Certificate of Origin

When you add a `Signed-off-by` line to a commit, you certify this text from
[developercertificate.org](https://developercertificate.org/):

> (a) The contribution was created in whole or in part by me and I have the
> right to submit it under the open source license indicated in the file; or
>
> (b) The contribution is based upon previous work that, to the best of my
> knowledge, is covered under an appropriate open source license and I have the
> right under that license to submit that work with modifications, whether
> created in whole or in part by me, under the same open source license (unless
> I am permitted to submit under a different license), as indicated in the file;
> or
>
> (c) The contribution was provided directly to me by some other person who
> certified (a), (b) or (c) and I have not modified it.
>
> (d) I understand and agree that this project and the contribution are public
> and that a record of the contribution (including all personal information I
> submit with it, including my sign-off) is maintained indefinitely and may be
> redistributed consistent with this project or the open source license(s)
> involved.

If this guide is not clear or not correct, open an issue and tell us.
