from html import escape
from html.parser import HTMLParser
import json
from pathlib import Path
from posixpath import relpath
import re
from urllib.parse import urlsplit, urlunsplit


ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / 'dist'
CATALOG = ROOT / 'translations' / 'en.json'
PAGES = [Path('index.html'), Path('about.html'), *sorted(p.relative_to(DIST) for p in (DIST / 'cases').glob('*.html'))]
KOREAN = re.compile(r'[가-힣]')
TRANSLATED_ATTRS = {'alt', 'aria-label', 'title'}
ATTR = re.compile(r'(?P<name>[a-z][\w:-]*)=(?P<quote>["\'])(?P<value>.*?)(?P=quote)')


class EnglishPage(HTMLParser):
    def __init__(self, path, catalog):
        super().__init__(convert_charrefs=False)
        self.path = path
        self.catalog = catalog
        self.missing = []
        self.output = []

    def translate(self, value):
        phrase = value.strip()
        if phrase in self.catalog:
            return value.replace(phrase, self.catalog[phrase], 1)
        if KOREAN.search(phrase) and phrase not in self.missing:
            self.missing.append(phrase)
        return value

    def handle_starttag(self, tag, pairs):
        attrs = dict(pairs)
        switch = 'language-switch' in attrs.get('class', '').split()

        def replace_attr(match):
            name, value = match['name'], match['value']
            replacement = value
            if name in TRANSLATED_ATTRS or (name == 'content' and attrs.get('name') == 'description'):
                replacement = self.translate(attrs[name])
            elif name == 'lang' and (tag == 'html' or switch):
                replacement = 'ko' if switch else 'en'
            elif name == 'hreflang' and switch:
                replacement = 'ko'
            elif name == 'href' and switch:
                replacement = relpath(self.path.as_posix(), (Path('en') / self.path).parent.as_posix())
            elif name in {'href', 'src'}:
                replacement = resolve_url(value)
            if value == replacement:
                return match[0]
            return f'{name}={match["quote"]}{escape(replacement, quote=True)}{match["quote"]}'

        self.output.append(ATTR.sub(replace_attr, self.get_starttag_text()))

    handle_startendtag = handle_starttag

    def handle_endtag(self, tag):
        self.output.append(f'</{tag}>')

    def handle_data(self, data):
        self.output.append(escape(self.translate(data), quote=False))

    def handle_decl(self, decl):
        self.output.append(f'<!{decl}>')

    def handle_comment(self, data):
        self.output.append(f'<!--{data}-->')

    def handle_entityref(self, name):
        self.output.append(f'&{name};')

    def handle_charref(self, name):
        self.output.append(f'&#{name};')


def resolve_url(value):
    parts = urlsplit(value)
    path = parts.path
    if parts.netloc or parts.scheme or not path or path.endswith('.html'):
        return value
    query = parts.query
    if '/assets/case-steps/' in path:
        path = path.replace('/assets/case-steps/', '/assets/case-steps/en/')
        query = 'v=english-2'
    return urlunsplit(('', '', '../' + path, query, parts.fragment))


def render(path, catalog):
    page = EnglishPage(path, catalog)
    page.feed((DIST / path).read_text(encoding='utf-8'))
    page.close()
    return ''.join(page.output), page.missing


def main():
    catalog = json.loads(CATALOG.read_text(encoding='utf-8'))
    pages = {}
    missing_phrases = []
    for path in PAGES:
        english, missing = render(path, catalog)
        pages[path] = english
        missing_phrases.extend(f'{path}: {phrase}' for phrase in missing)
    if missing_phrases:
        raise SystemExit('Missing English translations:\n' + '\n'.join(missing_phrases))
    for path, english in pages.items():
        output = DIST / 'en' / path
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(english, encoding='utf-8')


if __name__ == '__main__':
    main()
