"""Render the portfolio summary on macOS, optionally with a public website QR."""

import argparse
import json
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.parse import urlsplit

from pypdf import PdfReader, PdfWriter
from pypdf.generic import DecodedStreamObject, NameObject, TextStringObject
from reportlab.graphics.barcode.qr import QrCodeWidget


DIRECTORY = Path(__file__).resolve().parent
PDF_FILENAME = "포트폴리오_김보성.pdf"


def public_url(value: str) -> str:
    parsed = urlsplit(value)
    if (
        parsed.scheme != "https"
        or not parsed.hostname
        or parsed.username is not None
        or parsed.password is not None
        or parsed.query
        or parsed.fragment
    ):
        raise argparse.ArgumentTypeError("Use the public HTTPS home URL, including any project path.")
    return value


def write_qr_matrix(address: str, output: Path) -> None:
    qr = QrCodeWidget(address, barLevel="M").qr
    qr.make()
    size = qr.getModuleCount()
    matrix = [[bool(qr.isDark(y, x)) for x in range(size)] for y in range(size)]
    output.write_text(json.dumps(matrix))


def unicode_cmap(mapping: dict[str, str]) -> DecodedStreamObject:
    entries = sorted((int(cid), character) for cid, character in mapping.items())
    lines = [
        "/CIDInit /ProcSet findresource begin",
        "12 dict begin",
        "begincmap",
        "/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def",
        "/CMapName /Identity-UCS def",
        "/CMapType 2 def",
        "1 begincodespacerange",
        "<0000> <FFFF>",
        "endcodespacerange",
    ]
    for start in range(0, len(entries), 100):
        group = entries[start:start + 100]
        lines.append(f"{len(group)} beginbfchar")
        for cid, character in group:
            code = character.encode("utf-16-be").hex().upper()
            lines.append(f"<{cid:04X}> <{code}>")
        lines.append("endbfchar")
    lines.extend(("endcmap", "CMapName currentdict /CMap defineresource pop", "end", "end"))
    stream = DecodedStreamObject()
    stream.set_data(("\n".join(lines) + "\n").encode("ascii"))
    return stream


def write_searchable_pdf(source: Path, mappings: Path, output: Path) -> None:
    by_font = json.loads(mappings.read_text())
    writer = PdfWriter(clone_from=source)
    writer.root_object[NameObject("/Lang")] = TextStringObject("ko-KR")

    for page in writer.pages:
        for reference in page["/Resources"]["/Font"].values():
            font = reference.get_object()
            if "/ToUnicode" in font:
                continue
            name = font["/BaseFont"].removeprefix("/").split("+")[-1]
            if font["/Encoding"] != "/Identity-H" or name not in by_font:
                raise ValueError(f"Cannot map PDF text for {name}")
            font[NameObject("/ToUnicode")] = writer._add_object(unicode_cmap(by_font[name]))

    with output.open("wb") as result:
        writer.write(result)


def verify(output: Path, url: str | None) -> None:
    pdf = PdfReader(output)
    if len(pdf.pages) != 3:
        raise ValueError("Portfolio pages could not be verified.")
    first_page = pdf.pages[0]
    page_text = first_page.extract_text()
    if "김보성" not in page_text:
        raise ValueError("Portfolio pages could not be verified.")
    if url is None:
        return
    links = [
        annotation.get_object()["/A"]["/URI"]
        for annotation in first_page.get("/Annots", [])
        if annotation.get_object().get("/Subtype") == "/Link"
    ]
    if url not in page_text or links.count(url) != 1:
        raise ValueError("The visible website address must have exactly one link.")


def build(output: Path, url: str | None) -> None:
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".portfolio-pdf-", dir=output.parent) as folder:
        work = Path(folder)
        binary = work / "render"
        mappings = work / "fonts.json"
        raw_pdf = work / "rendered.pdf"
        final_pdf = work / PDF_FILENAME
        subprocess.run(
            ["swiftc", "-module-cache-path", work / "cache", DIRECTORY / "portfolio-pdf.swift", "-o", binary],
            check=True,
        )
        arguments = [binary, raw_pdf, mappings]
        if url:
            qr_matrix = work / "qr.json"
            write_qr_matrix(url, qr_matrix)
            arguments.extend((url, qr_matrix))
        subprocess.run(arguments, check=True)
        write_searchable_pdf(raw_pdf, mappings, final_pdf)
        verify(final_pdf, url)
        final_pdf.replace(output)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", type=public_url, help="Public HTTPS website to place in the PDF")
    parser.add_argument(
        "--output", type=Path, default=DIRECTORY.parent / "dist" / PDF_FILENAME
    )
    options = parser.parse_args()
    build(options.output.resolve(), options.url)
    print(options.output)


if __name__ == "__main__":
    main()
