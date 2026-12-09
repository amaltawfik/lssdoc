# Turn a parsed LimeSurvey survey into an authoring specification

**\[experimental\]**

## Usage

``` r
as_lss_spec(lss, strict = TRUE)
```

## Arguments

- lss:

  An `lss` object from
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md).

- strict:

  Logical. `TRUE` (default) refuses the whole survey with a single
  classed error (`lssdoc_unconvertible`) listing **every** unconvertible
  item. `FALSE` drops those items – and the filters and quotas that
  depend on them – and returns a valid specification, with one warning
  (`lssdoc_lossy_conversion`) listing what was dropped.

## Value

An
[`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
object.

## Details

**Experimental.** Convert an `lss` object – a real LimeSurvey export
read by
[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md)
– into the
[`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
object the authoring side of the package works with. It is the entry
point for *modifying an existing questionnaire*: read the `.lss` a
colleague sends, render it as the Word authoring form with
[`write_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_form_docx.md),
let the author edit the form, and hand the result back to
[`read_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_form_docx.md)
and
[`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md).

The conversion is deliberately narrower than the file it reads. An `lss`
object is whatever LimeSurvey exported; an `lss_spec` is what lssdoc can
author and re-emit. Everything in between is reported: refused outright
(`strict = TRUE`) or dropped with a warning (`strict = FALSE`). Nothing
is ever lost in silence.

## What is converted

- **Kinds**: the LimeSurvey type letter maps to the authoring kind
  through the kind table (`lss_kinds` in the sources). A question theme
  other than the authorable one is replaced by it and reported.

- **Texts**: survey title, welcome and end text, group titles and
  descriptions, question wordings and help, option, row and column
  labels, the "other" label and the quota name and message, each taken
  per language from the `*_l10ns` tables. HTML is flattened to plain
  text – paragraphs and `<br>` become line breaks, inline marks are
  dropped – and every field that really carried markup is named in the
  lossy warning. The text of an equation is kept as the file has it.

- **Languages**: all the survey's languages, the base language
  (`surveys.language`) first, as
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
  requires. A text missing in a language is filled from the base
  language and reported: real exports do have missing translations –
  that is what
  [`audit_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/audit_lss.md)
  flags – and the author fixes them in the form. A text missing in the
  BASE language but present in another is filled the other way round,
  and the report names the direction
  (`"help of question Q1 [fr, from en]"`), so the translations a survey
  drafted in another language already has are never thrown away.

- **Structure**: options, rows and columns from `answers` and
  `subquestions`, the columns of an array of texts or of numbers from
  the subquestions of scale 1; the native "other" option from
  `other = "Y"` and `other_replace_text`; exclusive options from
  `exclude_all_others`; the cap from `max_answers`; the "other" position
  from `other_position` and `other_position_code`. Every other question
  attribute passes through unchanged into the question's `attributes`,
  except the order of a ranking, described next.

- **Rankings**: the items of a ranking are read from the subquestions,
  where LimeSurvey has stored them since 7.0.0, and from the answer
  options in a file of an earlier version. The order of the items is
  handed as `subquestion_order`, the attribute LimeSurvey 7.14.0 reads:
  `random` when `random_order` is 1, else the value of
  `subquestion_order`, or of `answer_order` in a file of an earlier
  version. `random_order` and `answer_order` are not passed on.

- **Equations**: the expression of an equation stays where the file has
  it, in the question text or in the attribute `equation`. LimeSurvey
  never enforces mandatory on an equation and
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
  refuses it, so a file that sets it is converted without it, with a
  note in the lossy warning.

- **Filters**: the equations
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md)
  emits are translated back into the five forms of the spec:
  `Q.NAOK == "1"` into `Q = 1`, `(is_empty(Q.NAOK) || Q.NAOK != "1")`
  into `Q != 1`, `(Q.NAOK == "1" or Q.NAOK == "-oth-")` into
  `Q in [1, autre]`, `count(Q_1.NAOK, ...) >= n` into `count(Q) >= n`,
  and `Q_A.NAOK == "Y"` into `Q[A] = Y` (with its `!=` form,
  `Q[A] != Y`). So are the spellings of LimeSurvey's condition designer
  that select the same respondents, such as
  `(((!is_empty(Q.NAOK) && (Q.NAOK == 1))))`: a value quoted or bare,
  the guard `!is_empty()` or `is_empty()` on the same question, the "Not
  checked" of a box (`is_empty(Q_A.NAOK)`), nested parentheses, `and` or
  `&&`, `or` or `||`.

- **Quotas**: a single-member quota with the terminate action becomes a
  `code = value` condition on its question – on any kind holding a
  single coded answer, the implicit scales included, so a quota on the
  gender question (`M` / `F`) converts like a quota on a declared option
  code.

- **Encryption**: a question stored encrypted (`encrypted = "Y"`) gets
  `encrypted = TRUE`. LimeSurvey applies the flag of the question to
  every column of its answers and never reads the flag of a subquestion,
  so a subquestion flag other than `"N"` is noted. On a text display,
  which stores no answer, the flag is noted and dropped.

## What is refused

Each of the following is one row of the unconvertible report (question
code, item, reason), and all of them are listed at once:

- a question whose type is not authorable – the six deferred LimeSurvey
  types (`P`, `H`, `1`, `|`, `I`, `J`) and any unknown one;

- a question code that is not a spec code, or a duplicate of an earlier
  one;

- a question or option with no wording in the base language, or a shape
  the
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md)
  validator refuses (too few options, an array without rows or columns,
  a cap larger than the option list);

- a display condition in any other form – a condition on two questions,
  a comparison other than `==` and `!=`, an empty value, another
  function: an equation is never guessed at;

- a quota combining several questions, built on a question the spec
  cannot target, or carrying an action other than "terminate";

- a group with no title in the base language (its questions go with it),
  and a question belonging to no group at all;

- a question storing rows on a second answer scale, or in a section its
  type does not carry: the shape on file is not the shape lssdoc emits,
  and half an option list is not a smaller option list;

- a structural column carrying something a specification has no field
  for and
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md)
  would silently replace by its own constant, where that changes what
  the respondent meets: a group display equation (`groups.grelevance`)
  or randomization, a per-subquestion relevance (an array filter), a
  validation regex (`preg`), per-question JavaScript
  (`question_l10ns.script`). The columns that change nothing a
  respondent sees – assessment values, `same_default`, `modulename`,
  `same_script`, the flag `encrypted` of a subquestion, a quota URL
  description – are noted in the lossy warning instead;

- the default values of the questions, where LimeSurvey applies them: a
  specification has no field for a default value and
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md)
  writes none, so the field a question fills in advance would be empty.
  One row names the questions that hold one. A default value LimeSurvey
  does not apply, on a ranking or an array of numbers for instance, is
  noted in the lossy warning instead;

- a multilingual survey that does not declare its base language: a
  specification's first language IS its base language, and `<languages>`
  lists the base one last.

## See also

[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md),
[`lss_spec()`](https://amaltawfik.github.io/lssdoc/dev/reference/lss_spec.md),
[`write_form_docx()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_form_docx.md),
[`write_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/write_lss.md).

## Examples

``` r
# The bundled flawed survey uses LimeSurvey question types lssdoc does
# not author yet, and a filter it cannot express, so it converts only in
# the permissive mode -- which names everything it had to drop.
flawed <- system.file("extdata", "audit_demo.lss", package = "lssdoc")
spec <- suppressWarnings(as_lss_spec(read_lss(flawed), strict = FALSE))
spec
#> <lss_spec> "Audit demo survey (intentionally flawed)" (en and fr)
#> 1 group, 1 question, 0 quotas
```
