# Read a LimeSurvey `.lss` file

Read a LimeSurvey survey structure export (`.lss`, an XML file) and turn
it into a structured `lss` object that the rest of the package can audit
([`audit_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/audit_lss.md))
and render
([`render_documentation()`](https://amaltawfik.github.io/lssdoc/dev/reference/render_documentation.md),
[`render_audit()`](https://amaltawfik.github.io/lssdoc/dev/reference/render_audit.md)).
Parsing is fully local: the file is never uploaded anywhere.

## Usage

``` r
read_lss(file)
```

## Arguments

- file:

  Character. Path to a `.lss` file. Must be a single string pointing to
  an existing file, otherwise a classed error is raised
  (`lssdoc_bad_path`, `lssdoc_file_not_found`).

## Value

An object of class `lss`: a list with the survey languages, metadata,
and one data frame per `.lss` section. Structural sections (`surveys`,
`groups`, `questions`, `subquestions`, `answers`, `question_attributes`,
`conditions`) stay separate from the localized text sections
(`survey_language_settings`, `group_l10ns`, `question_l10ns`,
`answer_l10ns`), which carry the per-language titles, labels, and help
texts. All values are read verbatim as character. The element
`defaultvalues` holds the default values of the questions, one row per
value and language, with the columns `qid`, `sqid`, `scale_id`,
`specialtype`, `language` and `value`. It joins the sections
`defaultvalues` and `defaultvalue_l10ns` of the file, and has no row
when the file holds no default value. The element `assessments` holds
the assessment rules of the survey, one row per rule and language, with
the columns of the section of the file (`id`, `sid`, `scope`, `gid`,
`name`, `minimum`, `maximum`, `message`, `language`). It has no row when
the file holds no rule.

## Details

The `.lss` format is a LimeSurvey XML export. Since LimeSurvey 4.0
(DBVersion 400) the translatable text lives in dedicated localization
sections (`*_l10ns`), keyed by language, while the structural sections
hold identifiers and settings. `read_lss()` reads every section into a
tidy data frame without mutating any user-facing identifier or text. A
field that is present but empty (e.g. `<help/>`) is read as `""`; a
field that is absent from a row is read as `NA`.

lssdoc follows the structure of LimeSurvey 7.15.0, the same as that of
7.14.0 (DBVersion 724). A file with a DBVersion from 400 to 724 is read
without a warning. An older file has no `*_l10ns` section and is refused
with the error `lssdoc_unsupported_db_version`.

LimeSurvey raises its DBVersion every week or two, and most of these
updates leave the export of a survey as it was. A file of a later
release of LimeSurvey 7 (DBVersion 725 to 799) is read without a warning
as long as it holds only the sections that LimeSurvey 7.15.0 exports,
since `read_lss()` reads every field of a section, a new one included.
If it holds another section, the warning `lssdoc_newer_dbversion` names
it: lssdoc does not read it. A file of LimeSurvey 8 or later (DBVersion
800 and up) is read with the same warning, which then also has the class
`lssdoc_untested_db_version`.

The object keeps the file as written. A question that an older
LimeSurvey stored in another form (the items of a ranking as answer
options, a map question as a short text) is put in the form of 7.15.0 by
the functions that audit and render the object, never in the object
itself.

Failure is graceful by construction: a malformed, truncated, or
non-UTF-8 file is refused in R with a classed `lssdoc_invalid_xml` error
before or instead of any libxml2 diagnostic, and the parser is never
allowed to fetch an external DTD or entity over the network.

## Examples

``` r
# A synthetic four-language demo survey ships with the package.
demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
lss <- read_lss(demo)
lss$languages
#> [1] "en" "de" "es" "fr"
```
