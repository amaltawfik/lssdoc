# Inventory of the tests: how they depend on officer, flextable and gdtools

Snapshot of `tests/testthat` on branch `native-writers`, 2026-12-23: 73 test
files, 8 helper files, 1,197 `test_that()` blocks. Purpose: measure how much
of the suite depends on the way documents are built today, before 0.6.0
replaces officer and flextable by an internal model and plain R writers.

## Method

Each `test_that()` block was cut out of its file with R's parser
(`getParseData()`), and its code was joined to the code of the local
functions it calls (functions defined at the top of the same test file,
followed transitively). Comments and string literals were removed before
symbols were matched. On that code:

- the internal functions of the package were split in two with a call graph
  of `R/`: those whose body calls `officer::`, `flextable::` or `gdtools::`,
  directly or through another internal function ("builders"), and the rest;
- the width measures (`lss_q_text_width()`, `lss_filter_label_width()`,
  `lss_cards_label_width()`, `lss_table_field_width()`, `lss_q_code_width()`,
  `lss_q_margin_width()`) and `lss_q_context()` were taken out of the builders:
  they return numbers or a context, not document objects. They are flagged
  `measure:` in the notes;
- the bindings mocked by `local_mocked_bindings()` were read from the syntax
  tree;
- the way the block reads a document was read from its calls and from the
  helpers it uses.

The class follows from these facts, in this order: K if a mocked binding is
an officer, flextable or gdtools function or an internal builder; I if the
block calls a builder, or an officer or flextable function other than
`read_docx()`, `docx_summary()`, `docx_body_xml()`, `doc_properties()` (and
`gdtools::font_family_exists()`, used only as a skip guard); O if it calls an
exported writer (`render_documentation()`, `render_questionnaire()`,
`render_audit()`, `write_form_docx()`, `lss_template_docx()`) or reads a
`.docx`; P otherwise. Blocks flagged by the first pass were then read by hand
where the facts were ambiguous (a builder named only in `formals()`, a name
in a comment), and corrected. A block can mix O and I facts: it is counted
once, in the first class that applies.

Classes:

- **O**: checks the file written by an exported function, by reading the
  saved `.docx` (officer, xml2 or a helper), without calling internal
  builders. "none" in the reader column means the block renders and checks
  only that the call succeeds, warns, errors with a class, or writes a file
  (smoke test).
- **I**: calls internal builders directly, or inspects officer or flextable
  objects (rdocx, flextable, fp_text, paragraph chunks) instead of the saved
  file.
- **K**: mocks functions of officer, flextable or gdtools, or mocks internal
  emitters.
- **P**: pure content logic, no document object. It survives unchanged.

Reader labels used in the tables:

- `docx_summary`: `officer::docx_summary(officer::read_docx(path))` on a saved
  file (O), or `officer::docx_summary(doc)` on an rdocx held in memory after a
  builder ran on it (I);
- `read_docx`: `officer::read_docx()` alone: a blank rdocx handed to a builder
  (I), or `doc_properties()` of a saved file (O, one block);
- `docx_body_xml`: `officer::docx_body_xml()` on an rdocx in memory;
- `unzip+xml2`: `utils::unzip()` of the saved file, then `xml2::read_xml()` on
  `word/document.xml` (sometimes `word/styles.xml`, `word/settings.xml` or
  `docProps/custom.xml`) and XPath queries in the `w:` namespace;
- `parity`: the helpers of `helper-parity.R` (`parity_render()`,
  `parity_read_docx()`), which unzip the file and read `word/document.xml`
  with xml2;
- `demo_docx`: the session cache of `helper-fixtures.R`, which renders the
  demo survey once per set of arguments; the block then reads the path it
  returns with one of the readers above;
- `read_form_docx`: the package's own reader (`read_form_docx()`,
  `check_form_docx()`), which needs only xml2 and `utils::unzip()`.

Notes: `skip:officer+flextable` means the block calls
`skip_if_not_installed()` on those packages; `wml-xml` marks a P block that
builds or reads WordprocessingML fragments with xml2 and calls an internal
function that works on that XML (no officer involved); `both-layouts` marks a
block that renders the cards and the table layout; `fixture built with
officer` marks a block of `test-read_form_docx.R` whose input document is
written with officer and the internal `form_add_block()`.

Limits. The classification is mechanical first and read second: it records
which functions a block calls and how it reads the document, not the intent
of each expectation. Line ranges are those of the `test_that()` call.

## Totals

| Class | Blocks |
|---|---|
| O | 318 |
| I | 112 |
| K | 7 |
| P | 760 |
| Total | 1,197 |

Of the 437 blocks that are not P:

- O, 318: 101 read through the parity helpers, 62 through `unzip+xml2`, 56
  through `docx_summary`, 19 through `demo_docx` then `docx_summary`, 4
  through `demo_docx` then `unzip+xml2`, 18 through `read_form_docx`, 6
  through `docx_summary` and `read_form_docx`, 5 through `docx_summary` and the
  parity helpers, 1 through `unzip+xml2` and `read_form_docx`, 1 through
  `doc_properties()` and `unzip+xml2`, 1 through `docx_summary` and
  `unzip+xml2`; 44 read nothing (smoke tests).
- I, 112: 38 build their input form with officer and the internal
  `form_add_block()` (through `form_fixture()`, `test-read_form_docx.R:19`, or
  with flextable at `:404` and `:423`) and read it with the package's own xml2
  reader (`read_form_docx()`, `check_form_docx()`, `form_marker()`); 35 inspect
  returned objects without any document (officer runs of the questionnaire
  plan, flextable objects, `fp_text` chunks, rdocx objects); 23 hand a blank
  `officer::read_docx()` to a builder and inspect the rdocx; 8 call
  `docx_summary()` on the rdocx a builder returned; 6 save that rdocx and
  unzip it; 2 read it with `docx_body_xml()`.
- K, 7: listed under "Mocks" below.

Blocks per file (all files, largest first):

| File | Blocks | O | I | K | P |
|---|---|---|---|---|---|
| test-read_form_docx.R | 94 | 15 | 38 | 0 | 41 |
| test-as_lss_spec.R | 90 | 4 | 0 | 0 | 86 |
| test-write_lss.R | 60 | 0 | 0 | 0 | 60 |
| test-write_form_docx.R | 39 | 28 | 0 | 0 | 11 |
| test-lss_spec-validation.R | 38 | 0 | 0 | 0 | 38 |
| test-render_questionnaire.R | 37 | 14 | 10 | 1 | 12 |
| test-translation.R | 35 | 0 | 0 | 0 | 35 |
| test-ranking.R | 31 | 18 | 0 | 0 | 13 |
| test-audit_lss.R | 29 | 0 | 0 | 0 | 29 |
| test-coverage-full4.R | 29 | 2 | 15 | 0 | 12 |
| test-render_documentation.R | 29 | 16 | 5 | 1 | 7 |
| test-coverage-full.R | 26 | 2 | 8 | 0 | 16 |
| test-translation_file.R | 25 | 0 | 0 | 0 | 25 |
| test-default_values.R | 23 | 9 | 0 | 0 | 14 |
| test-table_attributes.R | 22 | 5 | 2 | 0 | 15 |
| test-attr_rows.R | 21 | 3 | 0 | 0 | 18 |
| test-map_type.R | 21 | 3 | 1 | 0 | 17 |
| test-render_coverage.R | 21 | 17 | 0 | 0 | 4 |
| test-item_numbers.R | 20 | 8 | 2 | 0 | 10 |
| test-read_lss.R | 20 | 0 | 0 | 0 | 20 |
| test-coverage-branches.R | 19 | 0 | 3 | 0 | 16 |
| test-humanize_relevance.R | 19 | 0 | 0 | 0 | 19 |
| test-consent.R | 17 | 11 | 3 | 0 | 3 |
| test-response_columns.R | 17 | 6 | 0 | 2 | 9 |
| test-table_formatting.R | 17 | 14 | 3 | 0 | 0 |
| test-translation_html.R | 17 | 0 | 0 | 0 | 17 |
| test-chrome_strings.R | 16 | 2 | 0 | 0 | 14 |
| test-conditions.R | 15 | 8 | 1 | 0 | 6 |
| test-coverage-boost3.R | 15 | 1 | 0 | 0 | 14 |
| test-write_lss_multilang.R | 15 | 2 | 0 | 0 | 13 |
| test-writer_limesurvey.R | 15 | 1 | 0 | 0 | 14 |
| test-order.R | 14 | 6 | 0 | 0 | 8 |
| test-render_snapshot.R | 14 | 14 | 0 | 0 | 0 |
| test-number_cells.R | 12 | 3 | 1 | 0 | 8 |
| test-comment_variables.R | 11 | 2 | 1 | 1 | 7 |
| test-lss_model.R | 11 | 0 | 0 | 0 | 11 |
| test-render_proofing.R | 11 | 9 | 1 | 0 | 1 |
| test-array_filter.R | 10 | 5 | 0 | 0 | 5 |
| test-column_widths.R | 10 | 8 | 0 | 0 | 2 |
| test-coverage-full2.R | 10 | 3 | 1 | 0 | 6 |
| test-render_assessments.R | 10 | 2 | 2 | 0 | 6 |
| test-survey_notes.R | 10 | 8 | 0 | 0 | 2 |
| test-translation_previous.R | 10 | 0 | 0 | 0 | 10 |
| test-translation_texts.R | 10 | 0 | 0 | 0 | 10 |
| test-builtin_labels.R | 9 | 1 | 0 | 0 | 8 |
| test-coverage-table-template.R | 9 | 0 | 3 | 0 | 6 |
| test-html.R | 9 | 0 | 0 | 0 | 9 |
| test-coverage-boost.R | 8 | 1 | 0 | 0 | 7 |
| test-group_names.R | 8 | 6 | 0 | 0 | 2 |
| test-proofing_form_audit.R | 8 | 8 | 0 | 0 | 0 |
| test-toc.R | 8 | 7 | 1 | 0 | 0 |
| test-translation_languages.R | 8 | 0 | 0 | 0 | 8 |
| test-coverage-boost6.R | 7 | 0 | 3 | 0 | 4 |
| test-question_types.R | 7 | 0 | 0 | 0 | 7 |
| test-quotas.R | 6 | 2 | 2 | 0 | 2 |
| test-table_keep.R | 6 | 3 | 0 | 0 | 3 |
| test-card_keep.R | 5 | 5 | 0 | 0 | 0 |
| test-coverage-boost4.R | 5 | 0 | 3 | 0 | 2 |
| test-coverage-utils.R | 5 | 1 | 1 | 0 | 3 |
| test-render-types.R | 5 | 5 | 0 | 0 | 0 |
| test-coverage-boost2.R | 4 | 1 | 1 | 0 | 2 |
| test-coverage-boost5.R | 4 | 3 | 0 | 0 | 1 |
| test-group_description.R | 4 | 3 | 0 | 0 | 1 |
| test-outline_levels.R | 4 | 3 | 1 | 0 | 0 |
| test-render_audit.R | 4 | 3 | 0 | 1 | 0 |
| test-render_from_path.R | 4 | 3 | 0 | 0 | 1 |
| test-table_field_width.R | 4 | 2 | 0 | 1 | 1 |
| test-variable-names.R | 4 | 3 | 0 | 0 | 1 |
| test-audit-fixture.R | 3 | 1 | 0 | 0 | 2 |
| test-coverage-full3.R | 3 | 2 | 0 | 0 | 1 |
| test-lss_pdf.R | 3 | 0 | 0 | 0 | 3 |
| test-page-width.R | 3 | 2 | 0 | 0 | 1 |
| test-parity.R | 3 | 2 | 0 | 0 | 1 |
| test-audit_section.R | 2 | 2 | 0 | 0 | 0 |

## Helpers (`tests/testthat/helper-*.R`)

None of the helper files calls an `officer::`, `flextable::` or `gdtools::`
function. Two of them render through the exported writer, so they need
officer and flextable at run time today; one reads the structure of a
flextable paragraph.

**`helper-fixtures.R`** (91 lines). Session cache of parsed surveys and of
rendered documents.
- `lss_cached(path)` (13), `demo_lss()` (25), `flawed_lss()` (30): parse the
  shipped examples once. 21, 24 and 6 test files.
- `small_lss(languages)` (42): the package's example spec cut to three
  questions, written with `write_lss()` and read back. 20 test files.
- `demo_docx(...)` (67): calls `render_documentation()` on the demo survey,
  once per set of non-default arguments, and returns the path of the `.docx`.
  9 test files (consent, page-width, quotas, render-types, render_coverage,
  render_documentation, render_snapshot, toc, variable-names). No officer
  call, but the render needs officer and flextable today.

**`helper-parity.R`** (687 lines). The xml2 reader of a rendered
documentation and the expectations of the two layouts. xml2 and `utils::unzip`
only.
- `parity_w` (8): the `w:` namespace. Used in 15 test files (113 uses).
- `parity_node_text(node)` (12): text of a node, runs joined, `w:br` as
  `"\n"`, paragraphs joined by `"\n"`. 13 test files.
- `parity_table_rows(tbl)` (24): rows of a table as cell texts, a cell
  repeated over its `w:gridSpan`. 7 test files.
- `parity_read_docx(path)` (47): unzips the file, reads `word/document.xml`,
  returns `tables` (every top-level `w:tbl` as rows), `content` (texts of the
  questionnaire section, cut at the section bookmarks named by
  `lss_section_bookmark()`), `consent` (texts of the consent block) and `xml`
  (the body). 12 test files call it directly.
- `parity_render(lss, template, ...)` (85): `render_documentation()` in one
  layout (two languages, chrome `en`, no audit) then `parity_read_docx()`,
  cached by `key`. 18 test files, 93 uses.
- `parity_table_grid(doc)` (106): the dense table of the table layout as a
  character matrix (Field, No, Variable, Type, Mandatory, Filter, Value,
  languages). 15 test files.
- `parity_card_rows(doc, variable)` (122): the item table that follows the
  meta band naming `variable`. 10 test files.
- `parity_band_notes()` (134), `parity_marked()` (148): the lines under the
  meta band of each card, or the language cells of the table, that carry a
  mention. item_numbers, parity.
- `parity_grid_block(grid, variable)` (167): the rows of the table that
  belong to one question. 5 test files.
- `parity_index_variables(doc)` (177): variables of the variable index.
  parity, ranking.
- `parity_squish()` (184), `parity_found()` (195), `parity_missing()` (384):
  text matching. `parity_expected(lss)` (237): every text the documentation
  must print, from `lss_model()` and `lss_html_to_text()` (P logic).
- `parity_add_file_upload()` (398), `parity_lss()` (477): survey fixtures
  (P). `parity_lss()` used in 5 test files.

**`helper-table-rows.R`** (95 lines). Row model of the table layout and its
rendered cells. Shared by table_attributes, comment_variables and others.
- `ta_theme()`, `ta_txt()`, `ta_attrs()`, `ta_answer()`, `ta_sq()`, `ta_q()`
  (6-45): small question fixtures (P). `ta_q` in 5 test files.
- `ta_rows(qs)` (47): calls `lss_table_template_rows_for_group()`, the row
  model of the table layout. It returns plain lists, not officer objects: the
  blocks that use it are P. `ta_kinds()`, `ta_attr()`, `ta_text_of()` read
  those lists.
- `ta_xml_rows(doc)` (60), `ta_span(tc)` (69), `ta_run(tc)` (76): xml2 reads
  of a rendered table (cell texts, `w:gridSpan`, italic, colour and font of
  the first run). attr_rows, table_attributes.
- `ta_chunks(p)` (92): reads `p[[1]]$txt`, `$italic`, `$color`, the chunk
  table of a flextable paragraph (`flextable::as_paragraph()` output, as
  returned by `lss_table_question_paragraph()`). table_attributes,
  table_formatting. This is the one helper tied to a flextable data
  structure.

**`helper-defaults.R`** (162), **`helper-kinds.R`** (59),
**`helper-number_cells.R`** (214), **`helper-ranking.R`** (169): survey
fixtures written as `.lss` XML or through `lss_spec()`/`write_lss()` and read
back (`dv_lss`, `kinds_spec`, `kinds_lss`, `nc_lss`, `nc_question`, `rk_lss`,
`rk_xml`). No document. `nc_question()` calls `lss_model()`.

**`helper-translation.R`** (335): fixtures of the translation files (`.lss`
edits with xml2, XLIFF and Excel filling with xml2 and openxlsx2). No Word
document.

## The distinct ways tests read a document

Counts are blocks (any class) that use the way; a block can use two.

| Way | Blocks | Where |
|---|---|---|
| Parity helpers (`parity_render()`, `parity_read_docx()`): unzip, xml2 on `word/document.xml` | 106 | 18 + 12 files listed above |
| `officer::docx_summary(officer::read_docx(path))` on a saved file | 87 | 20 files; local wrappers such as `form_cells()` in `test-write_form_docx.R:15` |
| `officer::docx_summary()` on an rdocx in memory | 8 | `test-consent.R:225`, `:246`, `test-coverage-branches.R:213`, `:231`, `:253`, `test-item_numbers.R:708`, `test-quotas.R:126`, `:152` |
| `utils::unzip()` + `xml2::read_xml()` written in the test file | 75 | 16 files; local readers such as `form_document_xml()` (`test-write_form_docx.R:46`), `read()` in `test-render_proofing.R:16`, `test-render_questionnaire.R:131`, `test-toc.R:18` |
| `read_form_docx()`, `check_form_docx()`, `form_marker()` | 62 | read_form_docx, write_form_docx, as_lss_spec, write_lss_multilang |
| `officer::read_docx()` as a blank rdocx handed to a builder | 31 I + 3 K, plus the 8 in-memory `docx_summary` blocks | coverage-full, coverage-full2, coverage-full4, coverage-table-template, comment_variables, response_columns, render_documentation, render_assessments, item_numbers, outline_levels, toc |
| `officer::read_docx()` to write a form fixture (`form_fixture()`) | 38 | read_form_docx |
| `demo_docx()` cache, then one of the readers above | 23 | 9 files |
| `officer::docx_body_xml()` on an rdocx in memory | 2 | `test-toc.R:185`, `test-outline_levels.R:92` |
| `officer::doc_properties()` of a saved file | 1 | `test-write_form_docx.R:402` |
| No reading (render and check success, warning, error class or file) | 44 O + 4 K | many files |

Parts of the package read besides `word/document.xml`: `word/styles.xml`
(`test-render_proofing.R:16-20`, `test-proofing_form_audit.R:12-14`,
`test-render_questionnaire.R:131-138`), `word/settings.xml`
(`test-render_questionnaire.R:138`, `test-toc.R:351`), `docProps/custom.xml`
(`test-write_form_docx.R:419`).

## officer, flextable and gdtools functions called by the tests

Occurrences in `test-*.R` files (helpers have none). No test file loads
officer or flextable with `library()`.

| Function | Occurrences | Files |
|---|---|---|
| `officer::read_docx` | 93 | 31 files |
| `officer::docx_summary` | 56 | 21 files |
| `officer::fp_text` | 15 | conditions, coverage-boost2, coverage-boost4, map_type, number_cells, render_questionnaire, table_formatting |
| `officer::docx_body_xml` | 6 | toc, outline_levels |
| `officer::set_doc_properties` | 4 | read_form_docx (fixtures) |
| `officer::body_add_par` | 4 | read_form_docx (fixtures), outline_levels |
| `flextable::flextable` | 4 | coverage-full, read_form_docx, render_proofing |
| `officer::docx_current_block_xml` | 3 | outline_levels |
| `gdtools::font_family_exists` | 3 | attr_rows, column_widths, table_field_width (skip guards) |
| `officer::to_wml` | 2 | `test-render_questionnaire.R:536` |
| `flextable::delete_part` | 2 | `test-read_form_docx.R:404`, `:423` |
| `flextable::body_add_flextable` | 2 | `test-read_form_docx.R:404`, `:423` |
| `flextable::as_paragraph` | 2 | table_formatting |
| `flextable::merge_at` | 1 | `test-read_form_docx.R:404` |
| `officer::ftext`, `officer::fpar`, `officer::body_add_fpar`, `officer::body_end_section_continuous`, `officer::body_add_table` | 1 each | outline_levels |
| `officer::doc_properties` | 1 | `test-write_form_docx.R:409` |

Mocked through `.package`: `gdtools::strings_sizes`
(`test-render_questionnaire.R:279`). Guards: 322 calls of
`skip_if_not_installed("officer")`, 281 of `skip_if_not_installed("flextable")`,
1 of `skip_if_not_installed("gdtools")`; 424 blocks carry at least one of
them, 5 of which are P blocks that would not need them.

## Mocks (class K, and other mocks of the rendering path)

| Block | Mocked | Purpose |
|---|---|---|
| `test-comment_variables.R:212-244` | `lss_render_question_meta_table`, `lss_render_item_table` | records the `mandatory` argument of the cards emitters |
| `test-response_columns.R:187-214`, `:248-277` | `lss_render_question_meta_table`, `lss_render_item_table` (local `seen` recorder at `:46`) | records what the cards emitters receive |
| `test-render_documentation.R:246-265` | `.render_documentation_docx`, `.docx_to_pdf` | the `.pdf` route |
| `test-render_audit.R:66-83` | `.render_audit_docx`, `.docx_to_pdf` | the `.pdf` route of the audit |
| `test-render_questionnaire.R:258-284` | `gdtools::strings_sizes` | width estimate without gdtools |
| `test-table_field_width.R:38-58` | `lss_q_text_width` | measure of a label |

Mocks of `.docx_to_pdf` alone (the LibreOffice step, not a document
builder): `test-render_questionnaire.R:1422`, `test-proofing_form_audit.R:136`,
`test-coverage-boost.R:27` (`lss_find_soffice`).

## Tests that compare the cards and the table layouts

The comparison always renders the same survey twice through
`render_documentation()` (`template = "cards"` and `"table"`) and reads both
files with xml2 through `helper-parity.R`. Three ways:

1. Against an expectation drawn from the model. `test-parity.R:118-138`
   renders the demo survey and `parity_lss()` in both layouts; for each
   layout `parity_missing(parity_expected(lss), doc)` must be empty (every
   text of the survey, per language, found in the questionnaire section or the
   consent block), and `parity_index_variables()` must give the same sorted
   variables in both. `test-parity.R:171-190` checks that
   `parity_marked()` finds the same hidden and encrypted questions in the
   bands of the cards and in the language cells of the table.
   `test-parity.R:11-116` tests the expectation itself (P).
2. Card against row. A block reads the card of a variable with
   `parity_card_rows()` and its rows in the table with `parity_table_grid()`
   and `parity_grid_block()`, and asserts the same content in each (9 blocks:
   `test-attr_rows.R:863`, `test-builtin_labels.R:155`, `test-ranking.R:410`,
   `:440`, `:457`, `:507`, `:622`, `:657`, `test-response_columns.R:428`).
3. Same check per layout. A loop over `c("cards", "table")` renders each and
   applies one assertion on the texts, cells or run properties (34 blocks
   through the parity helpers, 12 through local `unzip+xml2` readers, 8
   through `docx_summary`).

All 65 blocks that render both layouts:

- test-attr_rows.R:863-960 (O, card rows vs table grid): both layouts print the rules row and the message rows
- test-attr_rows.R:962-998 (O, parity reader, same check per layout): both layouts print the rules in the chrome language
- test-audit_section.R:33-47 (O, parity reader, same check per layout): the audit section has one row per finding, the same in both layouts
- test-builtin_labels.R:155-164 (O, card rows vs table grid): a rendered document prints the built-in labels in each column
- test-consent.R:119-157 (O, parity reader, same check per layout): the setting at 1 or 2 without any text prints the box and the marker, both layouts
- test-coverage-boost3.R:226-254 (O, docx_summary text, per layout): a group description and answer-order note render in both templates
- test-coverage-full.R:258-270 (O, render only (no read)): rendering the audit-demo survey surfaces inline audit markers
- test-default_values.R:661-686 (O, parity reader, same check per layout): the label and the sentence follow the chrome language in both layouts
- test-group_description.R:65-90 (O, docx_summary text, per layout): with show_groups = FALSE, cards follow the flag and the table drops it
- test-group_names.R:276-302 (O, unzip + xml2, per layout): an entry of the table of contents reads like the heading it points to
- test-group_names.R:304-324 (O, unzip + xml2, per layout): a number typed in front of a group name is printed whole in the three places
- test-item_numbers.R:651-674 (O, unzip + xml2, per layout): the No column widens for the widest label, in both templates
- test-item_numbers.R:676-687 (O, unzip + xml2, per layout): the demo survey keeps the minimum No widths
- test-order.R:465-490 (O, parity reader, same check per layout): a group in a shared randomization group gets a line where its condition goes
- test-order.R:492-524 (O, parity reader, same check per layout): the sentences of the order follow the chrome language in both layouts
- test-page-width.R:12-38 (O, unzip + xml2, per layout): page_format = 'auto' is template-aware (cards portrait, table landscape)
- test-page-width.R:40-60 (O, render only (no read)): landscape cards widen every panel without overflowing
- test-parity.R:118-138 (O, parity reader, same check per layout): the cards and the table print the same texts and variables
- test-parity.R:171-190 (O, parity reader, same check per layout): the cards and the table mark the same questions
- test-ranking.R:171-203 (O, parity reader, same check per layout): the three forms of a ranking give the same documents
- test-ranking.R:410-438 (O, card rows vs table grid): each condition of a ranking prints at its own place
- test-ranking.R:440-455 (O, card rows vs table grid): items stored as answer options have no condition to print
- test-ranking.R:457-471 (O, card rows vs table grid): the condition of an item in the French chrome
- test-ranking.R:473-485 (O, parity reader, same check per layout): a condition on a rank reads the same for both forms of the file
- test-ranking.R:507-538 (O, card rows vs table grid): both layouts, the index and the numbers follow max_subquestions
- test-ranking.R:570-584 (O, parity reader, same check per layout): the rank columns are named Q[i] and Q_i
- test-ranking.R:622-655 (O, card rows vs table grid): the order note of a ranking reads subquestion_order only
- test-ranking.R:657-673 (O, card rows vs table grid): the demo ranking keeps its alphabetical order in both layouts
- test-render-types.R:8-34 (O, docx_summary text, per layout): demo_survey renders both templates across its question types
- test-render-types.R:66-87 (O, docx_summary text, per layout): a non-default answer / option order is noted, normal is silent
- test-render-types.R:112-133 (O, docx_summary text, per layout): the documentation of a written file reads as an export's
- test-render_documentation.R:306-384 (O, unzip + xml2, per layout): the formula of a computed question: a row of the card and of the table
- test-render_documentation.R:623-645 (O, parity reader, same check per layout): show_language_header = TRUE or FALSE forces the row
- test-render_proofing.R:294-314 (O, unzip + xml2, per layout): a default value across the language columns takes the first
- test-render_proofing.R:333-356 (O, unzip + xml2, per layout): w:noProof and w:lang take their place in the run properties
- test-render_snapshot.R:62-67 (O, docx_summary text, per layout): table template uses the abbreviated 'Mand.' header in English
- test-render_snapshot.R:166-190 (O, docx_summary text, per layout): the table template renders multiple choice as a parent row plus full-name option rows
- test-response_columns.R:331-371 (O, parity reader, same check per layout): both layouts and both indexes print the names of the export
- test-response_columns.R:373-386 (O, parity reader, same check per layout): the underscore style joins the same parts with an underscore
- test-response_columns.R:428-453 (O, card rows vs table grid): the filecount card and row of idscan, cell by cell
- test-survey_notes.R:128-174 (O, parity reader, same check per layout): a soft mandatory question prints the soft word and its note, five chrome languages, both layouts
- test-survey_notes.R:176-191 (O, parity reader, same check per layout): without a soft mandatory question, Yes and No and no note
- test-survey_notes.R:215-245 (O, parity reader, same check per layout): shownoanswer = Y prints the No answer note under the heading, once, both layouts
- test-survey_notes.R:247-267 (O, parity reader, same check per layout): shownoanswer N, I or absent prints no note
- test-survey_notes.R:269-289 (O, parity reader, same check per layout): both notes: No answer first, then the soft mandatory note, both layouts
- test-survey_notes.R:306-340 (O, parity reader, same check per layout): the consent block prints the error message in each language, both layouts
- test-survey_notes.R:342-364 (O, parity reader, same check per layout): an error message in both languages; none when no language has one
- test-table_attributes.R:204-245 (O, parity reader, same check per layout): both layouts print a formula with a comparison as written
- test-table_formatting.R:110-122 (O, parity reader, same check per layout): the stem keeps its formatting in both layouts
- test-table_formatting.R:124-136 (O, parity reader, same check per layout): an answer label keeps its formatting in both layouts
- test-table_formatting.R:138-158 (O, parity reader, same check per layout): the subquestion keeps its formatting, upright inside the italic of the table
- test-table_formatting.R:160-182 (O, parity reader, same check per layout): the help keeps its formatting, its italic upright in both layouts
- test-table_formatting.R:184-199 (O, parity reader, same check per layout): an attribute keeps its formatting in both layouts
- test-table_formatting.R:201-220 (O, parity reader, same check per layout): a validation message and a time limit message keep their formatting in both layouts
- test-table_formatting.R:222-245 (O, parity reader, same check per layout): the description of a group keeps its formatting in both layouts
- test-table_formatting.R:247-259 (O, parity reader, same check per layout): the prompt of an Other field keeps its formatting in both layouts
- test-table_formatting.R:261-278 (O, parity reader, same check per layout): an option and the row of its comment variable keep the formatting
- test-table_formatting.R:280-300 (O, parity reader, same check per layout): a formula is printed as written, never read as HTML
- test-table_formatting.R:302-316 (O, parity reader, same check per layout): the message of the consent box keeps its formatting in both layouts
- test-table_formatting.R:352-388 (O, parity reader, same check per layout): an ordered list prints its numbers in both layouts
- test-toc.R:77-106 (O, unzip + xml2, per layout): the TOC gives the question numbers after each group, out of the link
- test-toc.R:108-134 (O, unzip + xml2, per layout): every internal link points to one bookmark, in every layout
- test-toc.R:168-183 (O, unzip + xml2, per layout): show_groups = FALSE lists no group in the table of contents
- test-toc.R:273-322 (O, unzip + xml2, per layout): toc_page_numbers ends every entry with its page number
- test-variable-names.R:24-54 (O, docx_summary text, per layout): brackets (default) reproduce the CSV/Excel column names

## Snapshots

Two snapshot files under `tests/testthat/_snaps/`:

- `write_form_docx.md`: one entry, "the key column of a Question block is
  stable", from `expect_snapshot(cat(form_keys(cells, ti), sep = "\n"))` at
  `test-write_form_docx.R:619`. `cells` comes from `form_cells()`, that is
  `officer::docx_summary(officer::read_docx(path))` on a form written by
  `lss_template_docx()` or `write_form_docx()`. The snapshot holds plain key
  texts: it survives a change of writer if the new reader gives the same texts.
- `write_lss.md`: two entries (`print.lss_spec()` output, the unknown-kind
  error), from `test-write_lss.R:1007` and `:1011`. No document.

No rendered documentation or questionnaire has a snapshot.

## What the tests ask of a document

Collected from the XPath queries, the `docx_summary()` columns used and the
helpers. A replacement for officer's reading functions has to answer these
questions from a saved `.docx` (most O tests already do it with xml2).

Body text and order:
- the text of every body paragraph, in document order, runs joined, a line
  break as `"\n"` (`parity_node_text()`, `helper-parity.R:12`; the `text`
  column of `docx_summary()`, used about 185 times as `$text`);
- the kind of each body element, paragraph or table cell
  (`content_type`, 10 uses), and its position (`doc_index`, 3 uses);
- the style name and heading level of a paragraph (`style_name` 1 use,
  `level` 3 uses), and `w:pStyle`, `w:outlineLvl`
  (`test-outline_levels.R:24-50`, `:111-133`).

Tables:
- every top-level table as rows of cell texts, a merged cell repeated over
  its span (`parity_table_rows()`, `parity_read_docx()$tables`);
- the table, row and cell index of each cell paragraph (`table_index` 22,
  `row_id` 9, `cell_id` 15 uses), header rows (`is_header` 6 uses,
  `w:tblHeader`), horizontal spans (`w:gridSpan`, 11 uses, `ta_span()`),
  vertical merges (`w:vMerge`, `test-write_form_docx.R:389-390`);
- the column widths of the grid (`w:tblGrid/w:gridCol/@w:w`:
  `test-column_widths.R:26`, `:42`, `test-item_numbers.R:642`,
  `test-ranking.R:557`, `test-table_field_width.R:23-27`);
- cell shading (`w:tcPr/w:shd/@w:fill`, `test-card_keep.R:87-90`) and the
  table caption and description (`w:tblCaption`, `w:tblDescription`:
  `test-card_keep.R:191`, `test-table_keep.R:159`,
  `test-render_proofing.R:94`, `test-proofing_form_audit.R:67`).

Runs:
- bold, italic, underline, superscript and subscript of each run of a cell or
  paragraph (`tf_expect()` in `test-table_formatting.R`, `ta_run()` in
  `helper-table-rows.R:76`), colour (`w:color`), font (`w:rFonts/@w:ascii`),
  size (`w:sz`);
- the language and proofing marks of a run (`w:lang`, `w:noProof`:
  `test-render_proofing.R:81-94`, `:237-350`, `test-proofing_form_audit.R:39-67`,
  `test-render_questionnaire.R:150-165`).

Pagination and layout:
- keep-with-next on paragraphs and cant-split on rows (`w:keepNext`,
  `w:cantSplit`: `test-card_keep.R`, `test-table_keep.R:78-238`);
- tabs and tab leaders (`w:tab`, `w:leader`, `test-toc.R`);
- page size, orientation and margins of the section (`w:sectPr`, `w:pgSz`,
  `w:pgMar`: `test-page-width.R:20-37`);
- list numbering properties (`w:numPr`), only in raw fragments given to the
  form reader (`test-read_form_docx.R:447-457`).

Links and fields:
- bookmarks by name (`w:bookmarkStart/@w:name`), used to cut the
  questionnaire section (`parity_read_docx()` with `lss_section_bookmark()`),
  and internal links to them (`w:hyperlink/@w:anchor`): `test-toc.R:91-287`,
  `test-conditions.R:327`, `test-group_names.R:51-111`;
- field codes (`w:instrText`, PAGEREF, PAGE, NUMPAGES) and the update flag in
  `word/settings.xml` (`test-toc.R:317-351`).

Other parts:
- the default language in `word/styles.xml` (`w:docDefaults`,
  `test-render_proofing.R:24`, `test-proofing_form_audit.R:12-14`);
- `word/settings.xml` (`test-render_questionnaire.R:138`);
- the custom document properties of the form, `lssdoc-template-version` and
  `lssdoc-chrome-lang` (`officer::doc_properties()` at
  `test-write_form_docx.R:409`, `docProps/custom.xml` at `:419`).

The parity helpers already cover the body text, the tables, spans,
bookmarks and the raw XML for run properties, with xml2 only. The 87
`docx_summary()` blocks need a reader that returns the same columns
(`content_type`, `text`, `table_index`, `row_id`, `cell_id`, `col_span`,
`row_span`, `is_header`, `doc_index`, `style_name`, `level`), or a rewrite
onto `parity_read_docx()`.

Writing documents in tests: the 38 fixtures of `test-read_form_docx.R`
write a form with officer and the internal `form_add_block()`
(`form_fixture()`, `:19-42`), set its custom properties with
`officer::set_doc_properties()`, and two build a table with a merged cell or
a deleted header with flextable (`:404`, `:423`). Without officer these need
a way to write a form from blocks and rows (the new form writer, or raw XML).
`test-outline_levels.R:92` builds paragraphs with `officer::fpar()`,
`ftext()`, `body_add_fpar()` and section breaks to test the outline levels
of headings.

## Surprises and points to note

- `test-read_form_docx.R` depends on officer only to make its input
  (38 blocks), not to read: the reader under test is xml2 already. The file
  header says so (`:8-10`).
- `ta_chunks()` (`helper-table-rows.R:92`) reads the internal chunk table of a
  flextable paragraph (`p[[1]]$txt`, `$italic`, `$color`); with
  `lss_compose_chunks()` and `lss_table_question_paragraph()` called directly
  (`test-table_formatting.R:79`, `:332`, `test-table_attributes.R:361`, `:436`),
  these blocks test the flextable form of the text, not the file.
- The questionnaire plan holds officer runs: `plan_text()`
  (`test-render_questionnaire.R:580`) reads `r$value` and
  `inherits(r, "run_tab")` from the paragraphs returned by `lss_q_body()`,
  `lss_q_question()`, `lss_q_points_para()`. 10 I blocks in that file. The
  S3 methods `officer::to_wml()` for `lssdoc_lang_run` and `lssdoc_dot_tab`
  (NAMESPACE) are tested at `:536`.
- Some P blocks already test xml2 post-processing of WordprocessingML that
  is not officer: `lss_q_ppr_add()` and `lss_q_finish_paragraphs()` at
  `test-render_questionnaire.R:553`, `lss_row_lines()` at
  `test-table_keep.R:162`, and the form reader's refusals built from raw
  `w:` fragments in `test-read_form_docx.R` (`:345`, `:365`, `:443`, `:468`,
  `:1008`, `:1589`, `:1767`, `:1778`).
- Widths: 14 blocks call the internal width measures (`lss_q_text_width()`
  and the functions built on it), most to compute the width a rendered
  column must have; 13 more build a questionnaire context with
  `lss_q_context()`, whose run properties are `officer::fp_text()` objects
  (P when they only read texts from it). 3 blocks use
  `gdtools::font_family_exists()` as a guard. `gdtools::strings_sizes` is
  mocked once. Whether gdtools stays decides whether these change.
- 44 O blocks only render and check that the call succeeds or fails with a
  class (most in the `test-coverage-*.R` files and `test-render_coverage.R`).
  They keep working as long as the exported signatures stay.
- 424 blocks carry `skip_if_not_installed("officer")` or `("flextable")`.
  Once both leave Suggests these guards skip nothing, and the renders they
  protect always run unless the block also calls `skip_on_cran()`.
- `form_cells()` (`test-write_form_docx.R:12-20`) checks the column names of
  `docx_summary()` because officer added `para_id` between 0.7.6 and 0.7.7.
- The cards emitters are mocked to record their arguments
  (`test-comment_variables.R:212`, `test-response_columns.R:46`, `:187`,
  `:248`): these tests pin the internal call signature of
  `lss_render_question_meta_table()` and `lss_render_item_table()`.
- The `test-coverage-*.R` files (13 files, 144 blocks) hold a third of the
  I blocks (38 of 112), written against single branches of the builders and
  sometimes named after a line of the source ("render_item 880",
  `test-coverage-full4.R:450`).

## Per-file inventory

Files that touch rendering or the form, in alphabetical order. Consecutive
P blocks without notes are merged into one row.

### test-array_filter.R

10 test_that blocks: O 5, I 0, K 0, P 5.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 124-290 | P | - | 4 blocks | lss_array_filter_sources() reads the codes as the file holds them ... the chrome strings of the array filters, in five languages |
| 292-308 | P | - | skip:flextable | lss_table_filter_row_lines() reads the array filter of a row |
| 312-350 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: the Filter cell of each kind of item prints the array filter |
| 354-394 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | table: the Filter cell of each kind of row prints the array filter |
| 398-414 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | show_raw_filter = TRUE prints an array filter line once |
| 416-451 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | both layouts print the label and the two sentences in five languages |
| 464-515 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | questionnaire: the hint above the rows or the options, with the codes |

### test-as_lss_spec.R

90 test_that blocks: O 4, I 0, K 0, P 86.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 44-1043 | P | - | 41 blocks | a monolingual specification survives write -> read -> convert ... a box or a code the question does not have is refused by name |
| 1047-1061 | O | none | exported: write_form_docx; skip:officer+flextable | write_form_docx() renders a parsed survey non-strictly |
| 1063-1070 | O | none | exported: write_form_docx; skip:officer+flextable | write_form_docx() on a parsed survey is strict by default |
| 1072-1081 | O | none | exported: write_form_docx; skip:officer+flextable | a clean survey renders as a form without any refusal |
| 1091-1335 | P | - | 15 blocks | the cell readers give a default rather than an error ... 'default' on a single choice converts to no position |
| 1337-1350 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | 'default' goes through the Word form, still written as none |
| 1352-1732 | P | - | 30 blocks | 'default' on a multiple choice is still refused ... an equation without a text converts when its attribute is set |

### test-attr_rows.R

21 test_that blocks: O 3, I 0, K 0, P 18.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 328-348 | P | - |  | the labels and the sentences of the attributes, in the five packs |
| 350-372 | P | - | calls: gdtools::font_family_exists; measure:lss_q_text_width | the labels of the label column fit a word of the column |
| 376-736 | P | - | 16 blocks | a family gives its attributes in the order of the family ... the model keeps preg, a field of the question |
| 740-775 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer | render_questionnaire() prints the validation message with its condition ... |
| 863-960 | O | parity | skip:officer+flextable; both-layouts | both layouts print the rules row and the message rows |
| 962-998 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | both layouts print the rules in the chrome language |

### test-audit-fixture.R

3 test_that blocks: O 1, I 0, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 7-42 | P | - | 2 blocks | audit_demo.lss triggers every audit detector ... a dual-scale array does not raise a false array-scale warning |
| 44-59 | O | none | exported: render_audit, render_documentation; skip:officer+flextable | audit_demo.lss parses and renders in both modes without error |

### test-audit_section.R

2 test_that blocks: O 2, I 0, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 33-47 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | the audit section has one row per finding, the same in both layouts |
| 49-73 | O | parity | exported: render_documentation; skip:officer+flextable | the heading of a card prints its number and variable, no audit note |

### test-builtin_labels.R

9 test_that blocks: O 1, I 0, K 0, P 8.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 17-119 | P | - | 8 blocks | lss_builtin_lang keeps the primary subtag of a supported language ... lss_other_prompt prefers the replacement text of the survey |
| 155-164 | O | parity | skip:officer+flextable; both-layouts | a rendered document prints the built-in labels in each column |

### test-card_keep.R

5 test_that blocks: O 5, I 0, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 46-69 | O | parity | skip:officer+flextable | cards: the bar of a card is kept with the first row of its table |
| 71-106 | O | parity | skip:officer+flextable | cards: a section row of an item table is kept with the next row |
| 108-123 | O | parity | skip:officer+flextable | cards: a group heading is kept with the bar of its first card |
| 137-160 | O | parity | skip:officer+flextable | cards: what a group prints before its first card is kept with it |
| 162-192 | O | parity | skip:officer+flextable | cards: a short row is kept on one page, a long one is not |

### test-chrome_strings.R

16 test_that blocks: O 2, I 0, K 0, P 14.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 1-168 | P | - | 4 blocks | lss_chrome_strings returns a localized string set for every supported la... ... lss_localized_type_label uses the chrome strings |
| 170-196 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | the rendered document contains chrome strings in the requested language |
| 198-213 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | chrome_lang = 'en' forces English chrome even with FR/DE content |
| 215-345 | P | - | 10 blocks | the form block titles are distinct within each chrome language ... the label of the formula of a computed question in five languages |

### test-column_widths.R

10 test_that blocks: O 8, I 0, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 79-91 | P | - |  | lss_grow_columns() serves the columns in order, within the cap |
| 95-103 | O | parity | exported: render_documentation; skip:officer+flextable | table: the Variable column keeps 1.30 in when every name fits |
| 105-125 | O | parity | exported: render_documentation; measure:lss_filter_label_width; skip:officer+flextable | table: the Variable column grows for a long name |
| 127-153 | O | parity | calls: gdtools::font_family_exists; exported: render_documentation; skip:officer+flextable | table: the Variable column stops at the cap |
| 157-174 | O | parity | exported: render_documentation; measure:lss_filter_label_width; skip:officer+flextable | table: the Filter column grows for a long word of a condition |
| 176-205 | O | parity | calls: gdtools::font_family_exists; exported: render_documentation; skip:officer+flextable | table: the Filter column takes what the Variable column leaves |
| 209-227 | O | parity | calls: gdtools::font_family_exists; exported: render_documentation; skip:officer+flextable | cards: the Label column keeps 1.0 in at the default theme |
| 229-246 | O | parity | exported: render_documentation; measure:lss_filter_label_width; skip:officer+flextable | cards: one wider Label column for a larger base_size |
| 248-268 | O | parity | exported: render_documentation; measure:lss_filter_label_width; skip:officer+flextable | cards: the Label column grows for a long code, up to the cap |
| 270-312 | P | - | measure:lss_cards_label_width+lss_filter_label_width | cards: lss_cards_label_width() counts labels, names and codes |

### test-comment_variables.R

11 test_that blocks: O 2, I 1, K 1, P 7.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 37-109 | P | - | 3 blocks | lss_comment_variable() names the comment variables in both styles ... cards: the Value row of a type P gives the pattern of the names |
| 111-138 | I | read_docx | builders: lss_render_multiple_choice; calls: officer::read_docx; skip:officer+flextable | cards: the index lists the comment variables at the question's number |
| 142-210 | P | - | 4 blocks | table rows: a comment row after each option of a type P ... table rows: the names of the comment variables in the underscore style |
| 212-244 | K | read_docx | builders: lss_render_question_meta_table, lss_render_item_table, lss_render_comment_item; calls: officer::read_docx; mocks: lss_render_question_meta_table, lss_render_item_table; skip:officer | table rows: a comment row is never mandatory |
| 256-284 | O | parity | skip:officer+flextable | table: the comment rows of socialmedia, cell by cell |
| 286-312 | O | parity | skip:officer+flextable | cards: the card and the index of socialmedia |

### test-conditions.R

15 test_that blocks: O 8, I 1, K 0, P 6.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 121-205 | P | - | 5 blocks | the model carries the condition of a group to its questions ... the new chrome keys exist in five languages |
| 209-248 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: the Filter cell carries the group and subquestion lines |
| 250-268 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: show_raw_filter adds the raw form under each line |
| 270-279 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: show_groups = FALSE keeps the group line and drops the paragraph |
| 283-335 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | table: the group_filter row, the Filter cells and the bookmarks |
| 337-358 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | table: raw forms, and show_groups = FALSE |
| 404-425 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | two languages: a condition prints once, across the language columns |
| 429-447 | P | - | measure:lss_filter_label_width | lss_filter_label_width() needs the widest part of a label |
| 449-476 | I | none | builders: lss_table_filter_paragraph; calls: officer::fp_text; skip:flextable | lss_table_filter_row_lines() is the rule of the Filter cell |
| 489-524 | O | unzip+xml2 | exported: render_documentation; measure:lss_q_text_width+lss_filter_label_width; skip:officer+flextable | table: the Filter column widens for its labels and its words |
| 528-580 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | questionnaire: the group paragraph and the filters of subquestions |

### test-consent.R

17 test_that blocks: O 11, I 3, K 0, P 3.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 3-19 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_consent renders the policy notice and consent checkbox |
| 21-43 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_consent = FALSE omits the consent block |
| 93-117 | P | - | 2 blocks | consent_default_label in the five chrome languages ... lss_consent_present() follows showsurveypolicynotice |
| 119-157 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | the setting at 1 or 2 without any text prints the box and the marker, bo... |
| 159-175 | O | parity | exported: render_documentation; skip:officer+flextable | a label in one language of two: the other has the marker |
| 177-186 | O | parity | exported: render_documentation; skip:officer+flextable | the setting at 0 prints no block, whatever the texts |
| 188-200 | O | parity | exported: render_documentation; skip:officer+flextable | without the column the box is printed as before |
| 225-244 | I | docx_summary | builders: lss_render_consent; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | a language without a message of its own reads the marker |
| 246-259 | I | docx_summary | builders: lss_render_consent; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | only a text PHP reads as empty takes LimeSurvey's sentence |
| 320-339 | P | - |  | lss_consent_replaced() reads a text as PHP's empty() does |
| 341-365 | I | none | builders: lss_q_plan_body; measure:lss_q_context; skip:officer | the questionnaire plans the box alone for a blank label |
| 367-379 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the questionnaire prints the label of its language after the box |
| 381-407 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the questionnaire names LimeSurvey's sentence for a missing label |
| 409-429 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | a box without any text gets its section in the questionnaire |
| 431-450 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the questionnaire keeps its box without the setting, none at 0 |
| 452-464 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the mention of the questionnaire comes in the chrome language |

### test-coverage-boost.R

8 test_that blocks: O 1, I 0, K 0, P 7.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 9-75 | P | - | 7 blocks | .docx_to_pdf rejects a missing .docx and a bad pdf path ... print.lss_audit lists findings and respects the n cap |
| 79-115 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | a render with authors, description, admin/privacy and item headings succ... |

### test-coverage-boost2.R

4 test_that blocks: O 1, I 1, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 25-45 | P | - | 2 blocks | print.lss_audit reports a clean survey ... print.lss_audit caps the list and summarizes the remainder |
| 49-56 | O | none | exported: render_documentation | render_documentation rejects an output path that is neither .docx nor .pdf |
| 60-64 | I | none | builders: lss_split_text_urls; calls: officer::fp_text; skip:officer | lss_split_text_urls returns no chunks for an empty fragment |

### test-coverage-boost3.R

15 test_that blocks: O 1, I 0, K 0, P 14.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 19-222 | P | - | 13 blocks | lss_value_implicit_row maps every response-bearing type and skips display ... lss_exclusive_codes and lss_exclusive_row target only the named subquestion |
| 226-254 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable; both-layouts | a group description and answer-order note render in both templates |
| 258-264 | P | - |  | .docx_to_pdf validates inputs and reports a missing converter |

### test-coverage-boost4.R

5 test_that blocks: O 0, I 3, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 12-37 | P | - | 2 blocks | lss_table_value_codes collapses sequential codes and lists the rest ... lss_other_prompt resolves the customized prompt or falls back |
| 39-64 | I | none | builders: lss_table_value_paragraph; calls: officer::fp_text; skip:flextable | lss_table_value_paragraph covers every value-domain branch |
| 66-77 | I | none | builders: lss_table_filter_paragraph; calls: officer::fp_text; skip:flextable | lss_table_filter_paragraph shows the humanized form and optional raw |
| 79-99 | I | none | builders: lss_table_question_paragraph; skip:flextable | lss_table_question_paragraph stacks stem, subq+facet, help and the empty... |

### test-coverage-boost5.R

4 test_that blocks: O 3, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 5-32 | P | - |  | lss_section parses fields, empty rows and missing cells |
| 34-46 | O | none | exported: render_documentation | render_documentation validates base_size bounds |
| 48-67 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit threads font, colors, authors and description overrides |
| 69-82 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | the table template surfaces the raw filter line when asked |

### test-coverage-boost6.R

7 test_that blocks: O 0, I 3, K 0, P 4.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 5-13 | P | - |  | print.lss summarizes the structure |
| 15-31 | I | none | builders: .render_documentation_docx | .render_documentation_docx validates lss and output |
| 33-42 | I | none | builders: .render_audit_docx | .render_audit_docx validates lss and output |
| 44-60 | P | - | 2 blocks | lss_inject_update_fields is a no-op on a missing file ... lss_header_titles falls back when the survey has no language settings |
| 62-69 | I | none | builders: lss_build_header; skip:officer | lss_build_header skips blank titles and returns NULL when all are blank |
| 71-76 | P | - |  | lss_content_width_in returns a positive width for each page format |

### test-coverage-branches.R

19 test_that blocks: O 0, I 3, K 0, P 16.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 29-209 | P | - | 14 blocks | conv_structural names a subquestion by its code and a quota setting by i... ... print.lss counts zero for the tables a survey does not carry |
| 213-227 | I | docx_summary | builders: lss_render_cover; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | the cover shows zero counts and the empty marker for a bare survey |
| 231-251 | I | docx_summary | builders: lss_render_quotas; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | the quota table spells out an inactive quota and every action |
| 253-276 | I | docx_summary | builders: lss_render_consent; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | a language without a label row: the box and the marker, or an empty cell |
| 280-290 | P | - | 2 blocks | loc_strict returns the first element of an unnamed list ... add_section writes an empty cell for a field a row lacks |

### test-coverage-full.R

26 test_that blocks: O 2, I 8, K 0, P 16.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 14-29 | P | - | 2 blocks | read_lss strips a UTF-8 BOM and still parses ... read_lss strips a UTF-16 BOM then rejects non-XML content |
| 33-38 | I | read_docx | builders: lss_render_item_table; calls: officer::read_docx; skip:officer | lss_render_item_table returns the doc unchanged for empty rows |
| 40-62 | P | - | 3 blocks | lss_question_attr_value returns NULL when all values are blank ... lss_apply_order_note appends to an existing descriptor header |
| 64-72 | I | read_docx | builders: lss_render_lang_block; calls: officer::read_docx; skip:flextable+officer | lss_render_lang_block renders with a visible header row |
| 74-84 | P | - |  | lss_attr_rows uses the empty-language fallback value |
| 88-96 | I | none | builders: lss_table_polish; calls: flextable::flextable; skip:flextable | lss_table_polish styles the meta-header and the code column |
| 98-106 | I | read_docx | builders: lss_render_question_meta_table; calls: officer::read_docx; skip:flextable+officer | lss_render_question_meta_table humanizes a non-trivial filter |
| 110-115 | I | none | builders: lss_compose; skip:flextable | lss_compose handles ordered/nested lists and explicit line breaks |
| 119-160 | P | - | 6 blocks | lss_localized_type_label falls back to q$type_label for unknown types ... lss_build_l10n_index returns an empty env when columns are missing |
| 164-167 | I | none | builders: lss_render_section_props; skip:officer | lss_render_section_props resolves auto to portrait |
| 169-200 | P | - | 3 blocks | lss_header_titles reads titles from the survey language settings ... lss_other_prompt falls back through language then empty then default |
| 202-211 | I | none | builders: lss_table_question_paragraph; skip:flextable | lss_table_question_paragraph composes subq with a facet and help |
| 215-222 | P | - |  | lss_consent_present is FALSE without policy settings |
| 224-232 | I | read_docx | builders: lss_render_localized_block; calls: officer::read_docx; skip:officer | lss_render_localized_block no-ops without language settings |
| 236-256 | O | none | exported: render_documentation; skip:officer+flextable | a render with every option enabled exercises the optional paths |
| 258-270 | O | none | exported: render_documentation; skip:officer+flextable; both-layouts | rendering the audit-demo survey surfaces inline audit markers |

### test-coverage-full2.R

10 test_that blocks: O 3, I 1, K 0, P 6.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 14-22 | I | read_docx | builders: lss_render_question_meta_table; calls: officer::read_docx; skip:flextable+officer | lss_render_question_meta_table shows the 'All' filter for a trivial rele... |
| 24-62 | P | - | 6 blocks | lss_normalize_authors rejects a character vector containing NA ... whitespace audit ignores an empty code without error |
| 66-86 | O | none | exported: render_documentation; skip:officer+flextable | a multiple-choice question with a real exclude_all_others renders its ex... |
| 90-105 | O | none | exported: render_documentation; skip:officer+flextable | the cover renders optional survey metadata and privacy settings |
| 109-125 | O | none | exported: render_documentation; skip:officer+flextable | a quota with a localized name and message renders its rows |

### test-coverage-full3.R

3 test_that blocks: O 2, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 7-18 | P | - |  | read_lss reports malformed XML that starts with a tag |
| 20-67 | O | none | exported: render_documentation; skip:officer+flextable | cover page renders admin and privacy settings when requested |
| 69-98 | O | none | exported: render_documentation; skip:officer+flextable | table template renders the full demo across four languages |

### test-coverage-full4.R

29 test_that blocks: O 2, I 15, K 0, P 12.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 8-44 | P | - | 2 blocks | lss_trim_runs returns early when every run is a pure empty non-linebreak ... lss_filter_chrome resolves present tokens and falls back on empty or mis... |
| 47-83 | O | none | exported: render_documentation; skip:officer+flextable | cover fallback branches fire for empty titles and null-valued metadata |
| 85-110 | O | none | exported: render_documentation; skip:officer+flextable | cover admin block returns empty for an NA language-settings value |
| 113-132 | I | read_docx | builders: lss_render_quotas; calls: officer::read_docx; skip:officer+flextable | lss_render_quotas falls back to the qid and marks a memberless quota |
| 134-150 | I | read_docx | builders: lss_render_quotas; calls: officer::read_docx; skip:officer+flextable | lss_render_quotas handles missing answer and quota language settings |
| 152-167 | I | read_docx | builders: lss_render_quotas; calls: officer::read_docx; skip:officer+flextable | lss_render_quotas uses a localized quota name for a displayed language |
| 169-177 | P | - |  | lss_consent_present is FALSE when the policy notice is turned off |
| 179-196 | I | read_docx | builders: lss_render_consent; calls: officer::read_docx; skip:officer+flextable | lss_render_consent handles an absent notice column and an empty label |
| 217-248 | I | read_docx | builders: lss_render_ranking_item; calls: officer::read_docx; skip:officer+flextable | ranking item shows its heading and a Help row (render_item 292, 327-331) |
| 250-282 | I | read_docx | builders: lss_render_multiple_choice; calls: officer::read_docx; skip:officer+flextable | multiple-choice item shows its heading (render_item 401) |
| 284-313 | I | read_docx | builders: lss_render_subq_item; calls: officer::read_docx; skip:officer+flextable | subquestion item shows its heading (render_item 680) |
| 315-349 | I | read_docx | builders: lss_render_subq_item; calls: officer::read_docx; skip:officer+flextable | subquestion facet falls back to the facet alone when the row label is em... |
| 351-382 | I | read_docx | builders: lss_render_subq_item; calls: officer::read_docx; skip:officer+flextable | subquestion item emits the exclusive row when the parent names it (rende... |
| 384-416 | I | read_docx | builders: lss_render_compound_question; calls: officer::read_docx; skip:officer+flextable | compound array with an NA subquestion scale_id hits the '0' fallback (re... |
| 418-431 | I | read_docx | builders: lss_render_other_item; calls: officer::read_docx; skip:officer+flextable | Other item prompt falls back to the default prompt when no other_replace... |
| 433-448 | I | read_docx | builders: lss_render_other_item; calls: officer::read_docx; skip:officer+flextable | Other item prompt uses a per-language value then the generic fallback (r... |
| 450-482 | P | - | 3 blocks | lss_dualscale_header returns NULL when the header attribute is absent (r... ... lss_attr_rows blank fallback and all-empty skip (render_item 1481, 1483) |
| 502-512 | I | read_docx | builders: lss_render_table_template; calls: officer::read_docx; skip:officer | lss_render_table_template returns the doc unchanged for empty rows |
| 522-539 | I | read_docx | builders: lss_render_table_template; calls: officer::read_docx; skip:officer+flextable | lss_render_table_template renders scale-header, empty-name, empty-label ... |
| 543-677 | P | - | 5 blocks | lss_table_text_row returns NULL when the survey has no language settings ... emit_multiple_choice emits an exclusive-option note row |
| 684-708 | I | none | builders: lss_table_question_paragraph; skip:officer+flextable | lss_table_question_paragraph handles a facet-only subq and an empty subq... |
| 712-716 | P | - |  | %//_% returns the fallback for NULL / empty and the value otherwise |

### test-coverage-table-template.R

9 test_that blocks: O 0, I 3, K 0, P 6.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 17-27 | I | read_docx | builders: lss_render_table_template; calls: officer::read_docx; skip:officer | lss_render_table_template returns the doc unchanged for empty rows |
| 37-54 | I | read_docx | builders: lss_render_table_template; calls: officer::read_docx; skip:officer+flextable | lss_render_table_template renders scale-header, empty-name, empty-label ... |
| 58-192 | P | - | 5 blocks | lss_table_text_row returns NULL when the survey has no language settings ... emit_multiple_choice emits an exclusive-option note row |
| 199-223 | I | none | builders: lss_table_question_paragraph; skip:officer+flextable | lss_table_question_paragraph handles a facet-only subq and an empty subq... |
| 227-231 | P | - |  | %//_% returns the fallback for NULL / empty and the value otherwise |

### test-coverage-utils.R

5 test_that blocks: O 1, I 1, K 0, P 3.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 4-29 | P | - | 3 blocks | lss_truncate_title handles empty, short and over-budget text ... lss_language_label maps known codes and passes unknown ones through |
| 31-41 | I | none | builders: lss_compose, lss_compose_plain; skip:flextable | lss_compose renders lists, super/subscript and an empty placeholder |
| 43-56 | O | none | exported: render_documentation; skip:officer+flextable | render_documentation produces a real PDF when LibreOffice is available |

### test-default_values.R

23 test_that blocks: O 9, I 0, K 0, P 14.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 15-321 | P | - | 14 blocks | read_lss() reads the default values of the two forms into one data frame ... the strings of the default values are those of the five packs |
| 460-491 | O | parity | skip:officer+flextable | the cards print the default of a question, a subquestion and an 'Other' |
| 493-512 | O | parity | skip:officer+flextable | the cards print no default where no field takes one |
| 514-533 | O | parity | skip:officer+flextable | the row of a card comes after the attribute rows, before the Order and V... |
| 535-545 | O | parity | skip:officer+flextable | the cards print one row for the options of a multiple choice |
| 547-568 | O | parity | skip:officer+flextable | the row of a card spans the languages when they agree |
| 570-616 | O | parity | skip:officer+flextable | the table prints the default under the row of its item |
| 618-632 | O | parity | skip:officer+flextable | the table prints one row for the options of a multiple choice, before them |
| 634-659 | O | parity | skip:officer+flextable | the row of the table spans the languages when they agree |
| 661-686 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | the label and the sentence follow the chrome language in both layouts |

### test-group_description.R

4 test_that blocks: O 3, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 21-26 | P | - |  | the fixture gives every group a description in both languages |
| 29-44 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | %s: the group description is printed by default |
| 46-62 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | %s: show_group_description = FALSE leaves it out |
| 65-90 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable; both-layouts | with show_groups = FALSE, cards follow the flag and the table drops it |

### test-group_names.R

8 test_that blocks: O 6, I 0, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 117-160 | P | - | 2 blocks | lss_group_title() takes the first name among the languages of the document ... the group row of the table holds the names as written, no number |
| 162-186 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | table: the group row prints each name as written, the empty marker for a... |
| 188-234 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: the names block sits under the heading and the filter, above the ... |
| 236-244 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: show_group_description = FALSE keeps the names row alone |
| 246-274 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: one language or show_groups = FALSE adds no names block |
| 276-302 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | an entry of the table of contents reads like the heading it points to |
| 304-324 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | a number typed in front of a group name is printed whole in the three pl... |

### test-item_numbers.R

20 test_that blocks: O 8, I 2, K 0, P 10.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 149-294 | P | - | 7 blocks | lss_item_numbers numbers the questions asked, in document order ... table rows number dual-scale and two-dimensional cells in order |
| 298-355 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | cards carry question numbers, sub-item numbers and en dashes |
| 357-464 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | the table template numbers parent, option and rank rows |
| 466-496 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_groups, languages and the chrome language move no number |
| 498-530 | I | read_docx | builders: lss_render_question_block; calls: officer::read_docx; skip:officer+flextable | cards number dual-scale and two-dimensional cells in order |
| 534-601 | P | - | 2 blocks | lss_no_width follows the digit and period metrics ... the widest cards label counts sub-items as the cards do |
| 651-674 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | the No column widens for the widest label, in both templates |
| 676-687 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | the demo survey keeps the minimum No widths |
| 689-706 | P | - |  | the cards helpers take a missing scale and a question absent from the table |
| 708-722 | I | docx_summary | builders: lss_render_index; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | the variable index leaves the No cell empty when there is no number |
| 744-760 | O | parity | skip:officer+flextable | cards: the band of a question stored encrypted says so |
| 762-793 | O | parity | skip:officer+flextable | table: the rows of a question stored encrypted say so |
| 795-804 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | the mention reads in the five chrome languages |

### test-map_type.R

21 test_that blocks: O 3, I 1, K 0, P 17.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 74-170 | P | - | 5 blocks | J is a question with one text column ... the parts of a map answer follow the map service |
| 172-203 | I | none | builders: lss_table_value_paragraph; calls: officer::fp_text; skip:officer+flextable | table: the token of a map answer follows the map service |
| 205-364 | P | - | 12 blocks | the two layouts name the same parts of a map answer ... as_lss_spec() refuses a Map question with the reason of the table |
| 368-389 | O | parity | skip:officer+flextable | cards: the card of a Map question |
| 391-406 | O | parity | skip:officer+flextable | table: the row of a Map question |
| 408-425 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer | questionnaire: the answer line of a Map question, in two languages |

### test-number_cells.R

12 test_that blocks: O 3, I 1, K 0, P 8.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 6-164 | P | - | 5 blocks | lss_number_cell() follows LimeSurvey's rule on the bounds ... lss_number_token(): the range, else the values offered |
| 166-177 | P | - | measure:lss_q_context; skip:officer | the readable questionnaire prints the values offered |
| 179-190 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer | the readable questionnaire prints each case after its columns |
| 192-220 | O | parity | skip:officer+flextable | cards: the Value row of a cell says what the cell takes |
| 222-244 | O | parity | skip:officer+flextable | table: the Value cell of a cell holds the token of the cell |
| 246-301 | P | - |  | the bounds of a number field print only with the validation family |
| 303-361 | I | none | builders: lss_table_value_paragraph; calls: officer::fp_text; skip:officer+flextable | the descriptor, the token and the Type in the five chrome languages |
| 363-369 | P | - |  | lss_number_text() writes a number as LimeSurvey stores it |

### test-order.R

14 test_that blocks: O 6, I 0, K 0, P 8.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 27-264 | P | - | 8 blocks | a list reads answer_order, else random_order, else alphasort ... the strings of the order are those of the five packs |
| 343-380 | O | parity | skip:officer+flextable | the cards print the order on the header of the answers or the options |
| 382-413 | O | parity | skip:officer+flextable | the table prints the order in the Order row of each question |
| 415-428 | O | parity | skip:officer+flextable | the Order row of an array comes once, after its last subquestion |
| 430-463 | O | parity | skip:officer+flextable | the cards print the randomization group in an Order row before the Value... |
| 465-490 | O | parity | skip:officer+flextable; both-layouts | a group in a shared randomization group gets a line where its condition ... |
| 492-524 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | the sentences of the order follow the chrome language in both layouts |

### test-outline_levels.R

4 test_that blocks: O 3, I 1, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 58-70 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards: sections are at outline level 1 and groups at level 2 |
| 72-80 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | cards with show_groups = FALSE: only the sections get a level |
| 82-90 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | table: group rows stay in the table, only the sections get a level |
| 92-135 | I | read_docx+docx_body_xml | builders: lss_set_outline_level; calls: officer::docx_current_block_xml, officer::body_add_fpar, officer::read_docx, officer::fpar, officer::ftext, officer::body_end_section_continuous, officer::body_add_par, officer::body_add_table, officer::docx_body_xml; skip:officer | lss_set_outline_level() keeps the CT_PPr order and one level |

### test-page-width.R

3 test_that blocks: O 2, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 5-10 | P | - |  | lss_content_width_in depends on orientation, not language count |
| 12-38 | O | unzip+xml2+demo_docx | skip:officer+flextable; both-layouts | page_format = 'auto' is template-aware (cards portrait, table landscape) |
| 40-60 | O | none | exported: render_documentation; skip:officer+flextable; both-layouts | landscape cards widen every panel without overflowing |

### test-parity.R

3 test_that blocks: O 2, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 11-116 | P | - | parity_expected | parity_expected() reads the texts of the model |
| 118-138 | O | parity | skip:officer+flextable; both-layouts; parity_expected | the cards and the table print the same texts and variables |
| 171-190 | O | parity | skip:officer+flextable; both-layouts | the cards and the table mark the same questions |

### test-proofing_form_audit.R

8 test_that blocks: O 8, I 0, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 72-102 | O | unzip+xml2 | exported: render_audit; skip:officer+flextable | the audit report declares its languages |
| 104-129 | O | unzip+xml2 | exported: render_audit; skip:officer+flextable | the messages of the audit are declared in English |
| 131-145 | O | unzip+xml2 | mocks: .docx_to_pdf; exported: render_audit; skip:officer+flextable; mocks .docx_to_pdf | the PDF path of the audit passes proofing_lang on |
| 149-201 | O | unzip+xml2 | exported: write_form_docx; skip:officer+flextable | the form declares the language of each row |
| 203-215 | O | unzip+xml2 | exported: write_form_docx; skip:officer+flextable | proofing_lang gives the tags of the form |
| 217-230 | O | unzip+xml2 | exported: lss_template_docx; skip:officer+flextable | lss_template_docx() passes proofing_lang on |
| 232-245 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a form written with proofing_lang reads back the same |
| 249-265 | O | none | exported: render_audit, write_form_docx, lss_template_docx; skip:officer+flextable | a wrong proofing_lang stops each writer with a classed error |

### test-quotas.R

6 test_that blocks: O 2, I 2, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 3-10 | P | - |  | read_lss exposes the quota sections |
| 12-31 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_quotas renders a quota section with resolved conditions |
| 33-60 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_quotas = FALSE and quota-less surveys produce no quota section |
| 77-124 | P | - |  | the condition of a quota: questions joined by AND, answers as a set |
| 126-150 | I | docx_summary | builders: lss_render_quotas; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | the quotas table of the documentation reads two answers as a set |
| 152-179 | I | docx_summary | builders: lss_render_quotas; calls: officer::read_docx, officer::docx_summary; skip:officer+flextable | the message of a quota names its language only among several |

### test-ranking.R

31 test_that blocks: O 18, I 0, K 0, P 13.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 51-169 | P | - | 7 blocks | the items of a ranking stored as answer options become subquestions ... the three forms of a ranking give the same model |
| 171-203 | O | docx_summary+parity | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer+flextable; both-layouts | the three forms of a ranking give the same documents |
| 207-226 | O | parity | skip:officer+flextable | the card of a ranking prints its positions and its items |
| 228-244 | O | parity | skip:officer+flextable | the table prints one row per rank, then the items |
| 246-254 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer | the readable questionnaire lists the items of a ranking |
| 296-300 | P | - |  | the model keeps the condition of an item |
| 302-325 | O | parity | skip:officer+flextable | cards: the Filter row of a ranking follows its Value rows |
| 327-350 | O | parity | skip:officer+flextable | table: the row of an item prints its condition in its Filter cell |
| 352-366 | P | - | skip:flextable | lss_table_filter_row_lines() reads the condition of a value row |
| 368-388 | O | parity | skip:officer+flextable | table: the value rows of a list stay empty next to a ranking item |
| 390-408 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer | the readable questionnaire prints the condition after the item |
| 410-438 | O | docx_summary+parity | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer+flextable; both-layouts | each condition of a ranking prints at its own place |
| 440-455 | O | docx_summary+parity | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer+flextable; both-layouts | items stored as answer options have no condition to print |
| 457-471 | O | docx_summary+parity | calls: officer::docx_summary, officer::read_docx; exported: render_documentation, render_questionnaire; skip:officer+flextable; both-layouts | the condition of an item in the French chrome |
| 473-485 | O | docx_summary+parity | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer+flextable; both-layouts | a condition on a rank reads the same for both forms of the file |
| 489-505 | P | - |  | max_subquestions caps the positions when it is a whole number above 0 |
| 507-538 | O | parity | skip:officer+flextable; both-layouts | both layouts, the index and the numbers follow max_subquestions |
| 540-566 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | the No column of the table is as wide as the last rank needs |
| 570-584 | O | parity | skip:officer+flextable; both-layouts | the rank columns are named Q[i] and Q_i |
| 586-620 | P | - |  | the converter renames the answer_order of a converted ranking |
| 622-655 | O | parity | skip:officer+flextable; both-layouts | the order note of a ranking reads subquestion_order only |
| 657-673 | O | parity | skip:officer+flextable; both-layouts | the demo ranking keeps its alphabetical order in both layouts |
| 677-722 | P | - | 2 blocks | the audit finds the same in both forms of a ranking ... an answer of no question is still an orphan |
| 726-742 | O | parity | exported: render_documentation; skip:officer+flextable | the cover counts the items of a ranking as subquestions |

### test-read_form_docx.R

94 test_that blocks: O 15, I 38, K 0, P 41.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 107-133 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a specification of every kind survives the round trip |
| 135-152 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | the round trip holds in each of the five chrome languages |
| 154-195 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a two-language form reads its suffixed keys back |
| 197-213 | O | read_form_docx | exported: lss_template_docx; skip:officer+flextable | the blank template reads back as the example specification |
| 215-230 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a fixture built row by row reads back |
| 232-253 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a key in the former spelling of the French pack still reads |
| 258-266 | O | read_form_docx |  | a file that is not a .docx is refused |
| 268-279 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a document without the version property is refused by cause |
| 281-289 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a document of another contract version is refused |
| 302-332 | P | - | 2 blocks | every version from 1 to the current one is read ... a later version says to update lssdoc, any other to regenerate |
| 334-340 | I | read_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | form_marker() reads the property from a path alone |
| 345-363 | P | - | wml-xml | tracked changes and content controls are refused |
| 365-402 | P | - | wml-xml | a nested table and a merged cell are refused, with the row named |
| 404-421 | I | read_form_docx | calls: flextable::delete_part, flextable::flextable, flextable::merge_at, officer::read_docx, flextable::body_add_flextable, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a merged cell written by flextable is refused end to end |
| 423-441 | I | read_form_docx | calls: flextable::delete_part, flextable::flextable, officer::read_docx, flextable::body_add_flextable, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a three-column block written by flextable is refused end to end |
| 443-466 | P | - | wml-xml | Word's automatic list numbering is detected and refused |
| 468-478 | P | - | wml-xml | a paragraph is cut on soft returns and keeps its runs together |
| 483-492 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a table that does not open a block is refused |
| 494-502 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | an unknown field is refused and the accepted labels are listed |
| 504-513 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | the same field twice in one block is refused |
| 515-522 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a value without a label is refused |
| 524-535 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a language suffix that is not declared is refused |
| 537-547 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a language suffix on a field that takes none is refused |
| 549-557 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a question before any group block is refused |
| 559-567 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a group with no question is refused |
| 569-581 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a duplicate question code is refused |
| 583-604 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a question block with no code, or a bad one, is refused |
| 606-614 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | text next to a block title that is not a question is refused |
| 619-651 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a required field left empty is refused |
| 653-680 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | an unknown or ambiguous type is refused |
| 682-737 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a malformed option line is refused, line by line |
| 739-764 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a field that does not apply to the kind is refused when filled |
| 766-843 | P | - | 2 blocks | the position of Other, the caps and the quota fields are validated ... LimeSurvey's caption of the default position reads as none |
| 845-868 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | what lss_spec() refuses comes back as a form error |
| 870-898 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a spec error names the question it is about, not a shorter code |
| 903-911 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | text outside the blocks warns without blocking the read |
| 913-949 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | check_form_docx() collects every problem and prints them |
| 951-961 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | check_form_docx() reports a clean document as clean |
| 963-971 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | check_form_docx() reports a fatal problem alone |
| 973-1006 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a table that does not open a block is refused, wherever it sits |
| 1008-1032 | P | - | wml-xml | a bad row does not discard the blocks of a pasted table |
| 1034-1053 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a first group that fails to parse does not orphan its questions |
| 1058-1146 | P | - | 3 blocks | Word's capitalization does not change what a cell means ... a filter with != or a box reads as the spec writes it |
| 1148-1176 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a filter typed with != or a box in a form reaches the spec |
| 1178-1197 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a curly-quoted label round-trips through a real document |
| 1199-1234 | P | - |  | a value cell keeps its no-break spaces, a structural value not |
| 1236-1273 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a French form keeps the no-break spaces of its texts |
| 1275-1319 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a no-break space changes no key, code, filter or closed word |
| 1339-1350 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | the storage flag goes through the form and back |
| 1352-1381 | P | - |  | the Encrypted row reads in the five chrome languages |
| 1383-1396 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a whole form in each chrome language keeps the storage flag |
| 1398-1423 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a form written before the Encrypted row reads as not encrypted |
| 1425-1452 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a bad Encrypted value is reported as a bad Mandatory value is |
| 1457-1587 | P | - | 6 blocks | no two fields of a block share a normalized label ... a language token that is not a code is passed through untouched |
| 1589-1600 | P | - | wml-xml | Word's break and symbol elements are read as what they show |
| 1604-1763 | P | - | 12 blocks | a word that names no block and a field that has no label say so ... a quota needs a condition, and defaults to no limit |
| 1767-1776 | P | - | wml-xml | a document with no body, and one with no table, are refused |
| 1778-1792 | P | - | wml-xml | two block titles in one table open two blocks |
| 1796-1837 | P | - | 2 blocks | a spec refusal that carries no code is matched on its message ... canonical_spec drops empty texts and keeps extra attributes |
| 1841-1864 | O | unzip+xml2+read_form_docx |  | an archive that is not a Word document is refused as a file |
| 1887-1897 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | without the language property the first block word gives the chrome |
| 1901-1943 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | check_form_docx reads every block past a block-level problem |
| 1980-2008 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a survey read from a .lss keeps every setting through the form |
| 2010-2038 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a one-language survey keeps its settings through the form |
| 2040-2073 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | write_lss() writes the settings read back from a form |
| 2075-2111 | P | - | 2 blocks | the Settings row reads name = value and name[lang] = value ... a malformed Settings line is refused, naming the row |
| 2113-2136 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; skip:officer+flextable; fixture built with officer | a refused Settings line takes its place in the check report |
| 2140-2154 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | arrays of texts and numbers and an equation survive the form |
| 2156-2161 | P | - |  | an equation takes no Mandatory row |
| 2163-2188 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | the quotes Word curls in an equation are read back straight |
| 2190-2197 | P | - |  | form_straighten_braces() leaves strings and plain text alone |
| 2199-2224 | I | read_form_docx | builders: form_add_block; calls: officer::read_docx, officer::body_add_par, officer::set_doc_properties; exported: write_form_docx; skip:officer+flextable; fixture built with officer | an equation may leave its Wording empty when Settings gives it |

### test-render-types.R

5 test_that blocks: O 5, I 0, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 8-34 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable; both-layouts | demo_survey renders both templates across its question types |
| 36-64 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | predefined-scale and structural types document their Value |
| 66-87 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable; both-layouts | a non-default answer / option order is noted, normal is silent |
| 112-133 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable; both-layouts | the documentation of a written file reads as an export's |
| 135-153 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_questionnaire; skip:officer+flextable | the questionnaire of a written file reads as an export's |

### test-render_assessments.R

10 test_that blocks: O 2, I 2, K 0, P 6.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 81-196 | P | - | 6 blocks | read_lss() gives the rules as a data frame of nine columns ... the note follows the setting assessments |
| 200-235 | I | read_docx+unzip+xml2 | builders: lss_render_toc; calls: officer::read_docx; skip:officer | the table of contents links to the section |
| 237-253 | I | read_docx+unzip+xml2 | builders: lss_render_toc; calls: officer::read_docx; skip:officer | the entry of the section takes a page number as the others do |
| 268-306 | O | parity | skip:officer+flextable | the section Assessments in the |
| 309-341 | O | parity | skip:officer+flextable | a survey without rules prints no section and nothing changes |

### test-render_audit.R

4 test_that blocks: O 3, I 0, K 1, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 1-10 | O | none | exported: render_audit | render_audit rejects bad inputs |
| 12-44 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit writes a focused audit document |
| 46-64 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit on a clean survey says 'no anomalies' |
| 66-83 | K | none | builders: .render_audit_docx, .render_audit_pdf; mocks: .render_audit_docx, .docx_to_pdf; mocks .docx_to_pdf | the audit .pdf route renders a temporary .docx and converts it |

### test-render_coverage.R

21 test_that blocks: O 17, I 0, K 0, P 4.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 29-35 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation honors a single-language scalar 'title' |
| 37-47 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation honors a per-language named title |
| 49-61 | O | none | exported: render_documentation; skip:officer+flextable | show_header_title = FALSE hides the survey title from page headers |
| 63-71 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_source = FALSE hides Source file and Survey ID rows |
| 73-91 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_item_heading = TRUE adds the bold variable heading line |
| 93-104 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_raw_filter = TRUE adds the raw expression underneath the plain form |
| 106-117 | O | none | exported: render_documentation; skip:officer+flextable | page_format = 'A4-landscape' is accepted |
| 119-130 | O | none | exported: render_documentation; skip:officer+flextable | page_format = 'A3' is accepted |
| 134-145 | O | none | exported: render_documentation; skip:officer+flextable | font and font_code overrides flow through the theme |
| 147-158 | P | - |  | lss_validate_font rejects non-character / NA / multi-element values |
| 162-184 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit accepts logo, font, font_code, colors, authors, description |
| 186-197 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit on a clean survey still renders a doc with the all-clear text |
| 201-218 | P | - | 3 blocks | lss_normalize_authors accepts an empty character vector ... lss_normalize_authors accepts a partial list element |
| 222-243 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | description with line breaks and URLs renders without error |
| 247-265 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation accepts authors as a named character vector |
| 267-283 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation accepts authors as an unnamed character vector |
| 287-302 | O | none | exported: render_documentation; skip:officer+flextable | show_admin_settings = TRUE accepts the flag without error |
| 306-317 | O | none | exported: render_documentation; skip:officer+flextable | a one-language render produces a portrait document |
| 321-329 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | chrome_lang = NULL (default) follows the primary content language |

### test-render_documentation.R

29 test_that blocks: O 16, I 5, K 1, P 7.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 1-6 | O | none | exported: render_documentation | render_documentation rejects objects that are not lss |
| 8-14 | O | none | exported: render_documentation | render_documentation validates its output argument |
| 16-40 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation produces a non-empty .docx for hesav (2 langs) |
| 42-56 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | render_documentation with show_audit = FALSE drops the audit section |
| 58-73 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | the cover page carries the Survey ID and LimeSurvey last-save fields |
| 75-94 | O | none | exported: render_documentation | render_documentation validates the logo argument |
| 96-118 | O | none | exported: render_documentation; skip:officer+flextable | a valid logo is embedded in the rendered document |
| 120-162 | P | - | 4 blocks | render_documentation errors with the right class when officer/flextable ... ... lss_normalize_description coerces empty/whitespace input to NULL |
| 164-187 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | authors and description appear on the cover when supplied |
| 189-219 | P | - |  | lss_validate_colors accepts NULL, normalizes hex maps, rejects garbage |
| 221-236 | O | none | exported: render_documentation; skip:officer+flextable | render_documentation accepts a colors override and runs end-to-end |
| 240-244 | P | - |  | lss_detect_output_format reads both extensions and refuses a third |
| 246-265 | K | none | builders: .render_documentation_docx, .render_documentation_pdf; mocks: .render_documentation_docx, .docx_to_pdf; mocks .docx_to_pdf | the .pdf route renders a temporary .docx and converts it |
| 286-304 | O | unzip+xml2 | exported: render_documentation, render_audit; skip:officer+flextable | the running header and the page counter share one size |
| 306-384 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | the formula of a computed question: a row of the card and of the table |
| 409-429 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | show_technical_attrs warns that it is deprecated and changes nothing |
| 431-437 | I | none | builders: .render_documentation_docx, lss_render_group, lss_render_question_block, lss_render_compound_question, lss_render_leaf_item | the internal renderers no longer take show_technical_attrs |
| 441-445 | P | - |  | the default of show_attrs holds only names that print something |
| 474-495 | I | read_docx+unzip+xml2 | builders: lss_render_cover; calls: officer::read_docx; skip:officer+flextable | the row of allowsave reads allowsave, under its new label |
| 497-521 | I | read_docx+unzip+xml2 | builders: lss_render_cover; calls: officer::read_docx; skip:officer+flextable | an inherited privacy setting prints no row; another value prints as stored |
| 523-533 | I | read_docx+unzip+xml2 | builders: lss_render_cover; calls: officer::read_docx; skip:officer+flextable | the cover has no row for the field active, which no export holds |
| 535-546 | I | read_docx+unzip+xml2 | builders: lss_render_cover; calls: officer::read_docx; skip:officer+flextable | the cover names each language with its code |
| 591-607 | O | parity | skip:officer+flextable | one language: no row of language names, a rule on top instead |
| 609-621 | O | parity | skip:officer+flextable | two languages: the row of language names opens each table |
| 623-645 | O | parity | skip:officer+flextable; both-layouts | show_language_header = TRUE or FALSE forces the row |
| 647-656 | O | none | exported: render_documentation | show_language_header takes NULL, TRUE or FALSE |

### test-render_from_path.R

4 test_that blocks: O 3, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 1-12 | O | none | exported: render_documentation; skip:officer+flextable | render_documentation parses then renders to .docx |
| 14-29 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_audit; skip:officer+flextable | render_audit writes an audit-only document |
| 31-39 | P | - |  | .docx_to_pdf reports a clear error when soffice is unavailable |
| 41-61 | O | none | exported: render_documentation, render_audit; skip:officer+flextable | render_documentation and render_audit produce PDFs when soffice is present |

### test-render_proofing.R

11 test_that blocks: O 9, I 1, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 97-120 | P | - |  | the tags derive from the language codes or are given |
| 122-134 | I | none | builders: lss_proofing_mark; calls: flextable::flextable; skip:flextable | a table that needs no tag is left unmarked |
| 136-152 | O | none | exported: render_documentation; skip:officer+flextable | a wrong proofing_lang stops with a classed error |
| 154-170 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | a document in one language declares it in styles.xml alone |
| 172-216 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | the cards declare the language of each column |
| 218-240 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | the table template declares the language of each column |
| 242-277 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | the chrome declares its language when it is not the first |
| 279-292 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | proofing_lang gives the tag of each language |
| 294-314 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | a default value across the language columns takes the first |
| 316-331 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable | the findings of the audit are declared in English |
| 333-356 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | w:noProof and w:lang take their place in the run properties |

### test-render_questionnaire.R

37 test_that blocks: O 14, I 10, K 1, P 12.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 174-256 | P | - | 3 blocks | the chrome of the readable questionnaire exists in five languages ... a list is abridged only when that makes it shorter |
| 258-284 | K | none | mocks: gdtools::strings_sizes; measure:lss_q_text_width+lss_q_margin_width+lss_q_code_width; skip:gdtools | widths are measured, or estimated without gdtools |
| 286-427 | P | - | 5 blocks | the proofing language derives from the content language ... French keeps an amount and a percentage on one line |
| 429-459 | O | none | exported: render_questionnaire | old arguments name render_documentation(), others are refused |
| 461-504 | O | none | exported: render_questionnaire | the arguments are validated before anything is rendered |
| 506-534 | P | - | measure:lss_q_context; skip:officer | texts fall back on the base language and are recorded |
| 536-551 | I | none | builders: lss_q_run; calls: officer::fp_text, officer::to_wml; skip:officer | a run can declare its own language |
| 553-577 | P | - | wml-xml | paragraph properties go at their place in w:pPr |
| 588-681 | I | none | builders: lss_q_body, lss_q_option_paras, lss_q_question; measure:lss_q_context; skip:officer | each type says what it asks, in the edge cases too |
| 683-701 | I | none | builders: lss_q_points_para, lss_q_body; measure:lss_q_context; skip:officer | the positions of an N-point choice read the same with and without codes |
| 703-738 | I | none | builders: lss_q_body; measure:lss_q_context; skip:officer | a label that is its own code is printed once, with the codes |
| 740-810 | P | - | measure:lss_q_context; skip:officer | a cell of an array of numbers says what it takes, by LimeSurvey's rule |
| 812-839 | P | - |  | the formula of a computed question: the attribute, else the text |
| 841-867 | I | none | builders: lss_q_question; measure:lss_q_context; skip:officer | a computed question gives its formula after its code |
| 869-898 | I | none | builders: lss_q_question; measure:lss_q_context; skip:officer | the apostrophes of a French text never reach the code beside it |
| 900-950 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the quotas close the questionnaire, with the codes |
| 952-1000 | I | none | builders: lss_q_quota_paras, lss_q_plan_body; measure:lss_q_context; skip:officer | each quota: inactive, its action, its message, its members |
| 1002-1020 | I | none | builders: lss_q_item_runs; exported: render_questionnaire; measure:lss_q_context; skip:officer | a language without chrome takes the built-in labels in English |
| 1022-1053 | I | none | builders: lss_q_plan_body, lss_q_emit; measure:lss_q_context; skip:officer | groups without questions, names or numbers still plan |
| 1057-1076 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the welcome text numbers the items of an ordered list |
| 1078-1103 | O | none | exported: render_questionnaire; skip:officer | the message on the new name comes once per session |
| 1105-1231 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the fixture renders in French with the defaults |
| 1233-1262 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | show_codes = FALSE leaves no code, show_hidden follows it |
| 1264-1280 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | max_options sets where a list is abridged |
| 1282-1318 | O | unzip+xml2 | exported: render_questionnaire; measure:lss_q_text_width; skip:officer | the chrome can be in another language than the questions |
| 1320-1375 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | yes/no and gender list their options, the N-point scales their range |
| 1377-1394 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | a survey in one language has no language line, a lone group no TOC |
| 1396-1414 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the demo survey numbers its questions as the full document |
| 1416-1428 | O | none | mocks: .docx_to_pdf; exported: render_questionnaire; skip:officer; mocks .docx_to_pdf | a .pdf output goes through the .docx builder |
| 1430-1453 | O | unzip+xml2 | exported: render_questionnaire; skip:officer | the mention of the question type does not depend on the help text |
| 1455-1476 | I | none | builders: lss_q_item_runs; measure:lss_q_context; skip:officer | the Other option without a replacement text takes the content language |

### test-render_snapshot.R

14 test_that blocks: O 14, I 0, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 37-44 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | the cover subtitle reads 'Questionnaire documentation' in English |
| 46-51 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | the cover subtitle localizes to 'Fragebogendokumentation' in German chrome |
| 55-60 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | cards template uses the full 'Mandatory' header in English |
| 62-67 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable; both-layouts | table template uses the abbreviated 'Mand.' header in English |
| 71-80 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_raw_filter = FALSE (default) does not surface .NAOK in Filter cells |
| 82-97 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_raw_filter = TRUE surfaces the raw LimeSurvey expression |
| 101-109 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | chrome_lang = 'fr' surfaces French labels and not their EN counterparts |
| 113-124 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | the table of contents lists the document sections, not only groups |
| 128-134 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | show_audit = TRUE places the audit findings heading near the top |
| 138-145 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | requested languages each appear as a column label in cards |
| 149-162 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | every question code appears in the variable index |
| 166-190 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable; both-layouts | the table template renders multiple choice as a parent row plus full-nam... |
| 194-218 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | a multiple-choice question renders as a single grouped card |
| 220-253 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable | the multiple-choice stem appears once, not once per option |

### test-response_columns.R

17 test_that blocks: O 6, I 0, K 2, P 9.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 70-185 | P | - | 8 blocks | the Other field is Q[other] for every type that has one ... table rows: no otherchecked for a P, nor for an M without Other |
| 187-214 | K | read_docx | builders: lss_render_question_meta_table, lss_render_item_table, lss_render_question_block; calls: officer::read_docx; mocks: lss_render_question_meta_table, lss_render_item_table; skip:officer | cards: otherchecked is the last row of the Options section |
| 218-246 | P | - |  | table rows: the filecount row follows the file upload and its attributes |
| 248-277 | K | read_docx | builders: lss_render_question_meta_table, lss_render_item_table, lss_render_question_block; calls: officer::read_docx; mocks: lss_render_question_meta_table, lss_render_item_table; skip:officer | cards: the filecount card follows the card of the file upload |
| 331-371 | O | parity | skip:officer+flextable; both-layouts | both layouts and both indexes print the names of the export |
| 373-386 | O | parity | skip:officer+flextable; both-layouts | the underscore style joins the same parts with an underscore |
| 388-408 | O | parity | skip:officer+flextable | cards: the Options section of nationality ends with otherchecked |
| 410-426 | O | parity | skip:officer+flextable | table: the otherchecked row of nationality, cell by cell |
| 428-453 | O | parity | skip:officer+flextable; both-layouts | the filecount card and row of idscan, cell by cell |
| 455-491 | O | parity | exported: render_documentation; measure:lss_q_text_width; skip:officer+flextable | table: the Field column fits File count in the five chrome languages |

### test-survey_notes.R

10 test_that blocks: O 8, I 0, K 0, P 2.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 103-126 | P | - | 2 blocks | the word of a soft mandatory question is mandatory_soft, one per pack ... lss_yes_no() gives the soft word only for a Mandatory cell |
| 128-174 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | a soft mandatory question prints the soft word and its note, five chrome... |
| 176-191 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | without a soft mandatory question, Yes and No and no note |
| 193-213 | O | parity | exported: render_documentation; skip:officer+flextable | the cover keeps its Y/N words |
| 215-245 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | shownoanswer = Y prints the No answer note under the heading, once, both... |
| 247-267 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | shownoanswer N, I or absent prints no note |
| 269-289 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | both notes: No answer first, then the soft mandatory note, both layouts |
| 306-340 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | the consent block prints the error message in each language, both layouts |
| 342-364 | O | parity | exported: render_documentation; skip:officer+flextable; both-layouts | an error message in both languages; none when no language has one |

### test-table_attributes.R

22 test_that blocks: O 5, I 2, K 0, P 15.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 14-144 | P | - | 10 blocks | table rows: the attributes of a leaf question follow its Question row ... table rows: no attribute row without show_attrs |
| 148-202 | O | parity | skip:officer+flextable | table: the attribute rows of the parity survey, cell by cell |
| 204-245 | O | parity | skip:officer+flextable; both-layouts | both layouts print a formula with a comparison as written |
| 247-261 | O | parity | skip:officer+flextable | table: a language without the attribute shows the empty marker |
| 268-359 | P | - | 4 blocks | the exclusive codes are separated by a semicolon ... table rows: the comment row of a list with comment |
| 361-407 | I | none | builders: lss_table_question_paragraph; skip:officer+flextable | table cell: a part one language lacks shows the empty marker |
| 409-434 | P | - |  | lss_quote_marks(): the quotation marks of each language |
| 436-454 | I | none | builders: lss_table_question_paragraph; skip:officer+flextable | table cell: the help between the quotation marks of its column |
| 456-527 | O | parity | skip:officer+flextable | table: the Other, comment and exclusive rows of the parity survey, cell ... |
| 529-563 | O | parity | skip:officer+flextable | cards: the exclusive sentences of the parity survey |

### test-table_field_width.R

4 test_that blocks: O 2, I 0, K 1, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 38-58 | K | none | mocks: lss_q_text_width; measure:lss_filter_label_width+lss_q_text_width | lss_filter_label_width() measures words, in the weight given |
| 60-79 | P | - | measure:lss_table_field_width+lss_filter_label_width | lss_table_field_width(): 0.62 in, wider for a long label |
| 81-110 | O | parity | exported: render_documentation; measure:lss_q_text_width; skip:officer+flextable | table: a French Field label stays on one line |
| 112-130 | O | parity | calls: gdtools::font_family_exists; exported: render_documentation; skip:officer+flextable | table: the English demo keeps a Field column of 0.62 in |

### test-table_formatting.R

17 test_that blocks: O 14, I 3, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 79-108 | I | none | builders: lss_compose_chunks; calls: officer::fp_text, flextable::as_paragraph; skip:officer+flextable | lss_compose_chunks() gives the runs of a text over a base style |
| 110-122 | O | parity | skip:officer+flextable; both-layouts | the stem keeps its formatting in both layouts |
| 124-136 | O | parity | skip:officer+flextable; both-layouts | an answer label keeps its formatting in both layouts |
| 138-158 | O | parity | skip:officer+flextable; both-layouts | the subquestion keeps its formatting, upright inside the italic of the t... |
| 160-182 | O | parity | skip:officer+flextable; both-layouts | the help keeps its formatting, its italic upright in both layouts |
| 184-199 | O | parity | skip:officer+flextable; both-layouts | an attribute keeps its formatting in both layouts |
| 201-220 | O | parity | skip:officer+flextable; both-layouts | a validation message and a time limit message keep their formatting in b... |
| 222-245 | O | parity | skip:officer+flextable; both-layouts | the description of a group keeps its formatting in both layouts |
| 247-259 | O | parity | skip:officer+flextable; both-layouts | the prompt of an Other field keeps its formatting in both layouts |
| 261-278 | O | parity | skip:officer+flextable; both-layouts | an option and the row of its comment variable keep the formatting |
| 280-300 | O | parity | skip:officer+flextable; both-layouts | a formula is printed as written, never read as HTML |
| 302-316 | O | parity | skip:officer+flextable; both-layouts | the message of the consent box keeps its formatting in both layouts |
| 318-330 | I | none | builders: lss_table_question_paragraph, lss_compose; skip:officer+flextable | table cell: a prompt that prints nothing gives the empty marker |
| 332-350 | I | none | builders: lss_compose_chunks; calls: officer::fp_text, flextable::as_paragraph; skip:officer+flextable | lss_compose_chunks() numbers the items of an ordered list |
| 352-388 | O | parity | skip:officer+flextable; both-layouts | an ordered list prints its numbers in both layouts |
| 390-419 | O | parity | skip:officer+flextable | table cell: the token of a cell of an array of numbers |
| 421-442 | O | parity | skip:officer+flextable | the table quotes the help in the language of its column |

### test-table_keep.R

6 test_that blocks: O 3, I 0, K 0, P 3.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 33-76 | P | - | 2 blocks | lss_table_keep_rows() says which rows stay with the next one ... lss_table_keep_rows() keeps the row of a scale with its values |
| 78-124 | O | parity | exported: render_documentation; skip:officer+flextable | table: the paragraphs of a kept row carry w:keepNext |
| 138-160 | O | parity | skip:officer+flextable | table: a short row is kept on one page, a long one is not |
| 162-199 | P | - | wml-xml | lss_row_lines() estimates the lines of the tallest cell |
| 201-242 | O | parity | skip:officer+flextable | table: the row of a scale is kept with its first value |

### test-toc.R

8 test_that blocks: O 7, I 1, K 0, P 0.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 77-106 | O | unzip+xml2+demo_docx | exported: render_documentation; skip:officer+flextable; both-layouts | the TOC gives the question numbers after each group, out of the link |
| 108-134 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | every internal link points to one bookmark, in every layout |
| 136-166 | O | unzip+xml2+demo_docx | exported: render_documentation; skip:officer+flextable | the table template bookmarks each group on its own row |
| 168-183 | O | unzip+xml2 | exported: render_documentation; skip:officer+flextable; both-layouts | show_groups = FALSE lists no group in the table of contents |
| 185-218 | I | read_docx+docx_body_xml | builders: lss_render_toc; calls: officer::docx_body_xml, officer::read_docx; skip:officer | lss_render_toc() computes the numbers when none are given |
| 273-322 | O | unzip+xml2+demo_docx | exported: render_questionnaire, render_documentation; skip:officer+flextable; both-layouts | toc_page_numbers ends every entry with its page number |
| 324-339 | O | none | exported: render_documentation, render_questionnaire | toc_page_numbers takes TRUE or FALSE |
| 341-361 | O | unzip+xml2 | exported: render_documentation, render_questionnaire; skip:officer+flextable | toc_page_numbers asks Word to update the fields on opening |

### test-variable-names.R

4 test_that blocks: O 3, I 0, K 0, P 1.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 7-22 | P | - |  | lss_variable_name assembles the three styles |
| 24-54 | O | docx_summary+demo_docx | calls: officer::docx_summary, officer::read_docx; skip:officer+flextable; both-layouts | brackets (default) reproduce the CSV/Excel column names |
| 56-76 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | variable_names = 'underscore' switches to the code form |
| 78-98 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: render_documentation; skip:officer+flextable | variable_names = 'expression' numbers a dual scale from 0 |

### test-write_form_docx.R

39 test_that blocks: O 28, I 0, K 0, P 11.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 80-104 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | lss_template_docx() writes a document with one table per block |
| 106-128 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | the first table is the Survey block, in the chrome language |
| 130-162 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | a Question block carries exactly the rows its kind implies |
| 164-190 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | every kind of the table gets its rows, and only those |
| 192-239 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | option, exclusive, cap and other-position values follow the contract |
| 288-316 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | an unset position of Other is shown as LimeSurvey applies it |
| 318-333 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | an explicit End stays End, read back and written |
| 337-371 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | the Filter row shows != and a box as written, and reads back |
| 373-400 | O | unzip+xml2 | exported: lss_template_docx; skip:officer+flextable | no cell is ever merged and every table has two grid columns |
| 402-424 | O | read_docx+unzip+xml2 | calls: officer::doc_properties, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | the template carries the lssdoc-template-version document property |
| 426-447 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | the form renders in every chrome language with its own labels |
| 449-491 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | the language suffix appears only when several languages are declared |
| 493-535 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | a line break in a single-line field is refused, naming the field |
| 537-559 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | lss_template_docx() writes a template for every kind |
| 561-593 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx, write_form_docx; skip:officer+flextable | the title row of a Question block carries the code hint |
| 595-605 | O | none | exported: write_form_docx, lss_template_docx; skip:officer+flextable | write_form_docx() validates its arguments |
| 607-620 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable; snapshot | the key column of a Question block is stable |
| 622-666 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | the other option is written with the reserved word of the form |
| 668-744 | P | - | 3 blocks | lss_other_keywords() covers the five chrome languages ... the Encrypted row follows Mandatory, on the kinds that have it |
| 746-756 | O | none | exported: write_form_docx; skip:officer+flextable | an lss object goes through as_lss_spec(), an empty one is refused |
| 758-767 | O | none | exported: write_form_docx; skip:officer+flextable | another classed object is still refused as an unsupported input |
| 769-788 | O | docx_summary | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | a tab becomes one space and a carriage return never survives |
| 790-816 | O | unzip+xml2 | exported: lss_template_docx; skip:officer+flextable | every table is preceded by two paragraphs and the body ends with sectPr |
| 818-840 | O | read_form_docx | exported: lss_template_docx; skip:officer+flextable | lss_template_docx() writes a multilingual blank form |
| 844-859 | P | - | 2 blocks | lss_example_spec validates its kinds and its languages ... an absent cell value becomes an empty cell, not an error |
| 861-871 | O | none | exported: write_form_docx; skip:officer+flextable | write_form_docx accepts a plain list specification |
| 886-939 | P | - | 4 blocks | the Settings row holds the other attributes, sorted, one per line ... a line break in a setting becomes a space, with a warning |
| 941-969 | O | docx_summary+unzip+xml2 | calls: officer::docx_summary, officer::read_docx; exported: write_form_docx; skip:officer+flextable | the Settings row is written in the code font, out of proofing |
| 971-984 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | the blank template's question blocks end with the Settings row |
| 988-1021 | P | - | 2 blocks | the new kinds get the rows of their fields ... the Type hint names the three types in every chrome language |
| 1023-1045 | O | unzip+xml2 | exported: write_form_docx; skip:officer+flextable | the wording of an equation is written in the code font, out of proofing |
| 1047-1061 | O | docx_summary+read_form_docx | calls: officer::docx_summary, officer::read_docx; exported: lss_template_docx; skip:officer+flextable | the blank template shows the three new kinds |

### test-write_lss_multilang.R

15 test_that blocks: O 2, I 0, K 0, P 13.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 69-314 | P | - | 12 blocks | every declared language reaches the file, base language last ... the example spec can be built in several languages |
| 316-343 | O | read_form_docx | exported: write_form_docx; skip:officer+flextable | a bilingual spec survives the Word form round trip |
| 345-356 | O | none | exported: render_documentation; skip:officer+flextable | render_documentation() renders a bilingual emitted file |
| 358-399 | P | - |  | monolingual emission is unchanged by multilingual support |

### test-writer_limesurvey.R

15 test_that blocks: O 1, I 0, K 0, P 14.

| Lines | Class | Reads the document through | Notes | Test |
|---|---|---|---|---|
| 53-336 | P | - | 14 blocks | the package follows LimeSurvey 7.15.0, DBVersion 724 ... a short text with the map option converts and writes as a short text |
| 340-362 | O | parity | skip:officer+flextable | the demo ranking reads the same after convert -> write -> read |

### Files that touch neither rendering nor the form

- test-audit_lss.R: 29 blocks, P.
- test-html.R: 9 blocks, P.
- test-humanize_relevance.R: 19 blocks, P.
- test-lss_model.R: 11 blocks, P.
- test-lss_pdf.R: 3 blocks, P.
- test-lss_spec-validation.R: 38 blocks, P.
- test-question_types.R: 7 blocks, P.
- test-read_lss.R: 20 blocks, P.
- test-translation.R: 35 blocks, P.
- test-translation_file.R: 25 blocks, P.
- test-translation_html.R: 17 blocks, P.
- test-translation_languages.R: 8 blocks, P.
- test-translation_previous.R: 10 blocks, P.
- test-translation_texts.R: 10 blocks, P.
- test-write_lss.R: 60 blocks, P.

