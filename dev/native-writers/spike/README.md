# Typst spike (2026-12-23)

A first check of the PDF path planned in #56: a fixed Typst template
(`spike.typ`) renders a document it receives as data (`data.json`, written
by `gen_spike.py`). No text of the document passes through Typst markup.

Run from this folder:

```sh
python gen_spike.py data.json 180
quarto typst compile spike.typ spike.pdf
quarto typst compile spike.typ spike_a2b.pdf --pdf-standard a-2b
```

Measured with Typst 0.15.1 (the one Quarto 1.11.10 brings), on a synthetic
document of 180 question cards in four languages, one of them Arabic:
558 blocks, 540 tables, 8,100 cells, 62 pages of A4.

- Compile: 2.5 to 3.0 s, Quarto start included. The same with
  `--pdf-standard a-2b` and with `--pdf-standard ua-1`, both without an
  error or a warning.
- The PDF is tagged, carries the language, and has an outline from the
  headings.
- Calibri and Consolas, installed on the machine, were found and embedded.
- `{TOKEN:FIRSTNAME}`, `<b>`, `&`, `#`, `*`, `_`, `$` and `@` come out as
  plain characters: text given as data is never read as markup.
- Works as written: table header rows, cell fills, internal links, page
  number of a target (`counter(page).at(label(id))`), "page / total" in
  the footer, a header left off the first page, dot leaders, blocks kept
  with the next one (`sticky`), unbreakable blocks.

Found for the design:

- Arabic is shaped and runs right to left, but its lines start at the
  left edge of the cell. The direction has to be set on the paragraph (or
  the cell), not only the language on the run.
- Typst functions cannot call a function defined after them, so the
  template walks the tree with one recursive function (`blk`) and local
  closures.
