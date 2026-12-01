#!/usr/bin/env python3
"""Build standalone PDF manuals from the published Markdown documentation.

Docs-only utility. Does not read or modify firmware sources or updater WAVs.
"""
from pathlib import Path
import mistune
from weasyprint import HTML, CSS

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "pdf"
OUT.mkdir(parents=True, exist_ok=True)

CSS_TEXT = """
@page {
    size: A4;
    margin: 20mm 17mm 19mm;
    @bottom-center {
        content: "STROMBOLI 1.30.1 • " counter(page);
        font: 9px "DejaVu Sans", sans-serif;
        color: #64707b;
    }
}
html,body { font-family: "DejaVu Sans", Arial, sans-serif; font-size: 10px; line-height: 1.52; color: #18212b; }
h1,h2,h3 { color: #14283a; page-break-after: avoid; }
h1 { font-size: 25px; border-bottom: 4px solid #f59a46; padding-bottom: 13px; margin-bottom: 15px; }
h2 { font-size: 16px; border-bottom: 1px solid #cad4de; padding-bottom: 4px; margin-top: 21px; }
h3 { font-size: 12px; margin-top: 15px; }
p,li { orphans: 3; widows: 3; }
blockquote { border-left: 4px solid #f59a46; background: #f4f7f9; padding: 8px 12px; margin-left: 0; color: #25364a; }
table { border-collapse: collapse; width: 100%; margin: 10px 0; font-size: 8.5px; }
thead { display: table-header-group; }
tr { page-break-inside: avoid; }
th,td { border: 1px solid #ced8de; padding: 5px 6px; text-align: left; vertical-align: top; overflow-wrap: anywhere; }
th { background: #21394a; color: white; }
tr:nth-child(even) td { background: #f2f5f7; }
pre,code { font-family: "DejaVu Sans Mono", monospace; font-size: 8.6px; }
pre { background: #f3f5f6; padding: 10px; white-space: pre-wrap; overflow-wrap: anywhere; }
a { color: #b35d1c; }
img { max-width: 100%; }
"""
md = mistune.create_markdown(plugins=["table", "strikethrough", "url"])
items = [
    ("docs/en/GUIDE.md", "STROMBOLI_1_30_1_MANUAL_EN.pdf", "en"),
    ("docs/it/MANUALE.md", "STROMBOLI_1_30_1_MANUALE_IT.pdf", "it"),
]
for source_name, pdf_name, lang in items:
    source = ROOT / source_name
    body = md(source.read_text(encoding="utf-8"))
    html = f'<!doctype html><html lang="{lang}"><head><meta charset="utf-8"></head><body>{body}</body></html>'
    target = OUT / pdf_name
    HTML(string=html, base_url=str(source.parent)).write_pdf(target, stylesheets=[CSS(string=CSS_TEXT)])
    if target.stat().st_size < 20000:
        raise RuntimeError(f"PDF seems incomplete: {target}")
    print(f"Generated {target.relative_to(ROOT)} ({target.stat().st_size} bytes)")
