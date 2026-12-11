#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Tests of the wiring of the website's publication: tools/docs/site_paths.json, publish-site.yml, docs.yml and
release.yml.

Run with: python3 -m unittest discover -s tools/ci -p test_site_wiring.py

The work itself (plan, build and guard) is scripts/publish_site.py of icl-common-infra, tested there. What breaks here
is the glue: the `paths:` of the push trigger drifting from the list, a new page missing from it, something the game is
built from getting into it, the guard not being waited for, or a release not moving `site`. The files are read as text,
so no YAML library and no network are needed.
"""

from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORKFLOWS = ROOT / ".github" / "workflows"
PATHS = json.loads((ROOT / "tools" / "docs" / "site_paths.json").read_text(encoding="utf-8"))["paths"]
# The copy deck is not a page of the site. The build reads it, so it is published with the pages.
BUILD_INPUTS_IN_DOCS = ("docs/site/",)
PAGES = ["docs/index.md", "docs/privacy.md", "docs/support.md"]


def pattern_regex(pattern: str) -> re.Pattern[str]:
    """The matching of publish_site.py: `*` stays within a folder name, `**` crosses folders."""
    parts = re.split(r"(\*\*/|\*\*|\*|\?)", pattern)
    wild = {"**/": "(?:.*/)?", "**": ".*", "*": "[^/]*", "?": "[^/]"}
    return re.compile("".join(wild.get(part, re.escape(part)) for part in parts) + r"\Z")


def is_site_path(path: str) -> bool:
    return any(pattern_regex(pattern).match(path) for pattern in PATHS)


def files_under(folder: str) -> list[str]:
    """The files under a folder of the repository, relative to its root, without Python's caches."""
    return sorted(path.relative_to(ROOT).as_posix() for path in (ROOT / folder).rglob("*")
                  if path.is_file() and "__pycache__" not in path.parts)


def excluded_from_the_site() -> list[str]:
    """The entries of `exclude_docs` in mkdocs.yml, relative to docs/. A folder ends with a slash."""
    text = (ROOT / "mkdocs.yml").read_text(encoding="utf-8")
    match = re.search(r"(?m)^exclude_docs: \|\n((?:  .*\n)+)", text)
    if match is None:
        raise AssertionError("no exclude_docs in mkdocs.yml")
    return [line.strip().lstrip("/") for line in match.group(1).splitlines()]


def is_excluded(path: str, excluded: list[str]) -> bool:
    name = path.removeprefix("docs/")
    return any(name.startswith(entry) if entry.endswith("/") else name == entry for entry in excluded)


def read(name: str) -> str:
    return (WORKFLOWS / name).read_text(encoding="utf-8")


def job(text: str, name: str) -> str:
    """The text of the top-level job `name`, up to the next job."""
    match = re.search(rf"(?ms)^  {re.escape(name)}:\n(.*?)(?=^  [A-Za-z0-9_-]+:\n|\Z)", text)
    if match is None:
        raise AssertionError(f"no job {name}")
    return match.group(1)


def push_paths(text: str) -> list[str]:
    match = re.search(r"(?m)^    paths:\n((?:      - .*\n)+)", text)
    if match is None:
        raise AssertionError("no paths list")
    return [line.strip().removeprefix("- ").strip("\"'") for line in match.group(1).splitlines()]


class SitePaths(unittest.TestCase):
    def test_the_push_trigger_of_publish_site_is_the_list(self) -> None:
        self.assertEqual(push_paths(read("publish-site.yml")), PATHS)

    def test_only_the_three_pages_are_published(self) -> None:
        excluded = excluded_from_the_site()
        pages = [path for path in files_under("docs") if path.endswith(".md") and not is_excluded(path, excluded)]
        self.assertEqual(pages, PAGES,
                         "a developer page goes in exclude_docs of mkdocs.yml; a new page of the site goes in this test too")

    def test_every_file_that_mkdocs_publishes_is_a_site_path(self) -> None:
        excluded = excluded_from_the_site()
        for path in files_under("docs"):
            if not is_excluded(path, excluded):
                self.assertTrue(is_site_path(path), f"{path} is published: add it to tools/docs/site_paths.json and publish-site.yml")

    def test_a_page_that_is_not_published_is_not_a_site_path(self) -> None:
        excluded = excluded_from_the_site()
        for path in files_under("docs"):
            if is_excluded(path, excluded) and not path.startswith(BUILD_INPUTS_IN_DOCS):
                self.assertFalse(is_site_path(path), f"{path} is not published, so changing it should publish nothing")

    def test_what_builds_the_pages_is_a_site_path(self) -> None:
        for path in ("mkdocs.yml", ".github/requirements/docs.txt", "docs/site/landing.md",
                     "tools/ci/check_site_kit.py", "tools/ci/check_site_pages.py", *files_under("tools/docs")):
            self.assertTrue(is_site_path(path), path)

    def test_the_game_and_its_build_are_not_site_paths(self) -> None:
        built_from = ["CMakeLists.txt", "CMakePresets.json", "vcpkg.json", "CHANGELOG.md", "mkdocs-dev.yml"]
        for folder in ("apps", "libs", "cmake", "data", "assets", ".github/workflows", ".github/actions"):
            found = files_under(folder)
            self.assertTrue(found, folder)
            built_from += found
        for path in built_from:
            self.assertFalse(is_site_path(path), f"{path} would be published between releases")


class Workflows(unittest.TestCase):
    def test_publish_site_calls_the_shared_workflow_from_develop(self) -> None:
        text = read("publish-site.yml")
        self.assertRegex(text, r"(?m)^  push:\n    branches: \[develop\]\n")
        self.assertRegex(text, r"(?m)^concurrency:\n  group: publish-site\n  cancel-in-progress: false$")
        self.assertRegex(job(text, "publish"), r"icl-common-infra/\.github/workflows/publish-site\.yml@[0-9a-f]{40}")

    def test_nothing_is_built_or_deployed_for_a_push_that_fails_the_guard(self) -> None:
        text = read("docs.yml")
        self.assertRegex(text, r"(?m)^  push:\n    branches: \[site\]\n")
        self.assertRegex(job(text, "guard"), r"icl-common-infra/\.github/workflows/site-guard\.yml@[0-9a-f]{40}")
        self.assertIn("needs: guard", job(text, "web"))
        self.assertIn("needs: web", job(text, "assemble"))
        deploy = job(text, "deploy")
        for needed in ("needs: [assemble, guard]", "needs.guard.result == 'success'",
                       "needs.assemble.result == 'success'", "github.event_name == 'push'",
                       "production-ref: refs/heads/site"):
            self.assertIn(needed, deploy)

    def test_every_deploy_goes_to_this_site_in_the_region_of_the_stack(self) -> None:
        text = read("docs.yml")
        for name in ("deploy", "preview", "remove-preview"):
            body = job(text, name)
            self.assertIn("prefix: snap-and-spell\n", body, name)
            self.assertIn("region: us-east-1", body, name)

    def test_the_game_goes_under_play_with_its_program_compressed(self) -> None:
        self.assertIn('site_bundle.py "$RUNNER_TEMP/bundle" site/play', job(read("docs.yml"), "assemble"))

    def test_a_final_release_moves_the_site_branch_once_it_is_published(self) -> None:
        site = job(read("release.yml"), "site")
        self.assertIn("needs: [publish]", site)
        self.assertIn("needs.publish.result == 'success'", site)
        self.assertIn("github.ref_type == 'tag'", site)
        self.assertIn("!contains(github.ref_name, '-')", site, "a pre-release must not move the site")
        self.assertRegex(site, r"icl-common-infra/\.github/workflows/site-move\.yml@[0-9a-f]{40}")

    def test_the_shared_site_workflows_are_pinned_to_the_same_commit(self) -> None:
        pins = set()
        for name, workflow in (("publish-site.yml", "publish-site"), ("docs.yml", "site-guard"),
                               ("docs.yml", "docs-deploy-aws"), ("release.yml", "site-move")):
            found = re.findall(rf"workflows/{workflow}\.yml@([0-9a-f]{{40}})", read(name))
            self.assertTrue(found, name)
            pins.update(found)
        self.assertEqual(len(pins), 1, pins)

    def test_the_ruleset_lets_only_the_release_bot_move_the_site_branch(self) -> None:
        ruleset = json.loads((ROOT / ".github" / "rulesets" / "site-publish-only.json").read_text(encoding="utf-8"))
        self.assertEqual(ruleset["conditions"]["ref_name"]["include"], ["refs/heads/site"])
        self.assertEqual([actor["actor_id"] for actor in ruleset["bypass_actors"]], ["__RELEASE_BOT_APP_ID__"])


if __name__ == "__main__":
    unittest.main()
