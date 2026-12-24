# Get started with lssdoc

**lssdoc** turns a LimeSurvey `.lss` export into Word (`.docx`) or PDF
documents: the questionnaire as a respondent reads it, in one language,
and its full documentation, with up to four languages side by side. It
also runs a rule-based audit of the survey. Everything stays on your
machine.

This vignette covers five functions:

| Function | Role |
|----|----|
| `read_lss(file)` | Parse a `.lss` into a structured `lss` object. |
| `audit_lss(input)` | Inspect a survey for anomalies. |
| `render_questionnaire(input, output, ...)` | Render the questionnaire as it reads, in one language. |
| `render_documentation(input, output, ...)` | Render the full documentation of the survey. |
| `render_audit(input, output, ...)` | Render the audit findings alone. |

This vignette uses the demo survey that ships with the package – a
synthetic four-language questionnaire (English, French, German, Spanish)
with quotas, a consent block and conditions on a group, a question and
subquestions.

``` r

demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
```

## Parse

[`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
reads the `.lss` (XML) export into a structured object, preserving every
user-entered string verbatim.

``` r

lss <- read_lss(demo)
lss$languages
#> [1] "en" "de" "es" "fr"
```

## Audit

[`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
flags reviewable anomalies – missing translations, duplicate codes,
forward filter references, array-scale inconsistencies, orphan
references – as a classed object with a
[`print()`](https://rdrr.io/r/base/print.html) method. The demo survey
is clean; a deliberately broken fixture is included to show the output:

``` r

broken <- system.file("extdata", "audit_demo.lss", package = "lssdoc")
audit_lss(read_lss(broken))
#> 
#> ── lssdoc audit ────────────────────────────────────────────────────────────────
#> File: /tmp/RtmpDQv4ec/temp_libpath192e75955daf/lssdoc/extdata/audit_demo.lss
#> Languages: "en" and "fr"
#> 12 findings: 5 errors, 7 warnings, 0 notes.
#> ✖ Survey: Duplicate question code: 'age'.
#> ✖ Question 'blank_q': The question text is empty in every language.
#> ✖ Question 'age': Filter references variable 'income', which is not asked
#>   before this question.
#> ✖ Answer 'X': Answer points to question id '99999', which does not exist.
#> ✖ Subquestion 'orphan_sq': Subquestion points to question id '99999', which
#>   does not exist.
#> Question 'arr': Subquestions reference scale_id '0' but no answer options are
#> defined for it.
#> Question 'arr': Answer options reference scale_id '1' but no subquestions are
#> defined for it.
#> Question 'comment ': The question code 'comment ' contains whitespace;
#> LimeSurvey will export it verbatim, which usually breaks downstream lookups.
#> Group: The group name is empty in every language.
#> Question 'satisf': Type 'Single choice' expects answer options, but none are
#> defined.
#> Question 'rating': Type 'Multiple choice' expects subquestions, but none are
#> defined.
#> Question 'income' [fr]: The question text is missing in 'fr' but present in
#> other languages.
```

## Render the questionnaire

[`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
writes the questionnaire as a respondent reads it, in one language: each
question with its number and its text, then its subquestions and its
answer options, one per line. The output format is inferred from the
file extension (`.docx` or `.pdf`).

``` r

# Parse once (above), then render without re-reading.
render_questionnaire(lss, "questionnaire.docx")
```

![](../reference/figures/questionnaire.png)

The codes of LimeSurvey are printed in small gray type next to what they
name. The question numbers are those of the documentation described
below.

### Useful arguments

- `language`: the language to render, one per document. The base
  language of the survey by default.
- `show_codes`: `FALSE` removes the codes, and with them the questions
  that LimeSurvey hides from respondents.
- `show_help`, `show_toc`, `show_description`, `show_welcome`,
  `show_consent`, `show_endtext`: what surrounds the questions. All are
  on by default.
- `max_options`: the number of options a long list of answer options is
  cut down to (default `12`).
- `proofing_lang`: the language declared to Word for its spelling
  checker and its hyphenation, e.g. `"fr-CH"`.

``` r

render_questionnaire(
  lss, "questionnaire_fr.docx",
  language   = "fr",
  show_codes = FALSE
)
```

## Render the documentation

[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
writes the full documentation of the survey: every question with its
variable, its type, its filter and its attributes, in up to four
languages side by side.

``` r

render_documentation(lss, "documentation.docx")
```

Two templates are available. The **`"cards"`** template (default) stacks
one block per item:

![](../reference/figures/template_cards.png)

The **`"table"`** template is one dense table covering the whole
document – one row per variable, with its value codes beneath:

``` r

render_documentation(lss, "documentation.docx", template = "table")
```

![](../reference/figures/template_table.png)

### Useful arguments

- `languages` – which content columns appear, and in which order
  (`c("en", "fr")`); the first is the primary language.
- `chrome_lang` – language of the *document chrome* (column headers, row
  labels, type labels), independent of the content languages.
- `template` – `"cards"` (default) or `"table"`.
- `variable_names` – `"brackets"` (default) reproduces the column names
  of the LimeSurvey 7.14.0 CSV/Excel export, so the variable index
  matches the raw data file; `"underscore"` uses the SPSS/Stata code
  form and `"expression"` the names of the Expression Manager, those of
  a CSV export made with “Use ExpressionScript code”.
- `base_size` – body type size in points (default `10`); raise it
  (e.g. `12`) for a roomier single-language render.
- `page_format` – `"auto"`, `"A4-portrait"`, `"A4-landscape"` or `"A3"`.

``` r

render_documentation(
  lss, "review_en_fr.docx",
  languages   = c("en", "fr"),
  template    = "table",
  chrome_lang = "en"
)
```

## PDF output

Pass a `.pdf` path. The PDF is laid out by Typst, a program that Quarto
brings (see the help page of
[`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)),
from the same document as the Word file. Typst runs on your machine: no
upload, no network call.

``` r

render_questionnaire(lss, "questionnaire.pdf")
render_documentation(lss, "documentation.pdf")
```

The PDF is tagged for screen readers. With `pdf_standard = "ua-1"` it
declares PDF/UA-1, the standard of accessible PDF files. Typst then
checks the document against the standard before the file is written.

``` r

render_questionnaire(lss, "questionnaire.pdf", pdf_standard = "ua-1")
```

## Audit-only document

[`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md)
produces a focused QA document – the cover page, then one section per
severity – separate from the documentation.

``` r

render_audit(lss, "qa.docx")
```
