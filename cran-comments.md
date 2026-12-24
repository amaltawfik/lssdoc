## Submission

This is lssdoc 0.5.0, a minor release. What changes for users:

* Three new functions let a survey be translated outside LimeSurvey.
  `write_translation_file()` writes the texts of the survey to a file
  for the translator, `check_translation_file()` lists every problem of
  the filled-in file, and `apply_translation_file()` writes a new `.lss`
  file with the translations. The file is an Excel workbook or an XLIFF
  1.2 file, for one language or several. The three functions are marked
  experimental.
* lssdoc writes its Word and PDF files itself. It no longer uses the
  packages \pkg{officer} and \pkg{flextable}, and a `.docx` needs no
  suggested package. A `.pdf` is compiled by Typst, where the Word file
  was converted by LibreOffice. This is the one breaking change of the
  release, listed first in `NEWS.md`.
* `render_documentation()` gains `variable_names = "expression"`, the
  variable names of the LimeSurvey Expression Manager.
* `write_lss()` ends its lines with a line feed alone on every system,
  as LimeSurvey does.

The Excel format uses the suggested package \pkg{openxlsx2}, new in this
release. Its use is guarded with `requireNamespace()` and a classed,
actionable error. The XLIFF format needs only \pkg{xml2}, already
imported.

### Typst

A `.pdf` needs Typst 0.14.0 or later, declared in `SystemRequirements`.
lssdoc looks for the program on the `PATH` and in a Quarto install, and
never downloads it. It runs Typst on a copy of its template in a folder
under `tempdir()`, which it deletes afterwards. Without Typst, a call
that asks for a `.pdf` stops with an error of class
`lssdoc_missing_typst` that says what to install. Everything else works
without it. The examples that write a `.pdf` are in `\dontrun{}`. The
tests that run Typst call `skip_on_cran()`: they run on GitHub Actions,
with Typst 0.14.0 and with its latest version.

### Check time

The first submission of 0.3.0 was refused for a check time of 13
minutes. The exhaustive render and round-trip tests still call
`skip_on_cran()` and run on GitHub Actions, and so do the tests of the
translation functions that take 1.5 s or more. The tests that CRAN runs
take about a fifth less time than they did with \pkg{officer} and
\pkg{flextable}, timed one after the other on the same machine. On
win-builder they take 196 s under R-release and 230 s under R-devel.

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
* win-builder: R-devel and R-release, with the note above.
* GitHub Actions (r-lib/actions, R CMD check, `error-on = "warning"`),
  with Typst installed:
  * macOS-latest (R release)
  * windows-latest (R release)
  * ubuntu-latest (R devel, release, oldrel-1)
* GitHub Actions, test coverage: the full suite, `NOT_CRAN` set.

## Notes for the reviewer

* The examples of `render_documentation()`, `render_questionnaire()` and
  `render_audit()` that write a `.docx` are in `\donttest{}`: each takes
  a few seconds. The other examples that write a file run on check.
  Every example writes to `tempfile()` or `tempdir()` only.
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
