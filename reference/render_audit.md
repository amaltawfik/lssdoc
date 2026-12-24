# Render the audit as a focused Word or PDF document

Build a short, action-oriented document containing only the audit
findings: the same cover page as the full questionnaire document,
summary counts, then one table per severity (errors, warnings, notes)
listing every finding with its location and message. Use it for QA
follow-up or to share issues with a colleague without distributing the
full questionnaire.

## Usage

``` r
render_audit(
  input,
  output,
  languages = NULL,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  font = NULL,
  font_code = NULL,
  colors = NULL,
  authors = NULL,
  description = NULL,
  chrome_lang = NULL,
  proofing_lang = NULL,
  pdf_standard = NULL
)
```

## Arguments

- input:

  Either a path to a `.lss` file (character string) or a pre-parsed
  `lss` object returned by
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md).
  Passing a path parses it on the fly; passing an `lss` object avoids
  re-parsing in a workflow that already inspected the audit.

- output:

  Character. Path to the file to create. The extension sets the format:
  `.docx` writes a Word document, `.pdf` a PDF file of the same
  document, which needs Typst (see the section on PDF files of
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)).
  Any other extension is rejected with `lssdoc_bad_output_ext`.

- languages:

  Character vector of language codes used on the cover page. `NULL`
  (default) keeps all languages of the survey in their declared order.

- logo:

  Optional path (character) to a PNG or JPEG image displayed at the top
  of the cover page. `NULL` (default) keeps the cover logo-free.

- logo_width, logo_height:

  Image dimensions in inches. Defaults `1.5` and `0.75`, tuned to a 2:1
  logo. Resize or pre-crop your image to fit a different aspect ratio.
  The logo must fit between the margins of the page.

- font:

  Optional body font name (character). `NULL` (default) keeps Calibri.
  See
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  for guidance on overrides.

- font_code:

  Optional monospace font (character) used for code-like content
  (variable codes, raw expressions). `NULL` (default) keeps Consolas.

- colors:

  Optional named list of hex color overrides for the editorial
  petrol-blue palette. `NULL` (default) keeps the package palette
  intact. Same shape and accepted names as in
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).

- authors, description:

  Optional cover-page credit block (`authors`) and free-form note
  (`description`). `NULL` (default) for both. Same shapes as in
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).

- chrome_lang:

  Language used for the document chrome (column headers, row labels,
  audit section). One of `"en"`, `"fr"`, `"de"`, `"es"`, `"it"`. `NULL`
  (default) follows `languages[1]` when supported, otherwise falls back
  to `"en"`.

- proofing_lang:

  `NULL`, or the language tags that the languages of the report declare
  to Word, so that its spelling checker follows each text: a vector
  named by language code, `c(fr = "fr-CH", de = "de-CH")`, or a single
  tag for a survey in one language. The first language goes to the whole
  report, the labels to the language of `chrome_lang`. A language
  without a tag of its own derives it from its code (`"fr"` gives
  `"fr-FR"`, `"de-CH"` stays as it is). Word does not check the codes
  and the expressions. With a Swiss German tag (`"de-CH"`, `"de-LI"`),
  German labels take the Swiss spelling: guillemets for the low and high
  quotation marks and `ss` for the sharp s.

- pdf_standard:

  The standard a `.pdf` declares. `NULL`, the default: none. The PDF is
  tagged for screen readers all the same. `"ua-1"`: PDF/UA-1, the
  standard of accessible PDF files. Typst then checks the document
  against the standard. A document that breaks one of its rules, such as
  a character that no installed font can draw, stops the call with an
  error of class `lssdoc_pdf_standard` that lists them. Ignored for a
  `.docx`.

## Value

The `output` path, invisibly.

## See also

[`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
to inspect the same findings in the console;
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
for the full questionnaire document;
[`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
for the questionnaire as it reads.

## Examples

``` r
# \donttest{
# The audit of a survey with flaws left in on purpose, as a Word file
file <- system.file("extdata", "audit_demo.lss", package = "lssdoc")
out <- tempfile(fileext = ".docx")
render_audit(file, out)
#> ✔ Saved /tmp/RtmpeHSL1C/file19696164c73f.docx (5 KB, 12 findings)
unlink(out)
# }

if (FALSE) { # \dontrun{
# A PDF needs Typst: the same call with a .pdf path
render_audit("survey.lss", "audit.pdf")
} # }
```
