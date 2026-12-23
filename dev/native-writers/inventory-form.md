# Inventory: Word form

Scope: `R/write_form_docx.R` (1,281 lines, writer and `lss_template_docx()`)
and `R/read_form_docx.R` (2,573 lines, reader). Helpers in other files are
cited where they decide what lands in the file. Both files were read in full.

To confirm what officer 0.7.9 and flextable 0.10.5 write implicitly, a small
form was rendered once into the session scratchpad
(`lss_template_docx(lang = "fr", languages = c("fr", "en"), kinds =
c("single", "multiple"), proofing_lang = c(fr = "fr-CH", en = "en-GB"))`) and
its XML dumped. Values marked "observed" come from that file, not from the
lssdoc source.

## Functions

Lines = function definition only (roxygen excluded).

### R/write_form_docx.R

| Function | file:line | Lines | Class | Role |
|---|---|---|---|---|
| `example_loc` | write_form_docx.R:40 | 12 | C | One wording, or a named list over the declared languages (`[code]` tag for untranslated ones). |
| `example_same` | write_form_docx.R:60 | 4 | C | The same value in every language (equation expression). |
| `lss_example_wording` | write_form_docx.R:77 | 167 | C | French/English wording of the example question for each of the 21 kinds. |
| `lss_example_spec` | write_form_docx.R:273 | 125 | C | Builds the example `lss_spec` behind the blank template (groups, filters, quota). |
| `form_abort_newline` | write_form_docx.R:409 | 10 | C | Classed refusal of a line break in a single-line field. |
| `form_single_line` | write_form_docx.R:423 | 8 | C | One line or refusal. |
| `form_text_lines` | write_form_docx.R:435 | 6 | C | Splits a text into lines on CR/LF. |
| `form_lang_text` | write_form_docx.R:445 | 5 | C | Text of a localizable value in one language. |
| `form_key_label` | write_form_docx.R:458 | 3 | C | `Label` or `Label [code]` when several languages. |
| `form_row` | write_form_docx.R:471 | 4 | C | Row record `list(key, lines, hint, mono, lang)`. |
| `form_localized_rows` | write_form_docx.R:479 | 16 | C | One row per declared language for a localizable field. |
| `lss_other_keywords` | write_form_docx.R:509 | 3 | C | Reserved words for the native other option (shared with reader). |
| `form_option_lines` | write_form_docx.R:521 | 20 | C | `code = label` lines; other option as reserved word (`= label`). |
| `form_filter_value` | write_form_docx.R:545 | 7 | C | Filter cell value, blank for "always". |
| `form_other_unset_position` | write_form_docx.R:569 | 3 | C | `"default"` for L/! types, `"end"` otherwise. |
| `form_other_position_value` | write_form_docx.R:584 | 13 | C | Caption of the other position, blank when no other option. |
| `form_rows_for_question` | write_form_docx.R:617 | 108 | C | Ordered rows of a Question block from the kind table. |
| `form_settings_lines` | write_form_docx.R:743 | 39 | C | `name = value` / `name[lg] = value` lines of the Settings row. |
| `form_rows_for_survey` | write_form_docx.R:789 | 11 | C | Rows of the Survey block. |
| `form_rows_for_group` | write_form_docx.R:804 | 8 | C | Rows of a Group block. |
| `form_rows_for_quota` | write_form_docx.R:816 | 16 | C | Rows of a Quota block. |
| `form_block_table` | write_form_docx.R:847 | 106 | E | Builds one block as a two-column flextable (all formatting). |
| `lss_form_sanitize` | write_form_docx.R:966 | 8 | C | Tab to space, drop CR and other C0 controls. |
| `form_add_block` | write_form_docx.R:982 | 7 | E | Adds the block table plus two empty paragraphs. |
| `write_form_docx` | write_form_docx.R:1086 | 124 | M | Validates input, builds the document, sets properties, section, languages, saves. |
| `lss_template_docx` | write_form_docx.R:1276 | 6 | C | Example spec plus `hints = TRUE`, delegates to `write_form_docx()`. |

Constant: `FORM_SETTING_NAME` (write_form_docx.R:784), regex of a setting name.

### R/read_form_docx.R

| Function | file:line | Lines | Class | Role |
|---|---|---|---|---|
| `form_clean_line` | read_form_docx.R:87 | 14 | C | Removes zero-width chars, maps odd spaces and fullwidth `=[]`, trims. |
| `form_straighten_quotes` | read_form_docx.R:115 | 6 | C | Curly quotes and guillemets to straight quotes. |
| `form_straighten_braces` | read_form_docx.R:130 | 40 | C | Straightens quotes only inside `{...}`. |
| `form_trim` | read_form_docx.R:176 | 3 | C | Trim, NBSP and U+202F counted as white space. |
| `form_fold` | read_form_docx.R:190 | 17 | C | Accent/quote/dash folding, case kept, trailing `.`/`:` dropped. |
| `form_norm` | read_form_docx.R:215 | 3 | C | `tolower(form_fold())`. |
| `form_lang_code` | read_form_docx.R:226 | 7 | C | Lower-cases the 2-3 letter head of a language code. |
| `form_split_suffix` | read_form_docx.R:237 | 11 | C | `Label [code]` to label + language. |
| `form_regex_escape` | read_form_docx.R:252 | 3 | C | Regex escaping. |
| `form_abort` | read_form_docx.R:265 | 11 | C | Classed reader error with block/code/field. |
| `form_try` | read_form_docx.R:285 | 10 | C | Strict vs collect mode. |
| `form_record` | read_form_docx.R:299 | 11 | C | Appends a problem to the collector. |
| `form_docx_parts` | read_form_docx.R:324 | 36 | R | Unzips `word/document.xml` and `docProps/custom.xml`, parses with xml2. |
| `form_custom_property` | read_form_docx.R:367 | 9 | R | Reads one custom property by `local-name()`. |
| `form_marker` | read_form_docx.R:393 | 35 | R | Reads and checks `lssdoc-template-version`. |
| `form_refuse_document_features` | read_form_docx.R:440 | 20 | R | Refuses tracked changes, content controls, customXml. |
| `form_cell_lines` | read_form_docx.R:469 | 14 | R | Lines of a cell + automatic-numbering flag. |
| `form_para_lines` | read_form_docx.R:492 | 29 | R | Lines of a paragraph from `w:t`, `w:br`, `w:cr`, `w:tab`, `w:sym`, hyphens. |
| `form_table_row` | read_form_docx.R:529 | 30 | R | Checks a row (no merge, two cells), returns key/value lines. |
| `form_table_rows` | read_form_docx.R:568 | 26 | R | Checks a table (no nested table, two grid columns), returns rows. |
| `form_chrome_all` | read_form_docx.R:606 | 7 | C | Five chrome string lists, cached. |
| `form_block_words` | read_form_docx.R:660 | 14 | C | Normalized block word to block kind. |
| `form_block_kind` | read_form_docx.R:678 | 5 | C | Block kind a key cell opens. |
| `form_block_lang` | read_form_docx.R:687 | 5 | C | Chrome language of a block word. |
| `form_label_map` | read_form_docx.R:701 | 17 | C | Normalized label to field for one block kind. |
| `form_label_list` | read_form_docx.R:722 | 3 | C | Labels for error messages. |
| `form_label_of` | read_form_docx.R:729 | 4 | C | One label for error messages. |
| `form_vocabulary` | read_form_docx.R:737 | 25 | C | Closed vocabularies (yes/no/soft, quota actions, positions). |
| `form_after_patterns` | read_form_docx.R:766 | 21 | C | Regexes for "After <code>". |
| `form_type_labels` | read_form_docx.R:796 | 24 | C | Localized type label to kinds. |
| `form_is_other_word` | read_form_docx.R:824 | 3 | C | Is the line a reserved other word. |
| `form_parse_item` | read_form_docx.R:840 | 35 | C | One `code = label` / bare label / other line. |
| `form_parse_items` | read_form_docx.R:879 | 32 | C | One language's list, duplicates and other checks. |
| `form_parse_integer` | read_form_docx.R:915 | 19 | C | Whole number. |
| `form_canon_filter` | read_form_docx.R:948 | 26 | C | Canonical filter expression. |
| `form_parse_other_position` | read_form_docx.R:987 | 31 | C | Other position caption. |
| `form_parse_kind` | read_form_docx.R:1022 | 26 | C | Type cell to kind. |
| `form_parse_mandatory` | read_form_docx.R:1056 | 21 | C | Yes/no. |
| `form_resolve_key` | read_form_docx.R:1083 | 30 | C | Key cell to field + language suffix. |
| `form_block_entries` | read_form_docx.R:1117 | 72 | C | All rows of a block keyed by (field, language), with checks. |
| `form_set_languages` | read_form_docx.R:1193 | 33 | C | Reads the Languages row. |
| `form_lines_of` | read_form_docx.R:1230 | 6 | C | Lines of a field in a language. |
| `form_localized` | read_form_docx.R:1248 | 27 | C | Localizable text across languages. |
| `form_localized_items` | read_form_docx.R:1283 | 79 | C | Localizable option list across languages. |
| `form_build_survey` | read_form_docx.R:1368 | 11 | C | Survey fields. |
| `form_build_group` | read_form_docx.R:1383 | 12 | C | One group. |
| `form_build_question` | read_form_docx.R:1405 | 144 | C | One question. |
| `form_parse_settings` | read_form_docx.R:1570 | 77 | C | Settings row to attributes. |
| `form_check_count` | read_form_docx.R:1651 | 10 | C | Minimum list length. |
| `form_apply_exclusive` | read_form_docx.R:1665 | 32 | C | Marks exclusive options. |
| `form_build_quota` | read_form_docx.R:1701 | 30 | C | One quota. |
| `form_parse_quota_action` | read_form_docx.R:1735 | 19 | C | Quota action (terminate only). |
| `form_parse_condition` | read_form_docx.R:1758 | 21 | C | Quota condition `code = value`. |
| `form_kind_fields` | read_form_docx.R:1783 | 17 | C | Fields a kind accepts. |
| `form_new_ctx` | read_form_docx.R:1806 | 12 | C | Fresh parsing context. |
| `form_scan_body` | read_form_docx.R:1832 | 80 | R | Walks body children: tables, block boundaries, stray text. |
| `form_where` | read_form_docx.R:1916 | 12 | C | Block name for messages. |
| `form_title_code` | read_form_docx.R:1932 | 21 | C | Question code from the title row. |
| `form_parse` | read_form_docx.R:1959 | 174 | R | Orchestrates: parts, marker, chrome language, refusals, blocks, assembly. |
| `form_assemble` | read_form_docx.R:2153 | 56 | C | Calls `lss_spec()`, re-signals refusals as `lssdoc_bad_form_spec`. |
| `read_form_docx` | read_form_docx.R:2296 | 4 | R | Exported strict reader. |
| `check_form_docx` | read_form_docx.R:2334 | 14 | R | Exported collect-mode reader. |
| `form_check_result` | read_form_docx.R:2352 | 13 | C | Collector to data frame. |
| `print.lss_form_check` | read_form_docx.R:2371 | 32 | C | Print method. |
| `canonical_spec` | read_form_docx.R:2456 | 118 | C | Canonical spec for round-trip tests. |

Constants and data: `FORM_NS` (:37), `FORM_CHROME_LANGS` (:41),
`FORM_ACCENTS_FROM`/`_TO` (:46, :50), `FORM_LS_OTHER_DEFAULT` (:61),
`form_dict_cache` (:601), `form_field_defs` (:621), `FORM_SPEC_FIELDS` (:2136).

### Totals

| File | C | E | M | R |
|---|---|---|---|---|
| write_form_docx.R | 23 fn, 602 lines | 2 fn, 113 lines | 1 fn, 124 lines | 0 |
| read_form_docx.R | 53 fn, 1,338 lines | 0 | 0 | 12 fn, 471 lines |

All officer/flextable calls of the form sit in `form_block_table()`,
`form_add_block()` and `write_form_docx()`. The reader has none.

## Order of emission

`write_form_docx()` (write_form_docx.R:1150-1202), top to bottom of the body:

1. `officer::read_docx()` (:1150): officer's default template (styles, theme,
   numbering, comments, footnotes, settings parts; observed).
2. Document title paragraph (:1152-1159), `write_form_docx()`.
3. One empty paragraph (:1160), `write_form_docx()`.
4. Survey block table + two empty paragraphs (:1162-1164), `form_add_block()`
   with rows from `form_rows_for_survey()`.
5. For each group (:1165-1177): Group block + two empty paragraphs
   (`form_rows_for_group()`), then for each of its questions a Question block
   + two empty paragraphs (`form_rows_for_question()`, title value = code,
   title hint in template mode).
6. For each quota (:1178-1183): Quota block + two empty paragraphs
   (`form_rows_for_quota()`).
7. Core and custom document properties (:1185-1193).
8. Default section: page, margins, footer (:1194-1197).
9. Default language in `styles.xml` (:1200, `lss_q_set_styles_lang()`).
10. Post-processing of the body XML: language tags and `w:noProof` on runs,
    removal of the table marks (:1201, `lss_apply_proofing()`).
11. Save (:1202, `print(doc, target = path)`).

Observed body: `p p tbl p p tbl p p ... tbl p p sectPr`. The document ends
with two empty paragraphs after the last block, then `w:sectPr`.

Row order inside each block (from the row builders):

- Survey (write_form_docx.R:789-799): Title [lg] per language; Languages;
  Welcome text [lg] per language; End text [lg] per language.
- Group (:804-811): Title [lg]; Description [lg].
- Question (:617-724): Type; Mandatory (if `collects_response` and
  `mandatory_allowed`); Encrypted (if `collects_response`); Filter;
  Wording [lg]; Help [lg]; Options [lg] (if options required); Exclusive (if
  `exclusive_allowed`); Rows [lg]; Columns [lg]; Min. answers and Max. answers
  (if `max_answers_rule != "none"`); Position of other (if `other_allowed`);
  Settings (if the question has extra attributes, or always in template mode).
- Quota (:816-831): Name [lg]; Limit; Action (always the terminate word);
  Condition; Message [lg].

Localizable rows are always written for every declared language, even when
the value is empty (`form_localized_rows()` :479-494), so an empty Help [fr]
row exists for every question.

## Constructs

### 1. `doc-title` (document title paragraph)
- Producer: `write_form_docx()` write_form_docx.R:1151-1159.
- Calls: `officer::body_add_fpar(officer::fpar(lss_proofing_run(officer::ftext(...))))`.
- Run: font `theme$font_body` = Calibri; size `theme$size_heading1` = 14 pt
  (base 10 + 4, render_theme.R:77); bold TRUE; colour `theme$color_primary`
  = #133B52. Source: theme fields (render_theme.R:27, 61, 77).
- Language: `lss_proofing_run(..., role = languages[[1]])`. The first
  language's tag is the one `styles.xml` declares, so `lss_proofing_tag()`
  returns NULL (render_proofing.R:100) and no `w:lang` is ever written here.
- Paragraph properties: none set by lssdoc. Observed officer defaults on
  `fpar()`: `w:jc left`, `w:pBdr` four sides `none`, `w:spacing before=0
  after=0 line=240`, `w:ind left=0 right=0 firstLine=0`. No `w:pStyle`.
  Run also carries explicit `i=false`, `u=none`, `strike=false`, `szCs`.
- Text: `loc_text(spec$title, languages[[1]])` (:1151), the primary title.
- Reader: ignored (paragraphs before the first table are skipped,
  read_form_docx.R:1846).

### 2. `spacer-paragraph` (empty paragraph)
- Producer: `write_form_docx()` :1160 (one, after the title);
  `form_add_block()` :986-987 (two after every block).
- Calls: `officer::body_add_par(doc, "")`.
- Formatting: none set. Observed: `w:pStyle w:val="Normal"`, one run with
  an empty `<w:t xml:space="preserve"/>`.
- Purpose: structural (see Workarounds 1). The reader requires these to be
  textless (otherwise warning `lssdoc_form_stray_text`, read_form_docx.R:1848-1856).

### 3. `block-table`
- Producer: `form_block_table()` write_form_docx.R:847-952; inserted by
  `form_add_block()` :985 with `flextable::body_add_flextable(doc, ft, align = "left")`.
- Shape: `data.frame(key, value)` of `length(rows) + 1` rows (:849-852);
  header part deleted (`flextable::delete_part(ft, part = "header")`, :853),
  so there are no header rows and no `w:tblHeader`.
- Table properties:
  - layout fixed: `flextable::set_table_properties(ft, layout = "fixed")` (:934). Observed `w:tblLayout w:type="fixed"`.
  - alignment: `align = "left"` in `body_add_flextable` (:985). Observed `w:jc w:val="start"`.
  - widths: key column 1.60 in (constant, :935-936); value column
    `theme$content_width_in - 1.60` in (:937-939), where
    `content_width_in = lss_content_width_in("A4-portrait")` = 6.30 in
    (:1140, render_layout.R:160-168). Unit "in". Observed
    `w:gridCol 2304` and `6768` twips. No `w:tblW` observed.
  - no table style (`w:tblStyle`) observed; `w:tblLook firstRow=1 lastRow=0
    firstColumn=0 lastColumn=0 noHBand=0 noVBand=1` observed (flextable default).
  - `w:tblDescription` is written transiently by `lss_proofing_mark_rows()`
    (render_proofing.R:190-192) and removed before saving (render_proofing.R:264).
    None left in the observed file.
- Rows: observed `w:trHeight w:val="360" w:hRule="auto"` on every row
  (flextable default height, not set by lssdoc).
- Merged cells: none, by rule (:21-23, :843).
- Borders: `flextable::border_remove()` (:927), then
  - `thin` = `officer::fp_border(color = theme$color_grid, width = 0.5)` (:928): #D3DCE2, 0.5 pt;
  - `strong` = `officer::fp_border(color = theme$color_band_dark, width = 1)` (:929): #1F4E5F, 1 pt;
  - `border_outer(thin)` (:930), `border_inner_h(thin)` (:931),
    `vline(j = "key", thin)` (:932), `hline(i = 1, strong)` (:933).
  - Observed result: borders are per cell (`w:tcBorders`), no `w:tblBorders`;
    thin = `single sz=4 #D3DCE2`, strong = `single sz=8 #1F4E5F` on the bottom
    of row 1 and the top of row 2.
- Cell-wide formatting (all rows, `part = "body"`):
  - vertical alignment top: `flextable::valign(valign = "top")` (:924). Observed `w:vAlign top`.
  - horizontal alignment left: `flextable::align(align = "left")` (:925). Observed `w:jc left` on cell paragraphs.
  - padding 3 pt: `flextable::padding(padding = 3)` (:926). Observed: cell
    margins `w:tcMar` all `0 dxa`; the padding is rendered on the paragraph as
    `w:spacing before=60 after=60 line=240` and `w:ind left=60 right=60` (twips).
  - keep with next: `flextable::keep_with_next(ft, part = "body")` (:951), with
    `i = NULL`, i.e. every row including the last. Observed `w:keepNext` on
    every cell paragraph.
  - Observed paragraph-mark run properties in every cell (`w:pPr/w:rPr`):
    Arial, 11 pt, black, not bold (flextable defaults, not set by lssdoc).
  - Observed `w:pStyle Normal` on every cell paragraph, and `w:pBdr` four sides `none`.
  - Observed `w:pPr` child order: `pStyle, jc, keepNext, pBdr, spacing, ind, rPr`.
- Constants/theme: fills and fonts below come from `lss_render_theme()`
  (render_theme.R:19-87), called with the default `base_size = 10` (:1139).
  The form exposes no theme argument.

### 4. `title-row` (row 1 of every block)
- Producer: `form_block_table()` :870-888, fill :917, strong rule :933.
- Fill: both cells `theme$color_band_dark` = #1F4E5F (:917). Observed `w:shd val=clear color=auto fill=1F4E5F`.
- Key cell, one paragraph (`compose(i = 1, j = "key")`, :882-884):
  - run "block word": Calibri, `size_question` = 10 pt, bold, `color_white` #FFFFFF (:856-857). Text: `chrome$form_block_survey|group|question|quota` (:1164, 1169, 1174, 1182).
  - if `title_hint` (template mode, Question blocks only, :1175): a soft-return run (construct 8) with the block-word props, then a hint run Calibri 8 pt (`size_help`), italic, colour `theme$color_band` #E9F2F6 (:874-881). Text: `chrome$form_hint_code`.
- Value cell, one paragraph (:885-888): run Consolas (`font_code`), 10 pt, bold, white (:858-860). Text: `as.character(q$code)` for a Question block, `""` otherwise (an empty `w:t` run is still written; observed).
- Language roles: `c("chrome", "code")` (:945). Code column gets `w:noProof`.

### 5. `key-cell` (rows 2..n, column 1)
- Producer: `form_block_table()` :890-899, fill :919-920.
- Fill: `theme$color_band` #E9F2F6.
- Paragraph: one per cell.
- Run "key": Calibri 10 pt bold `color_primary` #133B52 (:861-862). Text: `r$key`, a chrome label, with ` [lg]` appended for localizable rows when the spec has several languages (`form_key_label()` :458-460).
- Optional hint (when `r$hint` non-empty): soft-return run with key props, then hint run Calibri 8 pt (`size_help`), italic, `color_muted` #6E6E6E (:863-864, :893-897). Hint texts come from chrome keys: `form_hint_type` (combined with the localized type label, :638-640), `form_yes_no_hint`, `form_hint_filter`, `form_hint_options`, `form_hint_exclusive`, `form_hint_rows`, `form_hint_columns`, `form_hint_answers`, `form_hint_other_position`, `form_hint_settings`, `form_hint_languages`, `form_hint_limit`, `form_hint_condition`. Only in template mode (`hints = TRUE`) except the Type hint, which is also gated by `hints` (:638).
- Language role: `"chrome"` (:947).

### 6. `value-cell` (rows 2..n, column 2)
- Producer: `form_block_table()` :900-913, fill :921-922.
- Fill: `theme$color_white` #FFFFFF.
- Paragraph: exactly one per cell; multiple values are runs separated by soft-return runs (:903-910).
- Run props, chosen per row by `r$mono` (:900):
  - `body_props`: Calibri 10 pt `color_text` #222222, not bold (:865).
  - `code_props`: Consolas 10 pt #222222 (:866-868).
- `mono = TRUE` rows: Type, Filter, Languages, Exclusive, Settings, quota Condition, and the Wording rows of an equation (:637, 656, 664-669, 684, 721, 795, 827).
- Text: `lss_form_sanitize(r$lines)` (:901). Empty value = one run with empty `w:t` (observed).
- Language role: `"code"` for mono rows, else the row's content language `r$lang`, else `"chrome"` (Mandatory/Encrypted yes-no, Min/Max answers, Position of other, Limit, Action) (:946-948).

### 7. Value vocabularies written into value cells
All from `lss_chrome_strings(lang)` or the spec:
- Type: `q$kind` (spec kind code, :637).
- Mandatory/Encrypted: `chrome$mandatory_yes` / `chrome$mandatory_no` (:646, 652).
- Filter: `q$relevance` or `""` (:545-551).
- Options/Rows/Columns: `code = label`; other option `chrome$form_other` or `chrome$form_other = label` (:521-540).
- Exclusive: codes, one per line (:683).
- Min/Max answers: numbers or `""` (:702-707).
- Position of other: `form_other_position_beginning|end|default` or `sprintf(form_other_position_after_fmt, code)` (:588-595).
- Settings: `name = value`, `name[lg] = value`, sorted by name (radix) (:743-781).
- Languages: `paste(languages, collapse = ", ")` (:794).
- Quota: limit number, `chrome$quota_action_terminate`, `question = code` (:822-827).

### 8. `soft-return-run`
- Producer: `form_block_table()` :878, :895, :906.
- Call: `flextable::as_chunk("\n", props = ...)`. Observed: a separate `w:r` with the same `w:rPr` holding `<w:br/>` (no `w:type`).
- Used between key and hint, and between values.

### 9. `run-language` and `run-noproof`
- Producer: `lss_proofing_mark_rows()` (render_proofing.R:179-194) at :950, applied by `lss_apply_proofing()` (render_proofing.R:211-273) at :1201.
- Effect: each run of a cell gets `<w:lang w:val="tag"/>` when the row/column role resolves to a tag different from the first language's; `"code"` roles get `<w:noProof/>`; then every run whose `w:rFonts/@w:ascii` is the code font (Consolas) gets `<w:noProof/>` unless code font = body font (render_proofing.R:266-271).
- Tags: `theme$lang_tags` from `lss_proofing_tags(proofing_lang, languages)` (:1146-1148); chrome tag via `lss_proofing_tag()` (render_proofing.R:84-101).
- Position in `w:rPr`: inserted before the first child that ranks later in `lss_rpr_order` (render_proofing.R:311-320, 328-335). Observed `noProof` between `b` and `u`; `lang` last.

### 10. `doc-properties`
- Producer: `write_form_docx()` :1185-1193, `officer::set_doc_properties()`.
- Core (`docProps/core.xml`): `dc:title` = primary survey title; `dc:subject` = `"lssdoc form"` (constant).
- Custom (`docProps/custom.xml`): `lssdoc-template-version` = `as.character(LSS_FORM_VERSION)` ("2", lss_defaults.R:64); `lssdoc-chrome-lang` = resolved chrome language. Observed as `<property fmtid="{D5CDD505-2E9C-101B-9397-08002B2CF9AE}" pid="2|3" name="..."><vt:lpwstr>...</vt:lpwstr></property>`.
- Observed but not set by lssdoc: `cp:lastModifiedBy` = the OS user name, `cp:revision` = 9, created/modified timestamps, empty creator/keywords/description/category.

### 11. `section`
- Producer: `write_form_docx()` :1194-1197, `officer::body_set_default_section(lss_render_section_props("A4-portrait", 1L, theme, header_titles = character(0)))` (render_layout.R:179-213).
- Page: `officer::page_size(width = 8.27, height = 11.69, orient = "portrait")` (render_layout.R:190). Observed `w:pgSz w=11909 h=16834 orient=portrait`.
- Margins: top/bottom 1.0 in, left/right `lss_margin_side_in` = 0.98 in (render_layout.R:141, 201-209), header 0.4, footer 0.4. Observed `w:pgMar top=1440 bottom=1440 left=1411 right=1411 header=576 footer=576 gutter=0`.
- Header: none (`lss_build_header()` returns NULL for no titles, render_layout.R:230).
- Footer: construct 12.
- Observed `w:type w:val="continuous"` and empty `w:cols` (officer).

### 12. `footer-page-counter`
- Producer: `lss_build_footer()` render_layout.R:255-272.
- One paragraph, right-aligned (`fp_par(text.align = "right")`): field `PAGE` (`officer::run_word_field`), text `/`, field `NUMPAGES`.
- Runs: Calibri, `size_meta` = 8 pt, `color_muted` #6E6E6E.
- Observed: complex fields (`fldChar begin` / `instrText` / `fldChar end`, all `w:dirty="true"`), no separate/result run; `w:pStyle Normal`.

### 13. `styles-default-language`
- Producer: `lss_q_set_styles_lang()` questionnaire_build.R:1400-1406, at :1200.
- Rewrites the first `<w:lang w:val="...">` of `word/styles.xml` (the `w:docDefaults`) to the first language's tag. Observed `<w:lang w:val="fr-CH" w:eastAsia="en-US" w:bidi="ar-SA"/>`.

### Not emitted
No bookmarks, hyperlinks, content controls, document protection, page or
section breaks inside the body, running header, numbering, images, comments,
`w:tblHeader` rows, or table style. The officer template ships
`comments.xml`, `footnotes.xml`, `numbering.xml` parts that the form leaves
unused (observed).

## Direct XML work

1. Table mark in `w:tblDescription` (render_proofing.R:179-194, called at
   write_form_docx.R:950): the per-row language roles are serialized as
   `lssdoc-lang-rows|tag,tag/tag,tag/...` into `ft$properties$word_description`,
   which flextable writes as the table's alternative text. Why: flextable
   writes no `w:lang` on runs, and `set_table_properties()` would reset other
   properties (render_proofing.R:129-134).
2. `lss_apply_proofing()` (render_proofing.R:211-273, called at :1201) edits
   `officer::docx_body_xml(doc)` in place with xml2: reads each mark, walks
   `w:tr`/`w:tc` (accounting for `w:gridBefore` and `w:gridSpan`), inserts
   `w:lang` or `w:noProof` into each run's `w:rPr` (creating `w:rPr` if absent)
   in schema order (`lss_proofing_set()`, render_proofing.R:287-322), removes
   the mark, then adds `w:noProof` to every run in the code font.
3. `to_wml.lssdoc_lang_run` (questionnaire_build.R:210-218): string
   substitution adding `<w:lang>` to an officer run. Reached through
   `lss_proofing_run()` for the title paragraph and footer, but in the form
   the title's role is the first language, so the method is never triggered
   for the form (render_proofing.R:100, 113-114).
4. `lss_q_set_styles_lang()` (questionnaire_build.R:1400-1406): regex `sub()`
   on the text of `word/styles.xml` in `doc$package_dir`, written back with
   `lss_write_lines()`. Why: officer's template declares en-US (comment at
   write_form_docx.R:1198-1199).

No XML is built as strings in write_form_docx.R itself, no `body_add_xml`,
and no post-processing of the saved zip.

## Reader contract

1. **Package access.** The file must be a zip (`utils::unzip(list = TRUE)`)
   containing `word/document.xml`; only that entry and `docProps/custom.xml`
   (if present) are extracted, by fixed path, not via relationships, and
   parsed with `xml2::read_xml()` (read_form_docx.R:324-359). Failures:
   `lssdoc_bad_form_file` (:326-336, 337, 340, 343, 352).
2. **Version marker.** `docProps/custom.xml` must hold an element with local
   name `property` and attribute `name="lssdoc-template-version"`; its trimmed
   text must be digits, between 1 and `LSS_FORM_VERSION` (2)
   (:367-375, 393-427). Missing or invalid: `lssdoc_bad_form_marker`.
3. **Chrome language.** Optional property `lssdoc-chrome-lang`; used if it is
   one of en/fr/de/es/it (:1962-1966); otherwise the language of the first
   block word (:1972-1975); default `en` (:1811-1812). It only sets the
   preferred dictionary and message language: keys of all five languages are
   accepted anyway (:695-717).
4. **Namespace.** XPath uses its own binding `w` to the WordprocessingML URI
   (:37), so the document's prefix does not matter.
5. **Whole-document refusals.** Any `w:ins`, `w:del`, `w:moveFrom`, `w:moveTo`
   (tracked changes) or `w:sdt`, `w:customXml` anywhere in `document.xml`:
   `lssdoc_bad_form_layout` (:440-459). Formatting-only revisions
   (`w:rPrChange`, `w:pPrChange`) are not looked for.
6. **Body walk.** `/w:document/w:body` must exist (`lssdoc_bad_form_file`,
   :1833-1837). Only direct children named `p` and `tbl` are considered
   (:1838-1859); `sectPr` and anything else is skipped. Tables nested in other
   structures (text boxes, `w:sdt`) are not seen.
7. **Paragraphs between tables.** Paragraphs before the first table are
   ignored (:1846). A non-empty paragraph after it triggers warning
   `lssdoc_form_stray_text` / `lssdoc_bad_form_note` and is ignored (:1847-1856).
8. **Table shape.** Per top-level table: no `.//w:tbl` inside (:570-575);
   exactly two `w:tblGrid/w:gridCol` (:576-582); each direct `w:tr` has no
   `w:gridSpan > 1`, `w:vMerge` or `w:hMerge` (:530-545) and exactly two
   direct `w:tc` (:546-552). All refusals `lssdoc_bad_form_layout`. Grid
   widths, row heights, borders, fills and fonts are not checked.
9. **Cell text.** Lines are read from the direct `w:p` children of `w:tc`
   (:470). Within a paragraph, descendants `w:t`, `w:br`, `w:cr`, `w:tab`,
   `w:sym`, `w:noBreakHyphen`, `w:softHyphen` are concatenated in document
   order (:492-520), so split runs, hyperlinks, smart tags and field results
   are read through. `w:br` without `w:type` or with `textWrapping` and `w:cr`
   are line breaks; page/column breaks are dropped; `w:tab` is a space;
   `w:sym` maps its hex `w:char`. A paragraph boundary is also a line
   (:461-466). Lines are cleaned by `form_clean_line()` (:87-100); value cells
   keep NBSP/U+202F (:554).
10. **Automatic numbering.** A value cell paragraph with
    `w:pPr/w:numPr/w:numId` other than 0 flags the cell (:474-478); a flagged
    non-empty field is refused `lssdoc_bad_form_layout` (:1157-1164).
    Numbering inherited through a paragraph style is not detected.
11. **Block boundaries.** A row opens a block when the first non-empty line
    of its key cell normalizes (`form_norm`) to a block word of any of the
    five chrome languages (:660-682, 1868-1881). A block is closed at every
    table boundary (:1864-1865), so row 1 of each table must be a title row,
    otherwise `lssdoc_bad_form_block` (:1882-1899). A title row in the middle
    of a table opens a new block (Word-merged tables tolerated, :1821-1829).
    No table at all: `lssdoc_bad_form_block` (:1905-1909).
12. **Title row value.** For a Question block, the first non-empty value line
    is the code, `^[A-Za-z][A-Za-z0-9]{0,19}$` (:1932-1952; empty:
    `lssdoc_bad_form_block`, invalid: `lssdoc_bad_form_value`). For other
    blocks the value cell must be empty (`lssdoc_bad_form_block`, :2065-2071).
    Duplicate code: `lssdoc_bad_form_value` (:2048-2058).
13. **Block order.** First block must be Survey and appear once
    (:2021-2043); a question needs a preceding Group block (:2099-2106); a
    group needs at least one question (:1987-2002); no Survey block at all:
    `lssdoc_bad_form_block` (:2123-2128).
14. **Keys.** Only the first non-empty line of the key cell is read (hints
    after a soft return or in later paragraphs are discarded, :1084-1086). A
    `[code]` suffix is split off (:237-247); the label is matched,
    case/accent/quote/trailing-punctuation insensitive, against the labels of
    `form_field_defs` (:621-655) in all five chrome languages (:701-717).
    Unknown key, value without key, suffix on a non-localizable field,
    undeclared language, duplicate (field, language): `lssdoc_bad_form_key`
    (:1089-1109, 1140-1174). A row with empty key and empty value is skipped
    (:1088). Row order inside a block does not matter.
15. **Line counts.** Fields of kind `"one"` must have at most one non-empty
    line (`lssdoc_bad_form_value`, :1175-1181). Empty lines are dropped
    before counting (:1087).
16. **Value parsing.** Languages row: codes split on `,`, `;` or space,
    `^[a-z]{2,3}(-[A-Za-z0-9]+)?$` after head lower-casing (:1193-1225).
    Option/row/column lines: `code = label` when the left side is one token
    of `[A-Za-z0-9]{1,20}`, bare label otherwise, reserved other words
    (`lss_other_keywords()`) (:840-910); translations must line up with the
    primary language (:1283-1361). Type: kind code, or a localized label naming
    exactly one kind (:1022-1047). Yes/no vocabularies (:737-761, 1056-1076).
    Filter: canonicalized, keywords lower-cased, other word to `autre`, `≥ ≤ ≠`
    mapped (:948-973). Position of other (:987-1017). Integers `^[0-9]+$`
    (:915-933). Settings `name = value`, `name[lg] = value` (:1570-1646).
    Quota condition `^([A-Za-z][A-Za-z0-9]*)\s*=\s*([A-Za-z0-9-]+)$`
    (:1758-1778); action terminate only (:1735-1753). Equation text:
    quotes straightened inside braces (:1438-1441, 1531-1534). All refusals
    `lssdoc_bad_form_value` or `lssdoc_bad_form_key`.
17. **Kind applicability.** A row that does not apply to the kind is
    tolerated while empty, refused `lssdoc_bad_form_key` when it has text
    (:1418-1430). Missing Encrypted row reads as the default (version-1 forms,
    :1450-1457).
18. **Assembly.** Pieces go to `lss_spec()`; its `lssdoc_bad_spec` is
    re-raised as `lssdoc_bad_form_spec` (also `lssdoc_bad_form`,
    `lssdoc_bad_spec`) with the parent kept (:2153-2208).
19. **Error classes.** Every refusal carries `lssdoc_bad_form` plus one of
    `_file`, `_marker`, `_layout`, `_block`, `_key`, `_value`, `_spec`
    (:265-275, 2279-2283). `check_form_docx()` collects them (:2334-2347);
    file, marker and document-wide refusals stay fatal (:2310-2315).
20. **What it never reads.** Styles, fonts, colours, fills, borders, widths,
    `w:tblLook`, `w:tblDescription`, header/footer, core properties,
    comments part, attribute order, run properties. Comment anchors
    (`w:commentRangeStart`, `w:commentReference`) and bookmarks carry no
    `w:t` and are passed over silently (inferred from the XPath at :493-497;
    not stated in a comment).

**Dependence on what officer/flextable write implicitly.** The reader relies
on no style, table property or attribute order. Two implicit outputs matter:
(a) `w:tblGrid` with exactly two `w:gridCol` per table, which flextable
writes and the reader requires (:576-582); (b) the custom property part at
the fixed path `docProps/custom.xml`, which officer writes and also declares
in the package relationships and content types. The reader reads the part
by path, so a file without those declarations still reads when fresh. But
whether Word or LibreOffice keep an undeclared part on save was not tested
here (see Open questions). The soft returns flextable emits as `<w:br/>`
without a type are what the reader expects for multi-value cells.

## Contract version

- Constant `LSS_FORM_VERSION <- 2L` (lss_defaults.R:64), with the rule for
  bumping it (lss_defaults.R:53-63): versions only add; a later version is
  refused.
- Written by `write_form_docx()` as the custom document property
  `lssdoc-template-version`, value `"2"` (write_form_docx.R:1188-1191),
  alongside `lssdoc-chrome-lang` (:1191). Observed type `vt:lpwstr`, `pid` 2
  and 3, the standard custom-properties `fmtid`.
- Read by `form_marker()` (read_form_docx.R:393-427) via
  `form_custom_property()` (:367-375): XPath
  `//*[local-name()='property'][@name='lssdoc-template-version']`, text
  trimmed; must match `^-?[0-9]+$` and lie in `1..LSS_FORM_VERSION`. Missing:
  `lssdoc_bad_form_marker` with advice to regenerate; above current: advice to
  update lssdoc. The version is stored in `ctx$version` (:1961) but no later
  code branches on it.

## Workarounds to keep

Writer:
1. Two empty paragraphs between blocks: "Word merges two tables that touch
   into a single table when the document is saved" (write_form_docx.R:13,
   975-979, 986-987).
2. No merged cells: the parser refuses `w:gridSpan` and `w:vMerge`
   (write_form_docx.R:21-23, 843).
3. Soft returns as the multi-value separator because "flextable emits one
   paragraph per cell" (write_form_docx.R:17-20); hence a line break in a
   single-line field is refused (:401-418). A native writer could use
   paragraphs; the reader accepts both.
4. Hints in the key cell after a soft return, never in the value cell, so the
   reader's first-line rule drops them (write_form_docx.R:14-16, 870-872).
5. Title-row hint in `color_band`, because muted grey would not read on the
   dark band (write_form_docx.R:870-872).
6. Control characters: tab to one space (Word stores an invisible jump),
   CR dropped, other C0 dropped because "flextable would emit invalid XML and
   Word would refuse the file" (write_form_docx.R:954-973).
7. Wording row keyed `form_wording`, not `item_question`, because the latter
   equals the block word in English and French and would open a block inside
   a block (write_form_docx.R:657-660).
8. Type value is the kind code, the localized label only a hint, because the
   label is many-to-one (write_form_docx.R:626-633).
9. Unset other position written as what LimeSurvey 7.14.0 applies
   ("default" on L/!, "end" otherwise), with source references
   (write_form_docx.R:553-571, 573-583).
10. Settings values with line breaks become spaces, with warning
    `lssdoc_form_setting_newline` (write_form_docx.R:753-760).
11. Language tags through a `w:tblDescription` mark because flextable writes
    no `w:lang` on a run and `set_table_properties()` would reset other
    properties (render_proofing.R:129-134).
12. officer's `w:rPr` child order (`rFonts i b u strike sz szCs color`) is not
    schema order but Word opens it; lssdoc leaves it and inserts its own
    elements in schema position (render_proofing.R:280-283).
13. officer template declares en-US in styles; replaced by the first content
    language (write_form_docx.R:1198-1199, questionnaire_build.R:1394-1396).
14. Header returns NULL rather than an empty block list because "officer
    chokes on an empty header_default" (render_layout.R:227-229).

Reader:
15. Own namespace binding survives LibreOffice renaming prefixes
    (read_form_docx.R:34-36).
16. `local-name()` for the custom property: default namespace (xml2 calls it
    `d1`) and LibreOffice prefixes (read_form_docx.R:361-365).
17. Fixed transliteration table instead of `iconv(ASCII//TRANSLIT)`, which is
    platform-dependent (read_form_docx.R:43-45).
18. Word capitalizes the first letter of a table cell: keys and closed
    vocabularies case-insensitive (:22-27), language code head lower-cased
    (:219-232), filter keywords lower-cased (:937-956), setting name first
    letter lower-cased (:1594-1596).
19. Word French typography and pasted text: NBSP/U+202F before punctuation,
    fullwidth `=`, zero-width characters (:71-100); trailing colon or period
    after a key, including "Réponses max. :" (:199-204).
20. Word AutoFormat curls quotes and uses guillemets: straightened only inside
    equation braces and the `equation` setting (:102-120, 122-169).
21. Word fragments runs at spell-check/formatting boundaries: text is all
    `w:t` descendants concatenated (:486-491).
22. Enter and Shift+Enter both mean next value (:461-466).
23. Pasting a block makes Word merge tables: a title row opens a block
    mid-table; the converse (a table not starting with a title row) is
    refused (:1821-1829).
24. Tracked changes and content controls refused whole-document, because a
    text-only read would show a state nobody sees (:431-439).
25. Word's automatic list numbering keeps numbers out of the text: refused
    (:1157-1164); `numId 0` (numbering switched off) is accepted (:476-477).
26. Tools that strip properties (Document Inspector, Google Docs, online
    converters) are named in the marker error (:396-404).
27. LimeSurvey's own caption "Before 'No Answer'" in five languages accepted
    for the default position (:52-67); German "Sonstige" besides
    "Sonstiges" (write_form_docx.R:505-506).

## Open questions

1. `flextable::keep_with_next(ft, part = "body")` with `i = NULL` sets
   `w:keepNext` on every row, including the last (observed). The last row is
   thus kept with the following empty paragraph. Whether that is intended is
   not stated in the code.
2. Every cell paragraph carries a paragraph-mark `w:rPr` of Arial 11 pt black
   (flextable defaults, observed), which can set the height of the line of an
   empty cell. lssdoc does not set it; a native writer that drops it or
   chooses Calibri 10 may change row heights slightly.
3. `w:trHeight 360 auto` (0.25 in minimum) on every row and the absence of
   `w:tblW` are flextable defaults (observed), not lssdoc decisions.
4. Table `w:jc w:val="start"` (observed from `align = "left"`): fine in Word;
   behaviour in older LibreOffice versions not checked here.
5. flextable writes `w:pPr` children as `pStyle, jc, keepNext, pBdr, spacing,
   ind` (observed), which is not the schema order of `CT_PPr` (`jc` comes
   after `ind`). Word opens it; whether any validator or LibreOffice cares is
   unknown.
6. `cp:lastModifiedBy` is the OS user name and `cp:revision` 9 (observed),
   inherited from officer, not set by lssdoc. Relevant to the
   confidentiality constraint of the package.
7. The reader reads `docProps/custom.xml` by path. If a native writer
   forgets the relationship in `_rels/.rels` or the override in
   `[Content_Types].xml`, the fresh file still reads, but an editor may drop
   the part on save. Not tested.
8. `form_para_lines()` collects `.//w:t` under a paragraph; inside an
   `mc:AlternateContent` both `mc:Choice` and `mc:Fallback` text would be
   concatenated. No comment addresses it.
9. Numbering applied through a paragraph style (no `w:numPr` on the
   paragraph itself) is not detected by `form_cell_lines()` (:474).
10. `word/settings.xml` was not inspected: what officer's template declares
    there (compatibility mode, `w:themeFontLang`, proofing state) is not
    known from this inventory.
11. The officer template's unused parts (`comments.xml`, `footnotes.xml`,
    `numbering.xml`, `webSettings.xml`, theme) are carried into the form; the
    reader needs none of them.
12. `ctx$version` is stored (read_form_docx.R:1961) but never consulted:
    version 1 and 2 forms go through identical code paths.
