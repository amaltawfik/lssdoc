# Package index

## Render

Render a LimeSurvey survey to a Word or PDF document. The output format
is inferred from the extension of `output` (`.docx` or `.pdf`). Each
function accepts either a path to a `.lss` file or a pre-parsed `lss`
object returned by
[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md).

- [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/dev/reference/render_questionnaire.md)
  : Render a LimeSurvey questionnaire as it reads, to Word or PDF
- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/dev/reference/render_documentation.md)
  : Render the documentation of a LimeSurvey questionnaire to Word or
  PDF
- [`render_audit()`](https://amaltawfik.github.io/lssdoc/dev/reference/render_audit.md)
  : Render the audit as a focused Word or PDF document

## Read and audit

Parse a `.lss` file into a structured object, and audit a survey for
reviewable anomalies (missing translations, dangling references,
structural issues). Useful for inspecting a survey before rendering, or
for rendering several variants from a single parse.

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md)
  :

  Read a LimeSurvey `.lss` file

- [`audit_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/audit_lss.md)
  : Audit a LimeSurvey survey for reviewable anomalies

## Author (experimental)

Build a survey specification programmatically and write it as an
importable LimeSurvey `.lss` file. The specification is validated in
depth at construction time, because LimeSurvey imports silently and only
surfaces mistakes once respondents hit them. The written file
round-trips through
[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md)
and
[`audit_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/audit_lss.md).
The same specification can also be rendered as a Word authoring form –
one key/value table per block, meant to be filled in and handed back –
either from an existing spec or as a blank template, and read back from
the filled-in form into a specification, with a dry-run check that lists
every problem of a document at once. An existing survey read by
[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md)
can be converted back into a specification, so a questionnaire already
in LimeSurvey can be edited through the same form.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
  **\[experimental\]** : Build and validate a survey specification

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md)
  **\[experimental\]** :

  Write a survey specification to an importable `.lss` file

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/as_lss_spec.md)
  **\[experimental\]** : Turn a parsed LimeSurvey survey into an
  authoring specification

- [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_form_docx.md)
  **\[experimental\]** : Render a survey specification as a Word
  authoring form

- [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_template_docx.md)
  **\[experimental\]** : Write a blank Word template for authoring a
  questionnaire

- [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_form_docx.md)
  **\[experimental\]** : Read a Word authoring form back into a survey
  specification

- [`check_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/check_form_docx.md)
  [`print(`*`<lss_form_check>`*`)`](https://amaltawfik.github.io/lssdoc/dev/reference/check_form_docx.md)
  **\[experimental\]** : Report every problem of a Word authoring form
  at once

## Translate

Have a survey translated outside LimeSurvey: write a translation file
(Excel or XLIFF) for one language or several, check the files once
filled in, and write a new `.lss` file that carries the translated
languages.

- [`write_translation_file()`](https://amaltawfik.github.io/lssdoc/dev/reference/translation_file.md)
  [`check_translation_file()`](https://amaltawfik.github.io/lssdoc/dev/reference/translation_file.md)
  [`apply_translation_file()`](https://amaltawfik.github.io/lssdoc/dev/reference/translation_file.md)
  [`print(`*`<lss_translation_check>`*`)`](https://amaltawfik.github.io/lssdoc/dev/reference/translation_file.md)
  **\[experimental\]** : Translate a survey outside LimeSurvey with a
  translation file

## Package overview

- [`lssdoc`](https://amaltawfik.github.io/lssdoc/dev/reference/lssdoc-package.md)
  [`lssdoc-package`](https://amaltawfik.github.io/lssdoc/dev/reference/lssdoc-package.md)
  : lssdoc: 'LimeSurvey' '.lss' Questionnaires to and from Word
  Documents
