# Inventory: questionnaire renderer

Scope: `R/render_questionnaire.R`, `R/questionnaire_build.R`,
`R/questionnaire_text.R`, `R/item_numbers.R`. Calls into other files
were followed only to know what they emit (`render_theme.R`,
`render_utils.R`, `render_layout.R`, `render_toc.R`, `render_proofing.R`,
`lss_pdf.R`, `write_lss.R`).

Abbreviations: `QB` = `R/questionnaire_build.R`, `QT` =
`R/questionnaire_text.R`, `RQ` = `R/render_questionnaire.R`, `IN` =
`R/item_numbers.R`. `base` = `base_size` (integer, 7 to 16, default 10,
validated by `lss_validate_base_size()`, `render_theme.R:241`).
`P$x` = the text property `x` of `lss_q_props()` (QB:154).

## Functions

Class convention. C: builds no officer object, neither directly nor
through `lss_q_run()`. E: its job is to build officer objects or edit
document XML. M: computes content and builds officer objects (runs via
`lss_q_run()`, `officer::run_tab()`, images, links) in the same body.

| Name | file:line | Lines | Class | Role |
|---|---|---|---|---|
| `render_questionnaire` | RQ:172 | 201 | C | Public entry: rejects old arguments, validates every argument, dispatches to the docx or pdf path |
| `.render_questionnaire_pdf` | RQ:378 | 6 | C | Renders a temp .docx, then converts it with LibreOffice (`.docx_to_pdf`) |
| `.render_questionnaire_docx` | QB:16 | 67 | M | Orchestrates context, body plan, top plan, translation warning, emit, save (`print(doc, target)`), optional update-fields injection |
| `lss_q_context` | QB:93 | 49 | C | Builds the shared environment: model, numbers, theme, chrome, language tags, switches, counters |
| `lss_q_props` | QB:154 | 26 | E | Builds the 17 `officer::fp_text` run properties |
| `lss_q_run` | QB:189 | 9 | E | One `officer::ftext` run, subclassed `lssdoc_lang_run` when it must declare a language |
| `to_wml.lssdoc_lang_run` | QB:210 | 9 | E | S3 method: inserts `<w:lang>` into the run XML officer writes |
| `lss_q_pick` | QB:231 | 15 | C | Text in content language, else base language with missing mark |
| `lss_q_attr` | QB:255 | 25 | C | Localized question attribute (prefix, suffix, tip, headers) with fallback |
| `lss_q_survey_text` | QB:284 | 16 | C | Survey-level text (description, welcome, notice, end text) with fallback |
| `lss_q_title` | QB:305 | 7 | C | Document title: argument, else survey title, else "(untitled survey)" |
| `lss_q_para` | QB:323 | 6 | C | Constructor of a plan paragraph (runs, kind, w, top, keep, justify, fp, bookmark, text) |
| `lss_q_keep_chain` | QB:333 | 4 | C | Sets keep-with-next on all paragraphs of a list but the last |
| `lss_q_missing_run` | QB:341 | 4 | E | The " (not translated)" mark run |
| `lss_q_plan_body` | QB:352 | 120 | M | Plans front matter, groups, questions, end text, quotas; builds TOC entries |
| `lss_q_consent_label` | QB:487 | 13 | C | Consent box label block when LimeSurvey draws the box |
| `lss_q_quota_paras` | QB:514 | 61 | M | Plans the quotas section |
| `lss_q_section_paras` | QB:579 | 9 | M | Heading plus blocks of a front or end section |
| `lss_q_block_paras` | QB:599 | 29 | M | Paragraphs of a text block, tag in left column of the first |
| `lss_q_question` | QB:634 | 99 | M | Question line and everything under it |
| `lss_q_item` | QB:737 | 6 | C | Constructor of an option item |
| `lss_q_answer_items` | QB:747 | 11 | C | Answer options of one scale as items |
| `lss_q_subq_items` | QB:763 | 15 | C | Subquestions of one scale as items, with their filter |
| `lss_q_group_filter_para` | QB:790 | 12 | M | Group condition paragraph under the group heading |
| `lss_q_array_filter_paras` | QB:815 | 20 | M | Array filter paragraphs |
| `lss_q_other_item` | QB:841 | 10 | C | The "Other" option item |
| `lss_q_builtin_items` | QB:861 | 5 | C | Built-in options for types C, E, Y, G |
| `lss_q_item_runs` | QB:876 | 24 | M | Runs of one option line |
| `lss_q_option_paras` | QB:909 | 33 | M | Option list: abridging, code column width, one line per option, total line |
| `lss_q_row_prefix` | QB:950 | 9 | M | "For each row:" style line |
| `lss_q_open_runs` | QB:964 | 15 | M | Runs after "Answer:" (prefix, [type], suffix) |
| `lss_q_points_para` | QB:988 | 4 | M | "1 2 3 4 5" line |
| `lss_q_cell_text` | QB:1003 | 16 | C | What a cell of a ; or : array takes |
| `lss_q_open_key` | QB:1023 | 12 | C | Chrome key for an open answer by type |
| `lss_q_body` | QB:1039 | 87 | M | What a question asks, by type |
| `lss_q_plan_top` | QB:1131 | 88 | M | Plans logo, title, subtitle, legend, TOC |
| `lss_q_heading_style` | QB:1224 | 3 | C | Id and name of the heading style |
| `lss_q_emit` | QB:1239 | 89 | E | Computes left column width, creates the docx, writes every paragraph, section, header, footer, post-edits |
| `lss_q_ppr_add` | QB:1337 | 25 | E | Inserts a child into `w:pPr` in CT_PPr order |
| `lss_q_finish_paragraphs` | QB:1371 | 20 | E | Adds `keepLines` everywhere and `suppressAutoHyphens` to non-justified paragraphs |
| `lss_q_set_styles_lang` | QB:1400 | 7 | E | Rewrites the docDefaults language in `styles.xml` |
| `lss_q_blank` | QT:9 | 3 | C | Missing or blank test |
| `lss_q_clean` | QT:21 | 9 | C | HTML to one-line plain text, optional French typography |
| `lss_q_french` | QT:52 | 19 | C | French no-break spaces, typographic apostrophe, digit groups, %, currency |
| `lss_q_html_paras` | QT:82 | 31 | C | HTML to list of paragraphs (text, bold), list markers |
| `lss_q_strip_code` | QT:122 | 10 | C | Drops a numeric code repeated at the end of a label |
| `lss_q_proofing_lang` | QT:144 | 14 | C | Content language tag for Word |
| `lss_q_chrome_tag` | QT:166 | 7 | C | Language tag of chrome runs, or NULL |
| `lss_q_filter_unsimplified` | QT:184 | 6 | C | Whether a humanized filter still has EM syntax |
| `lss_q_filter` | QT:199 | 14 | C | Question/subquestion filter text ("if ..." or "filtered") |
| `lss_q_abridge` | QT:226 | 8 | C | Which options of a long list are printed |
| `lss_q_legend` | QT:249 | 34 | C | Legend sentence under the title |
| `lss_q_text_width` | QT:294 | 22 | C | Width of widest string in points (gdtools or estimate) |
| `lss_q_margin_width` | QT:327 | 8 | C | Left column width in points |
| `lss_q_code_width` | QT:343 | 4 | C | Code column width in points |
| `lss_q_or` | QT:351 | 3 | C | First value or default |
| `lss_item_numbers` | IN:30 | 40 | C | Numbers table (qid, code, status, hidden, no, label) |
| `lss_item_label` | IN:90 | 13 | C | Number label of a question or sub-item (not called by this renderer) |
| `lss_question_hidden` | IN:116 | 12 | C | Hidden attribute test |
| `lss_question_encrypted` | IN:146 | 6 | C | Encrypted flag test (not called by this renderer) |
| `lss_item_heading_text` | IN:161 | 11 | C | Card heading "28. code" (not called by this renderer) |
| `lss_no_width` | IN:191 | 11 | C | No-cell width estimate for cards/table (not called by this renderer) |
| `lss_cards_subitem_count` | IN:214 | 30 | C | Sub-item count of cards (not called by this renderer) |
| `lss_cards_widest_label` | IN:261 | 27 | C | Widest card label (not called by this renderer) |

Totals: 64 functions, 1628 lines. C: 41 functions, 762 lines. E: 8
functions, 189 lines. M: 15 functions, 677 lines.

## Order of emission

### `render_questionnaire()` (RQ:172)

Validates, then `do.call()` of `.render_questionnaire_docx` or
`.render_questionnaire_pdf` (RQ:365-371). The PDF path writes the .docx
to a temp file and converts it (RQ:378-383); the document content is
identical.

### `.render_questionnaire_docx()` (QB:16)

Two passes. The body is planned first (QB:42) because the top block
needs the counts and TOC entries collected while planning the body
(legend, TOC). Then the top is planned (QB:50). `lss_q_emit()` writes
`c(top, body$paras)` in that order (QB:68).

Document top to bottom:

1. Logo image paragraph, if `logo` (`lss_q_plan_top`, QB:1137-1143).
2. Title paragraph (`lss_q_plan_top`, QB:1144-1147).
3. Subtitle paragraph (`lss_q_plan_top`, QB:1148-1154).
4. Legend paragraph (`lss_q_plan_top`, QB:1155-1163).
5. If `show_toc` and at least 2 groups were printed: TOC title
   paragraph, then one TOC entry paragraph per section and group, in
   body order (`lss_q_plan_top`, QB:1164-1216).
6. Front sections (`lss_q_plan_body` -> `lss_q_section_paras`, QB:410-414):
   a. "Welcome" section, if description or welcome text is non-empty:
      heading, then the description block paragraphs, then the welcome
      block paragraphs (QB:366-376, `lss_q_block_paras`).
   b. "Consent" section, if `show_consent` and consent present:
      heading, notice block paragraphs, then consent label block
      paragraphs (QB:377-395).
7. For each group with at least one question (`lss_q_plan_body`,
   QB:416-456):
   a. Group heading (QB:426).
   b. Group filter paragraph, if codes shown and group has a condition
      (`lss_q_group_filter_para`, QB:428-429).
   c. Group description paragraphs, if `show_group_description`
      (`lss_q_block_paras`, QB:430-439).
   d. For each question (`lss_q_question`, QB:440-443), skipped when
      hidden and `show_hidden = FALSE`:
      - question line (QB:730);
      - for an asked question only: help paragraph, validation tip
        paragraph (QB:696-711), array filter paragraphs
        (`lss_q_array_filter_paras`, QB:712), then the body by type
        (`lss_q_body`, QB:713), which is a sequence of option lines,
        row prefix lines, points lines, an answer line, and an
        abridged-total line.
8. End text section, if `show_endtext` and non-empty: heading, then the
   end text block paragraphs (QB:457-462).
9. Quotas section, if `show_quotas` and quotas exist: heading, then per
   quota a name line, a "when full" line and, if any, a message line
   (`lss_q_quota_paras`, QB:463-469, QB:514-574).
10. Post-processing of body XML: `keepLines` and `suppressAutoHyphens`
    (`lss_q_finish_paragraphs`, QB:1292); `noProof` on PAGEREF runs
    (`lss_toc_page_noproof`, QB:1293).
11. Default section with page size, margins, headers and footers
    (`lss_q_emit`, QB:1295-1324).
12. `styles.xml` language rewrite (`lss_q_set_styles_lang`, QB:1325).
13. Save (`print(doc, target = output)`, QB:69).
14. If `toc_page_numbers`: zip post-processing, `updateFields` and
    `w:dirty` (`lss_inject_update_fields`, QB:73).

Before writing paragraphs, `lss_q_emit` sets settings and the heading
style (QB:1248-1258), see Constructs.

## Constructs

Common to every run: `officer::fp_text(font.family, font.size, color,
bold, italic)` (QB:157). Unset fp_text arguments keep officer defaults
(not underlined, baseline, no shading). Sizes are integer points.
Common to every paragraph that has an `fp_par`: officer defaults for
everything not listed (line spacing 1, no borders, no shading,
right indent 0). Every body paragraph also gets `w:keepLines`, and
`w:suppressAutoHyphens` unless justified (QB:1371-1390).

### Run properties (`lss_q_props`, QB:154-179)

All use `theme$font_body` (default "Calibri", `render_theme.R:61`,
overridable by `font`, QB:111) except `var`.

| Name | Size | Colour (theme field, default) | Bold | Italic | Font |
|---|---|---|---|---|---|
| title | base+6 | color_primary #133B52 | yes | no | body |
| sub | base+1 | color_primary | no | no | body |
| note | base-1 | color_note #5B5B5B | no | no | body |
| group | base+3 | color_primary | yes | no | body |
| num | base | color_primary | yes | no | body |
| q | base | color_text #222222 | no | no | body |
| shown | base | color_note | no | no | body |
| shown_bold | base | color_note | yes | no | body |
| tag | base-2 | color_muted #6E6E6E | no | no | body |
| var | base-2 | color_muted | no | no | `theme$font_code` ("Consolas", `font_code`) |
| opt | base-1 | color_text | no | no | body |
| code | base-2 | color_muted | no | no | body |
| hint | base-1 | color_note | no | yes | body |
| help | base-1 | color_note | no | no | body |
| running | base-2 | color_muted | no | no | body |
| toc_title | base | color_primary | yes | no | body |
| toc | base | color_accent #3A7C8C | no | no | body |

Colours `primary`, `accent`, `text`, `muted` can be overridden by
`colors` (QB:113, `render_theme.R:202`). `color_note` cannot: it is not
in the allowed names.

### Run language (`lss_q_run`, QB:189; `to_wml.lssdoc_lang_run`, QB:210)

- A run built with `chrome = TRUE` gets `w:lang w:val=ctx$chrome_tag`
  when `chrome_tag` is not NULL, i.e. when the chrome language differs
  from the primary subtag of the content tag (QT:166-172). The tag is
  `lss_q_proofing_lang(chrome_lang)`: `fr-FR`, `de-DE`, `it-IT`,
  `es-ES`, `en-GB` (QT:154-156).
- A run built with `lang =` gets that tag: used for built-in labels
  (yes/no, Other, ...) when lssdoc has no strings for the content
  language (`ctx$builtin_tag`, QB:127, QB:847-848, QB:863).
- Content runs carry no `w:lang`: they inherit the document default set
  in `styles.xml` (see Direct XML work).

### Settings and style

- `settings-autohyphenation`: `officer::docx_set_settings(doc,
  auto_hyphenation = TRUE)` (QB:1249). Constant.
- `style-question-group`: `officer::docx_set_paragraph_style()`
  (QB:1250-1258). Style id `lssdocQuestionGroup`, name "Question group"
  (QB:1225), based on "Normal". Paragraph: spacing before 16 pt, after
  3 pt, keep-with-next, bottom border colour `color_primary`, width 1
  (pt; fp_border default style solid). Text: `P$group`. The name is
  load-bearing: the running header's STYLEREF field names it.
- `settings-update-fields`: only with `toc_page_numbers = TRUE`,
  `<w:updateFields w:val="true"/>` in `settings.xml` plus `w:dirty="1"`
  on every field begin in document, header and footer parts
  (`lss_inject_update_fields`, QB:73, `render_layout.R:20-92`).
- No document properties (core.xml title, author) are set. The officer
  default template (`officer::read_docx()`, QB:1248) supplies all other
  styles, fonts of docDefaults and settings.

### Section, header, footer (`lss_q_emit`, QB:1295-1324)

- `section-default`: `officer::body_set_default_section(doc,
  officer::prop_section(...))`. Page size `officer::page_size(width =
  8.27, height = 11.69, orient = "portrait")` inches (A4), constants.
  Margins `officer::page_mar(top = 1.0, bottom = 1.0, left =
  lss_margin_side_in, right = lss_margin_side_in, header = 0.4,
  footer = 0.4, gutter = 0)` inches; `lss_margin_side_in` = 0.98
  (`render_layout.R:141`). One section only.
- `header-default`: one paragraph, right-aligned
  (`fp_par(text.align = "right")`), one field `officer::run_word_field(
  'STYLEREF "Question group"', prop = P$running)` (QB:1313-1318). It
  shows the text of the last group or section heading on the page.
- `header-first`: one paragraph with an empty run `officer::ftext("",
  prop = P$running)` (QB:1319-1321). First page has no running header.
- `footer-default` and `footer-first`: the same block (QB:1296-1305,
  1322-1323). One paragraph with a right tab stop at
  `theme$content_width_in` (6.30 in, `render_theme.R:53`,
  `officer::fp_tabs(officer::fp_tab(pos = width, style = "right"))`).
  Runs: document title truncated to 80 characters with "..."
  (`lss_truncate_title`, `render_utils.R:282`), via `lss_q_run` without
  chrome; a tab (`officer::run_tab()`); field `PAGE`; literal "/" via
  plain `officer::ftext` (no lang); field `NUMPAGES`. All `P$running`.

### Top block (`lss_q_plan_top`, QB:1131-1218)

Kind "free": the paragraph uses its own `fp` (QB:1276).

- `logo`: `officer::external_img(src = logo, width = logo_width, height
  = logo_height)` inside an fpar (QB:1138-1142); inches, defaults 1.5 x
  0.75 (arguments). Paragraph `fp_par(padding.bottom = 6)`: space after
  6 pt. No alt text is passed.
- `title`: one run `P$title`, text `doc_title` (argument `title`, else
  survey title `surveyls_title` in content language, else base
  language, else constant "(untitled survey)", QB:305-311). Paragraph
  space after 2 pt (QB:1146). If the title came from the base language
  it is recorded as missing but no mark is printed (only `$text` is
  used, QB:309).
- `subtitle`: one run `P$sub`. Text: argument `subtitle` (content
  language, no lang tag), else chrome `questionnaire_title` (chrome run)
  (QB:1148-1152). Space after 6 pt.
- `legend`: one chrome run `P$note`, text from `lss_q_legend()`
  (QT:249-282): `q_legend_in_fmt` with counts of questions and groups
  (`q_n_question_1/_n`, `q_n_group_1/_n`), then counts of displays,
  computed and hidden above zero (`q_n_display_*`, `q_n_computed_*`,
  `q_n_hidden_*`), joined by ", " and `q_and`, then ".", then
  `q_legend_codes` (if codes shown), `q_legend_mandatory` (if any
  mandatory question printed), `q_legend_soft` (if any soft mandatory),
  `q_legend_language_fmt` with the content language code (if the survey
  has several languages). Space after 4 pt (QB:1162).
  The question count is all asked questions of the survey
  (`ctx$count$questions`, QB:136), not only those printed; the other
  counts are what the plan printed.
- `toc-title`: one chrome run `P$toc_title`, chrome `toc_title`. Space
  before 8 pt, after 2 pt (QB:1165-1168).
- `toc-entry` (without page numbers, QB:1203-1214): an internal
  hyperlink `officer::hyperlink_ftext(href = "#<bookmark>", text =
  name, prop = P$toc)`; when the entry is a chrome section (welcome,
  consent, end, quotas) and `chrome_tag` is set, the link is subclassed
  `lssdoc_lang_run` and gets `w:lang` (QB:1176-1179). Then, if the
  entry has a range: tab + chrome run `P$running` with
  `q_toc_question_fmt` (one number) or `q_toc_questions_fmt` (min, max)
  (QB:447-453). Paragraph: space before 1, after 1 pt, one left tab
  stop at `col` inches (see Layout). Name: group name in content
  language (fallback base, else "Group <gid>"), or section chrome.
- `toc-entry-paged` (with `toc_page_numbers`, QB:1180-1201): as above,
  plus tab + `PAGEREF <bookmark> \h` field in `P$running`
  (`lss_toc_page_field`, `render_toc.R:700`). Tab stops: left at `col`
  (only when there is a range) and right at `content_width_in` with dot
  leader (`lss_toc_page_tab`, `render_toc.R:670`). The field runs get
  `w:noProof` later.

### Headings (kind "heading")

Written by `officer::body_add_fpar(doc, fpar(runs), style = "Question
group")` (QB:1281-1283), then `lss_set_outline_level(doc, 1L)` writes
`w:outlineLvl w:val="0"` (QB:1284, `render_utils.R:202`), then
`officer::body_bookmark(doc, bookmark)` (QB:1285). Runs carry `P$group`
directly in addition to the style.

- `heading-group`: text group name in content language, else base
  language with missing mark run, else "Group <gid>" (English constant)
  (QB:420-427). Bookmark `lssdoc_group_<gi>` where `gi` is the index of
  the group in the model, counting groups with no question
  (`render_utils.R:139`).
- `heading-section`: chrome run (QB:580-583). Names: chrome
  `q_section_welcome`, `consent_title`, `q_section_end`. Bookmarks
  `lssdoc_section_welcome`, `_consent`, `_end`.
- `heading-quotas`: chrome run `quotas_title`, bookmark
  `lssdoc_section_quotas` (QB:526-530).

### Body paragraphs by layout kind (`fp_for`, QB:1259-1278)

`M` = left column width in points (Layout). Units of `fp_par` paddings
and `hanging` are points.

- kind "q": space before `top` (default 8), after 1; left indent `M`,
  hanging `M` (first line starts at 0, the tab reaches `M`);
  keep-with-next = `keep`; alignment "justify" if `justify` else
  "left" (QB:1263-1267).
- kind "line": space before 0, after 0; left indent `M + w`, hanging
  `w` (first line at `M`, the code, then the tab reaches `M + w`);
  keep-with-next = `keep`; alignment left (default) (QB:1268-1271).
- kind "hint": space before `top` (default 0), after 0; left indent
  `M`; no hanging; keep-with-next = `keep`; alignment left
  (QB:1272-1275).

No explicit tab stops in "q" and "line": the tab after the left column
or the code lands on the hanging indent.

Constructs of kind "q":

- `question-line` (asked, QB:673-684, 730): runs: number `P$num`
  (computed, `numbers$no`); tab; question text `P$q` (survey
  `texts$question`, HTML cleaned to one line); mandatory mark
  `"\u00A0*"` (Y) or `"\u00A0(*)"` (S) in `P$q`; missing mark;
  mention in `P$hint` chrome `"  (" + q_several_answers | q_several_comment
  | q_ranking + ")"` for types M, P, R (QB:685-695); then, with codes,
  `"  " + code` in `P$var` (survey `code`) (QB:723) and
  `" \u00B7 " + filter` in `P$code` chrome (QB:724-728). Space before 8,
  left, keep if it has sub-paragraphs.
- `display-line` (type X, QB:665-671): tag chrome `q_tag_text` in
  `P$tag`; tab; text in `P$shown`; missing mark; code and filter as
  above. Justified.
- `hidden-line` (hidden question shown, QB:659-664): tag chrome
  `q_tag_hidden` `P$tag`; tab; text `P$q`; missing; code, filter.
  Left. No body.
- `equation-line` (type `*`, QB:650-658): tag chrome `q_tag_computed`
  `P$tag`; tab; chrome `q_equation_hidden` or `q_equation_shown` in
  `P$hint`; with codes `"  code = formula"` in `P$var` (formula from
  `lss_equation_formula`, QB:717-722) and filter. Left. No body.
- `block-para` (`lss_q_block_paras`, QB:599-627), for survey texts and
  group descriptions: first paragraph starts with the tag run in
  `P$tag` chrome (`q_tag_text` for description, welcome, notice, group
  description; `"\u25A1"` for the consent label); every paragraph:
  tab, text run. Text prop: `P$hint` chrome if the paragraph is the
  default consent label (`consent_default_label`, QB:490-491); `P$q` if
  the block is asked (consent label); `P$shown_bold` if the HTML
  paragraph was entirely bold; else `P$shown`. Missing mark on the last
  paragraph. Space before 8 (first) or 3 (others); keep-with-next if
  bold; justified unless asked. Text: HTML paragraphs of
  `surveyls_description`, `surveyls_welcometext`,
  `surveyls_policy_notice`, `surveyls_policy_notice_label`, group
  `descriptions`; list items prefixed with `lss_list_marker()`
  (QT:102-104). Line breaks start a new paragraph (QT:90-91).
- `quota-line` (QB:547-551): tab (empty left column); quota name in
  `P$q` (`quotals_name` in content language, else structural `name`);
  chrome run `P$code` `"  " + details joined by " \u00B7 "`: `if <cond>`
  (`q_filter_if_fmt` + `lss_quota_condition`), `filter_level_fmt` with
  `quota_limit` and `qlimit`, `quota_inactive` if not active.
- `quota-message` (QB:564-570): tab; message `P$shown` (`quotals_message`
  with fallback); missing mark. Space before 3, justified.

Constructs of kind "line":

- `option-line` (`lss_q_item_runs`, QB:876-899, via `lss_q_option_paras`
  QB:930-932): with codes (w > 0): code run `P$code` (survey code, or
  "other" / "-oth-" for Other, empty for the comment line); tab; label
  `P$opt` (answer label or subquestion text, numeric code at end
  stripped, QT:122-131); extra `" " + q_free_text` chrome `P$opt` for
  Other; missing mark; `" \u00B7 " + filter` `P$code` chrome for a
  subquestion with a condition. A label equal to its code is printed
  once as the code, without tab (QB:878, 898). Empty label: chrome
  `q_no_label` in `P$hint`. Ellipsis line: `"\u2026"` in `P$opt`.
  Without codes: label runs only, `w = 0`.
  Comment line of type O: label `item_comment + " " + q_free_text`,
  chrome (QB:1067-1068).
- `points-line` (`lss_q_points_para`, QB:988-991): one run `P$opt`,
  "1".."n" joined by `"\u2003\u2002"` (em space + en space); `w = 0`.

Constructs of kind "hint":

- `help-para` and `tip-para` (QB:705-710): text `P$help` (help text;
  `em_validation_q_tip` attribute only when `lss_attr_needs_met`), plus
  missing mark. Space before 0.
- `array-filter-para` (QB:819-833): one chrome run `P$code`,
  `lss_array_filter_text(q_array_filter_fmt, codes, and)` and/or
  `(q_array_filter_exclude_fmt, codes, or)`.
- `group-filter-para` (QB:790-801): one chrome run `P$code`,
  `q_group_filter_fmt` with the plain relevance, or `q_group_filtered`.
  Space before 3, keep-with-next. Deliberately not in the heading style
  (QB:785-786).
- `row-prefix` (`lss_q_row_prefix`, QB:950-958): chrome run `P$hint`
  with `q_for_each_row` (or `q_columns`, `q_for_each_cell`); when
  something follows, a `" "` run `P$hint` (no lang) then the
  following runs (dual-scale header `P$opt` + missing mark, QB:1093-1096;
  cell text `P$hint` chrome, QB:1105; open runs, QB:1116). Space
  before 4.
- `answer-line` (QB:1046-1052): chrome run `P$hint` `q_answer + " "`,
  then `lss_q_open_runs` (QB:964-978): chrome `q_open_*` alone, or
  prefix `P$hint` (content), `"[" + q_open_* + "]"` chrome, suffix
  `P$hint`, missing mark.
- `options-total` (QB:933-939): chrome run `P$hint`,
  `q_options_total_fmt` with the full count.
- `quota-when-full` (QB:552-555): chrome run `P$hint`,
  `filter_level_fmt` with `quota_when_full` and the action
  (`quota_action_terminate`, `quota_action_confirm`, or the raw action
  value).

### Missing translation mark (`lss_q_missing_run`, QB:341-344)

Chrome run `P$hint`, `" " + q_not_translated`.

### Fields

- `field-styleref`: header, `STYLEREF "Question group"` (QB:1314-1316).
- `field-page`, `field-numpages`: footer (QB:1299-1301).
- `field-pageref`: TOC with page numbers, `PAGEREF <bookmark> \h`
  (`render_toc.R:701`), runs set `w:noProof`.
All via `officer::run_word_field`. Per the comment at
`render_toc.R:690-694`, officer writes a field without a result (three
runs: begin, instruction, end).

### Bookmarks and links

- `bookmark-heading`: `officer::body_bookmark` on every heading
  (QB:1285): `lssdoc_group_<gi>`, `lssdoc_section_{welcome,consent,end,quotas}`.
- `link-toc`: `officer::hyperlink_ftext(href = "#<bookmark>")`
  (QB:1174-1175).

### Breaks

No page break, column break or section break is written. Line breaks
of the HTML become separate paragraphs (QT:90-91) or spaces
(`lss_q_clean`, QT:26).

## Direct XML work

1. `to_wml.lssdoc_lang_run` (QB:210-218): string edit of the run XML
   officer produces. Inserts `<w:lang w:val="tag"/>` before the first
   `</w:rPr>`, or adds `<w:rPr><w:lang/></w:rPr>` after `<w:r>` when
   there is none. Why: officer's `fp_text` has no language; Word must
   check a chrome label in the chrome language. Also applied to TOC
   hyperlinks (QB:1176-1179), whose XML is a `w:hyperlink` wrapping the
   run.
2. `to_wml.lssdoc_dot_tab` (`render_toc.R:683-685`, used QB:1183):
   replaces `w:leader="none"` with `w:leader="dot"` in the tab XML.
   Why: `officer::fp_tab()` has no leader argument.
3. `lss_set_outline_level` (`render_utils.R:202-230`, used QB:1284):
   xml2 edit of the current paragraph, adds `w:outlineLvl w:val="0"`
   before `w:divId|w:cnfStyle|w:rPr|w:sectPr|w:pPrChange`. Why: headings
   are styled paragraphs, not Word heading styles; the outline level
   puts them in Word's navigation pane; `fp_par` has no argument for it.
4. `lss_q_finish_paragraphs` + `lss_q_ppr_add` (QB:1337-1390, used
   QB:1292): xml2 edit of the in-memory body (`officer::docx_body_xml`),
   every `//w:body/w:p` (direct body children only). Creates `w:pPr` if
   missing; adds `w:keepLines` (no paragraph split across pages); adds
   `w:suppressAutoHyphens` unless the paragraph has `w:jc w:val="both"`
   (hyphenation only for justified text, a question is never
   hyphenated). Insertion respects the CT_PPr child order (QB:1339-1348).
   Why: `fp_par` has neither property. Headings get both too.
5. `lss_toc_page_noproof` (`render_toc.R:713-724`, used QB:1293): xml2
   XPath over runs whose `w:instrText` starts with `PAGEREF `, and the
   `w:fldChar` runs just before and after; `lss_proofing_set(runs, "!")`
   adds `w:noProof` in CT_RPr order (`render_proofing.R:287-322`). Why:
   keep the page numbers out of spelling.
6. `lss_q_set_styles_lang` (QB:1400-1406, used QB:1325): reads
   `word/styles.xml` of the package dir, regex `sub` of the first
   `<w:lang w:val="...">` (the docDefaults) with the content tag, writes
   back with LF line endings (`lss_write_lines`, `write_lss.R:757`).
   Why: the officer template declares `en-US` in default run
   properties; Word would check spelling and hyphenate in English. Only
   `w:val` changes; any `w:eastAsia`/`w:bidi` attributes are kept.
7. `lss_inject_update_fields` (`render_layout.R:20-92`, used QB:73, only
   with `toc_page_numbers`): post-processing of the saved .docx. Unzips,
   removes any `w:updateFields`, appends `<w:updateFields w:val="true"/>`
   before `</w:settings>`; in `document.xml`, `header*.xml`,
   `footer*.xml` strips then adds `w:dirty="1"` on every
   `w:fldChar w:fldCharType="begin"` (regex); rezips with
   `zip::zip(..., compression_level = 9)` and `all.files = TRUE`. Why:
   PAGEREF fields have no result; Word fills them only on field update.

## Layout computations

- Left column `M`, points (`lss_q_margin_width`, QT:327-334, called
  QB:1243-1246): `max(round(2.8 * base), ceiling(w + 6))`, where `w` is
  the max of the width of the largest question number (as a string,
  bold, body font, size base) and the widest tag printed (`ctx$tags`:
  "text", "computed", "hidden", "\u25A1", body font, size base-2, not
  bold). Computed after the whole plan, at emit time.
- Code column `w`, points, per option list (`lss_q_code_width`,
  QT:343-346, called QB:918-923): widest code of the list (including
  the tail comment line) in body font at base-2, `ceiling(width) + 5`,
  `0` when no code. 0 when codes are hidden.
- Text width (`lss_q_text_width`, QT:294-315): `gdtools::strings_sizes(x,
  fontname, fontsize, bold)$width * 72` when gdtools is installed and
  the measure succeeds; else `max(nchar) * 0.56 * size` (body) or
  `0.61 * size` (code flag, unused here). Machine-dependent when
  gdtools is used. Note: the code column measures codes in the body
  font, which is the font of `P$code`.
- TOC name column `col`, inches (QB:1169-1172): `(width of the widest
  TOC name in body font at base, not bold, + 14 pt) / 72`, capped at
  `content_width_in - 1.25` (6.30 - 1.25 = 5.05 in).
- TOC page-number tab and footer tab: right tab at `content_width_in`
  = 6.30 in (QB:1183, QB:1303).
- Page: A4 8.27 x 11.69 in; margins 1.0/1.0/0.98/0.98 in, header and
  footer distance 0.4 in. `content_width_in` (6.30) is a theme constant
  matching 8.27 - 2 x 0.98 (not recomputed here).
- Logo: `logo_width` x `logo_height` inches.
- Option abridging (`lss_q_abridge`, QT:226-233): list longer than
  `max_options + 1` keeps `ceiling(max/2)` first and `floor(max/2)` last
  around an ellipsis line, then a total line. Rows of arrays and columns
  of 2D arrays are never abridged (QB:1044, QB:1103-1104).
- Vertical spacing constants: q 8/1 (block followers 3/1, quota message
  3/1), line 0/0, hint 0/0 (group filter 3, row prefix 4), heading style
  16/3, logo after 6, title after 2, subtitle after 6, legend after 4,
  TOC title 8/2, TOC entries 1/1.
- Keep-with-next rules: question line keeps if it has sub-paragraphs
  (QB:730); sub-paragraphs chained except the last (QB:731); a bold
  block paragraph keeps (QB:624); group filter keeps (QB:800); each
  quota block chained (QB:571); heading style keeps.

## Workarounds to keep

1. Chrome runs declare their language per run when the chrome language
   differs from the content language; built-in labels declare the
   chrome language when lssdoc has no strings for the content language
   (QB:122-127, QB:181-218).
2. The document default language must be the content language (officer
   template says `en-US`), for spelling and hyphenation (QB:1392-1406).
3. Headings use a custom paragraph style, not Word's heading styles, so
   rendering is identical in Word, LibreOffice and the PDF path
   (`render_utils.R:154-159`), with an outline level for the
   navigation pane (`render_utils.R:186-198`).
4. The running header is a STYLEREF field on the heading style name;
   any paragraph in that style would leak into the header, so the group
   filter paragraph must not use it (QB:785-786).
5. First page: empty header, same footer (QB:1319-1323).
6. PAGEREF fields are written without a result so Word shows nothing
   rather than a wrong number; Word needs `updateFields` (it offers to
   update on opening); LibreOffice computes the numbers at layout, so
   the PDF has them (RQ:90-94, QB:70-73, `render_toc.R:689-694`).
7. Dot leader on the page-number tab (`render_toc.R:662-685`).
8. `keepLines` on every paragraph; hyphenation suppressed except in
   justified paragraphs, with document-level auto hyphenation on
   (QB:1249, QB:1363-1390).
9. `w:pPr` children must follow the CT_PPr order because Word reads
   them in that order (QB:1331-1333); same for `w:outlineLvl`
   (`render_utils.R:194-197`) and `w:noProof` in CT_RPr
   (`render_proofing.R:311`).
10. `styles.xml` written with LF line endings on every system
    (`write_lss.R:749-755`).
11. Repacking the .docx needs `all.files = TRUE` for `_rels/.rels` and
    paths relative to the unzip root (`render_layout.R:79-90`).
12. PDF: LibreOffice headless with its own temp profile; with the
    default profile soffice hands the job to a running instance and
    uses the PDF options saved there (`lss_pdf.R:45-52`); paths quoted,
    a trailing separator gets "." (`lss_pdf.R:86-91`).
13. Calibri is chosen because LibreOffice metric-substitutes Carlito,
    so widths computed at render time hold (`render_theme.R:55-57`).
    Widths are measured with gdtools when available, estimated
    otherwise (RQ:12-13).
14. Tabs land on the hanging indent: "q" and "line" paragraphs have no
    explicit tab stop and rely on Word and LibreOffice placing the
    default tab at the hanging indent position (QB:1263-1271).
15. French typography applies to content only, never to codes,
    formulas or filters (QT:47-49).
16. The validation message is shown only with its equation, as
    LimeSurvey does (QB:698-704); the consent box label comes from the
    document language alone when the setting is 1 or 2 (QB:379-386,
    QB:473-482).

## Open questions

1. Does `officer::body_add_fpar(..., style = )` write the fpar's own
   `fp_par` defaults as direct formatting next to `w:pStyle`, or only
   the style? This decides whether headings carry direct spacing that
   overrides the style's 16/3 pt.
2. Does `prop_section(header_first = ...)` make officer write
   `w:titlePg`? The intent (empty first-page header) requires it; not
   visible in these files.
3. Exact XML of `officer::run_word_field`: whether the begin `fldChar`
   carries `w:dirty`, and whether a `separate` run exists (the comment
   in `render_toc.R` says three runs, no result).
4. `to_wml.lssdoc_lang_run` appends `w:lang` as the last child of
   `w:rPr`; if officer writes any element that CT_RPr places after
   `w:lang` (e.g. `w:eastAsianLayout`), the order would be invalid. Not
   checked.
5. How `officer::hyperlink_ftext(href = "#bookmark")` is written: a
   `w:anchor` attribute or a relationship with target `#bookmark`. A new
   writer should probably use `w:anchor`; the current output was not
   inspected.
6. What `fp_par()` defaults officer writes explicitly (`w:ind` left and
   right 0, `w:spacing` line 240 auto, `w:jc left`, `w:pBdr`, `w:shd`)
   on every free/q/line/hint paragraph; a native writer may omit them
   only if the officer template's Normal style yields the same result.
7. The officer default template's Normal style, docDefaults fonts,
   theme fonts and default tab interval are inherited (heading style is
   based on Normal). Their values are not in these files.
8. `officer::external_img` writes no alt text (`descr`) here; unknown
   whether officer fills one.
9. Text produced by helpers outside scope (`lss_humanize_relevance`,
   `lss_quota_condition`, `lss_array_filter_text`, `lss_number_cell`,
   `lss_equation_formula`, `lss_html_to_blocks`, `lss_list_marker`,
   chrome strings) was not inventoried; only where it lands.
10. "(untitled survey)" (QB:310) and "Group <gid>" (QB:422) are English
    constants, not chrome strings, and their runs carry no chrome tag.
11. The title missing-translation fallback records the title in the
    warning but prints no mark (QB:309).
12. `gi` in the group bookmark counts groups without questions, so
    bookmark numbers can have gaps; harmless but a new model must keep
    bookmark names and TOC targets consistent.
