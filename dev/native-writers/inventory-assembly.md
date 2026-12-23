# Inventory: assembly, theme and shared parts

Scope: R/render_documentation.R, R/render_lss_docx.R, R/render_layout.R,
R/render_theme.R, R/render_utils.R, R/render_proofing.R, R/html.R,
R/render_audit.R, R/render_audit_section.R, R/render_lss_audit_docx.R,
R/lss_pdf.R (3433 lines in all). Calls into other files are followed only
to say what is emitted; those files are covered by other inventories.

Classes: C computes only (no officer/flextable call), E emits, M mixed.
Functions that edit raw XML (xml2, regex) with no officer constructor are
counted E: their job is to write the document.

## Functions

| Function | file:line | Lines | Class | Role |
|---|---|---|---|---|
| render_documentation | render_documentation.R:570 | 72 | C | Exported. Validates `output`, warns on `show_technical_attrs`, dispatches to the docx or pdf renderer by extension. |
| lss_detect_output_format | render_documentation.R:647 | 12 | C | `.docx` -> "docx", `.pdf` -> "pdf", else `lssdoc_bad_output_ext`. |
| .render_documentation_pdf | render_documentation.R:664 | 6 | C | Renders to a temp `.docx`, then `.docx_to_pdf()`. |
| .render_documentation_docx | render_lss_docx.R:9 | 375 | M | Full documentation: validation, theme build, state, document assembly, post-processing, save. |
| lss_inject_update_fields | render_layout.R:20 | 73 | E | Post-save: unzip, add `w:updateFields`, mark every field dirty, rezip. |
| lss_resolve_titles | render_layout.R:103 | 15 | C | Per-language titles from `title` arg or survey settings. |
| lss_header_titles | render_layout.R:127 | 10 | C | `surveyls_title` per language, "" when missing. |
| lss_margin_side_in (constant) | render_layout.R:141 | 1 | C | Side margin 0.98 in. |
| lss_content_width_in | render_layout.R:160 | 9 | C | Usable body width per page format. |
| lss_render_section_props | render_layout.R:179 | 35 | E | `officer::prop_section()`: page size, margins, header, footer. |
| lss_build_header | render_layout.R:226 | 25 | M | Header block: one right-aligned paragraph per language title, truncated. |
| lss_build_footer | render_layout.R:255 | 18 | E | Footer block: right-aligned `PAGE/NUMPAGES`. |
| lss_render_theme | render_theme.R:19 | 69 | C | Default theme list (palette, width, fonts, sizes, empty marker). |
| lss_normalize_authors | render_theme.R:107 | 34 | C | Normalize `authors` to list(name, affiliation, orcid). |
| lss_normalize_description | render_theme.R:148 | 12 | C | NULL or one non-blank string. |
| lss_validate_font | render_theme.R:167 | 11 | C | NULL or one non-empty string. |
| lss_validate_colors | render_theme.R:193 | 41 | C | Check 8 names and hex values; rename to `color_<name>`. |
| lss_validate_base_size | render_theme.R:241 | 11 | C | 7..16, rounded to integer. |
| lss_validate_logo | render_theme.R:256 | 28 | C | NULL or existing png/jpg/jpeg path. |
| lss_render_state | render_utils.R:18 | 11 | C | Mutable env: group index, model, numbers, random groups, index entries. |
| lss_variable_name | render_utils.R:59 | 13 | C | Variable name in brackets / underscore / expression style. |
| lss_other_variable | render_utils.R:81 | 3 | C | `code[other]`. |
| lss_other_checked_variable | render_utils.R:97 | 4 | C | `code[otherchecked]` for type M with other. |
| lss_file_count_variable | render_utils.R:110 | 4 | C | `code[filecount]` for type `|`. |
| lss_comment_variable | render_utils.R:131 | 4 | C | `code[SQcomment]` / `code[comment]`. |
| lss_group_bookmark | render_utils.R:139 | 3 | C | `lssdoc_group_<n>`. |
| lss_section_bookmark | render_utils.R:147 | 3 | C | `lssdoc_section_<name>`. |
| lss_render_section_heading | render_utils.R:167 | 18 | E | Top-level section heading paragraph + outline level 1 + bookmark. |
| lss_set_outline_level | render_utils.R:202 | 29 | E | Inserts `w:outlineLvl` into the pPr of the paragraph at the cursor (xml2). |
| lss_language_label | render_utils.R:232 | 16 | C | Language code -> endonym (9 known, else the code). |
| lss_quote_marks | render_utils.R:261 | 14 | C | Opening/closing quote marks per language. |
| lss_truncate_title | render_utils.R:282 | 6 | C | Trim, cut at 80 chars with "...". |
| lss_compose | render_utils.R:299 | 21 | M | HTML -> flextable paragraph, or muted em dash when empty. |
| lss_compose_chunks | render_utils.R:344 | 44 | M | HTML blocks/runs -> flextable chunks (marks, list markers, line breaks). |
| lss_compose_plain | render_utils.R:392 | 15 | M | One plain-text flextable paragraph, em dash fallback. |
| lss_any_present | render_utils.R:412 | 7 | C | Any non-blank value in a list. |
| lss_yes_no | render_utils.R:436 | 10 | C | Y/N/S -> localized Yes/No/Soft. |
| lss_group_title | render_utils.R:457 | 4 | C | First non-empty group name among langs, else "Group <gid>". |
| lss_equation_formula | render_utils.R:476 | 13 | C | `equation` attribute or cleaned question text, outer braces stripped. |
| lss_strip_outer_braces | render_utils.R:497 | 12 | C | Remove braces around a single `{...}` expression. |
| lss_cant_split_mark | render_utils.R:523 | 4 | E | Marks a flextable via `word_title = "lssdoc-cantsplit"`. |
| lss_apply_cant_split | render_utils.R:541 | 31 | M | On marked tables, adds `w:cantSplit` to rows estimated at <= 10 lines; removes mark. |
| lss_row_lines | render_utils.R:588 | 45 | C | Estimates lines of tallest cell of a `w:tr` (reads XML only). |
| lss_proofing_tags | render_proofing.R:28 | 40 | C | One BCP-47 tag per document language, from codes and `proofing_lang`. |
| lss_proofing_tag | render_proofing.R:84 | 18 | C | Tag for a role (language code, "chrome", other code), NULL when it equals the first tag. |
| lss_proofing_run | render_proofing.R:112 | 7 | E | Gives an officer run class `lssdoc_lang_run` + `$lang`. |
| lss_proofing_mark | render_proofing.R:138 | 26 | M | Encodes per-column language roles into flextable `word_description`. |
| lss_proofing_mark_rows | render_proofing.R:179 | 16 | M | Same, per row (used by write_form_docx.R). |
| lss_apply_proofing | render_proofing.R:211 | 63 | M | Reads marks, writes `w:lang`/`w:noProof` on cell runs, noProof on code-font runs, removes marks. |
| lss_proofing_set | render_proofing.R:287 | 36 | E | Inserts `w:lang` or `w:noProof` into each run's rPr in schema order. |
| lss_rpr_order (constant) | render_proofing.R:328 | 8 | C | CT_RPr child order. |
| lss_html_to_blocks | html.R:38 | 114 | C | HTML fragment -> blocks of runs. |
| lss_list_start | html.R:157 | 4 | C | `start` attribute of `ol` or 1. |
| lss_list_marker | html.R:167 | 3 | C | "N. " or "• ". |
| lss_trim_runs | html.R:174 | 23 | C | Drop empty runs, trim edges of block. |
| lss_html_to_text | html.R:208 | 18 | C | HTML -> plain text, blocks joined by "\n". |
| render_audit | render_audit.R:73 | 32 | C | Exported; dispatches docx/pdf. |
| .render_audit_pdf | render_audit.R:110 | 6 | C | Temp `.docx` then `.docx_to_pdf()`. |
| lss_render_audit_section | render_audit_section.R:12 | 80 | M | Audit section of the documentation: heading, summary line, one findings table. |
| .render_audit_docx | render_lss_audit_docx.R:9 | 99 | M | Audit document: theme, cover, body, section, proofing, save. |
| lss_render_audit_full | render_lss_audit_docx.R:112 | 112 | M | Audit body: Heading 1, summary or "no anomalies", one Heading 2 + table per severity. |
| .docx_to_pdf | lss_pdf.R:11 | 72 | C | LibreOffice headless conversion in a temporary profile. |
| lss_soffice_args | lss_pdf.R:99 | 10 | C | Command-line arguments, quoted. |
| lss_file_url | lss_pdf.R:119 | 6 | C | Path -> `file://` URL, percent-encoded. |
| lss_find_soffice | lss_pdf.R:129 | 15 | C | Locate `soffice` (PATH, then 5 fixed paths). |

Totals (64 functions, constants counted as C): C 44 functions / 871 lines; E 8 / 220 lines; M 12 / 907 lines.

render_lss_docx.R:386-439 holds only empty section-divider comments (leftovers of the split into files).

## Order of emission

### Full documentation (`.render_documentation_docx`, render_lss_docx.R:9)

Before the document exists: validation (render_lss_docx.R:52-117), model (121), theme (123-153, see Theme), `audit_lss()` if `show_audit` (175-179), state (180), card widths into theme (184-191), resolved titles (195), section properties built (196-204) but applied only at the end.

1. `officer::read_docx()` with no path: officer's built-in template (render_lss_docx.R:207).
2. Cover: `lss_render_cover()` (render_cover.R:15; called at render_lss_docx.R:208) with logo, source/privacy/admin flags, titles, authors, description.
3. Page break: `officer::body_add_break()` (render_lss_docx.R:218).
4. If `show_toc` and >= 2 groups: `lss_render_toc()` (render_toc.R:533; called at 233), then page break `body_add_break()` (236). The TOC entries are computed from `toc_sections` (222-231): audit (findings > 0), consent (`lss_consent_present`), quotas (rows > 0), assessments (`lss_assessments_present`), index (any group with questions).
5. If `show_audit` and findings > 0: `lss_render_audit_section()` (render_audit_section.R:12; called at 242). No page break before (comment 239-241: TOC break already there; a second break gave an empty page). When the TOC is skipped the audit follows the cover's page break.
   - 5a. section heading "audit_findings_title" with bookmark `lssdoc_section_audit` (render_audit_section.R:13-16);
   - 5b. summary paragraph (21-30);
   - 5c. findings flextable (35-89).
6. If `show_consent`: `lss_render_consent()` (other file; called at 248).
7. Section heading `chrome$questionnaire_title`, bookmark `lssdoc_section_questionnaire` (253-256).
8. Survey notes: `lss_render_survey_notes(doc, lss_survey_notes(...))` (render_toc.R:499/473; called at 259).
9. Body, by template:
   - "table" (262-311): rows collected (description 268-275, welcome 276-283, per group `lss_table_template_rows_for_group()` 284-297, endtext 298-305), then one call `lss_render_table_template()` (306) emits the single dense table.
   - "cards" (312-333): `lss_render_description()` (314), `lss_render_welcome()` (317), `lss_render_group()` per group (324).
10. Cards only, if `show_endtext`: `lss_render_endtext()` (338-340).
11. If `show_quotas`: `lss_render_quotas()` (345).
12. If `show_assessments`: `lss_render_assessments()` (348).
13. If `show_index` and index entries collected: `lss_render_index()` (350-352).

After the body:

14. `officer::body_set_default_section(doc, section)` (358): page size, margins, header, footer (one section for the whole document).
15. `lss_q_set_styles_lang(doc, theme$lang_tags[[1]])` (362; questionnaire_build.R:1400): regex rewrites the first `<w:lang w:val=...` in the unpacked `word/styles.xml`.
16. `lss_apply_proofing(doc, theme)` (363): table marks -> run `w:lang`/`w:noProof`; code-font runs -> `w:noProof`.
17. `lss_toc_page_noproof(officer::docx_body_xml(doc))` (364; render_toc.R:713): `w:noProof` on the three runs of every `PAGEREF` field.
18. `lss_apply_cant_split(doc)` (365): `w:cantSplit` on short rows of marked tables.
19. `print(doc, target = output)` (366): officer writes the zip.
20. `lss_inject_update_fields(output)` (370): unzip, `w:updateFields`, `w:dirty="1"`, rezip.
21. cli success message with size and group count (374-381).

PDF: steps 1-20 into `tempfile(fileext = ".docx")`, then `.docx_to_pdf()` (render_documentation.R:664-669).

### Audit document (`.render_audit_docx`, render_lss_audit_docx.R:9)

1. `officer::read_docx()` (74).
2. Cover: `lss_render_cover(..., subtitle = chrome$cover_subtitle_audit, logo..., authors, description)` (75-80). No `titles`, `show_source`, privacy or admin arguments are passed: the cover's defaults apply.
3. Page break `body_add_break()` (81).
4. `lss_render_audit_full()` (82):
   - 4a. "audit_findings_title" paragraph in style "heading 1" (114-124);
   - 4b. if no findings: italic "audit_no_anomalies" paragraph and stop (126-137);
   - 4c. summary paragraph (140-153);
   - 4d. for error, warning, note with rows: empty "Normal" paragraph (171), "<severity> (<n>)" paragraph in style "heading 2" (172-182), findings flextable centered (183-220).
5. `lss_render_section_props("A4-portrait", n_langs)` (87) with no `theme` and no `header_titles`: no header, footer built from a fresh default theme. Applied by `body_set_default_section()` (88).
6. `lss_q_set_styles_lang()` (92).
7. `lss_apply_proofing()` (93).
8. `print(doc, target = output)` (94).

Not done for the audit document: no `lss_inject_update_fields()` (so no `updateFields`, footer PAGE/NUMPAGES not marked dirty), no `lss_apply_cant_split()`, no `lss_toc_page_noproof()`, no bookmarks, no outline levels set by the package (the "heading 1/2" styles carry whatever the template gives).

## Theme

Built by `lss_render_theme(base_size)` (render_theme.R:19-87). Files reading each field from a grep of `theme$<field>` in R/.

| Field | Default | Unit | Meaning | Read in |
|---|---|---|---|---|
| color_primary | #133B52 | hex | Headings, group filets, header text of tables, section heading underline | questionnaire_build, render_assessments, render_audit_section, render_cover, render_item, render_lss_audit_docx, render_meta_table, render_table_template, render_toc, render_utils, write_form_docx |
| color_accent | #3A7C8C | hex | Hyperlinks, ORCID, URL links, group underline in cards | questionnaire_build, render_cover, render_table_template, render_toc |
| color_band | #E9F2F6 | hex | Light header backgrounds | render_assessments, render_audit_section, render_cover, render_item, render_lss_audit_docx, render_meta_table, render_table_template, render_toc, write_form_docx |
| color_band_dark | #1F4E5F | hex | Dark meta-table header (cards) | render_meta_table, render_table_template, write_form_docx |
| color_zebra | #F4F8FA | hex | Tint of Question rows (table template) | render_meta_table, render_table_template |
| color_grid | #D3DCE2 | hex | 0.5 pt border colour | render_assessments, render_audit_section, render_item, render_lss_audit_docx, render_meta_table, render_table_template, render_toc, write_form_docx |
| color_text | #222222 | hex | Body text | (same 11 files as color_primary) |
| color_muted | #6E6E6E | hex | Header/footer, empty marker, secondary text | questionnaire_build, render_assessments, render_cover, render_item, render_layout, render_meta_table, render_table_template, render_toc, render_utils, write_form_docx |
| color_white | #FFFFFF | hex | Text on dark bands | render_meta_table, render_table_template, write_form_docx |
| color_warning | #C45911 | hex | Severity "warning" | render_audit_section, render_lss_audit_docx |
| color_error | #9E1B1B | hex | Severity "error" | render_audit_section, render_lss_audit_docx |
| color_note | #5B5B5B | hex | Severity "note" | questionnaire_build, render_audit_section, render_lss_audit_docx |
| content_width_in | 6.30 | in | Usable body width; overridden per page format | questionnaire_build, render_assessments, render_audit_section, render_item, render_layout, render_lss_docx, render_meta_table, render_table_template, render_toc, write_form_docx |
| font_body | "Calibri" | font name | Body font | 14 files (all renderers) |
| font_code | "Consolas" | font name | Code font; also the key for noProof | questionnaire_build, render_assessments, render_cover, render_item, render_lss_audit_docx, render_lss_docx, render_meta_table, render_proofing, render_table_template, render_toc, write_form_docx |
| size_meta | base-2 (8) | pt | Meta band, header, footer, plain default | render_item, render_layout, render_meta_table, render_table_template, render_utils |
| size_lang_header | base-1 (9) | pt | Language header row | render_meta_table, render_table_template |
| size_question | base (10) | pt | Question text, summaries | render_assessments, render_audit_section, render_item, render_lss_audit_docx, render_lss_docx, render_meta_table, render_toc, render_utils, write_form_docx |
| size_subq | base-1 (9) | pt | Subquestions | render_item, render_toc |
| size_answer | base-1 (9) | pt | Answers; audit tables | render_audit_section, render_item, render_lss_audit_docx, render_meta_table |
| size_help | base-2 (8) | pt | Help text | render_item, render_toc, write_form_docx |
| size_heading1 | base+4 (14) | pt | Section headings | render_item, render_lss_audit_docx, render_toc, render_utils, write_form_docx |
| size_heading2 | base+1 (11) | pt | Sub-headings, audit severity headings | render_item, render_lss_audit_docx |
| size_cover_title | 22 | pt | Cover title (fixed) | render_cover |
| size_cover_subtitle | 16 | pt | Cover subtitle (fixed) | render_cover |
| size_cover_meta | base (10) | pt | Cover metadata table | render_cover |
| empty_marker | "\u2014" (em dash) | text | Placeholder for empty cells | render_assessments, render_cover, render_item, render_table_template, render_toc, render_utils |

Fields added at run time by `.render_documentation_docx` (render_lss_docx.R):

| Field | Value | Line | Read in |
|---|---|---|---|
| content_width_in | `lss_content_width_in(page_format)`: 6.30 / 9.72 / 14.56 | 128 | see above |
| variable_names | "brackets" / "underscore" / "expression" | 133 | render_item, render_table_template |
| show_language_header | NULL / TRUE / FALSE | 137 | render_item |
| chrome | `lss_chrome_strings(chrome_lang)` | 146 | 15 files |
| chrome_lang | resolved chrome language | 147 | questionnaire_build, render_lss_audit_docx, render_proofing, write_form_docx |
| lang_tags | named vector code -> tag | 151-153 | render_layout, render_lss_audit_docx, render_proofing, write_form_docx |
| meta_no_width_in | `max(0.35, lss_no_width(widest label, size_question, 4))` in | 184-186 | render_meta_table |
| card_label_width_in | `lss_cards_label_width(model, theme, langs, show_attrs)` in | 189-191 | render_item |

The audit document adds only chrome, chrome_lang and lang_tags (render_lss_audit_docx.R:61-70); its theme uses `base_size` 10 and `content_width_in` 6.30 always (no base_size or page format argument).

Theme-changing arguments and resolution:
- `base_size` (documentation only): `lss_validate_base_size()` numeric 7-16, rounded (render_theme.R:241-251); passed to `lss_render_theme()`, which derives every `size_*` except the two cover sizes (render_theme.R:71-83).
- `font`, `font_code`: `lss_validate_font()` (render_theme.R:167); non-NULL replaces `font_body` / `font_code` (render_lss_docx.R:138-139; render_lss_audit_docx.R:58-59). Not checked for installation.
- `colors`: `lss_validate_colors()` (render_theme.R:193-233) accepts only primary, accent, band, band_dark, zebra, grid, text, muted; hex `#RGB` or `#RRGGBB`; renamed to `color_<name>`, merged by `utils::modifyList` (render_lss_docx.R:140; render_lss_audit_docx.R:60). white, warning, error, note cannot be overridden. A 3-digit hex is passed through as is (no expansion).
- `page_format` -> `content_width_in` (see Layout computations).
- `chrome_lang`: `lss_resolve_chrome_lang(chrome_lang, langs)` (chrome_strings.R:2105).
- `proofing_lang`: `lss_proofing_tags()` (render_proofing.R:28).
- `variable_names`, `show_language_header`: stored on the theme as is.

## Page setup, headers and footers

- Formats (render_layout.R:188-193), inches: A4-portrait 8.27 x 11.69 portrait; A4-landscape 11.69 x 8.27 landscape; A3 16.53 x 11.69 landscape (A3 is always landscape).
- "auto": resolved in `.render_documentation_docx` by template, "table" -> A4-landscape, "cards" -> A4-portrait (render_lss_docx.R:89-95). `lss_render_section_props` and `lss_content_width_in` also map a leftover "auto" to A4-portrait (render_layout.R:162, 182-187). The audit document is always "A4-portrait" (render_lss_audit_docx.R:87).
- Margins (render_layout.R:201-209): top 1.0, bottom 1.0, left 0.98, right 0.98 (`lss_margin_side_in`, render_layout.R:141), header distance 0.4, footer distance 0.4, all inches, via `officer::page_mar()`.
- Sections: one, the default section set at the end with `body_set_default_section()` (render_lss_docx.R:358; render_lss_audit_docx.R:88). No section breaks; page breaks only (`body_add_break`).
- Header (`lss_build_header`, render_layout.R:226-250): `header_default`. One paragraph per non-empty title, in language order, right aligned (`fp_par(text.align = "right")`), run in `font_body`, `size_meta`, `color_muted`; text `lss_truncate_title()` (80 chars, "..." ASCII). Run k declares language `langs[[k]]` through `lss_proofing_run()` (no tag for the first language). Returns NULL (no header) when `show_header_title = FALSE`, when every title is blank, or (audit) when no titles are passed. Source of titles: `lss_resolve_titles()` (render_layout.R:103): `title` arg (single string for all languages, or named vector per language with fallback) else `surveyls_title` per language.
- Footer (`lss_build_footer`, render_layout.R:255-272): `footer_default`, one right-aligned paragraph: `run_word_field("PAGE")`, `ftext("/")`, `run_word_field("NUMPAGES")`, all `font_body`, `size_meta`, `color_muted`. No language marking on these runs.
- First page: not different; the cover carries the same header and footer (render_layout.R:172-175: `prop_section()` does not expose "different first page").
- Page counter: "X/Y" as above. The roxygen of `lss_render_section_props` (render_layout.R:172) says "centered Page X of Y"; the code writes right-aligned "X/Y".
- Audit document footer: built with `lss_render_theme()` defaults because no theme is passed (render_lss_audit_docx.R:87; render_layout.R:180), so it ignores `font` and `colors`.

## Document properties and settings

- Core properties: none set. No title, author, subject, date or language is written to `docProps/core.xml` by these files; whatever officer's template carries stays.
- Base document: `officer::read_docx()` without a path, officer's bundled template (render_lss_docx.R:207; render_lss_audit_docx.R:74).
- Styles used by name: "heading 1" (render_lss_audit_docx.R:123), "heading 2" (181), "Normal" (171), all in the audit document only. The full documentation does not use Word heading styles: section headings are directly formatted paragraphs with an outline level (render_utils.R:151-184).
- Styles changed: `styles.xml` gets its first `w:lang w:val` replaced by the first language tag (questionnaire_build.R:1400-1406), in both documents. Comment: the officer template declares en-US there (render_lss_docx.R:359-361). Only `w:val` is touched; other attributes of that element are left.
- Settings: `w:updateFields w:val="true"` added to `word/settings.xml` (render_layout.R:36-48), full documentation only. Any existing `w:updateFields` is removed first.
- Fields marked dirty: every `w:fldChar w:fldCharType="begin"` in document.xml, header*.xml, footer*.xml gets `w:dirty="1"` (render_layout.R:54-77), full documentation only.
- The roxygen of `render_documentation` (render_documentation.R:499-512) documents the resulting Word prompt "update the fields" as expected.

## Constructs

### page_break
- Function: `.render_documentation_docx` (render_lss_docx.R:218, 236), `.render_audit_docx` (render_lss_audit_docx.R:81).
- Call: `officer::body_add_break(doc)` (officer default: a paragraph holding a page break).
- After the cover always; after the TOC when the TOC is present.

### section_heading
- Function: `lss_render_section_heading` (render_utils.R:167-184); used for audit, questionnaire (render_lss_docx.R:253), and in other files consent, quotas, assessments, index.
- Calls: `officer::body_add_fpar(fpar(ftext(...), fp_p = fp_par(...)))`, then `lss_set_outline_level(doc, 1L)`, then `officer::body_bookmark(doc, bookmark)`.
- Run: font `theme$font_body`, size `theme$size_heading1` (base+4), bold TRUE, colour `theme$color_primary`; italic/underline officer defaults (off). Language: `lss_proofing_run(..., theme)`, role "chrome" -> `w:lang` only when the chrome tag differs from the first document tag.
- Paragraph: `padding.top = 18`, `padding.bottom = 6` (pt; constants), bottom border `fp_border(color = theme$color_primary, width = 1)` (1 pt, officer default style solid), `keep_with_next = TRUE`. Other fp_par properties at officer defaults (left alignment, line spacing 1, no indent).
- Outline level: `w:outlineLvl w:val="0"` (Word level 1).
- Bookmark: `lssdoc_section_<name>` (render_utils.R:147), wrapping the paragraph (officer `body_bookmark` on the cursor).
- Text: chrome string (`theme$chrome$questionnaire_title`, `audit_findings_title`, ...).

### audit_summary_line (documentation)
- Function: `lss_render_audit_section` (render_audit_section.R:17-30).
- Call: `body_add_fpar(fpar(ftext(...)))`, default `fp_par()`.
- Run: `font_body`, `size_question`, `color_text`; chrome language via `lss_proofing_run`.
- Text: `sprintf(chrome$audit_summary_fmt, n_findings, n_errors, n_warnings, n_notes)`: chrome format + computed counts from `audit_lss()`.

### audit_findings_table (documentation)
- Function: `lss_render_audit_section` (render_audit_section.R:34-89).
- Data: `audit$findings[, c("severity", "location", "language", "message")]` (the `check` column is dropped, 31-33). One header row, one body row per finding.
- Calls: `flextable::flextable`, `set_header_labels`, `color`, `bold`, `font`, `fontsize`, `bg`, `border_remove`, `hline`, `vline`, `vline_left`, `vline_right`, `valign`, `padding`, `align`, `width`, `body_add_flextable(align = "left")`.
- Header labels: chrome `audit_col_severity`, `audit_col_location`, `audit_col_language`, `audit_col_message`.
- Font `font_body`, size `size_answer` (base-1), all parts. Header bold, colour `color_primary`, fill `color_band`, valign center. Body valign top.
- Severity cells: bold, colour by value: error `color_error`, warning `color_warning`, note `color_note` (43-52). The cell text is the raw severity value ("error", "warning", "note"), not localized.
- Borders: all removed, then 0.5 pt `color_grid` on every horizontal line, every inner vertical line, left and right outer edges (58-63). Full grid.
- Padding: 2 pt all sides, all parts (66).
- Alignment: left everywhere; body of `language` centered (72-73).
- Widths (in): severity 0.70, location 1.85, language 0.70, message `content_width_in - 3.25` (3.05 in portrait) (78-84). Sum equals `content_width_in`.
- Table layout and line spacing: flextable defaults (no `set_table_properties`); see Open questions.
- Table placed left (`align = "left"`).
- Language mark (87-88): header "chrome" x4; body `c("en", "en", "code", "en")` (the messages are English; language column is codes -> noProof).
- Not marked for cantSplit.

### audit_title (audit document)
- Function: `lss_render_audit_full` (render_lss_audit_docx.R:114-124).
- Call: `body_add_fpar(fpar(ftext(...)), style = "heading 1")`.
- Run: `font_body`, `size_heading1`, bold, `color_primary`; chrome language run. Paragraph: template style "heading 1" (officer ignores fpar paragraph properties when `style` is given; see Open questions).
- Text: chrome `audit_findings_title`.

### audit_no_anomalies (audit document)
- render_lss_audit_docx.R:126-137. Default paragraph; run `font_body`, `size_question`, `color_text`, italic TRUE, chrome language. Text: chrome `audit_no_anomalies`.

### audit_summary_line (audit document)
- render_lss_audit_docx.R:140-153. Same as the documentation summary line.

### audit_spacer
- render_lss_audit_docx.R:171: `officer::body_add_par(doc, "", style = "Normal")`, an empty Normal paragraph before each severity heading.

### audit_severity_heading
- render_lss_audit_docx.R:172-182. `body_add_fpar(..., style = "heading 2")`. Run `font_body`, `size_heading2`, bold, colour by severity (`color_error` / `color_warning` / `color_note`); chrome language. Text: `sprintf("%s (%d)", chrome$audit_severity_<sev>, nrow)`. The comment at 155-159 speaks of pluralizing with "+s"; the code does not pluralize.

### audit_severity_table (audit document)
- render_lss_audit_docx.R:183-220.
- Data: `check, location, language, message` of the rows of that severity.
- Header labels: chrome `audit_col_check`, `audit_col_location`, `audit_col_language`, `audit_col_message`.
- Font `font_body`, size `size_answer`; header bold, `color_primary`, fill `color_band`, valign center; body valign top.
- Borders: all removed, then 0.5 pt `color_grid` horizontal lines only (no vertical lines).
- Padding 2 pt all. Alignment left, body of language centered.
- Widths (in, constants): check 1.6, location 2.2, language 0.5, message 3.6: total 7.9 in, wider than the 6.30 in content width of the A4 portrait page.
- Placed centered (`align = "center"`).
- Language mark: header "chrome" x4; body `c("code", "en", "code", "en")`.
- No severity colouring of cells (the severity is in the heading).

### header_title_paragraph
- See Page setup. `officer::fpar(ftext(...), fp_p = fp_par(text.align = "right"))` in `officer::block_list` (render_layout.R:231-249). Text: survey model `surveyls_title` or `title` arg, truncated.

### footer_page_counter
- `officer::fpar(run_word_field("PAGE"), ftext("/"), run_word_field("NUMPAGES"), fp_p = fp_par(text.align = "right"))` (render_layout.R:264-271). Fields PAGE and NUMPAGES (officer writes them as complex fields with fldChar begin/separate/end; marked dirty afterwards in the documentation only).

### outline_level (paragraph property)
- `lss_set_outline_level` (render_utils.R:202-230), raw XML; also called from render_item.R and questionnaire_build.R.

### bookmark
- `officer::body_bookmark(doc, bookmark)` (render_utils.R:183). Names from `lss_section_bookmark()` and `lss_group_bookmark()` (render_utils.R:139-149).

### flextable paragraph from HTML (`lss_compose`)
- render_utils.R:299-319. Builds a `flextable::as_paragraph` for cells in other files.
- Base run: `fp_text(font.family = font_body, font.size = size (default size_question), color = color (default color_text), italic = italic_default)`.
- Empty fragment: single chunk `theme$empty_marker` in `font_body`, same size, `color_muted`.
- Else chunks from `lss_compose_chunks`.

### chunks from HTML (`lss_compose_chunks`)
- render_utils.R:344-387. Per block: a `"\n"` chunk before every block after the first (in the base style made upright); for a list item a chunk `indent + marker` (indent = two spaces per level above 1; marker "N. " or "• ") upright; then one chunk per run: bold = run bold OR base bold; italic = run italic XOR base italic; underline = run underline OR base underline; vertical.align superscript / subscript / baseline. A `linebreak` run becomes a `"\n"` chunk in the run's style; empty text runs are skipped.

### plain flextable paragraph (`lss_compose_plain`)
- render_utils.R:392-406. One chunk; `font_body`, size default `size_meta`, colour default `color_text`, bold/italic args. Empty or NA text -> `empty_marker` in `color_muted`.

### language-declaring run (`lssdoc_lang_run`)
- `lss_proofing_run` (render_proofing.R:112-118) + `to_wml.lssdoc_lang_run` (questionnaire_build.R:210-218): officer run XML with `<w:lang w:val="tag"/>` appended as last child of `w:rPr` (or a new rPr). Works on `ftext` and `hyperlink_ftext`.

### table cantSplit rows
- `lss_cant_split_mark` (render_utils.R:523) + `lss_apply_cant_split` (render_utils.R:541): see Direct XML work.

## HTML conversion

`lss_html_to_blocks` (html.R:38-151):
- Input wrapped in `<!DOCTYPE html><html><body>...</body></html>` and parsed by `xml2::read_html` (libxml2 HTML parser), so entities are decoded by the parser (html.R:47-49). NULL, empty, NA or blank -> empty list (39-45).
- Whitespace: each text node has runs of space, tab, CR, LF collapsed to one space (103). Leading space of the first text run and trailing space of the last run of each block are trimmed; empty non-break runs dropped (`lss_trim_runs`, html.R:174-196).
- Inline marks (86-90): `b`, `strong` -> bold; `i`, `em` -> italic; `u`, `ins` -> underline; `sup` -> superscript; `sub` -> subscript. Marks nest (accumulate).
- `br` -> a run `text = ""`, `linebreak = TRUE`, carrying current marks (107-112).
- Block tags (81-84): `p`, `div`, `blockquote`, `section`, `article`, `h1`-`h6`, `tr`, `pre` -> flush current block, walk, flush. `h1`-`h6` add bold (133-135). `pre` whitespace is still collapsed. `blockquote` gets no indent.
- Lists: `ul`/`ol` flush and start a counter at `start` attribute (`lss_list_start`, integer up to 9 digits with optional sign, else 1) (113-117, 157-160). `li` flushes, increments its list's counter, makes a block `type = "list_item"`, `level` = nesting depth (1 for top list), `ordered`, `index` (ordered only) (118-130). Nested lists keep separate counts.
- Unknown tags (`span`, `a`, `font`, `mark`, `table`, `td`, `img`...) are transparent: text kept, tag dropped (140-143). Links lose their URL; images, styles, colours, alignments, `value`/`type`/`reversed` list attributes and CSS list styles are dropped (html.R:22-23). `td` is not a block tag, so cells of a row join in one block.
- Comments and other non-text, non-element nodes are ignored (only "text" and "element" handled, 102-105).
- Output block: `type`, `level`, `ordered`, `index`, `runs`; run: `text`, `bold`, `italic`, `underline`, `superscript`, `subscript`, optional `linebreak`.

`lss_list_marker` (html.R:167): ordered "N. ", else "\u2022 ".

`lss_html_to_text` (html.R:208-225): blocks joined by "\n", runs concatenated, line breaks as "\n"; no list markers.

What renderers do with blocks here: `lss_compose_chunks` turns blocks into chunks inside one flextable paragraph (blocks separated by `"\n"` chunks, not by real paragraphs; list items get a text marker and space indentation, not Word numbering).

## Proofing languages

- Tags: `lss_proofing_tags` (render_proofing.R:28-67). Default per language from `lss_q_proofing_lang` (questionnaire_text.R:144-157): a code with a region subtag (2 uppercase letters or 3 digits) kept; fr->fr-FR, de->de-DE, it->it-IT, es->es-ES, en->en-GB; any other code reduced to its primary subtag. `proofing_lang` validated by regex `^[A-Za-z]{2,3}(-[A-Za-z0-9]{1,8})*$`; named vector overrides per language; unnamed accepted only with one tag and one language.
- Document level: first language tag into `styles.xml` (first `w:lang`), both documents (render_lss_docx.R:362; render_lss_audit_docx.R:92).
- Role to tag (`lss_proofing_tag`, render_proofing.R:84-101): a document language code -> its tag; "chrome" -> tag of the first document language whose primary subtag equals `chrome_lang`, else `lss_q_chrome_tag(chrome_lang, first tag)` (NULL when primaries match, else derived tag); any other code (e.g. "en" for audit messages) -> `lss_q_chrome_tag(code, first tag)`. NULL whenever the result equals the first tag (inherits the document default).
- Paragraph-level: none. No `w:lang` is written on a paragraph mark.
- Run level, officer paragraphs: `lss_proofing_run` -> `lssdoc_lang_run` -> `<w:lang w:val>` in rPr (render_proofing.R:112; questionnaire_build.R:210). Used for section headings, header titles, audit lines.
- Run level, flextable tables: flextable cannot set a language on a chunk; tables carry a mark in `w:tblDescription` (alt text), set by `lss_proofing_mark` (format `lssdoc-lang|<n header rows>|<head tags>|<body tags>|<chrome rows or ->|<chrome tag or ->`; "!" = code, "-" = none) or `lss_proofing_mark_rows` (`lssdoc-lang-rows|r1/r2/...`). `lss_apply_proofing` (render_proofing.R:211-273) walks each marked table's `w:tr`, finds the grid column where each `w:tc` starts (`w:gridBefore` + cumulative `w:gridSpan`), and applies that column's tag to every `w:r` in the cell (spanning cell takes its first column's tag); rows in `chrome_rows` take the chrome tag; then removes the mark. Header rows are the first n rows.
- No-proof: "!" -> `w:noProof` on runs of code columns. Then every body run whose `w:rFonts/@w:ascii` equals `theme$font_code` gets `w:noProof`, unless `font_code == font_body` (render_proofing.R:266-271). Headers/footers are not scanned. TOC page-number fields get `w:noProof` (render_toc.R:713, called at render_lss_docx.R:364).
- Element placement: `lss_proofing_set` (render_proofing.R:287-322) creates `w:rPr` if missing, inserts before the first existing child that ranks later in `lss_rpr_order` (CT_RPr order, render_proofing.R:328-335); replaces an existing `w:lang`, keeps an existing `w:noProof`. Only `w:val` is set on `w:lang`.

## Direct XML work

1. Outline level (`lss_set_outline_level`, render_utils.R:202-230): xml2 on `officer::docx_current_block_xml(doc)`. Adds `w:pPr` if missing, removes old `w:outlineLvl`, inserts `<w:outlineLvl w:val="level-1"/>` before the first of `w:divId`, `w:cnfStyle`, `w:rPr`, `w:sectPr`, `w:pPrChange`, else appends. Why: `fp_par()` has no outline level; the navigation pane needs it while keeping a non-style heading. Skips non-paragraph blocks.
2. Language run (`to_wml.lssdoc_lang_run`, questionnaire_build.R:210): string substitution on officer's run XML, adding `<w:lang>`. Why: officer `ftext` has no language property.
3. Table marks via flextable properties: `ft$properties$word_title <- "lssdoc-cantsplit"` (render_utils.R:524) -> `w:tblCaption`; `ft$properties$word_description <- "lssdoc-lang|..."` (render_proofing.R:155-161, 190-192) -> `w:tblDescription`. Set directly because `set_table_properties()` would reset the other properties. Both are side channels removed before saving.
4. cantSplit (`lss_apply_cant_split`, render_utils.R:541-571): xml2 on `docx_body_xml`. For each table with the cantSplit caption, for each `w:tr` whose estimated line count (`lss_row_lines`) <= 10, adds `w:trPr` (first child) if missing and `<w:cantSplit/>` as first child of trPr if absent; removes the caption. Why: flextable sets cantSplit on all rows or none; a cantSplit row taller than a page loses text in Word.
5. Proofing (`lss_apply_proofing`, `lss_proofing_set`, `lss_toc_page_noproof`): xml2 edits of run properties in the body (see Proofing).
6. styles.xml language (`lss_q_set_styles_lang`, questionnaire_build.R:1400): read the unpacked `doc$package_dir/word/styles.xml` as text, regex `sub` of the first `<w:lang w:val="..."`, write back (`lss_write_lines`). Why: officer template declares en-US.
7. Post-save patch (`lss_inject_update_fields`, render_layout.R:20-92), full documentation only: `utils::unzip` into a temp dir; `word/settings.xml` as raw text: remove `<w:updateFields .../>`, insert `<w:updateFields w:val="true"/>` before `</w:settings>`; in `document.xml`, `header*.xml`, `footer*.xml`: strip `w:dirty` from begin fldChars then add `w:dirty="1"` to every `<w:fldChar ... w:fldCharType="begin" .../>` (regex, self-closing form only); delete the original, `zip::zip(files = list.files(all.files = TRUE, recursive = TRUE), compression_level = 9)` from inside the temp dir (setwd). Why: TOC, PAGE, NUMPAGES, PAGEREF refresh on opening in Word and in LibreOffice headless, so the PDF has populated fields. Silent no-op if `zip` is not installed.
8. `lss_row_lines` reads XML only (no edit).

## Layout computations

- Content width (render_layout.R:160-168): `6.30 + extra`, extra = 0 (A4 portrait), 11.69 - 8.27 = 3.42 (A4 landscape -> 9.72), 16.53 - 8.27 = 8.26 (A3 -> 14.56). Page width - 2 x 0.98 would be 6.31 / 9.73 / 14.57: the anchor stays 0.01 in inside.
- Margins: 0.98 in sides (2.5 cm), 1.0 in top/bottom, header/footer 0.4 in.
- Card No width (render_lss_docx.R:184-186): `max(0.35, lss_no_width(lss_cards_widest_label(model, numbers), size_question, 4))`, shared by every meta table; `lss_no_width` in item_numbers.R:191 (padding argument 4 = 2 pt each side per the comment).
- Card label width (render_lss_docx.R:189-191): `lss_cards_label_width()` (render_item.R:1186), shared by every item table.
- Audit section widths: 0.70 / 1.85 / 0.70 / content_width - 3.25 in. Audit document widths: 1.6 / 2.2 / 0.5 / 3.6 in (fixed, 7.9 in).
- Title truncation: 80 characters, cut to 77 + "..." (render_utils.R:282-287).
- Row-height estimate (`lss_row_lines`, render_utils.R:588-632): cell width = sum of spanned `w:gridCol/@w:w` (twips) minus `w:tcMar` left, right, start, end; /20 -> points; floor 18 pt. Per paragraph: font size = max `w:sz`/2 in its runs, 11 pt when none; text split at `w:br`; lines per part = max(1, ceil(nchar x 0.6 x size / width)). Cell = sum over paragraphs; row = max over cells. Threshold `max_lines = 10`.
- Progress bar ticks: n_groups + 3 (no layout effect).

## Workarounds to keep

1. No Word heading styles in the documentation: section headings are directly formatted paragraphs so Word, LibreOffice and the PDF look identical and do not depend on the template's heading definition (render_utils.R:154-159). Navigation still works through `w:outlineLvl` (render_utils.R:186-198). Word ignores outline levels in tables.
2. `keep_with_next` on section headings so a title is never stranded at the foot of a page (render_utils.R:160-161).
3. CT_PPr order for `w:outlineLvl` (before divId, cnfStyle, rPr, sectPr, pPrChange) (render_utils.R:194-196).
4. CT_RPr order for `w:noProof` and `w:lang` (render_proofing.R:278-283, 328-335); officer's own order (`rFonts i b u strike sz szCs color`) is not schema order but Word opens it.
5. cantSplit only on short rows: a cantSplit row taller than a page loses text in Word (render_utils.R:512-515, 530-535); the estimate errs on more lines (0.6 em vs ~0.5 em average, render_utils.R:578-581).
6. `set_table_properties()` resets other table properties, so marks are set directly on `ft$properties` (render_utils.R:518-519; render_proofing.R:132-133).
7. Fields need `updateFields` + `w:dirty` in document, header and footer parts so Word and LibreOffice headless fill the TOC, PAGE, NUMPAGES on open; it causes Word's "update fields" prompt, documented as expected (render_layout.R:5-16, 50-53; render_documentation.R:499-512).
8. Rezip must include hidden entries (`_rels/.rels`) and store relative paths (render_layout.R:79-90).
9. `header_default = NULL` rather than an empty block_list: officer fails on an empty header (render_layout.R:227-229).
10. No different first page: `prop_section()` does not expose it, so the cover keeps header and footer (render_layout.R:172-175).
11. One page break only between TOC and audit section; a second break produced an empty page (render_lss_docx.R:238-241).
12. Calibri / Consolas defaults chosen for metric stability: Carlito substitutes Calibri in LibreOffice, so widths computed at render time hold (render_theme.R:55-67; render_documentation.R:197-209).
13. 6.30 in content width must equal page width minus margins so every panel sits flush (render_layout.R:143-157, 194-200).
14. Audit language column header wide enough for "Language" (0.5 in wrapped the last letter) in the documentation (render_audit_section.R:74-77). The audit document still uses 0.5 in.
15. styles.xml default language replaced because the officer template says en-US (render_lss_docx.R:359-361).
16. LibreOffice conversion: a fresh `-env:UserInstallation` profile per call, so an already-running LibreOffice does not take the job and its saved PDF options do not apply (about 4 s more) (lss_pdf.R:45-52, 86-88). Paths quoted because `system2` does not quote; a folder ending in a separator gets a final "." so the backslash does not escape the quote on Windows (lss_pdf.R:88-91, 100). Profile path as percent-encoded `file:///` URL (lss_pdf.R:110-124). Output renamed when LibreOffice's name (input basename + .pdf) differs from the target (lss_pdf.R:62-79). `--headless --norestore --convert-to pdf --outdir`.
17. LibreOffice paginates differently from Word; documented, not worked around (render_documentation.R:524-526).

## Open questions

1. Officer template defaults: `read_docx()` uses officer's bundled template (outside the repository). Its page defaults, `Normal` style (font, size, spacing after, line spacing), "heading 1"/"heading 2" definitions, `docDefaults` and core properties are inherited and not visible here. The first `w:lang` in its styles.xml is assumed to be the docDefaults one (comment says en-US); not verified.
2. `body_add_fpar(..., style = "heading 1")`: by officer's documentation the fpar paragraph properties are ignored when `style` is given; the run properties (`fp_text`) still apply. Not checked in code here.
3. `fp_par()` and `fp_text()` write explicit values for every property left at default (alignment left, line spacing 1, zero padding, no border, shading, font size 10, colour black...). Which of those reach the XML, and whether `padding.top/bottom` become `w:spacing w:before/w:after` (believed so), cannot be confirmed without running officer.
4. flextable defaults not overridden here: table layout (fixed or autofit), line spacing, cell margins beyond the explicit 2 pt padding, default font for anything not set, `body_add_flextable` keep-with-next behaviour, and how a `"\n"` chunk is written (believed `w:br`). The audit tables call no `set_table_properties`.
5. `layout` argument: validated by `arg_match` (render_lss_docx.R:65) to "auto", "side-by-side" or "stacked" and never used afterwards; the documentation says "auto" only.
6. Audit document tables total 7.9 in on a 6.30 in content width (render_lss_audit_docx.R:211-214): with a fixed layout they overflow the margins; behaviour depends on flextable's layout default.
7. Audit document: no `lss_inject_update_fields`, so its PAGE/NUMPAGES footer fields carry officer's cached value until the reader updates fields; whether LibreOffice computes them anyway in the PDF path is not established here.
8. Audit document footer ignores `font` and `colors` because `lss_render_section_props` gets the default theme (render_lss_audit_docx.R:87). Whether intended is not said.
9. The severity cell of the documentation audit table prints the raw value ("error") rather than a chrome string; intended or not is not said.
10. Bookmark placement: `officer::body_bookmark` wraps the cursor paragraph; exact XML (bookmarkStart/End around the runs) not visible here.
11. `lss_inject_update_fields` regexes only match self-closing `<w:fldChar .../>`; a non-self-closing begin fldChar would not be marked. officer writes self-closing ones, assumed.
12. The roxygen of `lss_render_section_props` (render_layout.R:172) describes a centered "Page X of Y"; the code writes right-aligned "X/Y". Stale comment, not a behaviour question.
