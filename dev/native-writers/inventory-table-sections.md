# Inventory: documentation, table layout and sections

Scope: `R/render_table_template.R` (1919 lines), `R/render_assessments.R`
(393), `R/render_cover.R` (394), `R/render_toc.R` (805). Despite its name,
`render_toc.R` also holds the variable index, the quotas, the consent block,
the survey notes and the welcome / description / end text blocks of the cards
layout; all are inventoried here. Calls into other files were followed only to
know what is emitted (noted "via file:line").

Theme defaults referred to below (`R/render_theme.R:19-85`, `base_size` 10):
`font_body` Calibri, `font_code` Consolas, `size_meta` 8, `size_lang_header`
9, `size_question` 10, `size_subq` 9, `size_answer` 9, `size_help` 8,
`size_heading1` 14, `size_cover_title` 22, `size_cover_subtitle` 16,
`size_cover_meta` 10, `color_primary` #133B52, `color_accent` #3A7C8C,
`color_band` #E9F2F6, `color_band_dark` #1F4E5F, `color_zebra` #F4F8FA,
`color_grid` #D3DCE2, `color_text` #222222, `color_muted` #6E6E6E,
`color_white` #FFFFFF, `content_width_in` 6.30, `empty_marker` U+2014.
All sizes are points; all widths are inches unless said otherwise.

## Functions

Class: C computes only, E emits (officer / flextable / XML), M both.

| Function | file:line | Lines | Class | Role |
| --- | --- | --- | --- | --- |
| `lss_render_table_template` | render_table_template.R:18-468 | 451 | M | Builds the data frame of the one dense table, composes every rich cell, polishes, marks proofing and cantSplit, adds the table, bookmarks group rows. |
| `lss_table_bookmark_groups` | render_table_template.R:482-504 | 23 | E | Inserts `w:bookmarkStart`/`w:bookmarkEnd` into the first paragraph of each group row of the table just added (raw XML). |
| `lss_table_text_row` | render_table_template.R:515-527 | 13 | C | Row record for description / welcome / end text, NULL when all languages empty. |
| `lss_table_template_rows_for_group` | render_table_template.R:565-1110 | 546 | C | Walks one group and returns the flat list of row records (group banner rows, question rows, value rows, option rows, notes, attributes, defaults, Other, comment, file count); fills `state$index_entries`, advances `state$group_index`. |
| - `emit_question_row` (closure) | render_table_template.R:629-664 | 36 | C | Record of a question / subquestion / Other row. |
| - `emit_value_rows_for` (closure) | render_table_template.R:666-714 | 49 | C | Value rows of a question (stored answers, predefined labelled scales C/E/Y/G, scale header rows for dual scale). |
| - `emit_values` (closure) | render_table_template.R:719-731 | 13 | C | Value rows of one answer list. |
| - `attr_rows` (closure) | render_table_template.R:740-749 | 10 | C | Attribute rows from `lss_attr_rows()`. |
| - `exclusive_rows` (closure) | render_table_template.R:754-758 | 5 | C | "Exclusive" note row of a subquestion. |
| - `default_rows` (closure) | render_table_template.R:763-770 | 8 | C | Default value row. |
| - `order_note_row` (closure) | render_table_template.R:776-782 | 7 | C | Order / randomization note row. |
| - `emit_comment_row` (closure) | render_table_template.R:796-811 | 16 | C | Comment / file count row (a `leaf` row with its own `field`). |
| - `emit_multiple_choice` (closure) | render_table_template.R:826-910 | 85 | C | Block of a multiple choice. |
| - `emit_ranking` (closure) | render_table_template.R:917-948 | 32 | C | Block of a ranking. |
| - `sq_scale` (closure) | render_table_template.R:969-977 | 9 | C | Scale id of a subquestion, default "0". |
| `lss_table_filter_row_lines` | render_table_template.R:1128-1140 | 13 | C | Lines of the Filter cell of a row (rule shared by composition and width). |
| `lss_table_filter_paragraph` | render_table_template.R:1152-1166 | 15 | E | flextable paragraph of a Filter cell from its lines. |
| `lss_table_value_paragraph` | render_table_template.R:1192-1263 | 72 | M | Chooses the Value-cell token / descriptor of a question row and emits it as a paragraph. |
| `lss_table_value_codes` | render_table_template.R:1272-1283 | 12 | C | Compact "1-N" or comma list of codes. Not called anywhere in `R/`. |
| `lss_table_question_paragraph` | render_table_template.R:1297-1442 | 146 | M | Stacks stem / subquestion (+facet) / help / hidden / encrypted lines of one language cell. |
| `lss_table_no_cell` | render_table_template.R:1448-1450 | 3 | C | Text of the No cell. |
| `lss_other_checked_labels` | render_table_template.R:1463-1467 | 5 | C | Built-in label of the "Other" box per language (shared with cards). |
| `lss_other_prompt` | render_table_template.R:1481-1494 | 14 | C | Prompt of "Other:" in one language (shared with cards). |
| `lss_table_template_polish` | render_table_template.R:1500-1790 | 291 | M | Fonts, sizes, colours, alignment, borders, padding, column widths (computed), merges, row tints, filets, keep-with-next. |
| `lss_table_keep_rows` | render_table_template.R:1823-1852 | 30 | C | Which rows are kept with the next row. |
| `lss_table_field_width` | render_table_template.R:1871-1878 | 8 | C | Width of the Field column. |
| `lss_grow_columns` | render_table_template.R:1898-1906 | 9 | C | Grows Variable and Filter within 15 % of the language room. |
| `` `%||_%` `` | render_table_template.R:1913-1915 | 3 | C | NULL/empty fallback. Not called anywhere in `R/`. |
| `lss_assessments` | render_assessments.R:33-45 | 13 | C | Reads the `<assessments>` section into a data frame (reader side). |
| `lss_option_score` | render_assessments.R:58-66 | 9 | C | Score of a multiple-choice option, default "1". |
| `lss_assessment_rules` | render_assessments.R:81-116 | 36 | C | Rules grouped by id with per-language names and messages. |
| `lss_assessment_text` | render_assessments.R:122-125 | 4 | C | Message as plain text (tags stripped, spaces squished). |
| `lss_assessment_rule_rows` | render_assessments.R:144-181 | 38 | C | Rows of the rules table. |
| `lss_assessment_score_rows` | render_assessments.R:200-252 | 53 | C | Rows of the scores table. |
| `lss_assessment_note` | render_assessments.R:259-269 | 11 | C | Note under the heading (on / off / inherited). |
| `lss_assessments_present` | render_assessments.R:275-277 | 3 | C | TRUE when there is a rule. |
| `lss_render_assessments` | render_assessments.R:292-393 | 102 | M | Emits page break, heading, note, rules table, spacer, scores table; builds the message cells. |
| `lss_render_cover` | render_cover.R:15-233 | 219 | M | Logo, titles, subtitle, authors, description, metadata table (computes counts and pairs). |
| `lss_render_authors_block` | render_cover.R:246-299 | 54 | M | Author lines and ORCID link lines. |
| `lss_render_description_block` | render_cover.R:313-340 | 28 | E | Description lines with links. |
| `lss_split_text_urls` | render_cover.R:352-393 | 42 | M | Splits a line into text and hyperlink runs, trailing punctuation moved out of links. |
| `lss_render_index` | render_toc.R:15-66 | 52 | M | Page break, heading, sorted variable index table. |
| `lss_quota_condition` | render_toc.R:87-129 | 43 | C | Membership condition of a quota as text. |
| `lss_render_quotas` | render_toc.R:141-266 | 126 | M | Page break, heading, quotas table. |
| `lss_policy_notice_setting` | render_toc.R:272-278 | 7 | C | `showsurveypolicynotice` as string. |
| `lss_consent_present` | render_toc.R:288-303 | 16 | C | Whether the consent block shows. |
| `lss_consent_replaced` | render_toc.R:322-327 | 6 | C | Whether LimeSurvey substitutes its default sentence. |
| `lss_render_consent` | render_toc.R:352-454 | 103 | M | Spacer, heading, box table, notice table, error label + table. |
| `lss_survey_notes` | render_toc.R:473-490 | 18 | C | Notes under the questionnaire heading. |
| `lss_render_survey_notes` | render_toc.R:499-511 | 13 | E | One note paragraph each. |
| `lss_render_toc` | render_toc.R:533-660 | 128 | M | Heading and static TOC entries with internal links, ranges, optional PAGEREF. |
| `lss_toc_page_tab` | render_toc.R:670-674 | 5 | E | Right tab stop classed for a dot leader. |
| `to_wml.lssdoc_dot_tab` | render_toc.R:683-685 | 3 | E | S3 method: rewrites `w:leader="none"` to `"dot"` in officer's XML string. |
| `lss_toc_page_field` | render_toc.R:700-702 | 3 | E | `PAGEREF <bm> \h` field run. |
| `lss_toc_page_noproof` | render_toc.R:713-724 | 12 | E | xml2 pass adding `w:noProof` to PAGEREF runs. |
| `lss_render_welcome` | render_toc.R:729-734 | 6 | E | Wrapper, cards layout. |
| `lss_render_description` | render_toc.R:742-747 | 6 | E | Wrapper, cards layout. |
| `lss_render_endtext` | render_toc.R:752-757 | 6 | E | Wrapper, cards layout. |
| `lss_render_localized_block` | render_toc.R:762-804 | 43 | M | Spacer, title paragraph, one-row side-by-side table. |

Counts by class (top-level functions only, closures counted inside their
parent): C 24 functions, 913 lines; E 11 functions, 120 lines; M 13
functions, 1829 lines. (Closures inside `lss_table_template_rows_for_group`
are all C.) Total 48 functions, 2862 lines of 3511.

## Order of emission

Entry points are called by `lss_render_lss_docx` (render_lss_docx.R:207-370);
the order of the whole document there is: `read_docx()`, cover, page break,
TOC (when `show_toc` and at least 2 groups) + page break, audit, consent,
questionnaire heading, survey notes, table (template "table") or cards,
end text (cards only), quotas, assessments, index, then section properties,
styles language, proofing pass, `lss_toc_page_noproof`, cantSplit pass,
`print()`, `lss_inject_update_fields()` on the saved zip.

`lss_render_cover` (render_cover.R:15). Also called by the audit report
(render_lss_audit_docx.R:75) with the audit subtitle and no source / admin /
privacy options.
1. Logo paragraph, when `logo` (render_cover.R:38-48).
2. One title paragraph per language (render_cover.R:51-71).
3. Empty Normal paragraph (render_cover.R:73).
4. Subtitle paragraph (render_cover.R:74-86).
5. `lss_render_authors_block`: empty Normal paragraph, then per author a name line and, when an ORCID, an ORCID line (render_cover.R:264-297).
6. `lss_render_description_block`: empty Normal paragraph, then one line per `\n`-separated line (render_cover.R:323-338).
7. Empty Normal paragraph (render_cover.R:230).
8. Metadata table, centred (render_cover.R:231).

`lss_render_toc` (render_toc.R:533), between two page breaks added by the caller.
1. Section heading "TOC" + bookmark `lssdoc_section_toc` (render_toc.R:540-542).
2. Entry audit (if), consent (if), questionnaire (always) (render_toc.R:609-619).
3. One indented entry per group when `show_groups` (render_toc.R:622-646).
4. Entry quotas (if), assessments (if), index (if) (render_toc.R:647-658).

`lss_render_consent` (render_toc.R:352), when present.
1. Empty Normal paragraph (render_toc.R:364).
2. Section heading + bookmark `lssdoc_section_consent` (render_toc.R:365-367).
3. Box table (one row, one column per language) when drawn or a label exists (render_toc.R:399-421).
4. Notice table when a notice exists (render_toc.R:423-428).
5. Error label paragraph + error table when an error message exists (render_toc.R:433-452).

`lss_render_survey_notes` (render_toc.R:499): one paragraph per note. Called
after the questionnaire heading (render_lss_docx.R:259) and after the
assessments heading (render_assessments.R:299).

`lss_render_table_template` (render_table_template.R:18): one single table.
Row order (built by the caller and by `lss_table_template_rows_for_group`):
description row, welcome row, then per group: group row, group_filter row,
group_random row, group_description row, then per question its block (see
Constructs, rows), then the end text row. After the table: bookmarks are
written into it (render_table_template.R:467). Nothing is added after the
table by this function.

`lss_render_localized_block` (cards layout only, render_toc.R:762), called for
description, welcome, end text: empty Normal paragraph, title paragraph, one
table.

`lss_render_quotas` (render_toc.R:141): page break, heading + bookmark
`lssdoc_section_quotas`, quotas table.

`lss_render_assessments` (render_assessments.R:292): page break, heading +
bookmark `lssdoc_section_assessments`, note paragraph, rules table, then when
scores exist an empty Normal paragraph and the scores table.

`lss_render_index` (render_toc.R:15): page break, heading + bookmark
`lssdoc_section_index`, index table.

## Constructs

### Shared constructs (used by several of my functions, defined elsewhere)

**section-heading** - `lss_render_section_heading` (via render_utils.R:167-184),
used by TOC, consent, quotas, assessments, index (and by the caller for the
questionnaire heading).
- Calls: `officer::body_add_fpar(fpar(ftext(...), fp_p = fp_par(...)))`, `lss_set_outline_level(doc, 1)`, `officer::body_bookmark(doc, bookmark)`.
- Run: `font_body`, `size_heading1`, bold, `color_primary`; run wrapped by `lss_proofing_run(..., "chrome")` (w:lang of the chrome when it differs from the first language).
- Paragraph: spacing before 18 pt, after 6 pt (constants, `padding.top`/`padding.bottom` of fp_par), bottom border 1 pt `color_primary` (solid by fp_border default), keep with next, `w:outlineLvl w:val="0"` (Word level 1) inserted by xml2.
- Bookmark: `lssdoc_section_<name>` (render_utils.R:147) around the paragraph content, by officer.
- Text: chrome string (`toc_title`, `consent_title`, `quotas_title`, `assess_title`, `variable_index_title`).

**page-break** - `officer::body_add_break(doc)` (render_assessments.R:295,
render_toc.R:16, render_toc.R:153; caller around cover and TOC). Officer
writes a paragraph holding a page break run.

**spacer-paragraph** - `officer::body_add_par(doc, "", style = "Normal")`:
render_cover.R:73, :230, :264, :323; render_assessments.R:375;
render_toc.R:364, :774. An empty paragraph of style Normal; no other property.

**proofing marks on tables** - `lss_proofing_mark(ft, theme, body, header,
chrome_rows)` (via render_proofing.R:138-163) writes a string
`lssdoc-lang|<n header rows>|<header tags>|<body tags>|<chrome rows>|<chrome tag>`
into the table's `word_description` (w:tblDescription); `lss_apply_proofing`
(render_proofing.R:211-273) later turns it into `w:lang` / `w:noProof` per run
and removes it. Role per column is listed with each table below: `"chrome"`,
a language code, `"code"` (noProof) or `""` (no tag). It also adds
`w:noProof` to every run in `font_code` when that differs from `font_body`.

**proofing on runs** - `lss_proofing_run(run, theme, role)` (via
render_proofing.R:112-118) classes an officer run `lssdoc_lang_run`, whose
`to_wml` (questionnaire_build.R:210-217) injects `<w:lang w:val="tag"/>` into
the run XML string, only when the tag differs from the first document
language.

**rich-text chunks** - `lss_compose(html, theme, size, color, italic_default)`
(via render_utils.R:299-319) and `lss_compose_chunks(html, base)`
(render_utils.R:344-387). HTML of the author turned into flextable chunks:
bold, italic (xor with base italic), underline, superscript / subscript kept;
block breaks and `<br>` as `"\n"` chunks; list items prefixed by bullet or
"n. ", indented two spaces per level. `lss_compose` falls back to
`empty_marker` in `color_muted` at `size` when nothing prints.

**filter chunks** - `lss_filter_chunks(lines, theme, plain_props, raw_props,
label_props, show_raw)` (via render_filter.R:488-509): per line, a label
chunk `sprintf(filter_level_fmt, label, "")` in `label_props`, the plain
expression in `plain_props`; with `show_raw` and raw differing, `"\n"` then the
raw expression in `raw_props`; `"\n"` chunk between lines.

### Cover

**cover-logo** - render_cover.R:38-48.
- `officer::body_add_fpar(fpar(external_img(src = logo, width = logo_width, height = logo_height), fp_p = fp_par(text.align = "center", padding.bottom = 6)))`.
- Image size from arguments (defaults 1.5 x 0.75 in); paragraph centred, after 6 pt.
- Content: user file path (argument).

**cover-title** - render_cover.R:51-71, one per language.
- `body_add_fpar(fpar(lss_proofing_run(ftext(title, fp_text(...)), theme, lg), fp_p = fp_par(text.align = "center", padding.top = 6, padding.bottom = 2)))`.
- Run: `font_body`, `size_cover_title`, `color_primary`, bold, language tag of `lg`.
- Paragraph: centred, before 6, after 2.
- Text: `titles[[lg]]` (argument, else `lss_header_titles()` from survey language settings); literal `"(untitled survey)"` when empty (render_cover.R:54, a hard-coded English string, not chrome).

**cover-subtitle** - render_cover.R:74-86.
- Run: `font_body`, `size_cover_subtitle`, `color_muted`, italic, chrome language tag. Paragraph centred, no spacing set.
- Text: argument `subtitle`, default chrome `cover_subtitle_review` (audit passes `cover_subtitle_audit`).

**cover-author-line** - render_cover.R:265-282.
- `body_add_fpar(do.call(fpar, c(chunks, fp_p = fp_par(...))))`.
- Name run: `font_body`, `size_cover_meta + 1`, `color_text`. Affiliation run (when non-empty): text `"  \u2014  " + affiliation`, `font_body`, `size_cover_meta`, `color_muted`, italic.
- Paragraph: centred; before 6 pt for the first author, 2 pt otherwise; after 0 when an ORCID follows, 2 otherwise.
- No language tag on these runs (not wrapped in `lss_proofing_run`).
- Text: `authors[[i]]$name`, `$affiliation` (user arguments).

**cover-orcid-line** - render_cover.R:283-296.
- Label run `theme$chrome$orcid_label + " "`: `font_code`, `size_cover_meta - 1`, `color_muted`.
- `officer::hyperlink_ftext(href = "https://orcid.org/<id>", text = id, prop = ...)`: `font_code`, `size_cover_meta - 1`, `color_accent`, underlined. External hyperlink (relationship created by officer).
- Paragraph centred, after 2.

**cover-description-line** - render_cover.R:325-338, one per `\n` line of `description`.
- Text runs: `font_body`, `size_cover_meta`, `color_muted`, italic. Link runs (`hyperlink_ftext`, href = text = URL): same with `color_accent`, italic, not underlined.
- Paragraph centred; before 8 for the first line, 0 otherwise; after 2. Empty lines skipped (render_cover.R:327).
- URL detection regex `https?://[^\s]+`; trailing `. , ; : ) ] } ! ?` moved out of the link into a following text run (render_cover.R:354-385).

**cover-meta-table** - render_cover.R:207-231.
- Two-column flextable `Field | Value`, header part deleted (`delete_part(part = "header")`).
- Column 1 body bold, `color_primary`; all text `size_cover_meta`, `font_body`.
- Widths: col 1 1.4 in, col 2 3.2 in (constants). Table centred (`body_add_flextable(align = "center")`).
- Borders: all removed, then `hline` 0.5 pt `color_band` on body (inner horizontal lines between body rows; flextable `hline` draws bottom borders of the rows).
- Align left all; valign top all; padding top 2, bottom 2 (left/right flextable default).
- Proofing: col 1 `"chrome"`, col 2 `""`.
- Rows (in order, labels are chrome): `cover_source_file` = `basename(lss$file)` and `cover_survey_id` = sid or empty marker (when `show_source`); `cover_languages` = "Name (code)" joined by ", " (code alone when unnamed); `cover_groups`; `cover_questions` (count of status "asked"); then, only when > 0, `type_display`, `type_computed`, `cover_hidden_questions` each with `sprintf(cover_unnumbered_fmt, n)`; `cover_subquestions` = `nrow(lss$subquestions)`; `cover_answer_options` = `nrow(lss$answers)`; `cover_last_modified` = `surveys$lastmodified` or empty marker; `cover_generated` = `format(Sys.time(), "%Y-%m-%d %H:%M")`. With `show_admin_settings`: `cover_alias`, `cover_end_url`, `cover_end_url_description` from the first language's settings, each only when non-empty. With `show_privacy_settings`: `cover_anonymized`, `cover_save_partial`, `cover_timestamp`, `cover_ip_recorded`, `cover_referrer_recorded` via `lss_yes_no`, skipped when empty or `I`.
- Note: the end URL is printed as plain text, not a hyperlink.

### Table of contents

**toc-entry-section** - render_toc.R:565-607 via `entry()`, for audit,
consent, questionnaire, quotas, assessments, index.
- Run: `officer::hyperlink_ftext(href = "#<bookmark>", text = label, prop = top_props)` wrapped in `lss_proofing_run(..., "chrome")`. Internal link to a bookmark (officer writes `w:hyperlink w:anchor`; see Open questions).
- `top_props`: `font_body`, `size_question + 1` (11), `color_accent`, bold. No underline.
- Paragraph: before 2, after 2, left indent 0 (`padding.left`).
- Text: chrome `audit_findings_title`, `consent_title`, `questionnaire_title`, `quotas_title`, `assess_title`, `variable_index_title`.
- Bookmarks targeted: `lssdoc_section_audit|consent|questionnaire|quotas|assessments|index`.

**toc-entry-group** - render_toc.R:642-645.
- Link run as above with `grp_props`: `font_body`, 11, `color_accent`, regular; role `""` (no language tag).
- Paragraph: before 2, after 2, left indent 18 pt (`padding.left = 18`, fp_par unit points).
- When a range exists: tab stop left at `tab` inches (`fp_tab(pos = tab, style = "left")`), then `run_tab()`, then range run (`range_props`: `font_body`, 11, `color_muted`, chrome tag).
- Text: `lss_group_title(group, langs)` (first non-empty group name, else `"Group <gid>"`, render_utils.R:457-460, English literal); range `sprintf(q_toc_question_fmt, n)` or `sprintf(q_toc_questions_fmt, min, max)` over the group's question numbers.
- Target: `lssdoc_group_<i>` (render_utils.R:139), i = group position in model.

**toc-page-number** (only `page_numbers = TRUE`) - render_toc.R:570-590.
- Tabs: `fp_tabs(left tab at `tab` (groups with range), right tab at content_width_in with dot leader)`; runs: link, [tab, range], tab, PAGEREF field.
- `lss_toc_page_tab(pos)` (render_toc.R:670-674): `fp_tab(pos, style = "right")` with class `lssdoc_dot_tab`; `to_wml.lssdoc_dot_tab` (render_toc.R:683-685) replaces `w:leader="none"` with `w:leader="dot"` in the XML officer writes.
- `lss_toc_page_field(bookmark, range_props)` (render_toc.R:700-702): `officer::run_word_field("PAGEREF <bookmark> \\h", prop = range_props)`: `font_body`, 11, `color_muted`. Written without a cached result.
- Afterwards `lss_toc_page_noproof` adds `w:noProof` to the three runs of each PAGEREF field (render_toc.R:713-724).

### Consent (front matter)

**consent-box-table** - render_toc.R:399-421, through `mk_ft` (render_toc.R:369-380).
- `mk_ft`: one-row data frame with one column per language; header labels `lss_language_label(langs)` ("Français", "Deutsch", ..., code otherwise; render_utils.R:232-247); `flextable::compose` per language; `lss_table_polish(ft, theme, lang_cols = langs)`; `lss_language_header` (header row deleted and a 0.5 pt `color_grid` top border on the body when the language header is not shown: default shown only when > 1 language, render_item.R:1257-1279); `lss_proofing_mark(..., langs)` (each column in its language).
- `lss_table_polish` defaults (via render_meta_table.R:8-88): `font_body` all; body size `size_answer` (9), header size `size_lang_header` (9); header bold, `color_primary`, fill `color_band`, centred; body colour `color_text`; borders removed then 0.5 pt `color_grid` hline, vline, outer left and right; valign body top, header center; padding 2/2/4/4 (top, bottom, left, right); each language column `content_width_in / n_lang`.
- Cell: box chunk `"\u25a1  "` (white square + two spaces) at `font_body`, `size_heading1 + 2` (16), `color_text`; then label chunk `font_body`, `size_question`, bold, `color_text`, text `surveyls_policy_notice_label` with tags replaced by spaces and trimmed. When LimeSurvey substitutes its sentence: box + `default_chunk` (chrome `consent_default_label`, `font_body`, `size_help`, `color_muted`, italic). When no label and not drawn: an empty chunk `as_chunk("")` with flextable default props.

**consent-notice-table** - render_toc.R:423-428. `mk_ft` with cells `lss_compose(surveyls_policy_notice, size = size_subq)` (HTML kept).

**consent-error-label** - render_toc.R:434-443. Paragraph: run chrome `consent_error`, `font_body`, `size_subq`, `color_muted`, italic, chrome tag; paragraph before 6, after 2, keep with next.

**consent-error-table** - render_toc.R:444-451. `mk_ft`, cells `default_chunk` when replaced, else `lss_compose(surveyls_policy_error, size = size_subq)`.

### Survey notes

**survey-note** - render_toc.R:499-511.
- Run: `font_body`, `size_help`, `color_muted`, italic, chrome tag. Paragraph: after 4 pt, keep with next.
- Text: `lss_survey_notes()` (render_toc.R:473-490): chrome `note_no_answer` when `shownoanswer == "Y"`; `sprintf(note_mandatory_soft_fmt, meta_mandatory, mandatory_soft)` when a question has `mandatory == "S"`. In the assessments section, the single note of `lss_assessment_note()` (chrome `assess_note_on` / `assess_note_off` / `assess_note_inherit`).

### Dense table (template "table")

**dense-table** - render_table_template.R:102-466.
- Built with `flextable::flextable(df)`; columns `Field, No, Variable, Type, Mandatory, Filter, Value, Q_<lang>...` (render_table_template.R:23-26).
- One header row: `set_header_labels` with chrome `item_field`, `meta_no`, `meta_variable`, `meta_type`, `meta_mandatory_short`, `meta_filter`, `item_value`, then `lss_language_label(langs)` (render_table_template.R:108-118). The header is always kept (the table does not use `lss_language_header`). Comment says the header repeats on every page (flextable default `w:tblHeader`; render_table_template.R:13-14, :485).
- Header formatting (polish, render_table_template.R:1509-1514): `font_body`, size `size_lang_header` (9) or 8 from three languages; bold; `color_white`; fill `color_band_dark`; valign center; alignment: left by default, No right, Type and Mandatory center, Value center, language columns center.
- Body defaults: `font_body`, size `size_meta` (8) or 7 from three languages (applies to non-composed cells; composed cells carry their own props); valign top; alignment left, No right, Type and Mandatory center, Value right, language columns left.
- Column formatting: Field body bold `color_primary`; Variable body `font_body` (explicitly not the code font), bold, `color_primary`; Value body `font_body`, `color_primary`, regular.
- Borders: `border_remove`, then 0.5 pt `color_grid` hline (all), vline (all), vline_left, vline_right (render_table_template.R:1569-1574).
- Padding all cells: top 2, bottom 2, left 3, right 3 (render_table_template.R:1580-1581), overridden per row kind below.
- Widths: see Layout computations; unit inches via `flextable::width(..., unit = "in")`.
- Added with `body_add_flextable(doc, ft, align = "left")`.
- Proofing (render_table_template.R:458-463): body roles `chrome, "", code, chrome, chrome, chrome, chrome, <langs>` (No has none, Variable is noProof); header roles all chrome for the 7 meta columns then each language; `chrome_rows` = rows of kind group_filter, group_random, mc_exclusive, order_note, attr rows with rule `lines`, and rows with `chrome_note` (default rows).
- cantSplit marker: `lss_cant_split_mark(ft)` sets `ft$properties$word_title <- "lssdoc-cantsplit"` (w:tblCaption) (via render_utils.R:523-526), turned into per-row `w:cantSplit` later (see Direct XML work).

Row kinds of the dense table, each a "kind of row" construct. Formatting
shared by all rows comes from the table defaults above.

**row-description / row-welcome / row-endtext** - records by
`lss_table_text_row` (render_table_template.R:515-527); cells
render_table_template.R:42-47, :212-226; polish :1704, :1769-1780.
- Field: chrome `description_title` / `welcome_text_title` / `end_text_title` (bold primary).
- Language cells: `lss_compose(text_by_lang[[lg]], theme, size = body_size)` (HTML from `surveyls_description` / `surveyls_welcometext` / `surveyls_endtext`).
- Fill: none (white). Borders: 1 pt `color_accent` bottom border on the row above (when not the first row) and on this row. Padding top 8, bottom 8, left 4, right 4.
- Not kept with next; the row belongs to no block.

**row-group** - records render_table_template.R:588-592; cells :48-50,
:272-288; polish :1746-1755; bookmark :482-504.
- Field: chrome `item_group`.
- Language cells: name chunk `font_body`, `body_size`, `color_primary`, bold; or `empty_marker` in `font_body`, `body_size`, `color_muted`. Text: group name as written per language (`g$names`), all columns `lss_group_title()` when no language has one.
- Fill `color_band`; 1 pt `color_primary` bottom border on the row above when the group is not row 1; padding 6/6/4/4.
- Keep with next. Bookmark `lssdoc_group_<state$group_index>` in the first paragraph of the row (first cell, i.e. the Field cell).

**row-group-filter** - records :595-600; cells :245-270; polish :1717-1720, :1759-1764.
- Language cells (all identical, then merged across the language columns when > 1 language): filter chunks of `lss_filter_lines(NA, g$relevance, NULL, theme)[[1]]` with label replaced by chrome `meta_filter`; plain props `font_body`, `body_size`, `color_text`; label props `font_body`, `body_size`, `color_muted`; raw props `font_code`, `size_meta - 1`, `color_muted`, italic, only when `state$show_raw_filter`.
- Field empty. Fill `color_band`; padding 4/6/4/4. Keep with next. Chrome row for proofing.

**row-group-random** - records :603-606; cells :228-243; same polish as group-filter.
- Language cells: one chunk `r$text` (from `lss_group_random_note()`), `font_body`, `body_size`, `color_muted`, italic; merged across languages.

**row-group-description** - records :611-621; cells :212-226; polish :1759-1764.
- Language cells `lss_compose(description HTML, size = body_size)`. Fill `color_band`, padding 4/6/4/4. Not merged. Keep with next.

**row-question** (kinds `leaf`, `subq`, `other`; also comment and file count
rows, which are `leaf` with a `field`) - records `emit_question_row`
(:629-664), `emit_comment_row` (:796-811); cells :90-99, :408-439; polish
:1726-1728.
- Field: chrome `item_question`, or the row's `field` (`item_comment`, `item_file_count`).
- No: number label (`lss_item_label`), plain text. Variable: variable name (`lss_variable_name` by `theme$variable_names`; empty for a multiple-choice / ranking parent row). Type: `lss_localized_type_label(q, theme)` or chrome `type_text_other` / `type_text_short` / `type_number`. Mandatory: `lss_yes_no(q$mandatory, soft = TRUE)` (chrome `mandatory_yes|no|soft`), "N" for Other and comment rows.
- Filter cell: `lss_table_filter_paragraph` with `filter_plain_props` (`font_body`, `size_meta` (always 8, not stepped down), `color_text`), `filter_raw_props` (`font_code`, `size_meta - 1`, `color_muted`, italic), `filter_label_props` (`font_body`, `size_meta`, `color_muted`). Lines: question, group, subquestion(s) relevance and array filter sources.
- Value cell: `lss_table_value_paragraph` (see row-question value tokens).
- Language cells: `lss_table_question_paragraph` (see run constructs below).
- Fill `color_zebra`.

**question value tokens** - `lss_table_value_paragraph` (:1192-1263).
- Empty chunk (descriptor props) for mc/ranking parent rows, for questions with answers or a predefined labelled scale.
- Code props (`font_body`, `body_size`, `color_primary`): `"Y/blank"` (M, P), `"1-5"` (5, A), `"1-10"` (B), or `lss_number_token(cell)` for list / checkbox cells of an array of numbers.
- Descriptor props (`font_body`, `body_size`, `color_muted`, italic): `[num]` (N, K, :), `[text]` (S, T, U, ;, Q, and every Other row), `lss_map_token(q)` (J), `[date]` (D), `[calc]` (*), `[rank]` (R), `[file]` (|), U+2014 (X and any other type).
- Literal tokens are hard-coded, not chrome.

**question cell runs** - `lss_table_question_paragraph` (:1297-1442), all at `body_size`, `font_body`:
- stem line: author HTML of the question text via `lss_compose_chunks`, `color_text`; for an Other row the prompt `lss_other_prompt()` (attribute `other_replace_text` or built-in `value_other_prompt`); empty marker in `color_muted` when this language lacks a stem another language has.
- subquestion line (kind `subq`): italic `color_text`; `subq (facet)` with literal `" ("` and `")"`; facet = dual-scale header or 2-D array column label; empty marker muted italic when absent here but present elsewhere.
- help line (`show_help`, not Other): `color_muted`, italic, wrapped in the quotation marks of the column language (`lss_quote_marks`, render_utils.R:261-274: French « » with no-break spaces, German „ ", Spanish / Italian « », else “ ”).
- lines separated by `"\n"` chunks in plain props (`br()`, :1315-1317).
- empty marker `color_muted` when nothing at all.
- hidden line: chrome `item_hidden`, muted italic; encrypted line: chrome `item_encrypted`, muted italic.

**row-value** (kind `value`) - records :666-731, :940-944; cells :63-65, :290-333.
- Value column: answer code (plain text, so table body defaults: `font_body`, `body_size`, `color_primary`, regular, right-aligned).
- Language cells: label via `lss_compose_chunks(r$labels[[lg]], value_label_props)` (`font_body`, `body_size`, `color_text`), or empty marker `color_muted`. Labels from answer l10ns, or built-in strings per language for predefined scales (`lss_builtin_strings`), or rank item labels.
- Filter: for ranking items with own relevance, one labelled line (same props as question Filter).
- Fill none (white).

**row-mc-option** (kind `mc_option`) - records :858-865, :878-884, :930-936; cells :66-74, :290-333.
- No = sub-item number; Variable = full option variable; Value = `"Y/blank"` (multiple choice) or `""` (ranking position).
- Language cells: option label (as value row), `sprintf(item_rank_fmt, i)` for ranking positions, `lss_other_checked_labels()` for the "Other" box.
- Filter: own subquestion relevance line, if any. Fill none.

**row-scale-header** (kind `scale_header`) - records :698-701; cells :59-62; polish :1732-1735.
- Value cell text `sprintf(item_value_scale_fmt, si)` (plain text, body defaults), bold. Fill `color_zebra`. Keep with next when followed in its block.

**row-mc-exclusive** - :75-78, :391-406, polish :1717-1720.
- Field chrome `item_exclusive`; language cells one chunk `r$text` (`lss_exclusive_text` / `lss_exclusive_options_text`) in `value_descriptor_props` (`font_body`, `body_size`, `color_muted`, italic); language columns merged; chrome row.

**row-order-note** - :79-83, :776-782, :391-406.
- Field `chrome$item_order`; text `lss_order_note()` and `lss_random_group_note()` joined by `". "`; same props and merge as exclusive; chrome row.

**row-attr** - :84-89, :740-749, :335-370; merge :1707-1708.
- Field: attribute label (`lss_attr_rows()`).
- Language cells: rules of a family via `lss_attr_rule_chunks` (label `value_descriptor_props`, code `rule_code_props` = `font_code`, `size_meta - 1`, `color_text`, plain `value_label_props`); else author text via `lss_compose_chunks(text, value_descriptor_props)` (muted italic); formula (`raw`) as written in `equation_props` (`font_code`, `body_size`, `color_text`); empty marker muted when nothing.
- Merged across languages when the text is identical in every language (`merge`). Chrome row when it has rule `lines`.

**row-default** - :84-89, :763-770, :372-389.
- Field: `dr$label`; language cells text as stored in `value_label_props` (no HTML parsing), or empty marker. Merged when `span_note`; chrome row when `chrome_note`.

### Cards-layout localized blocks (description, welcome, end text)

**localized-block-title** - render_toc.R:775-784.
- Paragraph with one run: chrome title (`description_title`, `welcome_text_title`, `end_text_title`), `font_body`, `size_heading1`, bold, `color_primary`, chrome tag. No paragraph properties set (no spacing, no keep-with-next, no bookmark, no outline level).

**localized-block-table** - render_toc.R:786-802.
- One-row table, one column per language, cells `lss_compose(html, size = size_question)`; `lss_table_polish`, `lss_language_header`, `lss_proofing_mark(langs)`; left aligned.

### Quotas

**quotas-table** - render_toc.R:220-264.
- Columns `name, limit, action, condition, message`; header labels chrome `quotas_title`, `quota_limit`, `quota_when_full`, `quota_condition`, `quota_message`.
- `font_body` all, `size_question` all; header bold `color_primary` fill `color_band`; name column body bold `color_primary`; borders 0.5 pt `color_grid` hline, vline, outer left / right; valign body top, header center; padding 3 all sides; align left, limit centre (header and body).
- Widths: name 1.00, limit 0.55, action 1.15, condition 1.70, message `content_width_in - 4.40`.
- Proofing: body `"", "", chrome, "", ""`, header all chrome.
- Content: name = first non-empty `quotals_name` else `quotas$name`, plus `" (" + quota_active|quota_inactive + ")"`; limit = `qlimit`; action = chrome `quota_action_terminate` (1) / `quota_action_confirm` (2) / raw value; condition = `lss_quota_condition()` (question code `=` code (label), `∈ {..}` via chrome `inset`, joined by chrome `and`) or empty marker; message cell composed: per language, lines separated by `"\n"`, prefix `"<Language label>  "` (bold muted) when > 1 language, message tags stripped; empty marker when none. Cell props `font_body`, `size_question`, `color_text`.

### Assessments

**assess-rules-table** - render_assessments.R:326-370.
- Columns `rule, scope, total, message`; header chrome `assess_rule`, `assess_scope`, `assess_total`, `assess_message`.
- `polish()` (render_assessments.R:308-323): `font_body`, `size_question` all; header bold `color_primary`, fill `color_band`; borders 0.5 pt `color_grid` hline, vline, outer left / right; valign body top, header center; padding 3; align left all.
- rule column body bold `color_primary`.
- Widths 1.50, 1.40, 0.90, message `content_width_in - 3.80`.
- Proofing: body all `""`, header all chrome.
- Content: rule = first non-empty name across languages or empty marker; scope = chrome `assess_scope_total` or `sprintf(assess_scope_group_fmt, group title or gid)`; total = `sprintf(assess_range_fmt, min, max)`; message composed like the quotas message cell (language label prefix in `font_body`, `size_question`, `color_muted`, bold; text `color_text`).

**assess-scores-table** - render_assessments.R:373-391, preceded by a spacer paragraph.
- Columns `question, scores`; header chrome `assess_question`, `assess_scores`; same `polish()`; question body `font_code`.
- Widths 1.60 and `content_width_in - 1.60`.
- Proofing: body `code, code`, header chrome.
- Content: question code; scores `"code = score"` joined by `", "`, dual-scale lines `sprintf(assess_scale_fmt, n, pairs)` joined by `"\n"` in a plain-text cell (flextable converts `\n`; see Open questions).

### Variable index

**index-table** - render_toc.R:21-65.
- Columns `Variable, No`; header chrome `meta_variable`, `meta_no`; sorted by `tolower(code)`.
- `font_body` all, Variable body `font_code`; size `size_question` all; header bold `color_primary` fill `color_band`; borders removed then 0.5 pt `color_grid` hline all (no vertical lines); valign body top, header center; padding 2 all; Variable left, No right (header and body).
- Widths 2.6 and 0.6 (table narrower than the text block, left aligned).
- Proofing: body `"", ""` (the code font pass adds noProof to Variable runs), header chrome.

## Direct XML work

1. **Group bookmarks inside the dense table** (render_table_template.R:482-504). After `body_add_flextable`, `officer::docx_current_block_xml(doc)` returns the `w:tbl`; rows without `w:trPr/w:tblHeader` are taken in order and the i-th one is matched to `rows[[i]]` (assumes one `w:tr` per row record, no header in that set). For a `group` row, `<w:bookmarkStart w:id="lssdoc_group_N" w:name="lssdoc_group_N"/>` is added as a child of the first `w:p` after its `w:pPr` and `<w:bookmarkEnd w:id="lssdoc_group_N"/>` as its last child. Why: flextable has no bookmark chunk; the TOC links need a target. The `w:id` is the name string, not a number (comment: unique, cannot collide with officer's uuids).
2. **Outline level on section headings** (render_utils.R:202-230, called by my section headings): `w:outlineLvl w:val="0"` inserted into the heading's `w:pPr` before `w:divId|w:cnfStyle|w:rPr|w:sectPr|w:pPrChange`. Why: `fp_par` has no outline argument; Word navigation pane.
3. **Section bookmarks**: `officer::body_bookmark()` on each heading (render_utils.R:183), officer-generated XML.
4. **Internal links of the TOC**: `officer::hyperlink_ftext(href = "#lssdoc_...")` (render_toc.R:567-569). officer writes the hyperlink for an href starting with `#` (see Open questions on anchor versus relationship).
5. **Dot leader tab** (render_toc.R:670-685): S3 method `to_wml.lssdoc_dot_tab` edits the XML string officer produces for the tab stop, `w:leader="none"` -> `w:leader="dot"`. Why: `officer::fp_tab()` has no leader argument. Registered with `@exportS3Method officer::to_wml`.
6. **PAGEREF fields** (render_toc.R:700-702): `officer::run_word_field("PAGEREF <bm> \h")` writes three runs (fldChar begin, instrText, fldChar end) with no result run. `\h` makes the number a hyperlink.
7. **noProof on PAGEREF runs** (render_toc.R:713-724): xml2 XPath on the whole body finds runs whose `w:instrText` starts with `PAGEREF `, and the run just before and just after holding a `w:fldChar`; `lss_proofing_set(runs, "!")` inserts `w:noProof` into their `w:rPr` (created if absent) in schema order (render_proofing.R:287-...). Called after the body is complete (render_lss_docx.R:364; also questionnaire_build.R:1293).
8. **Language on runs** (`lss_proofing_run`, used by titles, subtitle, headings, TOC links and ranges, notes, consent error label, localized block title): `to_wml.lssdoc_lang_run` injects `<w:lang w:val=".."/>` into the run's XML string.
9. **Table marks in w:tblDescription and w:tblCaption**: proofing roles (`lss_proofing_mark`, every table of my files) and the cantSplit flag (`lss_cant_split_mark`, dense table only) are smuggled through the table's alt text and title, then read, applied and removed by `lss_apply_proofing` and `lss_apply_cant_split` (render_utils.R:541-571): rows whose estimated line count (`lss_row_lines`, 0.6 em per character at the largest run size, grid widths minus cell margins) is at most 10 get `<w:cantSplit/>` as first child of `w:trPr`.
10. **updateFields** (render_layout.R:20-...): after `print()`, the .docx zip is unpacked, `<w:updateFields w:val="true"/>` is written into `word/settings.xml`, and every field is marked dirty in document / header / footer parts, then repacked. This is what makes Word fill the PAGEREF fields of the TOC on opening.

TOC page numbers in full: paragraph `w:pPr` holds `w:tabs` with, for groups
that have a range, a left tab at `tab` in and always a right tab at
`content_width_in` with `w:leader="dot"`; spacing before / after 2 pt; left
indent 0 or 18 pt. Runs: `w:hyperlink` to the bookmark containing the label
run (11 pt accent, bold for sections); for groups a `w:tab` run and the range
run (11 pt muted); a `w:tab` run; then the PAGEREF field runs (11 pt muted,
noProof). Without `page_numbers`, group entries keep only the left tab and the
range; section entries are a bare link paragraph. Targets: section bookmarks
by `body_bookmark` on the heading paragraphs; group bookmarks by xml2 in the
first cell of the group row (table layout) or on the group headings (cards,
not in my files).

## Layout computations

- **Dense table body size** (render_table_template.R:142, :1508): `size_meta`, minus 1 from three languages; header `size_lang_header`, minus 1 from three languages. The Filter plain / label runs stay at `size_meta`; raw expressions and rule codes at `size_meta - 1` regardless of language count.
- **Dense table widths** (render_table_template.R:1647-1694), inches:
  - No = max(0.30, `lss_no_width(labels, body_size, 6)`) where `lss_no_width` = (digits x 0.56 + periods x 0.28) x size + padding + 1 pt, rounded up to 0.01 in (item_numbers.R:191-201).
  - Filter = max(0.58, `lss_filter_label_width(labels, font_body, size_meta, 6)`) over the level labels `sprintf(filter_level_fmt, label, "")` trimmed.
  - Field = `lss_table_field_width`: max(0.62, widest word bold at body size + 6 pt padding for ordinary rows, + 8 pt for group / description / welcome / endtext rows) (render_table_template.R:1871-1878).
  - Fixed: Type 0.62, Mandatory 0.50, Value 0.55; Variable base 1.30.
  - `lss_filter_label_width` (render_filter.R:531-542): labels split at spaces and after hyphens (no-break space does not split), widest part measured by `lss_q_text_width` (gdtools `strings_sizes` when installed, else 0.56 em per character body font, 0.61 code; questionnaire_text.R:294-315), + padding + 1 pt, rounded up to 0.01 in.
  - Growth: `needs` = widest Variable word (bold, body size, 6 pt padding) and widest word of the plain filter text (regular, `size_meta`); `lss_grow_columns(c(1.30, filter_w), needs, total - meta)` gives at most 15 % of the language room to the two columns together, Variable served first (render_table_template.R:1898-1906).
  - Language column = max((`content_width_in` - meta) / n_lang, 0.40).
  - Total = `content_width_in` (follows page format: 6.30 portrait, 9.72 A4 landscape, 14.56 A3 per comment :1640-1641), never adjusted for language count.
- **Fixed widths elsewhere**: cover table 1.4 + 3.2 (not tied to the text width); quotas 1.00/0.55/1.15/1.70/remainder; assessments rules 1.50/1.40/0.90/remainder, scores 1.60/remainder; index 2.6/0.6; consent and localized blocks `content_width_in / n_lang` (via `lss_table_polish`).
- **TOC tab stop** (render_toc.R:640-641): `tab = (18 + widest group name width at font_body, entry_size + 14) / 72` in, capped at `content_width_in - 1.25`. Group indent 18 pt. Page-number tab at `content_width_in`.
- **cantSplit threshold**: rows with at most 10 estimated lines (render_utils.R:541).
- **Keep-with-next rows** (`lss_table_keep_rows`, render_table_template.R:1823-1852): block = a `leaf` / `subq` row (not a comment / file-count row) and following rows; group rows (banner, filter, random, description) always kept; within a block the first row, the row before the last, the row before a comment row and scale headers are kept; welcome / description / endtext never; the last table row never. Applied with `flextable::keep_with_next(i = keep, value = TRUE, part = "body")` (render_table_template.R:1784-1787), which sets `w:keepNext` on every paragraph of those rows.
- **Merges**: `merge_at(i, j = language columns)` for exclusive, order note, group filter, group random and identical attribute / default rows, only when more than one language (render_table_template.R:1716-1721). Field / meta columns never merged; group rows are not merged either (each language column keeps its own name).

## Workarounds to keep

- **Static TOC instead of a Word TOC field** (render_toc.R:520-526): Word's auto-refresh before pagination gives page `1` everywhere; LibreOffice does not refresh field values on open or in headless PDF conversion, so a TOC field looks empty; a static list is visible in every viewer.
- **PAGEREF written without a result** (render_toc.R:689-695): Word shows nothing until it updates fields (the document asks it to on opening, via updateFields) rather than a wrong number; LibreOffice computes the number at layout.
- **Dot leader via XML rewrite** (render_toc.R:664-666): officer `fp_tab()` cannot set a leader.
- **Bookmarks in table rows by XML** (render_table_template.R:473-478): flextable has no bookmark chunk; id derived from the name to avoid collisions with officer's uuid ids.
- **Section heading as styled paragraph, not "heading 1"** (render_utils.R:154-163): identical rendering in Word, LibreOffice and the PDF path, independent of the template's heading style; outline level added so Word's navigation pane still lists it.
- **cantSplit only on short rows** (render_utils.R:512-520): flextable sets `w:cantSplit` on all rows or none; a row that cannot split and is taller than a page loses text in Word. The flag is passed through `w:tblCaption` because `set_table_properties()` would reset other properties.
- **Proofing marks through `w:tblDescription`** (render_proofing.R:129-134): flextable writes no `w:lang` on runs.
- **Dense table uses the body font for codes** (render_table_template.R:144-148, :1523-1527): Consolas is wide and wraps long variable names, stealing width from language columns.
- **Mandatory header abbreviated** (render_table_template.R:103-107): `meta_mandatory_short` so the column stays at 0.50 in.
- **Group filet drawn as the bottom border of the row above** and dropped when the group is the first body row (render_table_template.R:1736-1750); same for the accent borders of welcome / end text (:1765-1776).
- **Body size step-down from three languages** applied identically to composed cells and polish (render_table_template.R:135-142, :1502-1511) so they stay in lockstep.
- **Outer vlines added explicitly** (render_meta_table.R:51-53): otherwise flextable leaves the table open on the sides. Same pattern in dense, quotas, assessments tables.
- **No separate end-text paragraph in table layout** (render_lss_docx.R:334-340): the end text is a table row.
- **TOC page break**: the caller does not add a second page break before the audit (render_lss_docx.R:238-241) because it produced an empty page.
- **0.40 in floor on language columns** (render_table_template.R:1644-1646): if it binds, landscape is the fix, not automatic.
- **Empty strings in chunks**: `%||_%` exists because `as_chunk(NA)` / `as_chunk(NULL)` is rejected by flextable (render_table_template.R:1908-1910), though it is no longer called.
- **Dual-scale 2-D arrays reuse the scale_header field of the subquestion line** for the column label (render_table_template.R:982-1003) - content rule, not a writer quirk, but the parenthesised facet must survive.

## Open questions

1. `flextable::as_chunk("\n")` and plain-text cells containing `"\n"` (scores table dual-scale lines): I assume flextable writes a `w:br` inside the same paragraph. Not verified in this code; the new writer must decide (line break versus new paragraph). The cantSplit estimate counts `w:br` (render_utils.R:575-581), so it expects breaks, not paragraphs.
2. Repeating header rows in the dense table: the comment (render_table_template.R:13-14) relies on flextable's default `w:tblHeader`; no call sets it explicitly. The quotas, assessments and index tables likely get the same default. Table layout (fixed or autofit) is also left to flextable defaults; not set anywhere in my files.
3. How officer writes `hyperlink_ftext(href = "#bookmark")` (a `w:anchor` internal link or an external relationship to `#...`) cannot be read from this code.
4. `officer::body_bookmark` placement (around runs of the heading paragraph) and its id format are officer internals.
5. `lss_table_bookmark_groups` matches row records to `w:tr` by position. If flextable ever emitted more than one `w:tr` per record or merged rows vertically, bookmarks would shift. Group bookmarks land in the Field cell, not the language cell holding the name.
6. Paragraph spacing inside flextable cells (before / after, line spacing) is not set by my files; flextable defaults apply (`padding` sets cell margins, not paragraph spacing). The new writer needs the values flextable actually writes.
7. `lss_table_value_codes` and `` `%||_%` `` have no caller in `R/` (tests not checked). Candidates for removal rather than porting.
8. Cover strings `"(untitled survey)"` (render_cover.R:54) and `"Group <gid>"` (render_utils.R:459) are English literals, not chrome. Value tokens (`[num]`, `Y/blank`, ...) are literals too.
9. `fp_par(padding.left = indent)` in the TOC: officer maps paragraph `padding.*` to spacing / indentation; the exact OOXML (`w:ind w:left` in twips, `w:spacing w:before/after`) is an officer detail to replicate.
10. The empty chunk `flextable::as_chunk("")` in the consent box cell (render_toc.R:415) uses flextable default text props, not the theme.
