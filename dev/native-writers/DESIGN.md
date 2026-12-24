# Native writers: design

Design of the writers lssdoc uses since 0.5.0 (#56): the internal
document model and what the two writers do with it. It also records what
was measured in the documents of lssdoc 0.4, written with officer and
flextable, wherever a value of the new documents comes from them.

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
- A renderer has content functions, which compute what is shown, and
  builders, which return nodes.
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
  The constructors convert to UTF-8 the strings a user may have typed in
  the encoding of the session: text, the alternative text of an image,
  the address of a link, the fonts, the title and the properties of the
  document.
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
characters with a font, a size and a color, like the mark that ends a
paragraph. Measured on 2026-12-23 with a mark, a tab and a break in
Cambria at 30 pt among text in Calibri at 10 pt, in Word and in
LibreOffice alike: in a line that holds text none of them changes a
height, but an empty paragraph is as tall as its mark (35 pt against 12),
an empty line is as tall as the break that makes it, and the leader of a
tab is drawn with the font, the size and the color of the tab. The
writer gives each of them the font, the size and the color of a
neighboring run: the run before for the paragraph mark and for a line
break, the run after for a tab. The leader is then drawn like the text
it leads to, and Typst draws it the same way. A mark written that way is
what Word writes itself for a paragraph formatted as a whole.

An image whose `alt` is empty carries no information. Word marks it as
decorative (the extension it writes since 2019) and Typst makes it an
artifact.

## Block nodes

`par`: `runs`; `style`; `level` (1 to 9, makes it a heading); `align`
(`left`, `center`, `right`, `justify`); `space_before`, `space_after`;
`indent`, `hanging`; `keep_next`, `keep_lines`; `hyphenate`; `rule_below`
(width from 0.25 to 12 pt, color); `tabs`; `id`; `dir` (`"rtl"`); `size`.

`size` is the size of the text of an empty paragraph. An empty paragraph
has no run to borrow from, and its one line would be as tall as a line
of the default size. The empty cells of a table set in 8 pt need 8 pt:
at 10 pt they would make every row of the table taller than its text.
Word reads it on the paragraph mark, Typst on the zero-width space the
template gives an empty paragraph. A paragraph that holds text ignores
it.

`indent` and `hanging` are on the side where the text starts, and so are
the positions of the tab stops. `align` is what the reader sees: `left`
is the left of the page in both directions. In a paragraph written right
to left Word reads `w:jc` from the side where the text starts, so the
writer swaps `left` and `right` there. A style has no direction: when
such a paragraph takes `left` or `right` from its style, the writer
states the swapped value on the paragraph itself.

`table`: `widths` (one per grid column); `rows`; `header_rows` (the first
n rows repeat on each page); `align` (`left`, `center`); `grid` (width and
color of every cell edge, or absent for none); `vlines` (`FALSE` leaves
horizontal lines only); `padding` (top, right, bottom, left).

- row: `cells`; `keep_next`; `keep_together`; `rule_above`, `rule_below`
  (a line that replaces the grid line on that edge, or `FALSE` for no
  line there); `padding` (for the cells of this row, in place of the
  padding of the table).
- cell: `blocks` (paragraphs only, at least one: `doc_cell()` adds an
  empty one); `colspan`; `fill`; `valign` (`top`, `center`, `bottom`);
  `id`.

An edge between two rows belongs to both. When the upper row states a
line below and the lower row a line above, the lower row wins:
`doc_table_edges()` gives the line of each edge to both writers. `keep_next`
on the last row keeps the table with the block that follows it. Cells
merge across columns only, since no document of lssdoc merges rows.

`space`: `height`; `keep_next`; `space_before` (0 when absent). An empty
paragraph of that exact height in Word, a block of that height in Typst.
`space_before` follows the rules of the space before a paragraph: the
larger of it and the space after the paragraph before wins, and it is
dropped at the top of a page. It is `w:before` on the paragraph in Word,
`above` on the block in Typst. It replaces the one-space paragraphs used
as gaps.

`page_break`: between two blocks that are not page breaks. Word carries
it on the block that follows (`w:pageBreakBefore`). A paragraph that held
the break would open an empty page whenever the page before it is full.

Mapping of the layout rules:

| model | Word | Typst |
|---|---|---|
| `keep_next` (paragraph) | `w:keepNext` | `block(sticky: true)` |
| `keep_lines` | `w:keepLines` | `block(breakable: false)` |
| `hyphenate` | `w:autoHyphenation` for the document (`settings`), `w:suppressAutoHyphens` on a paragraph that opts out | `text(hyphenate:)` |
| `level` | style plus `w:outlineLvl` | `heading(level:)`, hence outline and tags |
| `id` | `w:bookmarkStart` / `End`, numeric ids in order | a label |
| `dir` | `w:bidi` on the paragraph; a run is `w:rtl` when its language is | `text(dir: rtl)` |
| row `keep_together` | `w:cantSplit` | `table.cell(breakable: false)` |
| row `keep_next` | `w:keepNext` on the paragraphs of the row | a cell of no width that spans the rows of the chain, `breakable: false` |
| `header_rows` | `w:tblHeader` | `table.header()` |
| table widths | `w:tblLayout` fixed, `w:tblGrid`, `w:tcW` | `columns:` |
| `grid`, `vlines` | `w:tblBorders` | the stroke of each cell |
| row `rule_above`, `rule_below` | `w:tcBorders` in the cells on both sides, `nil` for no line | the stroke of each cell |
| `padding` | `w:tblCellMar`, `w:tcMar` for a row | the inset of each cell |
| cell `id` | a bookmark around the first paragraph of the cell | a label in the cell |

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
10. Numbers stay within what the file can hold. A measure is at most
    1584 pt: Word takes no page over 22 inches. One that must not be
    zero is at least 0.05 pt, the twentieth of a point Word counts in. A
    font size goes from 1 to 1638 pt. Within these bounds nothing
    overflows or rounds to zero in the units of the file.
11. `hyphenate = TRUE`, on a paragraph or in a style, needs
    `settings$hyphenate`. Word hyphenates a document or none of it, and
    a paragraph can only opt out, while Typst would hyphenate the one
    paragraph that asks: the two files would differ.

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

## What the engine of lssdoc 0.4 wrote

Three facts about the XML officer wrote for the questionnaire mattered
for the port.

- The paragraph mark and the tabs carried no run properties and fell back
  to the defaults of officer's template: Cambria at 12 pt, in black. That
  changed no line height where the line held text (see Inline nodes: an
  earlier version of this document said the opposite, before it was
  measured). What it changed is the leader of a tab: the dots of the
  table of contents were large and black beside small gray page numbers.
- The page was 11909 by 16834 twips, a rounded A4, and the text was 9087
  twips wide while the right tab stops sat at 9072.
- The file was not reproducible (random bookmark ids, dates) and held the
  login name of the machine that rendered it.

## The pilot: the readable questionnaire

`render_questionnaire()` is the first renderer on the new writer
(2026-12-23). What was decided on the way:

- The builder is edited in place. The plan of the content
  (`lss_q_plan_body()`, `lss_q_plan_top()`) keeps its paragraphs and their
  layout kinds; its runs are nodes of the model. `lss_q_document()` turns
  the plan into a document and replaces the emitter and the two helpers
  that patched the XML of officer.
- Every run states all its properties and one named style exists, the one
  of the headings, which the running header refers to. The file is larger
  than it needs to be (275 KB of XML for 270 paragraphs, 15 KB once
  zipped). Named styles a user can restyle are an open decision.
- The page keeps the rounded A4 of the documents so far (8.27 by 11.69
  inches, 11909 by 16834 twips), so that the two engines can be compared.
  Word names that page A4 (`PaperSize` 7). Read it with the document
  opened in a window: opened without one, Word reports a custom size (41)
  for any page, one it saved itself included. The exact size of ISO 216
  (11906 by 16838 twips) was tried on 2026-12-24 and set aside. In ten
  documents no page moved, in Word or in the PDF. The text, 0.15 pt
  narrower, broke two lines of the questionnaire at another point, and one
  paragraph then ended on half a word.
- What a user types is checked before it reaches the model, since a
  breach of the model is reported as a bug in lssdoc. The logo must be a
  PNG or a JPEG by its content and fit between the margins
  (`lssdoc_bad_logo_format`, `lssdoc_bad_logo_size`). A three-digit color
  is spelled out. A language code of the survey that is no language tag
  gives the proofing language `und`.

Compared with the old engine on nine documents (the demo in its four
languages, the audit demo, the demo with every option, the test fixture
three ways), each pair exported to PDF by Word and compared page by page
with `compare_docx.R`:

- Same number of pages, same text on each page, and the same pixels once
  the new file was given the two habits below, which a script did for the
  comparison. In
  LibreOffice the lines of the demo sit at the same positions in both.
- The right tab stops are at the edge of the text, 0.75 pt further right
  than officer put them. The page counter of the footer and the page
  numbers of the table of contents move by one pixel at 100 dpi (0.008 %
  of the pixels of a page).
- With page numbers in the table of contents, the dots that lead to them
  take the font, the size and the color of the number. That is 0.6 % of
  the pixels of the first page, and the only change a reader notices.

The demo renders in 0.8 to 1.4 s with the installed package and the audit
demo in 0.2 s, against 5 to 10 s and 1.2 s for the old engine. Two
renders give the same bytes, and the file states the title, the language
and the version of lssdoc: no date, no user name.

## The audit document

`render_audit()` is the second renderer on the writers
(`R/audit_build.R`). Its cover comes from `R/cover_build.R`, which the
documentation shares.

Compared on 2026-12-23 with the files of the old engine on the two demo
surveys, each exported to PDF by Word:

- On the cover the titles were at the same place and the rest 2.1 pt
  higher: the blank line of the old cover is 14.1 pt tall and follows the
  2 pt after a title. The space above the subtitle is 16 pt since.
- The twelve findings of the flawed demo are all there. Their tables
  changed on purpose. They are 6.30 in wide, where they were 7.9 in on a
  text of 6.30 in and ran into both margins. The column of the checks
  holds the longest identifier on one line (1.85 in), and the heading of
  the language column is no longer cut. The headings lost the numbers of
  officer's heading styles and look like the section headings of the
  documentation.
- Word opens the new files without a repair and they validate against the
  schema.
- Word against Typst: two pages in both for each survey, every line
  broken at the same characters, every baseline within 0.17 pt and the
  lines of the tables within 0.12 pt.

## The form

`write_form_docx()` and `lss_template_docx()` are the third on the Word
writer (`R/write_form_docx.R`). The form has no PDF.
`form_block_table()` gives a block as a `doc_table()` of two columns,
`form_add_block()` follows it with two empty paragraphs and
`form_document()` adds the title, the page, the page counter and the two
custom properties `read_form_docx()` looks for
(`lssdoc-template-version`, `lssdoc-chrome-lang`).

What the reader relies on is written as before: one paragraph in a cell,
values separated by a line break, a hint after a line break in the key
cell, no merged cell, two empty paragraphs between two tables (Word
joins tables that touch when it saves).

Every row is kept with the next, the last one with the paragraph after
the table, as flextable did. Without it on the last row Word cut that
row between two pages: two tables of the blank template ran over a page
break.

flextable wrote the padding of a cell as paragraph spacing and indents,
in cells without margins. The model writes cell margins. In Word the
two give the same rows within 1 pt. flextable also wrote a row height of
0.25 in with the rule `auto` on every row: Word takes the height from
the content (the rows of the old cover, 16.2 pt, are under it), so the
model needs no row height.

Compared on 2026-12-23 with the blank template of the old engine, each
exported to PDF by Word:

- Word opens the new file without a repair and it validates against the
  schema.
- The 28 blocks start on the same pages and no table runs over a page
  break in either file. The columns have the same widths, the rows the
  same heights within 1 pt, and the fills, lines and font sizes are the
  same, except that the value cells have no fill where they were white.
- An empty paragraph is 12.2 pt tall where officer's was 14.1 pt. The
  first table sits 2 pt higher and the gap between two tables is about
  4 pt smaller, so a block starts up to 10 pt higher on its page.
- A form saved again by Word, and one converted by LibreOffice, read
  back identical to the original with `read_form_docx()`, for the demo
  survey and for a blank template in two languages. The count of tables
  stays the same and the two custom properties survive.
- The blank template is written in 0.8 s and the form of the demo survey
  in 1.4 s. The old engine took 40 to 45 s for the latter.

## The documentation

`render_documentation()` is the fourth and last on the writers
(`R/documentation_build.R`). `.render_documentation_file()` validates,
prepares the theme and the state (`lss_documentation_context()`), builds
the document (`lss_documentation_document()`) and writes it as a Word
file or as a PDF. The blocks come from three files:

- `R/cards_build.R`: one group of the cards layout
  (`lss_group_blocks()`). A card is a space, the optional heading, the
  meta band, a space and the item table.
- `R/dense_build.R`: the table layout as one table
  (`lss_dense_blocks()`).
- `R/sections_build.R`: the table of contents, the audit findings, the
  consent, the notes, the texts of the survey, the quotas, the
  assessments and the index.

The functions that compute what is drawn are those of the old engine,
unchanged: the row records of an item table and of the table layout, the
lines of a filter, the numbers, the widths. Only the drawing is new.
`R/render_parts.R` holds the parts the builders share
(`lss_grid_table()`, `lss_lang_table()`, `lss_keep_short_rows()`), and
`R/rich_text.R` turns HTML and filter lines into runs.

What the old files showed that the old code did not say:

- flextable wrote black (000000) on every text whose color the code did
  not set. Those texts now state no color and take the text color of the
  theme, so they follow `colors`.
- A row of headers has no line above it, in every table. The tables go
  through `lss_grid_table()`, which leaves that line out.
- An empty cell had its paragraph mark at the size of the body of its
  table. `doc_par(size = )` states it. Without it the empty cells of a
  table in 7 or 8 pt were as tall as a line of 10 pt.
- The header row of the meta band and of an item table repeats on each
  page, and the short rows of an item table cannot be cut, the header
  row included.
- The gaps were paragraphs holding one space, whose mark officer left at
  its default, Cambria 12 pt: Word gave each a line of 14.1 pt, whatever
  the size of the space. The gaps keep that height (`lss_blank_line`).
  The space before a card had 14 pt before it, which absorbed the 8 pt
  after a banner: `doc_space(space_before = 14)` does the same.

Differences from the old document, on purpose:

- The consent box and the notice are one table of two rows. The old
  document set two tables that touched, each with its row of language
  names.
- The table that opens a group has the shape of an item table: the column of
  labels ("Group", "Description"), the row of language names when the cards
  have theirs (`show_language_header`), the widths of the cards. The old
  document set a table of language columns alone, without labels. Without its
  row of names, the table has a line on its top edge.
- The description of a group is in roman in the cards, as in the table
  layout. The old document set it in italic, which told it from the names
  in a table without labels.
- A language declared Swiss German (`de-CH`, `de-LI`) is written the Swiss
  way: `« »` around a help text of the table layout, and `« »` and `ss` in
  the German labels of the three documents (`lss_chrome_regional()`). The
  form keeps its labels, which `read_form_docx()` reads back.
- A line above the table of the table layout says how a language column
  reads, and the row of a group's description is labeled in the Field column.
- The title of a description, a welcome or an end text stays with its
  table.
- Without the banners (`show_groups = FALSE`), the description of a
  group opens after the space of a card. The old engine set its table
  against the table before it, and Word joined the two.
- The table layout never runs into the right margin. The growth of the
  Filter and Variable columns is given back when a language column
  reaches 0.40 in, and under 0.25 in the call stops
  (`lssdoc_page_too_narrow`).
- Word is asked to update the fields only when the table of contents
  shows page numbers. The old engine asked in every document, because
  LibreOffice needed it to number the pages of the PDF.

`dev/native-writers/parity_docx.R` compares two Word files by their XML,
with the inherited values resolved, and lists the differences by kind.
On the seven documents of the baseline it leaves only the differences
above, the date of the cover and the empty paragraph `docx_write()` adds
after a table that ends a document.

### Speed of the documentation

Building the blocks was slow for a reason outside the model. `trimws()`
runs two `sub()` with `perl = TRUE`, and on Windows such a call costs
about 100 microseconds on an ASCII string, against about 10 with the
default engine: R builds the tables of the locale at each call. The
documentation of the demo survey in four languages made 21,000 of them.
Three changes, none of which changes a document:

- `lss_trim()` looks at the first and last characters of its strings
  before it runs a regular expression. It replaces `trimws()` in `R/`.
- `lss_attr_items()` reads only the attributes a question stores. It
  went through the 35 names `show_attrs` stands for, for each question.
- `lss_html_to_blocks()` gives the one plain paragraph of a text without
  markup without calling the HTML parser. A test compares the two paths.

Measured on 2026-12-23 on the demo survey in four languages, on a loaded
machine:

| Step | Before | After |
|---|---|---|
| Blocks of the cards | 8 to 9 s | 1.3 s |
| Rows of the table layout | 6 s | 0.2 s |
| Table of the table layout | 5 s | 1.4 s |

Writing that document takes `docx_write()` 1.5 s, half of it in
`doc_check()`. `typst_write()` takes 7 s: 2 s in R (the check, the data,
1 s to write 463,000 characters of JSON) and 5 s in Typst, one of which
starts the program. Not done: memoising `lss_humanize_relevance()`
(about 25 `gsub()` with `perl = TRUE` per call, 0.2 s on this survey),
writing the JSON by vectors, and checking the document once when both
formats are written.

## The PDF

`typst_write()` writes a document of the model as a PDF with Typst.
Every PDF of lssdoc goes through it: the questionnaire, the audit
document and the documentation.

### Finding Typst

- `typst_find()` looks for, in this order: the program named by the
  option `lssdoc.typst` or the variable `LSSDOC_TYPST`, `typst` on the
  PATH, then Quarto (`QUARTO_PATH`, `quarto` on the PATH,
  `RSTUDIO_QUARTO`), run as `quarto typst`. Only that public command of
  Quarto is used, never the program Quarto keeps inside. Nothing is ever
  downloaded. Without Typst the error `lssdoc_missing_typst` says how to
  get it.
- The oldest Typst accepted is 0.14.0: it tags the PDF by default and has
  `pdf.artifact`. Quarto brings 0.14.2 from its version 1.9 on. A program
  the user names is taken or refused. Among the others, one that is too
  old is passed over.
- What was found is kept for the session, with the list of the font
  families Typst sees (`typst fonts`). Through Quarto each call costs
  about one second of Quarto's own start (measured on Windows): the first
  PDF of a session makes three calls, the next ones one.

### From the model to Typst

`typst_data()` turns the document into a tree of plain values,
`typst_json()` writes it, and the template `inst/typst/lssdoc.typ` draws
it. The template never receives markup: every text of a document is a
string in the data. Checked on 2026-12-23 with Typst 0.15.1 in `spike/`:
special characters stay plain, and 540 tables with 8,100 cells compile in
2.5 to 3 s.

The template only draws. What the model leaves open is decided in R:

- A style is merged into the paragraphs that name it, and what equals
  the default of the document is left out.
- Every measure is rounded as the Word writer rounds it: a length to the
  twentieth of a point, a font size to the half point, a rule to the
  eighth of a point. Word counts in those units and Typst takes any
  length. Without this the text of the questionnaire was 454.32 pt wide
  for Typst and 454.35 pt for Word (11909 twips less two margins of
  1411), and a line of 454.324 pt fit in Word and not in Typst.
  `docx_write()` now places the stop at the right edge from the rounded
  measures too: 9087 twips, where it wrote 9086.
- The runs of a paragraph are cut at its tabs into segments. The stops of
  a paragraph are its hanging indent, when it has one, then those it
  names. A segment before a left stop sits in a box that ends at the
  stop. Before the stop at the right edge comes a gap that takes the room
  left, filled with dots when the stop has a leader. The dots look like
  the run that follows the tab, as in the Word file.
- A language tag gives Typst a language and a region.
- An image is copied next to the data under a name of ours, since Typst
  reads no file outside its folder.

### Laying out like Word

Each point below was measured in the PDF Word writes, and for most of
them in LibreOffice as well. The tool is a script that finds the baseline
of each line in the pixels of a page rendered at 600 dpi.

- In single spacing Word puts a fixed share of the font size above the
  baseline of a line and another below it, whatever the text: 0.952 and
  0.269 for Calibri, 0.920 and 0.251 for Consolas. A line that mixes sizes
  or fonts takes the largest share on each side. The template gives Typst
  these two shares as the top and the bottom edge of the text, and sets
  the leading and the paragraph spacing to zero. On a test page of 21
  lines (8, 10 and 20 pt, bold, both fonts, mixed lines) every baseline is
  within 0.12 pt of Word's.
- Word does not add the space after a paragraph to the space before the
  next: it keeps the larger. With 16 pt before and 3 pt after, paragraphs
  of one line follow each other every 28.2 pt, in Word and in LibreOffice.
  Typst does the same with the space below a block and the space above
  the next, so each block takes its two spaces as they are.
- Word drops the space before a paragraph that starts a page, after a
  full page and after a forced break alike. It keeps it before the first
  paragraph of the document. Typst drops it in all three cases, so the
  template states the space above the first block of a flow as a fixed
  space. On a test document of 150 paragraphs the seven pages hold the
  same paragraphs in both, and every baseline is within 0.12 pt.
- Word fills each line and moves on. It uses the advance widths of the
  font as they are, without kerning and without ligatures: over a line of
  454 pt its positions match the sum of the advances within 0.02 pt. The
  template asks Typst for the same: `linebreaks: "simple"`, no kerning, no
  ligatures, no overhang.
- A paragraph that must stay whole (`keep_lines`) and is taller than a
  page starts a page in Word and in LibreOffice, then breaks where the
  page is full: 57 lines and 23 in the test. Typst would leave such a
  block whole and let it run off the page: 16 of 30 lines were lost in a
  trial. The template measures a paragraph that could be that tall. When
  it is taller than the text of a page, it gets a page break and may
  break. The test document then has the lines of Word on the same three
  pages.
- A word wider than the line starts a line in Word and in LibreOffice and
  is cut where the line is full. Typst lets it run off the page. The
  template gives such a word places to break: after a slash, a hyphen or
  a no-break space when the line holds one, where the line is full
  otherwise. A word starts at a space a line can break at, so a sentence
  whose spaces are all no-break spaces is one word: the editor of
  LimeSurvey writes such texts. Chinese, Japanese, Korean, Thai, Lao,
  Khmer and Burmese text is left to Typst, which breaks it by its own
  rules. A word of 240 characters is cut at the same characters as in
  Word, in a full line and in a line of 154 pt. The places to break are
  zero-width spaces, and they stay in the text of the PDF.
- Text alone in a block is not a paragraph for Typst and takes no hanging
  indent. The template states each paragraph with `par()`.
- An empty paragraph is as tall as a line of the default text, or of
  the size it states: the template gives it a zero-width space.
- A paragraph that ends with a line break has an empty line after it in
  Word, where its mark sits, as tall as the mark: the size and the font
  of the last run, or of the style. Typst draws nothing after a trailing
  break, so the template adds a zero-width space at that size and in that
  font (`tail` in the data).
- A line that holds only a line break, such as the blank line between two
  paragraphs of a text, is as tall as the break in Word: the size and the
  font of the run before it. Typst gives it the height of the default
  text, so the template draws a zero-width space at that size and in that
  font before the break (`line` in the data). The documents of lssdoc 0.4
  left such a break at the default size: in a text of 7 pt the blank line
  was 12.2 pt tall, and it is now 8.5 pt.
- The header starts at its distance from the top of the page and the
  footer ends at its distance from the bottom. Of the spaces around them,
  two move text in Word and in LibreOffice: the space before the first
  paragraph of the header pushes it down, and the space after the last
  paragraph of the footer lifts it. Typst drops the second, so the
  template states it. With 10 pt and 9 pt, the header and the two lines
  of the footer are within 0.24 pt of Word's.
- The page, the number of pages and the page of a target come from
  Typst's counters. A running header takes the first paragraph of the
  named style on its page, or else the last one before it, which is what
  `STYLEREF` gives in Word.
- A paragraph with a level is a Typst heading drawn as the paragraph it
  is: it gives the PDF its bookmarks and its tags.
- An image is stretched to the size the model states. Without an
  alternative text it is marked as an artifact.

### Tables

Measured on 2026-12-23 in the PDF Word writes and in LibreOffice, which
agree within 0.12 pt, on eleven documents: a table of three columns
between two paragraphs with a grid of 0.5 pt, of 3 pt and without one,
with paddings of 0, 2 and 6 to 10 pt, rows with their own padding and
rules, a centered table, and tables of 40 and 70 rows over several pages.

- Without lines the three programs agree. A row is as tall as its tallest
  cell with its padding, and the text starts at the padding from the edge
  of the column.
- Word counts the lines of a table in its measures. A horizontal line lies
  below the edge it is on and the row starts after it: a row of one line
  of 10 pt between paddings of 2 pt is 16.2 pt tall without lines, 16.7 pt
  under a line of 0.5 pt and 19.2 pt under a line of 3 pt. The line that
  closes the table lies below the last row, and what follows the table
  starts after it.
- A vertical line lies to the right of its edge. A table that starts at
  the margin has the outer edge of its left line there, and its last line
  lies past the right edge of the table. The text of a cell starts at the
  padding from the middle of the line on its left, or right after the line
  when the padding is thinner than half of it. `docx_write()` places the
  tab stop at the end of a cell by the same rule, taken to hold on the
  right side too.
- A centered table is centered with its lines.
- Typst draws a line over an edge, half on each side, and makes no room
  for it. The template gives each cell half of the lines above and below
  it as padding, takes the larger of the padding and half a line on the
  sides, and moves the table by half of its first line down and half of
  its left line to the right. With that, every baseline, start of text and
  line of the seven small documents is within 0.12 pt of Word's.
- In a cell Word keeps the space before the first paragraph and the space
  after the last one. Typst drops both, so the template states them.
  Between two paragraphs of a cell the larger space wins, as in the body.
- A text centered or set at the bottom of its cell sits on the same line
  in both.
- The header rows come again on each page in both, and the pages hold the
  same rows: 37 rows then 33 for the table of 70, three pages for the 40
  rows of three lines.
- Rows kept with the next go to the next page together in both. Typst has
  no such rule for rows: a cell of no width, in a first column of 0 pt,
  spans the rows of a chain and cannot break (`table.cell(rowspan: n,
  breakable: false)`). A table whose rows are all kept goes to the next
  page with the paragraph that follows it, in both.
- Typst would let rows that cannot break run off the page when they are
  taller than one. A chain or a whole row that could be that tall is
  measured, and let go when it is.
- Word keeps a row on its page while the line that closes it runs no more
  than about 0.07 pt into the bottom margin. Measured on 2026-12-24 on
  four documents with grid lines of 0.5 pt, each a series of tables that
  end 0.05 or 0.1 pt lower from one page to the next: a value between
  0.05 and 0.08 pt gives the breaks of Word in all four. The template
  keeps half of the grid line less 0.07 pt free at the foot of each page a
  table runs over (`line-hang`), and puts what is left of half of the last
  line after the table. It used to keep half of the last line of the
  table, which sent a chain of four rows of the demo to the next page.
- Where a table runs over a page, Word closes the page with the line
  under the row that ends it. Typst draws there the bottom line of the
  last row of the table, and the one of the row that ends the page only
  when the last row has none. The table layout of the documentation ends
  with a row that has a 1 pt line in the accent color under it, which came
  at the foot of every page. When the rows of a table do not all end with
  the same line, the template adds a last row of no height and without
  lines. At the top of a page a table continues on, both programs draw the
  line of the grid.

Not seen: a row cut between two pages. The rows of the test left no room
for a part of one, so whether Word and Typst cut a row at the same line is
not known. The renderers keep short rows whole.

### Fonts

- Typst is given the family the theme asks for or, when it is not
  installed, the first installed family with the same metrics: Carlito
  for Calibri, Caladea for Cambria, Liberation Sans or Arimo for Arial,
  Liberation Serif or Tinos for Times New Roman, Liberation Mono or
  Cousine for Courier New. Such a font breaks its lines at the same
  places.
- When none is installed, an installed family of the same kind stands
  in. For a sans-serif family: Arial, Liberation Sans, Arimo, Helvetica
  Neue, Helvetica, DejaVu Sans, Noto Sans. For a family with serifs:
  Times New Roman, Liberation Serif, Tinos. For the font of the codes:
  DejaVu Sans Mono. The kind is read from the name of the family, or from
  a list of the families with serifs whose name does not say so, and a
  family that is not known is taken for a sans-serif one. The two first
  lists end with Libertinus Serif, which Typst carries as it carries
  DejaVu Sans Mono, so a family is always found.
- The warning `lssdoc_missing_font` names the font and the one that
  stands in, which are its fields `font` and `used`. The list of fonts
  is then asked again at the next render, in case the font was installed
  meanwhile.
- lssdoc ships no font. Carlito alone is about 2.6 MB, and CRAN asks for
  packages under 5 MB.
- The shares of a line above and below the baseline are in a table, for
  Calibri, Carlito and Consolas. Another font takes 0.93 and 0.27, which
  is a guess: with such a font the lines of the PDF may sit a little
  higher or lower than in Word, and a page may end elsewhere.
- A character the font does not have is drawn by each program in its own
  way. Calibri has no em space and no en space. Word gives them the
  widths of the em dash and the en dash (8.16 and 4.44 pt at 9 pt),
  Typst and LibreOffice an em and half an em. The numbers of a scale,
  which those two spaces separate, are 0.9 pt further apart in the PDF.

### The file

- Two renders give the same bytes: the document states no date. This
  holds under a declared standard too.
- The PDF is tagged. With `pdf_standard = "ua-1"` it declares PDF/UA-1
  too: Typst gets `--pdf-standard ua-1` and checks the document against
  the standard. The check passes on the questionnaire of the demo with
  every option, on the documentation in both layouts and on the audit
  document.
- The default declares no standard. Part of PDF/UA-1 is for a person to
  judge, such as whether an alternative text says what its image shows,
  and a stricter check in a later Typst would stop a call that worked.
- A survey can break the standard by its content. Seen with Typst
  0.15.1: a character that no installed font can draw is refused under
  PDF/UA-1 (`the text "\u{378}" could not be displayed with font
  "Calibri"`), and accepted without a standard.
- When Typst refuses a document under a standard, `typst_compile()` runs
  it once more without the standard, since the status of Typst does not
  tell a broken rule from a fault. A PDF on the second run means a broken
  rule: the error is `lssdoc_pdf_standard`, and the PDF of the second run
  is not kept. No PDF means a fault of the document or of Typst
  (`lssdoc_typst_failed`).
- Both errors show the first five lines Typst printed and carry all of
  them in their field `diagnostics`. The folder of the render is cut from
  the lines: it is a temporary one, and its path names the user of the
  machine.
- The standards accepted are the names of `typst_pdf_standards`. PDF/A is
  left out: it needs a date, and two renders would no longer give the
  same bytes.
- The title and the language are in the metadata, and the fonts are
  embedded as subsets.

### Compared with Word

Nine questionnaires were written as `.docx` and as PDF: the demo survey
in four languages, the audit demo, the demo with every option and three
renders of the test fixture. Word exported each `.docx` to PDF and the
two PDFs were compared line by line.

- The nine pairs have the same number of pages (1 to 6) and the same
  number of lines (29 to 294).
- No line sits more than 1 pt higher or lower than in Word, and the left
  edges are the same.
- The bookmarks match the headings. The page numbers of the table of
  contents and of the footers are right.
- About ten paragraphs of justified text break at another word, and a
  few words are hyphenated at another point (see below).

The seven documents of the documentation and of the audit were compared
on 2026-12-24: the demo survey in the cards layout in one, two and four
languages and in the table layout in one and four languages, and the
audit demo in both layouts. Word exported each `.docx` to PDF.

- Word opens the seven files without repair. Each has as many pages as
  the document of lssdoc 0.4, in Word and in the PDF: 30, 34 and 40 for
  the cards, 22 and 25 for the tables, 6 and 5 for the audit.
- In each of the seven, every page starts with the same text in the PDF
  and in the Word file.
- From a band to the word "Question" under it and from one card to the
  next, Word measures 32 and 45 pt, as in the documents of lssdoc 0.4, and
  so does the PDF.
- Against the documents of lssdoc 0.4, pages start at another text in
  three of the seven, for three reasons. The consent block has one header
  row less. The blank line between two paragraphs of a text is as tall as
  the text (see Laying out like Word), which moves the pages of the table
  layout in four languages. The text of a cell has about 0.5 pt more
  room: flextable set the padding as an indent of the paragraph, which
  starts after the line, and the cell margin of Word is counted from the
  middle of the line. Two lines of the seven documents hold one more
  word, and a row moves to the page before in two of them.

The five documents of the documentation were compared again later that
day, with the table that opens a group in the shape of an item table and
the legend above the table of the table layout. The cards have 30, 34 and
40 pages, the tables 21 in English and 25 in four languages, in Word and
in the PDF, and every page starts with the same text in both. The legend
takes one line. In four languages that line moves a row to the next page
at the foot of several pages in turn, and the document has one page more
than without it (24). The counts of the tables differ from the record
above. Rendered again, the code of that record gives 21 pages in English,
22 in French, the base language of the demo, and 24 in four languages:
the 22 was the document in French, and the 25 was not found again.

No group of the demo had a description then. A copy of the demo with a
description on each of its six groups was compared the same way: 42 pages
in the cards layout and 26 in the table layout, in Word and in the PDF,
with the same page starts.

The demo has since had a description on its third group, and the
description of a group is in roman in the cards. The five documents were
compared once more. The cards have 30, 35 and 40 pages, where the
document in English and French had 34, and the tables 21 and 25, in Word
and in the PDF, with the same page starts. The questionnaire keeps its 6
pages.

Comparing pixels with Word's PDF makes no sense. Word exports through a
grid of 600 dpi: its positions are multiples of 0.12 pt, a text of 10 pt
is drawn at 9.96 pt and one of 8 pt at 8.04 pt, and lines 12.2 pt apart
come out 12.12 and 12.24 pt apart in turn.

### Known differences from the Word file

- Word tightens the spaces of a justified line to fit one more word, or
  one more part of a hyphenated word. Typst fills a line by the natural
  width of its text (`linebreak_simple` in the source of 0.14.2) and
  breaks earlier. On one line of the German demo, Word fits a text 6.89
  pt wider than the line by taking 0.45 pt from each of its 13 spaces, a
  fifth of their width, and nothing from the letters. Each paragraph
  concerned keeps its number of lines. Typst never tightens, so a
  paragraph is as long in the PDF or longer. How much Word may take from
  a space was not measured. Giving the spaces of a justified paragraph
  their smallest width would make Typst break like Word, but the last
  line of each paragraph would keep those narrow spaces. To correct
  that, the template would have to find where the last line starts by
  measuring the paragraph several times. This is not done.
- Each program hyphenates with its own patterns: three lines of the
  English demo differ.
- Typst follows the Unicode rules for line breaks, Word breaks at any
  space. A question mark typed after an ordinary space, as in French,
  stays with its word in the PDF and may start a line in Word.
- Typst may break a web address after a slash. Word moves it whole to the
  next line, and cuts it only when it is wider than the line.
- The numbers of a scale are 0.9 pt further apart (see Fonts).
- A text that runs past a left tab stop is followed by half an em in the
  PDF. Word goes on to the next stop of the paragraph. When that is the
  stop at the right edge, the text meant for the left stop is set against
  the right edge and what follows the next tab starts a line. In the
  questionnaire this takes a section name wider than 5.05 in in the table
  of contents.

### Not settled in the PDF writer

- What Word does after a text that runs past the last stop of its
  paragraph was not measured. It should go to the next default stop,
  every 36 pt.
- A header taller than the top margin pushes the text down in Word. In
  the PDF it would run over the text. The header of the questionnaire is
  one line.
- Word stretches the line before a forced break in a justified paragraph
  unless the file says otherwise (`w:doNotExpandShiftReturn`). Typst does
  not. The questionnaire has no forced break and the cells of the audit
  document are not justified: to settle when a document justifies a text
  that has one.
- Paragraphs kept with the next one over more than a page.
- The shares of a line for the fonts outside the table.
- Typst 0.15.1 was run locally. The checks on GitHub install Typst, so
  the tests that write a PDF run there: the latest version on every
  job but one, which runs 0.14.0, the oldest version accepted.
- The table layout of the demo takes Typst 14 to 24 s, against 7 to 14 s
  for the cards. Why was not looked into.
- Through Quarto a PDF takes about one second more than its layout.
  `render_questionnaire()` is to time on a quiet machine with the
  installed package.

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
- For the record, the files of lssdoc 0.4 did not pass: 115 to 6,665
  errors in each of the four checked, mostly properties out of order and
  bookmark ids that are not numbers. Word tolerates them.
- Opening in Word (hidden instance, repair refused) and in LibreOffice,
  with a count of pages, paragraphs and tables.
- For the port of each renderer, the document of lssdoc 0.4 and the new
  one were both exported to PDF by Word and compared page by page.

## Order of the work

Done, in this order.

1. Model and checker.
2. `docx_write()` for paragraphs, fields, links, images, headers and
   footers: what the questionnaire needs.
3. Pilot: `render_questionnaire()` to `.docx`, compared with the old
   engine.
4. `typst_write()` and the template for the same subset; the pilot to
   `.pdf`. Decision point: house style, fonts, go on or stop.
5. Tables in both writers; then the form, the audit document and the
   documentation.
6. Removal of officer, flextable and LibreOffice. `SystemRequirements`
   then names Typst.

## Not settled in the Word writer

A review of 2026-12-23 wrote 500 documents, one feature at a time and at
random, and validated each. It found four defects, fixed since: lengths
that overflowed and sizes that rounded to zero (rule 10 of the checker),
a hyphenation Word would not apply (rule 11), and the alignment a style
gives to a paragraph written right to left. What it could not settle
without Word:

- A style named like a built-in style of Word (`Title`, `heading 1`,
  `header`, `Hyperlink`) may be merged with it. Only `Normal` is refused.
  lssdoc names its styles itself and none collides today: to test before a
  renderer takes such a name.
- The characters U+007F to U+009F pass, as XML allows them. What Word
  does with them is not known.
- A right-aligned tab stop in a paragraph written right to left is
  assumed to be read from the side where the text starts, like `w:jc`.
- In such a paragraph Word puts on the wrong side the space that
  separates a run in Arabic from a run in Latin letters, when the space
  belongs to the Latin run. LibreOffice follows the Unicode algorithm and
  shows the gap. A rule to try: the spaces at the edges of a run whose
  direction is not that of the paragraph go into a run of the direction
  of the paragraph.
- The names of custom properties (255 characters in Word) and of fonts
  (31) have no bound.
- `docx_zip()` writes a plain archive: under 65,536 entries and 4 GiB,
  which it does not test.

The two points on text written right to left wait for the first document
in that direction: the renderers set no `dir` yet.

## Open decisions

- The set of named styles (which roles become Word styles a user can
  restyle).
- Kerning and ligatures in the PDF: off as in Word today, which keeps the
  lines of the Word file, or on as Typst sets them.
