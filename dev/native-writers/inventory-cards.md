# Inventory: documentation, cards layout

Scope: `R/render_item.R` (2,961 lines), `R/render_meta_table.R` (322),
`R/render_filter.R` (542). Helpers in other files are cited where they
decide what is written (`render_utils.R`, `render_proofing.R`,
`questionnaire_build.R`, `render_lss_docx.R`), but are not inventoried.

Theme fields are named as `theme$...`. Their values are set outside these
files; only comments here give some of them (Calibri body, Consolas code,
10 pt card body size, dark band `#1F4E5F`, primary `#133B52`,
`content_width_in` 6.30 in portrait).

Note on layout: these files have no "stacked" mode. Languages are always
side-by-side columns, one per language (1 to 4), in every table. Nothing in
these files switches to a stacked arrangement.

## Functions

Lines = end line - start line + 1, roxygen block excluded.

| Name | file:line | Lines | Class | Role |
|---|---|---|---|---|
| lss_render_group | render_item.R:29 | 100 | M | Group: banner, outline level, bookmark, group filter, random note, names/description block, then each question |
| lss_render_question_block | render_item.R:133 | 62 | C | Dispatch a question to ranking / compound / leaf, then the Other, comment and file-count cards |
| lss_render_compound_question | render_item.R:212 | 100 | C | Dispatch subquestion questions: multiple choice, dual scale (subq x scale), 2-D (row x column), plain (one card per subq) |
| lss_render_ranking_item | render_item.R:327 | 103 | M | One card for a ranking (R): meta band, Positions section, Value section |
| lss_render_multiple_choice | render_item.R:445 | 176 | M | One card for M/P: stem, Options section, Exclusive row, Value descriptor |
| lss_render_other_item | render_item.R:638 | 67 | M | Card of the `_other` free-text variable |
| lss_render_comment_item | render_item.R:721 | 60 | M | Card of the comment of a type O, also the file-count card of a file upload |
| lss_render_subq_item | render_item.R:800 | 129 | M | Card for one subquestion (or one cell, or one scale) of a compound question |
| lss_render_leaf_item | render_item.R:937 | 90 | M | Card for a question without subquestions |
| lss_dualscale_header | render_item.R:1036 | 17 | C | Per-language header of one scale of a dual-scale array |
| lss_subq_facet | render_item.R:1064 | 12 | C | Facet text appended in parentheses to the Subquestion row |
| lss_value_section_rows | render_item.R:1086 | 15 | C | Value header + one row per answer, one scale |
| lss_answer_rows | render_item.R:1115 | 40 | C | Value header(s) + answer rows from `q$answers` / `q$scales` |
| lss_cards_label_width | render_item.R:1186 | 59 | C | Width of the Label column for the whole document (measured) |
| lss_show_language_header | render_item.R:1257 | 4 | C | Whether tables open with the row of language names |
| lss_language_header | render_item.R:1272 | 8 | E | Delete the header row and add a top rule when the language row is not shown |
| lss_render_item_table | render_item.R:1309 | 200 | E | Draw the item table of a card from a list of row specs |
| lss_card_keep_rows | render_item.R:1522 | 6 | C | Which rows of an item table get keep-with-next |
| lss_value_implicit_row | render_item.R:1544 | 59 | C | Single Value row with the response descriptor of a type without stored answers |
| lss_map_parts | render_item.R:1620 | 10 | C | Parts of a map answer asked for (Google Maps) |
| lss_map_value | render_item.R:1642 | 9 | C | Value descriptor of a map question |
| lss_map_token | render_item.R:1663 | 7 | C | Token of a map question (table layout only) |
| lss_number_cell | render_item.R:1703 | 41 | C | Kind and range of a cell of an array of numbers |
| lss_number_text | render_item.R:1750 | 4 | C | Number formatting without scientific notation |
| lss_number_token | render_item.R:1768 | 15 | C | Token of an array-of-numbers cell (table layout only) |
| lss_number_cell_value | render_item.R:1792 | 12 | C | Value descriptor of an array-of-numbers cell |
| lss_predefined_labelled | render_item.R:1818 | 14 | C | Built-in code/label pairs for C, E, Y, G |
| lss_predefined_value_rows | render_item.R:1851 | 50 | C | Value rows for built-in scales (C, E, Y, G, 5, A, B) |
| lss_question_attr_value | render_item.R:1910 | 8 | C | First non-empty value of an attribute |
| lss_item_order | render_item.R:1953 | 30 | C | Presentation order (random / alphabetical) |
| lss_keep_codes | render_item.R:1994 | 6 | C | Codes kept in place by `keep_codes_order` |
| lss_order_note | render_item.R:2013 | 20 | C | Sentence of the presentation order |
| lss_random_group_names | render_item.R:2048 | 14 | C | Randomization group names shared by 2+ questions / groups |
| lss_random_group_note | render_item.R:2071 | 6 | C | Sentence of a question's randomization group |
| lss_group_random_note | render_item.R:2085 | 8 | C | Sentence of a group's randomization group |
| lss_random_group_row | render_item.R:2103 | 19 | M | "Order" row spec, carrying a prebuilt flextable paragraph |
| lss_apply_order_note | render_item.R:2135 | 25 | C | Put the order note on the Value/Options header row |
| lss_render_item_spacer | render_item.R:2170 | 13 | E | Spacer paragraph before each card |
| lss_render_intra_item_gap | render_item.R:2191 | 12 | E | Gap paragraph between meta band and item table |
| lss_render_group_names_block | render_item.R:2217 | 31 | E | Table of the group names per language (+ description row) |
| lss_render_lang_block | render_item.R:2258 | 35 | E | One-row table, one column per language |
| lss_attr_known | render_item.R:2331 | 47 | C | Table of known attributes (kind, family, off values) |
| lss_attr_needs_met | render_item.R:2388 | 7 | C | Dependency check between attributes |
| lss_attr_names | render_item.R:2405 | 10 | C | Expand `show_attrs` families |
| lss_attr_items | render_item.R:2449 | 81 | C | Attributes of a question to print |
| lss_attr_rows | render_item.R:2556 | 49 | C | Row specs for attributes (text rows, formula row, rules rows) |
| lss_attr_rule_chunks | render_item.R:2619 | 22 | E | flextable chunks of a rules row |
| lss_format_attr | render_item.R:2660 | 9 | C | Drop `exclude_all_others*`, else label + texts |
| lss_exclusive_codes | render_item.R:2681 | 9 | C | Codes of `exclude_all_others` |
| lss_exclusive_options_text | render_item.R:2700 | 5 | C | Sentence of the exclusive options (M/P) |
| lss_exclusive_text | render_item.R:2717 | 4 | C | Sentence for one exclusive subquestion |
| lss_exclusive_row | render_item.R:2730 | 12 | C | "Exclusive" row spec of a subquestion card |
| lss_item_default | render_item.R:2774 | 31 | C | Default value of an item per language |
| lss_default_options_text | render_item.R:2821 | 21 | C | Default values of the options of M/P |
| lss_default_row | render_item.R:2856 | 21 | C | "Default value" row spec |
| lss_render_group_filter | render_item.R:2889 | 32 | M | Paragraph of the group's condition under the banner |
| lss_option_filter_row | render_item.R:2934 | 28 | M | Row spec of option conditions, carrying a prebuilt flextable paragraph |
| lss_table_polish | render_meta_table.R:8 | 81 | E | Shared fonts, colours, borders, padding, widths of language tables |
| lss_render_question_meta_table | render_meta_table.R:120 | 202 | M | Meta band: No / Variable / Type / Mandatory / Filter (+ footer notes) |
| lss_humanize_relevance | render_filter.R:46 | 106 | C | Relevance expression to readable form |
| lss_canonical_relevance | render_filter.R:166 | 19 | C | Hand-typed condition to `.NAOK` form |
| lss_filter_chrome | render_filter.R:190 | 27 | C | Filter tokens with English fallback |
| lss_collapse_set | render_filter.R:224 | 35 | C | Set notation for repeated comparisons |
| lss_collapse_range | render_filter.R:265 | 27 | C | Range notation for two bounds |
| lss_strip_outer_parens | render_filter.R:296 | 8 | C | Strip balanced outer parentheses |
| lss_parens_balanced | render_filter.R:308 | 12 | C | Parenthesis balance check |
| lss_has_condition | render_filter.R:333 | 5 | C | Does a relevance carry a condition |
| lss_filter_lines | render_filter.R:374 | 52 | C | Lines of a Filter cell (group / question / array filter / subquestion) |
| lss_array_filter_sources | render_filter.R:446 | 21 | C | Sources of array filters |
| lss_array_filter_text | render_filter.R:475 | 3 | C | Sentence of an array filter |
| lss_filter_chunks | render_filter.R:488 | 22 | E | flextable chunks of filter lines |
| lss_filter_label_width | render_filter.R:531 | 12 | C | Width a label column needs, no break inside a word |

Totals: 72 functions. C 52 functions / 1,286 lines; E 9 / 424; M 11 / 1,006.

## Order of emission

### Entry point: `lss_render_group()` (render_item.R:29), called from render_lss_docx.R:324

1. `state$group_index` is incremented even when the banner is hidden
   (render_item.R:37), because the TOC bookmarks count groups.
2. When `show_groups`:
   1. Group banner paragraph (`lss_render_group`, :53-73).
   2. Outline level 2 on that paragraph (`lss_set_outline_level`, :74).
   3. Bookmark `lssdoc_group_<n>` on that paragraph (`officer::body_bookmark`, :77).
   4. If the group has a condition: group filter paragraph (`lss_render_group_filter`, :81-84).
   5. If the group's randomization group is shared: group random-note paragraph (`lss_render_group`, :87-100).
3. Names / description block (:110-117):
   - `show_groups` and more than one language: group names table, with a
     description row when there is a description and
     `show_group_description` (`lss_render_group_names_block`).
   - Otherwise, when there is a description to show: one-row description
     table (`lss_render_lang_block`, italic, `size_subq`, keep-with-next).
4. For each question: `lss_render_question_block()` (:119-126).

### `lss_render_question_block()` (render_item.R:133)

Main card(s), by type:
- `R` (ranking): `lss_render_ranking_item` (:136-143), one card.
- Types with `has_subquestions` and at least one subquestion
  (`lss_render_compound_question`, :144-151):
  - family `multiple` (M, P): `lss_render_multiple_choice`, one card (:220-227).
  - dual scale (`has_scales` and more than one scale, type 1): one
    `lss_render_subq_item` card per subquestion x scale (:277-296).
  - two-dimensional (subquestions on more than one `scale_id`: `:`, `;`, and
    any type whose subquestions span two scales): one card per row x column
    (:254-276).
  - otherwise (arrays, K, Q, ...): one card per subquestion (:297-307).
- Everything else (leaf): `lss_render_leaf_item` (:153-161).

Then, in this order:
- `q$other == "Y"`: Other card (`lss_render_other_item`, :167-172).
- type `O`: comment card (`lss_render_comment_item`, :174-179).
- file upload with a file-count variable: file-count card
  (`lss_render_comment_item` with `type = "N"`, :182-192).

### One card (every card function)

1. Spacer paragraph (`lss_render_item_spacer`).
2. When `state$show_item_heading`: item heading paragraph (in each card function).
3. Meta band table (`lss_render_question_meta_table`).
4. Gap paragraph (`lss_render_intra_item_gap`).
5. Item table (`lss_render_item_table`).

Rows of the item table, top to bottom, per card kind:
- Leaf (:979-1023): Question; Help (if `show_help` and present);
  attribute rows; Default value; Order (random group); Value section
  (answers, else predefined scale rows, else implicit descriptor row), with
  the order note on its header.
- Subquestion (:848-925): Question (parent stem); Subquestion (label, with
  facet in parentheses); Help (parent); subquestion attribute rows; parent
  attribute rows; Exclusive; Default value; Order; Value section (this
  scale's answers for dual scale, else as leaf), order note on its header.
- Multiple choice (:517-617): Question; Help; attribute rows; Default value
  (options); Order; "Options (n)" header (order note on it when any); one
  code row per option; `otherchecked` row (type M with Other); option filter
  row; Exclusive row; Value descriptor row.
- Ranking (:371-427): Question; Help; attribute rows; Order;
  "Positions (n)" header; one row per rank; Value header (order note on it);
  one row per item; option filter row.
- Other (:682-702): Question (the Other prompt per language); Default value
  (Other of a list); Value row (`value_free_text_short`).
- Comment / file count (:765-778): Question (stem); Comment row (or
  Value row with `value_file_count`).

## Constructs

Unless stated, sizes are in points, widths in inches, borders in points.

### P1 group-banner paragraph
- Producer: `lss_render_group`, render_item.R:53-73.
- Calls: `officer::body_add_fpar`, `fpar`, `ftext`, `fp_text`, `fp_par`, `fp_border`.
- Run: font `theme$font_body`, size `theme$size_heading1`, bold, colour `theme$color_primary`.
- Paragraph: padding top 24, bottom 8 (constants); bottom border colour `theme$color_primary`, width 1 (constant; style is the `fp_border` default); keep-with-next TRUE.
- Then: `w:outlineLvl` 1 (level 2) via XML (see Direct XML), bookmark `lssdoc_group_<index>`.
- No `w:lang` on the run (not passed through `lss_proofing_run`).
- Text: `lss_group_title(group, langs)` (render_utils.R:457): first non-empty group name among the document languages, as written; `"Group <gid>"` if none. Survey content; written as plain text (not HTML-parsed).

### P2 group-filter paragraph
- Producer: `lss_render_group_filter`, render_item.R:2889-2920.
- Calls: `body_add_fpar`, `fpar`, `ftext`, `fp_text`, `fp_par`, `run_linebreak`, plus `lss_proofing_run`.
- Run 1 (label + separator): `sprintf(chrome$filter_level_fmt, chrome$meta_filter, "")`; body font, `size_question`, colour `color_muted`; language tag of the chrome.
- Run 2 (plain expression): `lss_filter_lines(NA, relevance, NULL)[[1]]$plain`, i.e. `lss_humanize_relevance()` of the group relevance; body font, `size_question`, `color_text`; chrome language tag.
- If `show_raw` and raw differs: line break run, then raw expression run: `theme$font_code`, size `size_question - 2`, `color_muted`, italic (no proofing run; it gets `w:noProof` later by the code-font pass).
- Paragraph: padding top 0, bottom 4, keep-with-next.

### P3 group random-note paragraph
- Producer: `lss_render_group`, render_item.R:87-100.
- Run: `sprintf(chrome$group_random_fmt, group$randomization_group)`; body font, `size_question`, `color_muted`, italic; chrome language tag (`lss_proofing_run`).
- Paragraph: padding top 0, bottom 4, keep-with-next.
- Only when the name is shared by 2+ groups (`lss_random_group_names`).

### P4 card spacer paragraph
- Producer: `lss_render_item_spacer`, render_item.R:2170-2182.
- Run: a single space; body font, size `theme$size_meta`.
- Paragraph: padding top 14, bottom 0, keep-with-next.

### P5 item-heading paragraph (optional)
- Producers: each card function (render_item.R:339-353, 481-495, 652-666, 735-749, 809-823, 946-960); only when `state$show_item_heading`.
- Run: body font, `theme$size_heading2`, bold, `theme$color_text`. No `w:lang`.
- Paragraph: padding top 8, bottom 2, keep-with-next.
- Text: `lss_item_heading_text(item_no, code)` (item_numbers.R:161): `"<no>. <code>"`, or the code alone when the number is empty, `NA` or an en dash. The code is the variable name (computed by `lss_variable_name`, or the family `q[*]` for ranking and multiple choice uses `q$code`).

### P6 intra-card gap paragraph
- Producer: `lss_render_intra_item_gap`, render_item.R:2191-2202.
- Run: a single space, body font, size 4 (constant).
- Paragraph: `fp_par(keep_with_next = TRUE)`, all other properties officer defaults.

### T1 meta band table
- Producer: `lss_render_question_meta_table`, render_meta_table.R:120-321.
- Calls: `flextable::flextable`, `set_header_labels`, `compose`, `as_paragraph`, `font`, `fontsize`, `bold`, `color`, `bg`, `border_remove`, `hline`, `vline`, `vline_left`, `vline_right`, `valign`, `padding`, `align`, `width`, `add_footer_lines`, `italic`, `hline_bottom`, `keep_with_next`, `body_add_flextable`; `officer::fp_text`, `fp_border`.
- Structure: 5 columns, 1 header row, 1 body row, 0-2 footer rows.
- Header row texts (chrome): `meta_no`, `meta_variable`, `meta_type`, `meta_mandatory`, `meta_filter`. Bold, colour `color_white`, fill `color_band_dark`.
- Body cells:
  - No: `item_no` from `lss_item_label(state$numbers, ...)`, `""` if NA (computed).
  - Variable: variable name (computed). Bold, font `theme$font_code`.
  - Type: `type_label` (chrome via `lss_localized_type_label`, or `type_text_other`, `type_text_short`, `type_number`).
  - Mandatory: `lss_yes_no(mandatory, theme, soft = TRUE)`: chrome `mandatory_yes` / `mandatory_no` / `mandatory_soft`; em dash when empty; other values as stored.
  - Filter: composed paragraph from `lss_filter_chunks()` (see R-filter below), with `plain_props` (body, `size_question`, `color_text`), `raw_props` (code font, `size_question - 2`, `color_muted`, italic), `label_props` (body, `size_question`, `color_muted`).
  - Body fill `color_zebra` (row 1).
- Whole table: font body (all parts), size `size_question` (all parts), colour of body text not set here (flextable default, black) except as composed in Filter.
- Borders: all removed, then `hline` and `vline` (part all) and outer `vline_left` / `vline_right`, each `fp_border(color = color_grid, width = 0.5)`.
- Vertical alignment centre (all). Padding 2 on all sides (all).
- Alignment, header and body alike: No right, Variable left, Type centre, Mandatory centre, Filter left.
- Widths (in): No `theme$meta_no_width_in` (default 0.35), Variable 2.30, Type 1.10, Mandatory 0.95, Filter `content_width_in - 4.70 - (no_w - 0.35)`.
- Footer (when hidden and/or encrypted), `add_footer_lines(values = notes)`: one line each, `chrome$item_hidden` first, then `chrome$item_encrypted`. Font body, size `size_question - 1`, italic, `color_muted`, fill `color_zebra`, left, padding 2, `hline_bottom`, `vline_left`, `vline_right` (0.5, `color_grid`). Each footer line is one cell across the five columns.
- Keep-with-next on every paragraph of every part.
- Proofing mark: `lss_proofing_mark(ft, theme, rep("chrome", 5))`.
- Added with `body_add_flextable(doc, ft, align = "left")`.

### T2 item table
- Producer: `lss_render_item_table`, render_item.R:1309-1508, styled by `lss_table_polish` and `lss_language_header`.
- Calls: `flextable`, `set_header_labels`, `compose`, `as_paragraph`, `as_chunk`, `bold`, `color`, `align`, `font`, `width`, `bg`, `merge_at`, `keep_with_next`, `delete_part`, `hline_top`, `body_add_flextable`; `officer::fp_text`, `fp_border`.
- Columns: `Label`, then one per language.
- Header row (unless removed): `Label` = `chrome$item_language`; each language column `lss_language_label(lang)` (render_utils.R:232: fixed names for fr, de, en, it, es, pt, nl, pl, ru, else the code; not localized). Styled by T-polish: bold, `color_primary`, fill `color_band`, centred (Label header left), vertical centre, size `size_question` (passed as `header_size`).
- Header removal: when `lss_show_language_header()` is FALSE (`theme$show_language_header`, default: shown only with more than one language), `delete_part(header)` and `hline_top` on the body, 0.5 `color_grid`.
- Body rows: one per row spec. Label cell is plain text (not composed): the row's `label`; body font at `size_question`; bold, `color_primary`, left. For `value_row` / `code_row`: body font, right-aligned, not bold (colour stays `color_primary`).
- Language cells: see the row kinds below. All language-cell runs use size `theme$size_question`; the row's `size` field is ignored in this layout (comment :1327-1332).
- Section-header rows (`section_header`): fill `color_band` across the whole row, Label included.
- `span_note` rows: language cells merged (`merge_at(i, j = langs)`) when there is more than one language.
- Keep-with-next on rows that are a section header followed by a non-section row (`lss_card_keep_rows`).
- Cant-split mark (`lss_cant_split_mark`).
- Proofing mark: body roles `c("chrome", langs)`, chrome rows = rows with `span_note` and neither `raw` nor `plain`, plus rows with `chrome_note`.
- Widths: Label `theme$card_label_width_in` (default 1.0), each language `(content_width_in - label_w) / n_langs`.
- Added with `body_add_flextable(doc, ft, align = "left")`.

Row kinds of T2 (text source, then the run properties of the language cells):

| Row | Producer | Label | Language-cell text | Run properties |
|---|---|---|---|---|
| Question | card functions | `chrome$item_question` | question text (HTML) per language; for Other, `lss_other_prompt()` | `lss_compose`: body, `color_text`, upright |
| Subquestion | `lss_render_subq_item` :859-875 | `item_subquestion` | subquestion text, `" (facet)"` appended: dual-scale header, else `chrome$item_scale` + index, or the 2-D column label | `lss_compose`, upright |
| Help | card functions | `item_help` | help text (HTML) | `lss_compose`, `color_muted`, italic |
| Attribute text | `lss_attr_rows` :2561-2574 | `chrome$attr_<name>` else the stored name | attribute value per language | `lss_compose`, `color_muted`, italic |
| Formula (`raw`) | `lss_attr_rows` :2570-2573 | `attr_equation` | `lss_equation_formula(q)` | code font, `size_question - 2`, `color_text`, upright; merged |
| Rules (`lines`) | `lss_attr_rows` :2577-2602 | `chrome$attr_family_<family>` | one line per rule via `lss_attr_rule_chunks` | label + separator: body, `size_question`, row colour (`color_muted`), italic; expression: code font, `size_question - 2`, `color_text`; value: body, `color_text`; keyword sentence: label props; lines separated by `"\n"` chunks; merged |
| Default value (`plain`) | `lss_default_row` | `item_default` | stored value, or the options sentence (`default_checked_fmt` + `filter_level_fmt` lines) | body, `color_text`; empty marker in `color_muted`; merged when all languages equal |
| Order | `lss_random_group_row` | `item_order` | `value_order_random_group_fmt` | prebuilt paragraph: body, `size_question`, `color_muted`, italic; merged |
| Exclusive | `lss_exclusive_row`, M/P card | `item_exclusive` | `exclusive_text_fmt` / `exclusive_options_fmt` | `lss_compose`, `color_muted`, italic; merged |
| Option filter | `lss_option_filter_row` | `chrome$meta_filter` | one line per conditional option: code + separator + plain, raw beneath | prebuilt paragraph: body `size_question` `color_muted` italic; raw: code font, `size_question - 2`, muted, italic; merged |
| Section header, blank | value/answer/ranking/MC helpers | `item_value`, `sprintf(item_value_scale_fmt, si)`, `"Options (n)"`, `"Positions (n)"` | `""` (no empty marker) | band fill |
| Section header with text | `lss_value_implicit_row`, predefined N-point, Other/Comment rows, order note | `item_value`, `item_comment`, `"Options (n)"` | chrome descriptor (`value_*`), order note appended `". "`, or the dual-scale header | `lss_compose`; muted italic when it carries only an order note; band fill; merged (not for the dual-scale header variant) |
| Value row | answer helpers | answer code (regular, right) | answer label (HTML) per language, or built-in label per language (`lss_builtin_strings`) | `lss_compose`, upright |
| Blank value row | `lss_predefined_value_rows` :1891-1896 | point 1..N | `""` | none |
| Option code row | M/P card | subquestion code; `otherchecked` | option label per language; built-in Other label (`lss_other_checked_labels`) | `lss_compose` |
| Rank row | ranking card | rank number | `sprintf(item_rank_fmt, i)` (chrome) | `lss_compose`; merged |

`lss_compose` (render_utils.R:299): HTML parsed into chunks over a base
`fp_text(font_body, size, color, italic)`; author bold, underline,
superscript, subscript applied; author italic is inverted inside an italic
base (xor); block breaks and `<br>` become `"\n"` chunks; list items get a
text bullet or `"n. "`, indented by two spaces per level (no Word list);
an empty fragment gives `theme$empty_marker` in `color_muted`.

### T3 group-names table
- Producer: `lss_render_group_names_block`, render_item.R:2217-2247.
- Calls: `flextable`, `delete_part(header)`, `compose`, `keep_with_next(part = "all")`, `body_add_flextable`.
- One column per language, no header, no Label column. Row 1: `group$names[[lg]]` via `lss_compose_plain` (plain, not HTML-parsed), `size_subq`, bold when present, `color_text`; empty marker muted not bold when absent. Row 2 (optional): `group$descriptions[[lg]]` via `lss_compose`, `size_subq`, italic.
- Styled by T-polish defaults (body size `size_answer`, only affects non-composed cells).
- Keep-with-next on all paragraphs. Proofing mark with roles `langs`.

### T4 one-row language block (description)
- Producer: `lss_render_lang_block`, render_item.R:2258-2292. Called here only for the group description (one language, or no banner) with `size = size_subq`, `italic = TRUE`, `keep_with_next = TRUE`, `show_header = FALSE`.
- One column per language, header deleted (unless `show_header`, then language names). Cell: `lss_compose(text, size, color, italic)`.
- T-polish defaults; keep-with-next all when asked; proofing mark `langs`.

### T-polish shared table style (`lss_table_polish`, render_meta_table.R:8-88)
- Font `font_body` all parts; size `body_size` (default `size_answer`) body, `header_size` (default `size_lang_header`) header.
- Header: bold, `color_primary`, fill `color_band`, centred, vertical centre. Body: `color_text`, vertical top.
- `Label` column, when present, left in header and body.
- Borders: remove all, then `hline`, `vline` (all parts), `vline_left`, `vline_right`; 0.5, `color_grid`.
- Padding: top 2, bottom 2, left 4, right 4 (all parts).
- Language column widths: `(content_width_in - code_reserve) / n_langs`.
- Branches not used by the cards callers: `meta_header` (first header row on `color_primary` with `color_white`, `size_meta`, left) and `has_code` (a `code` column 0.6 in, centred).

### R-filter Filter-cell paragraph (`lss_filter_chunks`, render_filter.R:488-509)
- Chunks only (flextable `as_chunk`), assembled by the caller with `as_paragraph`.
- Per line: a `"\n"` chunk before every line but the first (plain props); for a labelled line `sprintf(filter_level_fmt, label, "")` in label props; the plain form in plain props; with `show_raw` and raw differing, `"\n"` then the raw form in raw props.
- Lines come from `lss_filter_lines` (render_filter.R:374): one unlabelled line (question relevance, or the `filter_all` token "All") when there is no group, subquestion or array-filter condition; else labelled lines in the order group (`item_group`), question (`item_question`), array filter shown (`filter_level_array`, `filter_array_shown_fmt` joined by AND), array filter hidden (`filter_array_hidden_fmt` joined by OR), subquestion(s) (`item_subquestion`). The plain text is computed by `lss_humanize_relevance` (Unicode ≠ ≤ ≥ ∈ ∉, chrome tokens AND/OR/is answered/is empty/matches).

### B1 bookmark
- `officer::body_bookmark(doc, "lssdoc_group_<n>")` on the banner paragraph (render_item.R:77). Target of the TOC hyperlinks (built elsewhere).

### Language declarations
- Paragraph runs P2, P3 (label and plain): `w:lang` of the chrome language when it differs from the first document language (`lss_proofing_run`, through `to_wml.lssdoc_lang_run`, questionnaire_build.R:210).
- Table runs T1-T4: per-column (and per chrome row) `w:lang`, and `w:noProof` for code-font runs, applied after the body is built (see Direct XML).

Not produced in these files: sections, page breaks, headers, footers, fields,
images, hyperlinks, document properties, styles, tab stops.

## Direct XML work

None of the three files writes XML itself. They call helpers that do:

1. Outline level (render_item.R:74 calls `lss_set_outline_level`, render_utils.R:202). Adds `<w:outlineLvl w:val="1"/>` into the `w:pPr` of the banner paragraph with xml2, created if missing, placed before `w:divId`/`w:cnfStyle`/`w:rPr`/`w:sectPr`/`w:pPrChange` to respect CT_PPr order; replaces an existing one. Why: `officer::fp_par()` has no outline-level argument, and the banner must show in Word's navigation pane without a Heading style.
2. Cant-split (render_item.R:1506 calls `lss_cant_split_mark`, render_utils.R:523). Stores `"lssdoc-cantsplit"` in `ft$properties$word_title` (becomes `w:tblCaption`). After the body is complete, `lss_apply_cant_split` (render_utils.R:541, called at render_lss_docx.R:365) adds `<w:cantSplit/>` to the `w:trPr` of every row estimated at 10 lines or fewer (`lss_row_lines`: 0.6 em per character at the largest run size, cell width from `w:tblGrid` and `w:gridSpan` less `w:tcMar`), then deletes the caption. Why: flextable sets `cantSplit` on all rows or none, and a non-splittable row taller than a page loses text in Word.
3. Proofing languages (render_item.R:1497, 2245, 2290; render_meta_table.R:319 call `lss_proofing_mark`, render_proofing.R:138). Stores `"lssdoc-lang|<n_header>|<header tags>|<body tags>|<chrome rows>|<chrome tag>"` in `ft$properties$word_description` (becomes `w:tblDescription`). `lss_apply_proofing` (render_proofing.R:211, called at render_lss_docx.R:363) then writes `<w:lang w:val=".."/>` into each run's `w:rPr`, by the grid column where the cell starts (merged cells take their first column), chrome rows taking the chrome tag; afterwards every run whose `w:rFonts/@w:ascii` is the code font gets `<w:noProof/>`. Elements are inserted in CT_RPr order (`lss_rpr_order`). The mark is removed. Why: flextable writes no `w:lang`; the first language is declared once in styles.xml.
4. Paragraph run language (render_item.R:92, 2900, 2904 call `lss_proofing_run`). Sets a class whose `to_wml()` method appends `<w:lang w:val=".."/>` before `</w:rPr>` by string substitution (questionnaire_build.R:210-218).

## Layout computations

- Content width: `theme$content_width_in` (comment: 6.30 in portrait; wider in landscape or A3). Every table spans it.
- Meta band widths (render_meta_table.R:277-287): No = `meta_no_width_in` (≥ 0.35, from `lss_no_width` at `size_question` with 4 pt total padding, digits 0.56 em, periods 0.28 em, +1 pt, rounded up to 0.01 in, computed in render_lss_docx.R:184); Variable 2.30; Type 1.10; Mandatory 0.95; Filter = rest (`content_width_in - 4.70 - (no_w - 0.35)`). No guard against a negative Filter width.
- Item table: Label = `card_label_width_in`, computed once per document before the first card (render_lss_docx.R:189) by `lss_cards_label_width` (render_item.R:1186): the widest word among all chrome `item_*` labels (except `item_hidden`, `item_encrypted`, `item_field`, `item_group`, `item_rank_fmt`, `item_scale`), `attr_equation`, `attr_family_validation`, `attr_family_time_limit`, `attr_<text attrs>`, `meta_filter`, every attribute label printed, `"Options (n)"` and `"Positions (n)"` (bold), and every code (answers, scales, predefined scales, MC options, `otherchecked`, ranking positions and items; regular). Measured at `size_question` in the body font by `lss_filter_label_width` (split at spaces and after hyphens, no-break space does not split, +8 pt padding +1 pt, rounded up to 0.01 in, via `lss_q_text_width`). Then `lss_grow_columns(1.0, need, content_width_in - 1.0)`: 1.0 in, grown by at most 15% of the remaining width.
- Item table language columns: `(content_width_in - label_w) / n_langs`.
- Names and description tables: `content_width_in / n_langs` (T-polish).
- Spans: merged language cells only when there is more than one language.
- Language header row: shown by `theme$show_language_header`; default only with more than one language.
- Row cant-split threshold: 10 estimated lines (post-processing).

## Workarounds to keep

- Group banners and section titles are styled paragraphs, not Heading styles, so Word adds no list number and the look is the same in Word, LibreOffice and the PDF path (render_item.R:38-40; render_utils.R:154-159). Navigation pane entry comes from `w:outlineLvl` instead.
- `body_add_flextable(keepnext = )` writes nothing; keep-with-next must be set on the table's paragraphs (render_meta_table.R:311-316).
- Keep-with-next chain so a page break never separates: banner → filter/random lines → names or description table → spacer → meta band → gap → first row of the item table (render_item.R:16-19, 2161-2190). Inside the item table only section-header rows followed by a non-section row keep with next (render_item.R:1510-1527).
- `cantSplit` only on short rows; a row taller than a page that cannot split loses text in Word (render_utils.R:510-520).
- Table properties are set directly on `ft$properties`, because `set_table_properties()` resets the others (render_utils.R:518-519; render_proofing.R:132-133).
- flextable writes no `w:lang`; the first language goes in styles.xml, the others per run; code-font runs get `w:noProof`; insertion follows CT_RPr order, while officer's own rPr child order is left as is because Word opens it (render_proofing.R:1-10, 129-135, 275-283).
- Outer left and right vertical borders are added explicitly; without them the table looks open on the sides (render_meta_table.R:51-55, 219-223).
- When the language header row is removed, the first body row gets a top rule so the table keeps a visible top (render_item.R:1264-1279).
- Raw expressions are 2 pt smaller than the body because Consolas has a larger x-height than Calibri (render_meta_table.R:170-176).
- Section-header cells and N-point value cells stay truly blank (no em dash) so they are not read as a missing translation; any other empty content cell shows the muted empty marker, never dropped (render_item.R:1296-1299, 1399-1407).
- Group index increments even when the banner is hidden, so TOC bookmark numbering stays aligned (render_item.R:34-37).
- The meta band Mandatory column is 0.95 in so its header stays on one line up to a base size of about 14 pt (render_meta_table.R:269-273).
- The meta band is centred vertically so short cells sit balanced against a two-line Filter cell (render_meta_table.R:224-232); item tables are top-aligned.
- The French chrome `filter_level_fmt` carries a no-break space before the colon (render_item.R:2611-2612); separators come from that format, not from code.

## Open questions

1. Whether `flextable::hline(part = "all")` draws the top and bottom outer borders of each table, or only inner rules. The code relies on it for a closed rectangle and adds `hline_top` only when the header is removed. The exact border set written to XML cannot be read from these files.
2. Whether `as_chunk("\n")` is written as `<w:br/>` inside a cell. The comments treat it as a line break; flextable does the conversion.
3. The table layout (fixed or autofit) and the table-level alignment XML: not set in these files; whatever `flextable()` and `body_add_flextable(align = "left")` default to.
4. Paragraph defaults for P4 and P6 (line spacing, spacing after) come from officer's `fp_par` defaults and from the reference docx's Normal style; neither is visible here.
5. `add_footer_lines` writes one cell spanning all five columns; whether by `w:gridSpan` or otherwise is flextable's choice.
6. Exact XML of `officer::body_bookmark` (where `w:bookmarkStart`/`End` go in the paragraph).
7. Theme values (`size_*`, `color_*`, fonts, `empty_marker`, `content_width_in`) are defined elsewhere; only comments give some of them.
8. The banner (P1) and the item heading (P5) write the group name and variable as plain text with no `w:lang`; whether a group name can contain HTML that should have been parsed is not decided here.
9. `lss_q_text_width` (questionnaire_text.R:294) decides the Label width; its measuring method (font metrics or estimate) was not followed.
10. The row specs given to `lss_render_item_table` carry flextable objects in two cases (`paragraph` in `lss_random_group_row` and `lss_option_filter_row`), and the chunk builders `lss_attr_rule_chunks` and `lss_filter_chunks` return flextable chunks. Both are also used by the table layout (render_table_template.R:259, 350, 1162).
