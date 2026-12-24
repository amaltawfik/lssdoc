# Render a LimeSurvey questionnaire as it reads, to Word or PDF

Build a short document that shows a questionnaire the way a respondent
goes through it, in one language: each question with its number and its
text, then its subquestions and its answer options, one per line. The
codes of LimeSurvey are printed in small gray type next to what they
name. It is the copy to read through, and the one to hand to an ethics
committee or a translator. For the full documentation of a survey, with
the type, the filter expression and the attributes of every question and
with several languages side by side, see
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).
lssdoc writes the Word document itself and needs no other package for
it. A PDF file is laid out by Typst from the same document (see the
section on PDF files). When gdtools is installed, it measures the text
to align the codes. Without it the widths are estimated.

## Usage

``` r
render_questionnaire(
  input,
  output,
  language = NULL,
  show_codes = TRUE,
  show_hidden = show_codes,
  show_help = TRUE,
  show_group_description = TRUE,
  show_toc = TRUE,
  show_description = TRUE,
  show_welcome = TRUE,
  show_consent = TRUE,
  show_endtext = TRUE,
  show_quotas = show_codes,
  max_options = 12L,
  title = NULL,
  subtitle = NULL,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  font = NULL,
  font_code = NULL,
  colors = NULL,
  chrome_lang = NULL,
  proofing_lang = NULL,
  base_size = 10L,
  toc_page_numbers = FALSE,
  pdf_standard = NULL,
  ...
)
```

## Arguments

- input:

  Either a path to a `.lss` file or an `lss` object returned by
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md).

- output:

  Path of the file to create. The extension sets the format: `.docx`
  writes a Word document, `.pdf` a PDF file of the same document, which
  needs Typst (see the section on PDF files).

- language:

  Language code of the questionnaire to render, one only. `NULL`
  (default) takes the base language of the survey. A survey in three
  languages gives three calls and three files. To see languages side by
  side, use
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).
  A text that has no translation in `language` is printed in the base
  language and marked as not translated, and a warning lists the
  elements concerned.

- show_codes:

  Logical. If `TRUE` (default), print the codes of LimeSurvey in small
  gray type: the code of each question, which is the name of its
  variable, the code of each subquestion and of each answer option, and
  the conditions under which a group, a question or a subquestion is
  shown, which are written with those codes (`if Q11 = 2`). The formula
  of a computed question and the array filters of a question come with
  them. `FALSE` removes them all.

- show_hidden:

  Logical. Whether to print the questions that LimeSurvey hides from
  respondents (attribute `hidden`). Each takes one line, without a
  number. Defaults to `show_codes`, so that `show_codes = FALSE` alone
  gives the copy a respondent reads.

- show_help:

  Logical. If `TRUE` (default), print the help text of a question under
  its text, followed by the message of its validation equation when the
  question has one. LimeSurvey shows that message only with the
  equation.

- show_group_description:

  Logical. If `TRUE` (default), print the description of a group under
  its heading.

- show_toc:

  Logical. If `TRUE` (default), print a table of contents of the groups
  under the title, each group with the numbers of its questions. It is
  skipped when the survey has fewer than two groups.

- show_description, show_welcome, show_consent, show_endtext:

  Logical, all `TRUE` by default. The texts a respondent reads before
  the first question and after the last one: the description of the
  survey, its welcome text, its privacy notice with the label of the
  consent checkbox, and its end text.

- show_quotas:

  Logical. Whether to end the document with the quotas of the survey:
  for each quota its condition, its limit, what happens when it is full
  and the message the respondent then reads. Defaults to `show_codes`,
  because a quota is written with the codes. A survey without quota gets
  no section.

- max_options:

  Number of answer options a long list is cut down to, `12` by default,
  which keeps a scale from 0 to 10 with a "does not apply" option
  complete. An abridged list keeps half of these options from its start
  and half from its end, around an ellipsis, and gives the total. A list
  is abridged only when that makes it shorter, so a list of
  `max_options + 1` options is still printed in full. `Inf` never
  abridges. The rows of an array are always printed in full.

- title:

  Title of the document. `NULL` (default) takes the title of the survey
  in `language`.

- subtitle:

  Line printed under the title. `NULL` (default) prints "Questionnaire"
  in the chrome language. The `.lss` file stores no subtitle.

- logo:

  Optional path to a PNG or JPEG image printed above the title. The
  `.lss` file embeds no logo.

- logo_width, logo_height:

  Size of the logo in inches, `1.5` and `0.75` by default. The logo
  stays between the margins of the page: at most 6.31 inches wide and
  9.69 inches high.

- font, font_code:

  Body font and font of the codes. `NULL` (default) keeps Calibri and
  Consolas, as in
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).

- colors:

  Optional named list of hex colors, with the names
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  accepts. This document uses `"primary"` for its title, its headings
  and the question numbers, `"accent"` for the links of the table of
  contents, `"text"` for what is asked and `"muted"` for the codes.

- chrome_lang:

  Language of the labels the document adds, such as "Answer:", "For each
  row:" and the legend: one of `"en"`, `"fr"`, `"de"`, `"es"`, `"it"`.
  `NULL` (default) follows `language` when it is one of them and falls
  back to `"en"`. With `language = "de"` and `chrome_lang = "fr"` the
  questions are in German and the labels in French.

- proofing_lang:

  Language declared in the document, as a tag such as `"fr-CH"` or
  `"de-CH"`. Word takes it for its spelling checker and its hyphenation,
  and a PDF file is hyphenated in it. `NULL` (default) derives it from
  `language`: `fr` gives `fr-FR`. With a Swiss German tag (`"de-CH"`,
  `"de-LI"`), German labels take the Swiss spelling: guillemets for the
  low and high quotation marks and `ss` for the sharp s.

- base_size:

  Size of the question text in points, `10` by default. Every other size
  follows from it. Accepted range: 7 to 16.

- toc_page_numbers:

  Logical. If `TRUE`, each entry of the table of contents ends with its
  page number, after a dot leader. A PDF file has the numbers. In a Word
  document, Word fills them in when it updates the fields, which it
  offers to do on opening. Default `FALSE`.

- pdf_standard:

  The standard a `.pdf` declares. `NULL`, the default: none. The PDF is
  tagged for screen readers all the same. `"ua-1"`: PDF/UA-1, the
  standard of accessible PDF files. Typst then checks the document
  against the standard. A document that breaks one of its rules, such as
  a character that no installed font can draw, stops the call with an
  error of class `lssdoc_pdf_standard` that lists them. Ignored for a
  `.docx`.

- ...:

  Not used. It catches the arguments of the function that carried this
  name before lssdoc 0.4.0, now
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  so that the error can name that function.

## Value

The `output` path, invisibly.

## What the document shows

Questions are numbered from 1 to n as in
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
one number per question put to the respondent. A text display and an
equation keep their place without a number, and the left column says
"text" or "computed" where the number would be. A mandatory question
carries an asterisk after its text.

The answer options come below the question, one per line. A multiple
choice lists its options and says that several answers are possible. An
array lists its rows, then the options that apply to each row. A yes/no
question and a gender question list the two options LimeSurvey builds
in. A 5-point choice gives its positions on one line, "1 2 3 4 5", and
an array of 5-point or 10-point choices does the same under its rows. An
array of numbers or of texts lists its rows, then its columns, then what
each cell takes: "For each row and each column: number from 0 to 10". A
question without options says what it expects, for instance "Answer:
number", with the prefix and the suffix of the input field when it has
them.

The conditions set in LimeSurvey are printed with the codes, in the same
gray type: after the code of a question ("if Q11 = 2"), after the label
of a subquestion and under the title of a group ("Group shown if Q11 =
2"). A condition that cannot be put in that plain form shows as
"filtered", or "Group with a filter" for a group:
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
prints its expression. An array filter, which shows or hides a row or an
option after the answers given to another question, takes a line above
the rows or the options: "Shown only if chosen in Q5", or "Hidden if
chosen in Q5". A computed question gives its formula after its code
("score = Q1 + Q2"), as LimeSurvey holds it.

What the respondent only reads (the welcome text, the privacy notice,
the text displays, the group descriptions) is set in gray and justified.
What is asked is left-aligned.

The quotas of the survey close the document, each with its condition,
its limit and the message shown when it is full.

The type of a question, its attributes, the audit and the variable index
belong to
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).

## PDF files

A PDF file is laid out by Typst (<https://typst.app>) from the same
document as the Word file, with the same fonts and the same measures. On
the surveys lssdoc is tested with, it has the pages of the Word file
opened in Word, and a few lines break elsewhere: Word tightens the
spaces of a justified line to fit one more word, and the two programs do
not hyphenate alike. Its headings are bookmarks, and it is tagged for
screen readers.

Typst is a program, not an R package. Quarto brings it, from version 1.9
on a recent enough one, and it can be installed on its own. lssdoc takes
the program named by the option `lssdoc.typst` or by the environment
variable `LSSDOC_TYPST`, or else looks for `typst` and then for Quarto.
It needs Typst 0.14 or later and never downloads it. Typst runs on your
machine: nothing is uploaded.

The fonts of the document should be installed on the machine that writes
the PDF. Calibri and Consolas, the default ones, come with Windows and
with Microsoft Office. Carlito, a free font with the metrics of Calibri,
takes its place where Calibri is missing. A font that is not found, and
has no such twin installed, gives a warning of class
`lssdoc_missing_font`. An installed font of the same kind then takes its
place, Arial or Liberation Sans for Calibri, and the lines and the pages
of the PDF may differ from those of the Word document.

## Change in lssdoc 0.4.0

Before 0.4.0, `render_questionnaire()` rendered the full documentation
of a survey. That function is now
[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
with the same arguments. A call that passes one of those arguments here
(`languages`, `template`, `show_audit` and the others) stops with an
error that names it. During the 0.4.x releases the first call of a
session prints a message that recalls the change.

## See also

[`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
for the full documentation of a survey;
[`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md)
for the audit report;
[`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
to parse a survey once and render it several times.

## Examples

``` r
# \donttest{
lss <- read_lss(
  system.file("extdata", "demo_survey.lss", package = "lssdoc")
)

# The questionnaire in the base language of the survey
out <- tempfile(fileext = ".docx")
render_questionnaire(lss, out)
#> Since lssdoc 0.4.0, render_questionnaire() renders the questionnaire as it reads, in one language. The full documentation now comes from render_documentation().
#> This message is displayed once per session.
#> ✔ Saved /tmp/RtmpeHSL1C/file19694db02bda.docx (15 KB)

# The German version without codes: the copy a respondent reads
out_de <- tempfile(fileext = ".docx")
render_questionnaire(lss, out_de, language = "de", show_codes = FALSE)
#> ✔ Saved /tmp/RtmpeHSL1C/file1969646c9bfb.docx (12 KB)

unlink(c(out, out_de))
# }
```
