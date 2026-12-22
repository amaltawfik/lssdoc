# Translate a survey outside LimeSurvey with a translation file

**\[experimental\]**

## Usage

``` r
write_translation_file(input, output, to, from = NULL, chrome_lang = NULL)

check_translation_file(translation, input, to = NULL, from = NULL)

apply_translation_file(input, translation, output, to = NULL, from = NULL)

# S3 method for class 'lss_translation_check'
print(x, ..., n = 20L)
```

## Arguments

- input:

  Path to a `.lss` file, or an `lss` object from
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md).
  The file the object was read from is then read again.

- output:

  For `write_translation_file()`, the path of the translation file to
  write, ending in `.xlsx`, `.xlf` or `.xliff`. For
  `apply_translation_file()`, the path of the new `.lss` file.

- to:

  Language code of the translation, as LimeSurvey writes it: `"de"`,
  `"de-informal"`, `"pt-BR"`. A code LimeSurvey does not know gives a
  warning. `check_translation_file()` and `apply_translation_file()`
  read the code from the file by default (`NULL`). Give it when a
  translation tool has rewritten the code in the file, for instance
  `"it"` as `"it-IT"`. An XLIFF file also keeps the two codes in
  attributes of its own, which are read first.

- from:

  Language code of the source texts. For `write_translation_file()`,
  `NULL` (default) is the base language of the survey. The two other
  functions read the code from the file by default, as for `to`.

- chrome_lang:

  Language of the labels the file adds, such as the headers, the types
  and the instructions of the Excel file: one of `"en"`, `"fr"`, `"de"`,
  `"es"`, `"it"`. `NULL` (default) follows the language of `from` when
  it is one of them and falls back to `"en"`.

- translation:

  Path of a filled-in translation file.

- x:

  An `lss_translation_check` object.

- ...:

  Ignored.

- n:

  Maximum number of problems to print; `Inf` for all.

## Value

`write_translation_file()` returns `output`, invisibly.

`check_translation_file()` returns an object of class
`lss_translation_check`, a list with:

- `translation` and `input`, the paths of the two files;

- `from` and `to`, the languages;

- `problems`, a data frame with the columns `severity` (`"error"`,
  `"warning"` or `"note"`), `problem`, `key` and `message`, also given
  by [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html);

- `counts`: the number of texts of the survey (`texts`), of texts the
  file translates (`translated`), of those whose translation is the same
  as the source text (`same_as_source`), of texts that stay without
  translation (`untranslated`) and of lines of the file that are ignored
  (`ignored`);

- `n_errors`, `n_warnings` and `n_notes`.

`apply_translation_file()` returns the same object, invisibly.

## Details

**Experimental.** Have a survey translated by someone who has no
LimeSurvey account. `write_translation_file()` writes the file to send
to the translator: one line per text of the survey, with the text in the
language `from` and a cell for its translation in the language `to`. The
cell holds the translation the survey already has, if any.
`check_translation_file()` reads the file once it is filled in, compares
it with the survey and lists every problem in one pass, without writing
anything. `apply_translation_file()` writes a new `.lss` file that holds
the language `to`, ready to import into LimeSurvey.

## The translation file

The extension of `output` chooses the format:

- `.xlsx`, for a translator who works in Excel or LibreOffice. It needs
  the openxlsx2 package. The translator writes in the column
  "Translation" and may leave remarks in the column "Comment". The other
  cells are locked. A cell still to translate is yellow, and a cell the
  translator fills in or changes turns green. The columns "Type" and
  "Code" say what each text is, such as the answer option `2` of the
  question `Q01`. A line starts each question and a gray band each
  group. The headers, the types and the instructions of the sheet "Read
  me" are in the language `chrome_lang`.

- `.xlf` or `.xliff`, the XLIFF 1.2 format that translation tools read.

The file lists the texts a respondent may read: the texts of the survey
(title, description, welcome and end texts, privacy policy), the groups,
the questions with their help, subquestions, answers and translatable
attributes, the messages of the quotas and of the assessment rules, and
the e-mail templates. It leaves out what is not a text to translate,
such as the URLs, the date and number formats and the default answers: a
new language receives those of the language `from`.

Each text has a key built from the codes of the survey, such as
`question:Q01:text` or `answer:Q03:0:A2`, never from the ids of the
database. LimeSurvey renumbers the ids on every import and keeps the
codes, so a file written from one copy of a survey applies to another
copy. Groups have no code: their key is their rank in the survey. The
Excel file keeps the keys in a hidden column.

A text of LimeSurvey is HTML. In the Excel file, a line break (`<br />`)
is a line break in the cell and a blank line separates the paragraphs
(`<p>`): the translator types plain text and the tags are put back when
the file is read. A text whose paragraphs or line breaks cannot be put
back exactly keeps its tags in the file. The other tags, such as
`<strong>`, stay in every text. In the XLIFF file each tag is an inline
code, which a translation tool shows as a protected tag.

Where the survey already has a translation in the language `to`, the
translation cell shows it, to correct or to leave as it is. A text of
the survey that only repeats the source text is not a translation:
LimeSurvey fills a language it has just added with the texts of the base
language, and a survey has no place to record that a text reads the same
in both languages. The file shows such a text as not translated, with an
empty cell or an empty target in an XLIFF file, so that a translation
tool counts it as work to do. A text that holds no word, such as a
number, comes filled in with the source text for a new language.

## The new `.lss` file

`to` may be a language the survey does not have yet, or one it already
has, to complete or to correct:

- A new language is added to the survey, complete. A text without
  translation holds the text of the language `from`, as in LimeSurvey
  when a language is added.

- In a language the survey already has, a text changes when its cell
  holds a translation the survey does not have. An empty cell changes
  nothing. A cell the translator did not touch never replaces a
  translation of the survey: a text corrected in LimeSurvey after the
  file was written is kept. For this the file records the text each cell
  started with.

Some texts read the same in both languages, such as a unit or a brand
name. The translator says so by writing the text in the translation
cell: a cell that repeats the source text, white space apart, is a
translation, listed as a note. In an XLIFF file the state of the target
decides, because a translation tool often copies the source text into
the targets it leaves untranslated. Such a target is a translation when
its state is `translated`, `final`, `signed-off` or one of the three
`needs-review` states, or when its unit is approved. With another state,
or none, it is read as an empty target.

The original file is never modified: `output` must be another file. In
the new file only the translated texts differ. The rest is written back
as it was, byte for byte for a file exported by LimeSurvey, and the
survey id stays the same.

LimeSurvey imports a `.lss` file as a new survey. It gives it the survey
id of the file when that id is free, and another one otherwise. To keep
the link of a survey that has no response yet: export the survey, delete
it in LimeSurvey, then import the translated file. Deleting a survey
deletes its responses and its participants.

## Checks

`check_translation_file()` and `apply_translation_file()` report three
kinds of problems:

- Errors are lines of the file that are ignored: a key the survey does
  not have, or a key that appears twice.

- Warnings are translations that are applied and deserve a look: the
  source text has changed since the file was written, the survey has
  received another translation in the meantime, the expressions in
  braces (such as `{TOKEN:FIRSTNAME}`) or the HTML tags are not those of
  the source text, or the code of a new language is not one LimeSurvey
  knows. A file that has lost the record of its starting texts, as a
  translation tool may leave it, cannot tell a text the translator
  changed from an older one: each translation of the survey it replaces
  gives a warning.

- Notes: a text stays without translation, a translation is the same as
  the source text or was deleted in the file, a text of the survey is
  not in the file, or the file was written from a survey with another
  id.

`apply_translation_file()` writes the new file in every case and warns
when there are errors or warnings.

## See also

[`read_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/read_lss.md)
and
[`audit_lss()`](https://amaltawfik.github.io/lssdoc/dev/reference/audit_lss.md),
which reports the texts a language lacks.

## Examples

``` r
demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")

# The file to send to the translator, here from English to Italian
xlf <- tempfile(fileext = ".xlf")
write_translation_file(demo, xlf, to = "it", from = "en")
#> ✔ Wrote /tmp/Rtmpmf4xdq/file189539f2276f.xlf (215 texts, 215 without translation, "en" to "it").

# Once the file is back: nothing is translated yet in this example
check <- check_translation_file(xlf, demo)
check$counts
#>          texts     translated same_as_source   untranslated        ignored 
#>            215              0              0            215              0 

# The new survey file, with Italian added
out <- tempfile(fileext = ".lss")
apply_translation_file(demo, xlf, out)
#> ✔ Wrote /tmp/Rtmpmf4xdq/file18957657843c.lss.
#> 0 texts translated, 215 without translation, 0 lines of the file ignored.
read_lss(out)$languages
#> [1] "en" "de" "es" "fr" "it"
```
