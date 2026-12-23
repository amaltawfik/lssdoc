## Submission

This is lssdoc 0.5.0, a minor release with no breaking change. What
changes for users:

* Three new functions let a survey be translated outside LimeSurvey.
  `write_translation_file()` writes the texts of the survey to a file
  for the translator, `check_translation_file()` lists every problem of
  the filled-in file, and `apply_translation_file()` writes a new `.lss`
  file with the translations. The file is an Excel workbook or an XLIFF
  1.2 file, for one language or several. The three functions are marked
  experimental.
* `render_documentation()` gains `variable_names = "expression"`, the
  variable names of the LimeSurvey Expression Manager.
* `write_lss()` ends its lines with a line feed alone on every system,
  as LimeSurvey does.

The Excel format uses the suggested package \pkg{openxlsx2}, new in this
release. Its use is guarded with `requireNamespace()` and a classed,
actionable error. The XLIFF format needs only \pkg{xml2}, already
imported.

### Check time

The first submission of 0.3.0 was refused for a check time of 13
minutes. The exhaustive render and round-trip tests still call
`skip_on_cran()` and run on GitHub Actions, and so do the tests of the
translation functions that take 1.5 s or more. With `NOT_CRAN` unset,
`R CMD check --as-cran` takes 6 minutes (363 s) on my machine, of which
152 s for the tests.

## R CMD check results

0 errors | 0 warnings | 1 note

* The incoming feasibility check lists the ROR identifier of the
  maintainer's institution, `04j47fz63`, as possibly invalid. The URL
  <https://ror.org/04j47fz63> in the package help page gets status 429
  (Too Many Requests). R 4.6.2 also lists the identifier in `Authors@R`
  as a possibly invalid ROR ID, because its check requests the same URL
  and accepts only status 200. R-devel lists the URL only. The website
  ror.org answers 429 to automated requests. The identifier is valid:
  the ROR API returns it
  (<https://api.ror.org/v2/organizations/04j47fz63>).

## Test environments

* Local: Windows 11, R 4.6.2, `R CMD check --as-cran` on the built
  tarball, `NOT_CRAN` unset.
* GitHub Actions (r-lib/actions, R CMD check, `error-on = "warning"`):
  * macOS-latest (R release)
  * windows-latest (R release)
  * ubuntu-latest (R devel, release, oldrel-1)
* GitHub Actions, test coverage: the full suite, `NOT_CRAN` set.

## Notes for the reviewer

* The rendering path (`render_documentation()`, `render_questionnaire()`,
  `render_audit()`) and the form writer rely on the suggested packages
  \pkg{officer} and \pkg{flextable}. Every use is guarded with
  `requireNamespace()` and a classed, actionable error. Parsing,
  auditing, writing `.lss` files and reading a Word form all work
  without them. The examples of `render_documentation()` and
  `render_audit()` are wrapped in `\dontrun{}`, because rendering a
  whole questionnaire takes a while and the PDF variant needs a local
  LibreOffice install. The example of `render_questionnaire()` is in
  `\donttest{}`. The authoring examples run on check, guarded by
  `requireNamespace()`, and write only to `tempfile()`.
* The example of the translation functions runs on check: it writes an
  XLIFF file and a `.lss` file to `tempdir()`. The example with several
  languages is in `\donttest{}`.
* The `.lss` output follows the structure of LimeSurvey 7.15.0, the same
  as that of 7.14.0. It was checked against real LimeSurvey instances: a
  generated survey covering every supported question type, with display
  conditions and a quota, imported into 7.14.0 and 7.15.0 without a
  warning and re-exported with every question, answer option, localised
  text, attribute and quota as written. A survey in two languages with
  one question of each type imported as well, and so did the demo survey
  shipped in `inst/extdata`. A survey translated with the new functions
  was imported into LimeSurvey 7.15.0, and its re-export holds every
  translated text as written. The XLIFF files validate against the
  XLIFF 1.2 strict schema.
* All processing is local: the package makes no network calls and never
  uploads questionnaire content to a third-party service.

## Downstream dependencies

There are no reverse dependencies on CRAN.
