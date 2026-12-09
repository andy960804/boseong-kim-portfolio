from html.parser import HTMLParser
from pathlib import Path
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
                steps = DiagramSteps(case.read_text(encoding="utf-8")).steps
                self.assertEqual(len(steps), 3)
                paths = set()
                for images in steps:
                    self.assertEqual(len(images), 1)
                    image = images[0]
                    self.assertTrue(image.get("alt", "").strip())
                    source = urlsplit(image["src"])
                    self.assertFalse(source.scheme or source.netloc)
                    path = (case.parent / source.path).resolve()
                    self.assertTrue(path.is_relative_to(DIST / "assets"))
                    self.assertTrue(path.is_file(), path)
                    header = path.read_bytes()[:12]
                    self.assertEqual(header[:4], b"RIFF")
                    self.assertEqual(header[8:12], b"WEBP")
                    paths.add(path)
                self.assertEqual(len(paths), len(steps))
