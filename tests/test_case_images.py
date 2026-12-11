from html.parser import HTMLParser
import json
from pathlib import Path
import runpy
from unittest import TestCase
from urllib.parse import urlsplit


DIST = Path(__file__).resolve().parents[1] / "dist"


class DiagramSteps(HTMLParser):
    def __init__(self, html):
        super().__init__()
        self.in_steps = False
        self.current_images = None
        self.steps = []
        self.feed(html)
        self.close()

    def handle_starttag(self, tag, pairs):
        attrs = dict(pairs)
        if tag == "ol" and "diagram-steps" in attrs.get("class", "").split():
            self.in_steps = True
        if not self.in_steps:
            return
        if tag == "li":
            self.current_images = []
            self.steps.append(self.current_images)
        if tag == "img" and self.current_images is not None:
            self.current_images.append(attrs)

    def handle_endtag(self, tag):
        if tag == "li":
            self.current_images = None
        if tag == "ol":
            self.in_steps = False


class CaseImageTests(TestCase):
    def test_each_diagram_step_has_its_own_local_image(self):
        cases = sorted((DIST / "cases").glob("*.html"))
        self.assertTrue(cases)
        for case in cases:
            with self.subTest(case=case.stem):
                self.check_case_images(case, case.read_text(encoding="utf-8"), DIST / "assets" / "case-steps")

    def test_english_pages_are_translated_and_link_back_to_the_original(self):
        builder = runpy.run_path(DIST.parent / "scripts" / "build-english.py")
        catalog = json.loads(builder["CATALOG"].read_text(encoding="utf-8"))
        for source in builder["PAGES"]:
            with self.subTest(page=source):
                destination = DIST / "en" / source
                html, missing = builder["render"](source, catalog)
                self.assertFalse(missing)
                self.assertIn('<html lang="en">', html)
                self.assertIn(f'href="{builder["relpath"](DIST / source, destination.parent)}" lang="ko" hreflang="ko">한국어</a>', html)
                if source.parent.name == "cases":
                    self.check_case_images(destination, html, DIST / "assets" / "case-steps" / "en")

    def check_case_images(self, case, html, assets):
        steps = DiagramSteps(html).steps
        self.assertEqual(len(steps), 3)
        paths = set()
        for images in steps:
            self.assertEqual(len(images), 1)
            image = images[0]
            self.assertTrue(image.get("alt", "").strip())
            source = urlsplit(image["src"])
            self.assertFalse(source.scheme or source.netloc)
            path = (case.parent / source.path).resolve()
            self.assertTrue(path.is_relative_to(assets))
            self.assertTrue(path.is_file(), path)
            header = path.read_bytes()[:12]
            self.assertEqual(header[:4], b"RIFF")
            self.assertEqual(header[8:12], b"WEBP")
            paths.add(path)
        self.assertEqual(len(paths), len(steps))
