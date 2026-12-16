## Submission

This is lssdoc 0.4.0, a minor release. What changes for users:

* `render_questionnaire()` is renamed `render_documentation()`. The old
  name now belongs to a new function that renders the questionnaire as
  respondents read it, in one language. A call written for 0.3.0 that
  passes an argument of the former function stops with an error that
  names `render_documentation()`, and the first call of a session
  prints a message about the change. No package on CRAN depends on
  lssdoc.
* `read_lss()` reads, and `write_lss()` writes, the structure of
  LimeSurvey 7.15.0, the current release, which is that of 7.14.0
  (DBVersion 724). `read_lss()` reads the files of later releases of
  LimeSurvey 7 without a warning, unless they hold a section it does not
  read.
* `lss_spec()`, `write_lss()` and the Word form gain three question
  types: arrays of texts, arrays of numbers and equations.
* `render_documentation()` documents more of a survey: the conditions on
  groups and subquestions, default values, the order of presentation,
  validation rules and assessments.
* The argument `show_technical_attrs` of `render_documentation()`, which
  never had an effect, is deprecated.

### Check time

The first submission of 0.3.0 was refused for a check time of 13
minutes. This release follows the rule adopted then: the exhaustive
render and round-trip tests call `skip_on_cran()` and run on GitHub
Actions. With `NOT_CRAN` unset, `R CMD check --as-cran` takes
6 minutes (357 s) on my machine, of which 184 s for the tests.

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
* win-builder, R-devel (2026-12-15 r91103) and R-release (4.6.2):
  1 note each, the ROR note above. Tests 241 s and 234 s.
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
* The `.lss` output follows the structure of LimeSurvey 7.15.0, the same
  as that of 7.14.0. It was checked against a real LimeSurvey 7.14.0
  instance: a generated survey covering every supported question type,
  with display conditions and a quota, imported without a warning and
  re-exported with every question, answer option, localised text,
  attribute and quota as written. A bilingual survey of the three
  question types added in this version imported as well. The demo survey
  shipped in `inst/extdata` went through the same import and export and
  came back with every row as shipped. The generated survey then went
  through the same import and export on LimeSurvey 7.15.0, and the
  re-export matched the one from 7.14.0. The output of 0.3.0 had been
  checked the same way against LimeSurvey 7.0.0-beta1.
* All processing is local: the package makes no network calls and never
  uploads questionnaire content to a third-party service.

## Downstream dependencies

There are no reverse dependencies on CRAN.
