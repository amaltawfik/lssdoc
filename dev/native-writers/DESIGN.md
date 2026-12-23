# Native writers: design

Working document for #56. It fixes the internal document model and what
the two writers do with it. The inventories next to this file
(`inventory-*.md`) list what the officer and flextable code emits today;
this design covers all of it and nothing more.

Nothing here is exported. The model can change between versions.

## Shape of the code

```
render_*()  ->  plan (content, unchanged)  ->  doc_*() nodes  ->  docx_write()   -> .docx
                                                              ->  typst_write()  -> .pdf
```

- `doc_*`: constructors (`R/doc_model.R`) and checker (`R/doc_check.R`)
  of the model.
- `docx_*`: the WordprocessingML writer, plain R, no dependency.
- `typst_*`: the Typst writer. It serializes the model to JSON, copies a
  fixed template (`inst/typst/lssdoc.typ`) next to it and runs Typst.
- A renderer keeps its content functions (class C in the inventories) and
  replaces its emitters (classes E and M) by functions that return nodes.
  Widths that depend on the whole survey (number column, label column) are
  resolved by the renderer before it builds nodes: the model holds final
  values only.

## Conventions

- A node is a plain list whose first field is `kind`. Optional fields are
  absent, never `NULL` or `NA`. A constructor leaves out an optional
  argument that is `NULL` or of length zero.
- A field is read with `[[`, never with `$`, which also matches the start
  of a name: `doc$header` returns `header_first` in a document without a
  `header`.
- Lengths and font sizes are in points. `doc_in()` converts inches.
- Colors are `#RRGGBB`.
- Languages are BCP 47 tags. Each writer derives what its format needs.
  Word gets the tag on `w:val`, `w:eastAsia` and `w:bidi` alike: the text
  is in that language whatever its script. Typst gets `lang` and `region`.
  `doc_rtl()` tells whether a language is written right to left.
- Text is UTF-8 and holds no control character. `doc_runs()` is the one
  place where text enters a paragraph: it cuts a run at each line break
  (CR LF, LF or CR) around a `break` node, turns a tab into a space, as
  HTML does, and drops the characters XML forbids (U+0001 to U+001F,
  U+FFFE, U+FFFF). Nothing else changes: the text of the survey is shown
  as it is. `doc_clean()` does the same for a string outside a paragraph
  (a title, an alternative text), where a line break becomes a space.
- Anchors (`id`) match `^[A-Za-z][A-Za-z0-9_]{0,39}$`, the rule Word sets
  for bookmark names.

## Inline nodes

| kind | fields | Word | Typst |
|---|---|---|---|
| `text` | `text`; `bold`, `italic`, `underline`; `color`; `size`; `font` (`"body"` or `"code"`); `vert` (`"super"` or `"sub"`); `lang`; `noproof` | `w:r` with `w:rPr` in schema order | `text()` with a string body |
| `break` | | `w:br` (untyped) | `linebreak()` |
| `tab` | | `w:tab` | see Tabs |
| `field` | `type`: `"page"`, `"pages"`, `"pageref"` (with `target`), `"running"` (with `style`); run properties as `text` | complex field: PAGE, NUMPAGES, PAGEREF `\h`, STYLEREF | `counter(page)`, its `final()`, `counter(page).at(label)`, a query of the marked paragraphs |
| `link` | `url` (`http://`, `https://` or `mailto:`), `runs` | `w:hyperlink` with an external relationship | `link(url)` |
| `ref` | `target`, `runs` | `w:hyperlink w:anchor` | `link(label)` |
| `image` | `path`, `width`, `height`, `alt` | inline `w:drawing`, alt text in `wp:docPr` | `image()` with `alt` |

A PAGEREF is written without a cached result and marked dirty, as today:
Word shows nothing until it updates the fields, never a wrong number.

A `link` or a `ref` holds `text`, `break` and `field` nodes: no tab (the
stops belong to the paragraph), no image, no other link. A `running`
field sits in a header or a footer only.

A `tab` and a `break` have no formatting of their own. For Word they are
characters with a font and a size, like the mark that ends a paragraph,
and the tallest character of a line sets its height. The writer gives
each of them the font, the size and the color of a neighboring run, so
that none makes a line taller than its text: the run before for the
paragraph mark and for a line break, the run after for a tab. The leader
of a tab is drawn with those, and Typst draws it the same way.

An image whose `alt` is empty carries no information. Word marks it as
decorative (the extension it writes since 2019) and Typst makes it an
artifact.

## Block nodes

`par`: `runs`; `style`; `level` (1 to 9, makes it a heading); `align`
(`left`, `center`, `right`, `justify`); `space_before`, `space_after`;
`indent`, `hanging`; `keep_next`, `keep_lines`; `hyphenate`; `rule_below`
(width from 0.25 to 12 pt, color); `tabs`; `id`; `dir` (`"rtl"`).

`indent` and `hanging` are on the side where the text starts, and so are
the positions of the tab stops. `align` is what the reader sees: `left`
is the left of the page in both directions. In a paragraph written right
to left Word reads `w:jc` from the side where the text starts, so the
writer swaps `left` and `right` there.

`table`: `widths` (one per grid column); `rows`; `header_rows` (the first
n rows repeat on each page); `align` (`left`, `center`); `grid` (width and
color of every cell edge, or absent for none); `vlines` (`FALSE` leaves
horizontal lines only); `padding` (top, right, bottom, left).

- row: `cells`; `keep_next`; `keep_together`; `rule_above`, `rule_below`
  (a line that replaces the grid line on that edge).
- cell: `blocks` (paragraphs only, at least one: `doc_cell()` adds an
  empty one); `colspan`; `fill`; `valign` (`top`, `center`, `bottom`);
  `id`.

`space`: `height`; `keep_next`. An empty paragraph of that exact height in
Word, `v()` in Typst. It replaces the one-space paragraphs used as gaps.

`page_break`: between two blocks that are not page breaks. Word carries
it on the block that follows (`w:pageBreakBefore`). A paragraph that held
the break would open an empty page whenever the page before it is full.

Mapping of the layout rules:

| model | Word | Typst |
|---|---|---|
| `keep_next` (paragraph) | `w:keepNext` | `block(sticky: true)` |
| `keep_lines` | `w:keepLines` | `block(breakable: false)` |
| `hyphenate` | document setting plus `w:suppressAutoHyphens` | `text(hyphenate:)` |
| `level` | style plus `w:outlineLvl` | `heading(level:)`, hence outline and tags |
| `id` | `w:bookmarkStart` / `End`, numeric ids in order | a label |
| `dir` | `w:bidi` on the paragraph; a run is `w:rtl` when its language is | `text(dir: rtl)` |
| row `keep_together` | `w:cantSplit` | `table.cell(breakable: false)` |
| `header_rows` | `w:tblHeader` | `table.header()` |
| table widths | `w:tblLayout` fixed, `w:tblGrid`, `w:tcW` | `columns:` |

Row `keep_together` stays the renderer's decision, with today's rule
(rows estimated at ten lines or fewer): Word loses the text of an
unsplittable row taller than a page.

## Tabs

The current documents use tabs in three ways: a label followed by text in
a paragraph with a hanging indent, a table-of-contents line (name, range,
dot leader, page number), and a footer (title left, page counter right).

The model keeps tab stops, with restrictions that make them expressible
without tab stops: `tabs` is a list of stops, each with `pos` (points from
the left margin, or `"end"` for the right edge of the text), `align`
(`left`, `right`) and `leader` (`none`, `dot`). A right-aligned stop is
always at `"end"`, it is the last stop, and it alone takes a leader. The
other stops go from left to right, each right of the indent. A paragraph
with `hanging` has an implied left stop at the hanging indent, and a
paragraph has no more tabs than stops.

Word gets real tab stops. For Typst, the R side cuts the runs at each
`tab` and sends segments: a segment before a left stop goes in a box as
wide as the distance to the stop, and an `"end"` stop becomes a flexible
gap, filled with dots when the leader asks for it.

## Document

`doc_document()` holds:

- `meta`: `title` and `lang`, both required (a PDF/UA file needs them,
  and so does a screen reader), then `subject` and `author`. No date, no
  user name: the file states only what the caller gave. `custom` holds
  custom properties (the form writes its contract version there).
- `page`: `width`, `height`, `margin` (top, right, bottom, left),
  `header`, `footer` (their distance from the edge, half an inch unless
  given).
- `header`, `footer`, and optionally `header_first`, `footer_first`
  (a different first page): lists of paragraphs. When one of the two is
  given, the other one stays on the first page what it is on the others.
- `defaults`: body font, code font, size, color.
- `styles`: named paragraph styles (`id`, `name`, `based_on`, paragraph
  and run properties, `level`). A paragraph names a style and may override
  it. Styles reach Word as real styles; for Typst the R side merges them
  into each paragraph.
- `settings`: `hyphenate`, `update_fields`.
- `blocks`.

## Checker

`doc_check()` walks a document and stops at the first breach, with the
path of the node (`blocks[[3]]$rows[[2]]$cells[[1]]$colspan`). The error
has the class `lssdoc_bad_document` and says it is a bug in lssdoc: a
breach comes from a renderer, never from what a user typed. The writers
run the check first and then assume a sound tree.

1. Known kinds, known fields, required fields, types, ranges. The fields
   of each kind are a table at the top of `R/doc_check.R`.
2. Strings: valid UTF-8, none of the characters `doc_runs()` removes.
3. Anchors differ, without regard to case (Word compares bookmark names
   that way); every `ref` and `pageref` target exists, with the same case
   (Typst labels are case-sensitive). No anchor in a header or a footer.
4. In a table, the colspans of each row add up to the number of columns;
   at least one row is not a header; the widths fit between the margins
   (0.5 pt of tolerance).
5. No two tables in a row without a block between them (Word would merge
   them). A cell, a header and a footer hold paragraphs only. A page
   break has a block before it and a block after it.
6. Tabs: the rules of the section above. `hanging` is not larger than
   `indent`, in a style as in a paragraph.
7. Styles: ids and names differ without regard to case, `based_on` names
   a style and does not loop, a paragraph or a `running` field names a
   style that exists. No style is called `Normal`: that is Word's style
   for a paragraph that names none, and the defaults of the document say
   what such a paragraph looks like.
8. An image file exists and is PNG or JPEG, by its first bytes.
9. The margins leave room for the text.

The check cannot tell that the style a `running` field names is used only
for what the header must repeat: that stays with the renderer.

## Speed of the model

Measured on 2026-12-23 with the package installed (byte-compiled), on a
document of 60 tables, 9,000 cells and 83,000 nodes: 1.2 s to build it
with the constructors, 0.8 s to check it. Under `devtools::load_all()`
the same code takes two to three times longer, because the small
functions of a package loaded that way are never byte-compiled. Time the
installed package, not the loaded one.

What these measures taught, and what the writers must follow:

- One call to a regular expression costs 25 to 100 microseconds here,
  whatever the length of the string, and 0.2 microsecond a string when
  one call takes them all. So: never a regular expression for each node.
  `doc_runs()` tests the bytes of the text instead, and the checker tests
  every string of the document in one call.
- Calling an S3 generic costs several times more than calling its method
  (`anyDuplicated()` against `anyDuplicated.default()`).
- `paste0()` costs 3 to 9 microseconds a call. The checker builds no path
  during its walk: when it meets a breach, it walks again with the paths.
  A writer should paste whole vectors, not node by node.
- Values that repeat on thousands of nodes (colors, languages) are tested
  once each.

## The .docx package

Parts: `[Content_Types].xml`, `_rels/.rels`, `docProps/core.xml`,
`docProps/app.xml`, `docProps/custom.xml` when there are custom
properties, `word/document.xml`, `word/styles.xml`, `word/settings.xml`,
`word/_rels/document.xml.rels`, headers, footers and media as needed.

- XML is built as strings, children in the order of the schema (CT_PPr,
  CT_RPr, CT_TblPr and so on). Text is escaped and marked
  `xml:space="preserve"`.
- `settings.xml` declares compatibility mode 15. Without it Word opens
  the file in Word 2007 compatibility mode (checked: mode 12).
- `styles.xml` holds the defaults of the document in `w:docDefaults`
  (body font on the four font slots, size, color, language, single line
  spacing, no space around paragraphs), an empty `Normal`, and the named
  styles, each based on `Normal` unless it names another. A user who
  restyles `Normal` restyles the whole text.
- A field is three runs (begin, instruction, end) without a stored
  result. Only the page of an anchor (PAGEREF) is marked dirty: Word
  computes the others as it lays out the page, and a dirty field makes
  Word ask to save a file the user only opened.
- A link to an anchor uses `w:anchor`. A link to the web uses a
  relationship, one for each address in a part.
- The file holds what the document uses: no theme, no font table, no
  numbering, no web settings. `docProps/app.xml` names lssdoc and its
  version, `docProps/core.xml` gives the title, the subject, the author
  and the language.
- The archive is written by `docx_zip()`, in base R. Each part is
  deflated through `gzfile()`, whose trailer also gives the CRC-32; the
  ZIP records are assembled by hand with a constant timestamp. Checked on
  2026-12-23: Word and `utils::unzip()` read it, two writes of the same
  parts give the same bytes, and 377 KB of XML take 0.24 s.
- The same document gives the same file: no date, no random id, bookmark
  and relationship ids in document order.

## What the current engine writes

`baseline-questionnaire-xml.md` records the XML officer writes for the
questionnaire. Three facts matter for the port.

- The paragraph mark and the tabs carry no run properties and fall back
  to the defaults of officer's template: Cambria at 12 pt. Word counts
  them in the height of a line, so the last line of every paragraph, and
  every line that holds a tab, is as tall as a line of 12 pt Cambria
  (about 14 pt) whatever the size of its text. The vertical rhythm of the
  current documents comes in part from that accident. The new writer does
  not reproduce it: lines are as tall as their text, and the space between
  paragraphs is what the renderer asks for. The rhythm is to be set on
  purpose at the pilot.
- The page is 11909 by 16834 twips, a rounded A4, and the text is 9087
  twips wide while the right tab stops sit at 9072.
- The file is not reproducible (random bookmark ids, dates) and holds the
  login name of the machine that rendered it.

## The PDF

- `typst_find()` looks for, in this order: the option `lssdoc.typst` or
  the variable `LSSDOC_TYPST`, `typst` on the PATH, then Quarto
  (`quarto typst`). Nothing is ever downloaded. Without Typst the error
  `lssdoc_missing_typst` says how to get it.
- A minimum version is enforced. 0.14 is the candidate: tagged PDF by
  default, PDF/UA-1, sub-headers in tables. To settle in the pilot.
- The template never receives markup. Checked on 2026-12-23 with Typst
  0.15.1: 540 tables and 8,100 cells compile in 2.5 to 3 s, PDF/A-2b and
  PDF/UA-1 pass, special characters stay plain (`spike/`).
- A Typst function cannot call one defined after it, so the template
  walks the tree with one recursive function.

## How a file is proved sound

- `doc_check()` before writing.
- Snapshot tests of the XML parts and of the Typst data for small
  documents.
- Validation of the XML parts against the ECMA-376 Transitional schema
  (5th edition, the files are in `dev/references/ooxml-xsd/`, not
  committed) with `dev/native-writers/validate_docx.R`. Opening in Word is
  not enough: of three files broken on purpose, Word refused the one with
  malformed XML and silently opened the two whose elements were out of
  order.
- The schema has two limits, found on 2026-12-23. It lets the children of
  `w:rPr` come in any order, and it accepts any of its global elements as
  the root of a part. The script checks both itself: the children of
  `w:rPr` follow the order Word writes, and each part has its own root.
- For the record, the files of the current engine do not pass: 115 to
  6,665 errors in each of the four checked, mostly properties out of
  order and bookmark ids that are not numbers. Word tolerates them.
- Opening in Word (hidden instance, repair refused) and in LibreOffice,
  with a count of pages, paragraphs and tables.
- For the port of each renderer: the document of the old engine and the
  new one are both exported to PDF by Word and compared page by page.

## Order of work

1. Model and checker.
2. `docx_write()` for paragraphs, fields, links, images, headers and
   footers: what the questionnaire needs.
3. Pilot: `render_questionnaire()` to `.docx`, compared with the old
   engine.
4. `typst_write()` and the template for the same subset; the pilot to
   `.pdf`. Decision point: house style, fonts, go on or stop.
5. Tables in both writers; then the form, the audit document and the
   documentation.
6. Removal of officer, flextable and LibreOffice.

## Open decisions

- The set of named styles (which roles become Word styles a user can
  restyle).
- PDF fonts when the theme font is missing: an open font with the same
  metrics as a fallback, or an open font shipped with the package.
- Minimum Typst version.
- PDF/A as an option or as the default.
- The unused `layout` argument of `render_documentation()`: remove it or
  make it work.
