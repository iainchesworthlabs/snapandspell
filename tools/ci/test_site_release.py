#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Tests of the tools a site release runs: tools/docs/held_sections.py and tools/docs/play_placeholder.py.

Run with: python3 -m unittest discover -s tools/ci -p test_site_release.py
"""

from __future__ import annotations

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

DOCS = Path(__file__).resolve().parents[1] / "docs"


def load(name: str):
    spec = importlib.util.spec_from_file_location(name, DOCS / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(module)
    return module


held = load("held_sections")
placeholder = load("play_placeholder")

PAGE = "<p>a</p><!-- held-until 1.1.0 --><p>camera</p><!-- /held-until --><p>b</p>"


class HeldSections(unittest.TestCase):
    def test_a_section_is_removed_until_the_release_has_it(self) -> None:
        self.assertEqual(held.strip(PAGE, "1.0.9"), "<p>a</p><p>b</p>")
        self.assertEqual(held.strip(PAGE, None), "<p>a</p><p>b</p>")

    def test_a_section_is_kept_from_its_release_on_without_its_markers(self) -> None:
        self.assertEqual(held.strip(PAGE, "1.1.0"), "<p>a</p><p>camera</p><p>b</p>")
        self.assertEqual(held.strip(PAGE, "2.0.0"), "<p>a</p><p>camera</p><p>b</p>")

    def test_an_only_before_section_is_the_reverse(self) -> None:
        page = PAGE.replace("held-until", "only-before")
        self.assertEqual(held.strip(page, None), "<p>a</p><p>camera</p><p>b</p>")
        self.assertEqual(held.strip(page, "1.0.9"), "<p>a</p><p>camera</p><p>b</p>")
        self.assertEqual(held.strip(page, "1.1.0"), "<p>a</p><p>b</p>")
        self.assertEqual(held.problems_in(page), [])
        self.assertTrue(held.problems_in("<!-- only-before 1.1.0 --><p>x</p><!-- /held-until -->"))

    def test_versions_compare_as_numbers(self) -> None:
        self.assertEqual(held.strip(PAGE.replace("1.1.0", "1.10.0"), "1.9.0"), "<p>a</p><p>b</p>")

    def test_bad_markers_are_found(self) -> None:
        self.assertEqual(held.problems_in(PAGE), [])
        self.assertTrue(held.problems_in("<!-- held-until 1.1.0 --><p>x</p>"))
        self.assertTrue(held.problems_in("<!-- held-until soon --><p>x</p><!-- /held-until -->"))
        self.assertTrue(held.problems_in("<!-- held-until 1.1.0 --><!-- held-until 1.2.0 -->x<!-- /held-until --><!-- /held-until -->"))

    def test_the_command_line_strips_a_built_site_but_not_the_game(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            site = Path(tmp)
            (site / "play").mkdir()
            (site / "index.html").write_text(PAGE, encoding="utf-8")
            (site / "play" / "index.html").write_text(PAGE, encoding="utf-8")
            self.assertEqual(held.main(["strip", tmp, "--released", "none"]), 0)
            self.assertEqual((site / "index.html").read_text(encoding="utf-8"), "<p>a</p><p>b</p>")
            self.assertEqual((site / "play" / "index.html").read_text(encoding="utf-8"), PAGE)


class Placeholder(unittest.TestCase):
    def test_it_writes_one_page_that_links_home_and_runs_nothing(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(placeholder.main([tmp]), 0)
            page = (Path(tmp) / "play" / "index.html").read_text(encoding="utf-8")
            self.assertIn('href="../"', page)
            self.assertNotIn("<script", page)
            self.assertNotIn("http", page)
            self.assertEqual(placeholder.main([tmp]), 1, "it does not overwrite a game")

    def test_the_product_lists_say_coming_soon_until_there_is_a_game(self) -> None:
        source = (DOCS.parents[1] / "docs" / "icl-app.json").read_text(encoding="utf-8")
        self.assertEqual(json.loads(source)["status"], "available")
        with tempfile.TemporaryDirectory() as tmp:
            manifest = Path(tmp) / "icl-app.json"
            manifest.write_text(source, encoding="utf-8")
            self.assertEqual(placeholder.main([tmp]), 0)
            self.assertEqual(json.loads(manifest.read_text(encoding="utf-8")),
                             {**json.loads(source), "status": "coming-soon"})


if __name__ == "__main__":
    unittest.main()
