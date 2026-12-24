# Changelog

## lssdoc 0.5.0

### Breaking changes

- A `.pdf` now needs Typst (<https://typst.app>), where it needed
  LibreOffice ([\#56](https://github.com/amaltawfik/lssdoc/issues/56)).
  Quarto brings Typst from its version 1.9 on, and the option
  `lssdoc.typst` or the environment variable `LSSDOC_TYPST` names
  another one. Without Typst, a call that asks for a `.pdf` stops with
  an error of class `lssdoc_missing_typst`. A `.docx` needs nothing more
  than lssdoc.

- The argument `layout` of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  is deprecated. It was reserved for a later use and never had an
  effect. A call that passes it now gets a warning of class
  `lssdoc_deprecated`, and the document is the same.

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  now refuses a path that does not end in `.lss`, and
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  and
  [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md)
  a path that does not end in `.docx`, with an error of class
  `lssdoc_bad_output_ext`. They wrote the file under any name:
  `write_form_docx(spec, "form.pdf")` gave a Word file named `form.pdf`.
  A call that passes
  [`tempfile()`](https://rdrr.io/r/base/tempfile.html) needs
  `tempfile(fileext = ".lss")`.

### New features

- A survey can be translated outside LimeSurvey, by someone who has no
  account there
  ([\#48](https://github.com/amaltawfik/lssdoc/issues/48)).
  [`write_translation_file()`](https://amaltawfik.github.io/lssdoc/reference/translation_file.md)
  writes one line per text of the survey, in an Excel file (`.xlsx`,
  with the openxlsx2 package) or in an XLIFF 1.2 file (`.xlf`) for
  translation tools. In the Excel file the translator writes in a single
  column, where a cell still to translate is yellow. Two columns say
  what each text is, such as the answer option `2` of the question
  `Q01`. A line break of a text is a line break in its cell and a blank
  line separates the paragraphs: the `<br />` and `<p>` tags are put
  back when the file is read. In the XLIFF file the HTML tags are inline
  codes, which a translation tool protects. The labels of the file are
  in English, French, German, Spanish or Italian (`chrome_lang`).
  [`check_translation_file()`](https://amaltawfik.github.io/lssdoc/reference/translation_file.md)
  lists every problem of the filled-in file in one pass.
  [`apply_translation_file()`](https://amaltawfik.github.io/lssdoc/reference/translation_file.md)
  writes a new `.lss` file with the translated language, which can be a
  new language or one the survey already has. For a language the survey
  has, the translation file shows the translations in place, to correct
  or to leave as they are. The original file is never modified, and in
  the new one only the translated texts differ: the rest of a file
  exported by LimeSurvey is written back byte for byte. Several
  languages go in one call: one file per language, or one Excel file
  with a sheet per language, and the files that come back give one
  `.lss` file with every language. For a new version of the survey,
  `write_translation_file(previous = )` starts from the files filled in
  for the earlier one. Translations and comments are kept, including a
  translation that reads as the source text. A translation whose source
  text has changed stays in its cell as a starting point, orange in the
  Excel file and `needs-review-translation` in the XLIFF file.
  [`check_translation_file()`](https://amaltawfik.github.io/lssdoc/reference/translation_file.md)
  warns about it until the translator corrects it or confirms it, with
  OK in its comment or a translated state in a translation tool. The
  three functions are experimental.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  gains `variable_names = "expression"`, the names the Expression
  Manager gives the columns. They are the names used in the conditions
  and the headings of a CSV or Excel export made with the option “Use
  ExpressionScript code”. They differ from the `"underscore"` names for
  a dual-scale array only: its two scales are numbered 0 and 1
  (`Q_SQ_0`, `Q_SQ_1`), where the SPSS, Stata and R exports number them
  1 and 2. The three styles were compared with real exports of the demo
  survey: CSV with question codes, CSV with ExpressionScript code, SPSS
  (`.sps` and `.sav`), R and Stata. Every column of these files carries
  the name lssdoc gives it.

- lssdoc writes its Word and PDF files itself
  ([\#56](https://github.com/amaltawfik/lssdoc/issues/56)). The officer
  and flextable packages are no longer used, and a `.docx` needs no
  suggested package. A `.pdf` is laid out by Typst from the same
  document as the Word file, where the Word file was converted by
  LibreOffice. On the demo survey, the documentation in four languages
  is written in about 5 seconds where it took more than 3 minutes, the
  questionnaire in about one second where it took 5 to 10, and the form
  in about two seconds where it took about 40. On the surveys lssdoc is
  tested with, a PDF has as many pages as its Word file opened in Word,
  and each page starts at the same line. The headings of a PDF are
  bookmarks and the file is tagged for screen readers. The fonts of the
  document should be installed on the machine that writes the PDF.
  Carlito takes the place of Calibri where Calibri is missing. A font
  that is not found gives a warning of class `lssdoc_missing_font`, and
  an installed font of the same kind takes its place: a sans-serif font
  for Calibri. The files state no user name, and two renders of a
  questionnaire give the same file.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  and
  [`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md)
  gain `pdf_standard`. With `pdf_standard = "ua-1"` the PDF declares
  PDF/UA-1, the standard of accessible PDF files, and Typst checks the
  document against it. A document that breaks a rule of the standard,
  such as a character that no installed font can draw, stops the call
  with an error of class `lssdoc_pdf_standard`, which lists what Typst
  found, and no PDF is written. By default the PDF declares no standard.
  It is tagged for screen readers in both cases.

### Minor improvements and bug fixes

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  and
  [`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md)
  check their logo before they write. `logo_width` and `logo_height`
  must fit between the margins of the page (`lssdoc_bad_logo_size`), and
  the logo must be a PNG or a JPEG by its content, whatever its
  extension (`lssdoc_bad_logo_format`).

- The document of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  changes in a few places. Texts that were black whatever `colors` said
  now take the text color, which `colors = list(text = )` sets. In the
  consent section, the box and the notice are one table under one row of
  language names, where two tables touched. The title of a description,
  of a welcome text or of an end text stays on the page of its table.
  With `show_groups = FALSE`, the description of a group starts after a
  space: its table touched the table before it, and Word joined the two.
  A text no longer shows an empty line at the end of its cell when its
  HTML goes on with white space after the last paragraph. The blank line
  between two paragraphs of a text is as tall as the text around it,
  where it was as tall as a line of 10 pt whatever the size of the text.
  The text of a cell has half a point more room, so a line may hold one
  more word. Word asks to update the fields only when the table of
  contents shows page numbers (`toc_page_numbers = TRUE`), where it
  asked each time the file was opened.

- In the cards layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  the table that opens a group reads like a card. A first column holds
  the labels “Group” and “Description”, and in a document in several
  languages the table opens with the row of language names, as the cards
  do (`show_language_header`). Its columns line up with those of the
  cards below it. The description is in roman, as in the table layout.
  The names and the description stood in a table without labels, whose
  columns shared the whole width, and the description was in italic.

- The table layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  never runs into the right margin. The Filter and Variable columns give
  back the width they took when a language column gets narrow. When a
  language column would be narrower than a quarter of an inch, the call
  stops with an error of class `lssdoc_page_too_narrow`: pass a wider
  page or fewer languages.

- In the table layout, a line above the table says how a language column
  reads: the question, the subquestion in italic, the help between
  quotation marks. The row of the description of a group has the label
  “Description” in the Field column, which was empty.

- A Swiss German tag in `proofing_lang` (`"de-CH"`, `"de-LI"`) now sets
  the Swiss spelling of what lssdoc writes in German. In the table
  layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  the help of a column with that tag stands between `« »`, where it
  stood between `„ “`. The German labels of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  and
  [`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md)
  have `« »` for `„ “` and `ss` for `ß`, as in `Begrüssungstext`. The
  labels of the Word form do not change.

- In the document of
  [`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md),
  the tables of findings fit between the margins. They were 7.9 in wide
  on a text of 6.3 in and ran into both margins, and the heading of the
  language column was cut before its last letter. The headings no longer
  carry the numbers of Word’s heading styles (“1.”, “1.1.”) and look
  like the section headings of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).
  The page numbers at the foot of the page follow `font` and `colors`:
  they stayed in Calibri and in the default gray.

- In the table of contents of
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md),
  the dots that lead to a page number take the font, the size and the
  color of the number. They were in 12 pt black Cambria.

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  writes the same file on every system. Its lines end with a line feed
  alone, as in a file exported by LimeSurvey. On Windows they ended with
  a carriage return and a line feed. A line break inside a text is
  written as a line feed too, whether the text was typed with `\n` or
  with `\r\n`: a carriage return used to reach LimeSurvey as a character
  of the text.

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  no longer reads the start of an unfinished display condition as the
  whole condition. `Q1 == "A" or (Q1 == "B"`, whose parenthesis stays
  open, was read as `Q1 == "A"`. Such a condition is now reported with
  the conditions the specification cannot express.

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  stops with an error of class `lssdoc_bad_spec` when an option, a row
  or a column of the specification is no longer a list because the
  specification was changed after
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md).
  The call stopped on an R error that named neither the question nor the
  field.

- An error names the function that was called, such as
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).
  An error about an argument of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  named no function, and other errors named an internal function of
  lssdoc, such as `lss_validate_font()`.

- The demo survey `demo_survey.lss` now describes one of its groups,
  “Resources, constraints and daily life”, in its four languages. No
  group had a description, so the documents of the demo did not show the
  row of a description.

## lssdoc 0.4.0

CRAN release: 2026-12-16

### Breaking changes

- [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  is renamed
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  ([\#9](https://github.com/amaltawfik/lssdoc/issues/9)). A call only
  needs the new name. The cover of the document now says “Questionnaire
  documentation”. The name
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  goes to the new document described below. A call written for an
  earlier version that passes `languages`, `template` or another of the
  former arguments stops with an error that names
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now numbers the questions, not the cards
  ([\#10](https://github.com/amaltawfik/lssdoc/issues/10)). A question
  has one number, whatever the number of cards or rows it takes. The
  rows of an array are numbered `28.1`, `28.2` and so on, as are the
  options of a multiple choice and the positions of a ranking in the
  table layout. An “Other” or comment field carries the number of its
  question. A text display, an equation and a question hidden from
  respondents get no number: their `No` cell shows an en dash, and the
  cover counts them apart. The last number is the number of questions
  asked, which is the count the cover prints under “Questions”. A
  document rendered with an earlier version carries other numbers.

- The names of the response columns now follow LimeSurvey 7.14.0. Four
  of them change with `variable_names = "brackets"`, the default. The
  “Other” field of a list is `Q[other]`, where it was `Q[_Cother]`. The
  comment of a list with comment is `Q[comment]`, where it was
  `Q[_Ccomment]`. A subquestion code made of digits keeps its leading
  zeros: `Q[001]`, where it was `Q[1]`. The rank columns of a ranking
  are named by rank, `devicerank[1]`, `devicerank[2]` and so on, where
  they were named by answer id (`devicerank[59842]`). Three change with
  `variable_names = "underscore"`. The comment of a list with comment is
  `Q_comment`, the name the Expression Manager gives it, where it was
  `Q__Ccomment`. The other two are `Q_001` and `devicerank_1`. A ranking
  has as many rank columns as items, or fewer when `max_subquestions`
  sets a lower number.

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  now writes the structure of LimeSurvey 7.15.0, the same as that of
  7.14.0 (DBVersion 724), where it wrote that of the first beta of 7.0.0
  (DBVersion 700). The items of a ranking are written as subquestions,
  where LimeSurvey has stored them since 7.0.0. LimeSurvey 6 looks for
  them among the answer options, so a file that holds a ranking is no
  longer for that version. The code of an item of a ranking can have 20
  characters, where it was limited to 5. The `surveys` section loses two
  fields LimeSurvey 7.14.0 does not have, `nokeyboard` and
  `othersettings`, which `settings` now refuses. It gains five:
  `showregisterpolicy`, `showtokenpolicy`, `preselectnoanswer`,
  `savequotaexit` and `code`, the internal title of the survey, which
  `settings` can set. These changes follow the source code of 7.14.0. A
  survey with one question of each kind, written in this form, imports
  into 7.14.0 without a warning, and its re-export gives back every
  question, answer option, text, attribute and quota as written. The
  same holds on LimeSurvey 7.15.0, whose re-export matches the one from
  7.14.0.

- The argument `show_technical_attrs` of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  is deprecated. It never had an effect. A call that passes it now gets
  a warning of class `lssdoc_deprecated`, and the document is the same.

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now reports the default values of the questions, which a specification
  cannot carry. A survey that holds a default value LimeSurvey applies
  is refused with `strict = TRUE`, in one row that names the questions.
  With `strict = FALSE` the default values are dropped and listed in the
  warning. Such a survey converted without a word.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  now refuses a field that the kind of a question does not use: rows
  given to a single choice, a multiple choice, a ranking or a battery,
  options given to an array, columns given to a kind that takes none.
  Such a field was accepted and dropped without a word, so
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  wrote a question other than the one described. The error names the
  field and has the class `lssdoc_bad_spec`.

### New features

- [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now renders the questionnaire as it reads, in one language
  ([\#9](https://github.com/amaltawfik/lssdoc/issues/9)). Each question
  has its number and its text, then its subquestions and its answer
  options, one per line. The codes of LimeSurvey and the conditions
  written with them are printed in small gray type, and
  `show_codes = FALSE` removes both. The numbers are those of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md).
  The document declares its language to Word (`proofing_lang`), so the
  spelling checker and the hyphenation follow the questionnaire. The
  quotas of the survey come at the end (`show_quotas`).

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md),
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  and the Word form gain three kinds of question
  ([\#4](https://github.com/amaltawfik/lssdoc/issues/4),
  [\#5](https://github.com/amaltawfik/lssdoc/issues/5)): `arraytext` and
  `arraynumeric`, the arrays where the respondent types a text or a
  number in each cell (LimeSurvey types `;` and `:`), and `equation`, a
  value LimeSurvey computes from an expression (type `*`). The two
  arrays take `rows` and `columns`, and
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  writes both as subquestions, the columns on a second scale. The
  expression of an equation is its `text`, in braces, or its `equation`
  attribute. An equation takes no answer:
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  refuses `mandatory` on it, the form has no Mandatory row for it and it
  is not counted among the questions. In the form, the quotes Word curls
  in an expression are read back straight.
  [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now converts the three types from a file, which it reported as not
  convertible. These kinds follow the source code of LimeSurvey 7.14.0.
  Imported into that version, in one language and in two, they display
  as intended.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the rules that restrict an answer and the time limit of a
  question. The default of `show_attrs` named `"validation"`, which is
  not the name of an attribute of LimeSurvey, so it printed nothing.
  `"validation"` now stands for the rules LimeSurvey checks: the
  validation equations, the regular expression, the bounds of a number,
  of a sum, of the number of answers, of a date and of the files of an
  upload, and the maximum length. A question has one “Validation” row
  for them, with a line per rule (`Minimum value: 18`). An expression is
  printed as written. The message of a validation equation has its own
  row, with its text in each language. It is printed only when the
  equation is set, because LimeSurvey does not show it otherwise.
  `"time_limit"`, new in the default, prints the time limit of a
  question, what happens when time is up and the messages the respondent
  reads. Both layouts print these rows.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  and
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now print the array filters of a question
  ([\#13](https://github.com/amaltawfik/lssdoc/issues/13)). An array
  filter (the attributes `array_filter` and `array_filter_exclude`)
  shows a row or an option only when the one with the same code was
  chosen in another question, or hides it in that case. Neither document
  said so. In
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  the Filter cell has a line for each attribute, in both layouts:
  `Array filter: shown if chosen in Q1`, or `hidden if chosen in Q1`.
  With several source questions the codes are joined by `AND` when the
  row must be chosen in every one of them, and by `OR` when one is
  enough to hide it.
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  prints a line above the rows or the options (“Shown only if chosen in
  Q1”) when `show_codes` is `TRUE`, since the line names a question by
  its code. The line is printed for the question types LimeSurvey
  filters: the arrays except the array by column, the multiple choice,
  multiple numerical and multiple short text questions, the ranking and
  the radio list.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the order of presentation for every question type. It
  printed the random or alphabetical order of the answer options of a
  list, of the options of a multiple choice and of the items of a
  ranking. The random order of the subquestions of an array, of a
  multiple numerical and of a multiple short text question
  (`random_order`) is now printed too: “Subquestions shown in random
  order”. The codes kept at their original position (`keep_codes_order`)
  follow the sentence on the order. A question that shares its
  randomization group (`random_group`) with another question has an
  “Order” row that names the group, and a group of questions that shares
  one with another group has a line under its heading. A name held by
  one question or by one group alone moves nothing and is not printed.
  Both layouts print these sentences.

  The alphabetical order whose direction is drawn at random
  (`random_alphabetical`) was printed as a random order and now has its
  own sentence. A list in a file of an earlier version of LimeSurvey,
  which holds `random_order` and `alphasort` where LimeSurvey 7.14.0
  holds `answer_order`, printed no order. It now prints the one these
  attributes give. On a multiple choice and a ranking, `random_order`
  set to 1 now gives a random order whatever `subquestion_order` says.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the default values of the questions, in a “Default value”
  row of both layouts. The value is printed as the file stores it, on
  the question, on the “Other” field of a list or on the subquestion it
  fills. A multiple choice has one row that names the options checked by
  default. A default stored where LimeSurvey 7.14.0 applies none prints
  nothing.
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  reads the default values into a new element of the `lss` object,
  `defaultvalues`.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the assessments of a survey that has at least one rule, in
  a section of their own after the quotas. A note under the heading says
  whether assessments are on in the survey. A first table gives the
  rules: the name, the scope (the whole survey or a group), the range of
  the total and the message in each language. A second table gives the
  score of each answer option, for the questions that have scores. An
  option of a multiple choice counts 1 unless the survey gives it
  another score. `show_assessments = FALSE` leaves the section out.
  [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  reads the rules into a new element of the `lss` object, `assessments`.

### Minor improvements and bug fixes

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  gains `show_group_description`. `FALSE` leaves out the description of
  a group, the text LimeSurvey shows respondents under the group title.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  gains `show_language_header`. By default the cards of a document in
  one language, its text blocks and its consent block no longer open
  with a row that names that language: the row repeated the same name on
  every card ([\#7](https://github.com/amaltawfik/lssdoc/issues/7)).
  `TRUE` and `FALSE` force the row. The cover, in the documentation and
  in the audit report, names each language with its code,
  `Français (fr)`, where it gave the codes alone.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  and
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  gain `toc_page_numbers`. `TRUE` ends each entry of the table of
  contents with its page number, after a dot leader. LibreOffice
  computes the numbers, so a PDF has them. In a `.docx`, Word fills them
  in when it updates the fields, which it offers to do on opening the
  document. The default, `FALSE`, leaves the table of contents as it
  was.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now declares the languages of the document to Word. Word took every
  document for English and flagged every word of a French or German one
  ([\#11](https://github.com/amaltawfik/lssdoc/issues/11)). The first
  language goes to the whole document, each other language to its
  column, and the labels of the document to the language of
  `chrome_lang`. The new argument `proofing_lang` sets a regional
  variant, as in `proofing_lang = c(fr = "fr-CH")`. Word no longer
  checks the codes and the expressions.

- [`render_audit()`](https://amaltawfik.github.io/lssdoc/reference/render_audit.md),
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  and
  [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md)
  now declare their languages to Word as well, with the same argument
  `proofing_lang`. Word checked a French audit report or Word form as
  English. In the form, each value takes the language of its row, the
  labels and the hints the language of `lang`, and Word no longer checks
  the codes and the filters.

- In a blank Word form
  ([`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md),
  or
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  with `hints = TRUE`), the title row of a question block now has a
  hint, as the other keys have: what a question code may hold. The form
  reads as before.

- The Word form now keeps the settings of a question. A new row,
  “Settings”, holds every LimeSurvey setting of the question that no
  other row of the form holds, one per line: `hidden = 1`, or
  `prefix[fr] = CHF` for a setting written in each language. A survey
  written to a form with
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  and read back with
  [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  lost these settings without a word: hidden questions, validation
  rules, array filters, random order and the others.
  [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  and
  [`check_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/check_form_docx.md)
  report a line of the row they cannot read, with its number.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the conditions set on a group and on a subquestion (the row
  of an array, the option of a multiple choice, the item of a ranking).
  It printed the condition of the question only, so a question whose
  group alone carried a condition showed `All`. When a group or a
  subquestion has a condition, the Filter cell gives each one on its own
  line after the name of its level (`Group: Q1 = 1`), and the condition
  of a group follows its heading.

- A condition typed by hand, without the `.NAOK` suffix, is now
  simplified like one written by LimeSurvey’s condition editor:
  `workstatus == "1"` reads `workstatus = 1`, where it kept its quotes.
  The operators `and` and `or` are read like `&&` and `||`.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the formula of a computed question by default: `"equation"`
  joins the default of `show_attrs`. In the cards layout the formula is
  printed once, across the language columns.
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  prints it after the code of the question.

- `"other_replace_text"` is no longer in the default of `show_attrs`,
  where it had no effect: the label of an “Other” option is always
  printed with that option.

- The rows of `show_attrs` are now labelled in the language of the
  document: a French document reads “Suffixe”, where it read “Suffix”.
  An attribute lssdoc has no label for is printed under its name as
  stored (`cssclass`), where the name was capitalized (`Cssclass`).

- A soft mandatory question now reads “Soft” in the Mandatory cell of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  where it read “No”. LimeSurvey asks for an answer to such a question
  and lets the respondent go on without one. When a survey has one, a
  note under the heading “Questionnaire” gives the meaning of the word.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now says when the optional single-choice questions of a survey show a
  “No answer” option (survey setting `shownoanswer` at `Y`), in a note
  under the heading “Questionnaire”.

- A question hidden from respondents (LimeSurvey attribute `hidden`
  at 1) now says so on its card or row. It used to be rendered like any
  other question.

- A question whose answers LimeSurvey stores encrypted (`encrypted` at
  `"Y"`) now says so on its card or row in
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  ([\#23](https://github.com/amaltawfik/lssdoc/issues/23)).

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now reads the exclusive options of a question (`exclude_all_others`)
  with the separator LimeSurvey uses, a semicolon. With two exclusive
  options, it read their codes as one. The note of a multiple choice now
  names the options, and the table layout prints the note of an
  exclusive subquestion of an array, a multiple numeric or a multiple
  text question, as the cards layout does.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now says what a cell of an array of numbers takes. It printed “Numeric
  input”, `[num]` and the type “Single choice” for every such question.
  A cell with a list of numbers reads “Number from 0 to 10” on a card,
  with the step when it is not 1, and the table gives the range (`0-10`)
  or the values (`0, 5, …, 20`). The values are those LimeSurvey offers:
  with a range of 1 to 10 and a step of 4 the list holds 1, 5 and 9, and
  the document reads “from 1 to 9”. A cell with a checkbox reads
  “Checkbox: 1 = checked, blank = not checked” and `1/blank`, with the
  type “Multiple choice”. A cell with a text input keeps “Numeric input”
  and `[num]`, and takes the type “Number”. Its minimum and its maximum
  (`multiflexible_min`, `multiflexible_max`), which LimeSurvey checks on
  what the respondent types, are now printed with the validation rules.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now documents the comment variables of a multiple choice with
  comments. The table layout has one row per comment variable, under the
  row of its option, and the card gives the pattern of their names
  (`Q[*comment]`). The variable index lists them in both layouts.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now lists two columns LimeSurvey adds to the data on its own.
  `Q[otherchecked]` tells whether the “Other” box of a multiple choice
  is ticked. It is in the data of a survey activated in LimeSurvey
  7.10.0 or later, and a multiple choice with comments has no such
  column. `Q[filecount]` holds the number of files a respondent uploaded
  to a file upload question. Both layouts and the variable index show
  them.

- A ranking exported by LimeSurvey 7 is now rendered with its items.
  Since version 7.0.0 LimeSurvey stores the items of a ranking as
  subquestions. Earlier versions, and the first beta of 7.0.0, stored
  them as answer options, the only form lssdoc read. A file in the new
  form gave a ranking without positions or items, and
  [`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
  reported that it had no answer options. Both forms now give the same
  documents. The cover counts the items of a ranking under
  “Subquestions”, and
  [`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
  names them as subquestions: a ranking without items raises
  `missing_subquestions`, where it raised `missing_options`. The order
  of the items is read from `subquestion_order`, and from `answer_order`
  in a file of the earlier form.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  and
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now render the map question, where the respondent chooses a position
  on a map. Its type reads “Map”. Its value is a position stored as
  `latitude;longitude`: the cards say so in words and the table with the
  token `[lat;lng]`. With a Google map the value has six parts:
  latitude, longitude, city, state, country and postal code, the last
  four empty unless the question asks for them. The cards name the parts
  and the table shows them in its token, `[lat;lng;city;;country;]` when
  the question asks for the city and the country. The map is a question
  type of its own since LimeSurvey 7.12.0 (type `J`), and was printed as
  “Unknown type (J / map)”. In a file written before that version it is
  a short text with the map option, and was printed as a short text.
  Both forms are now read as a map question, as the import of LimeSurvey
  7.14.0 does.

- A gender question now lists Female before Male, the order LimeSurvey
  shows.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the labels LimeSurvey builds in (Yes, No, Uncertain,
  Increase, Same, Decrease, Female, Male) and the default prompt of an
  “Other” field in the language of each column. Every column had them in
  the language of the document (`chrome_lang`): in an English document,
  the French column read “Yes” and “Other:”. A column in a language
  lssdoc has no strings for keeps the language of the document.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now sets upright a word the author put in italic inside a text that
  the document prints in italic, the help of a question for example. In
  the cards layout such a word did not stand out.

- An ordered list in a text now prints the number of each item.
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  printed `1.` in front of every item.
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  printed a bullet in the texts where it keeps the lists: the
  description of the survey or of a group, the welcome text and the end
  text.

- The French labels of the documents and of the Word form now follow
  French typography: the apostrophe `’` and a no-break space inside
  guillemets and before `;` and `:` (`Constats d’audit`,
  `« Sans réponse »`). The Italian labels take the apostrophe `’` too.
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  turns a straight apostrophe between two letters of a French text into
  `’` (`l’avis`), as it already puts no-break spaces before `?`, `!`,
  `;` and `:`. The French example of
  [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md)
  is written with its accents. A Word form filled in with the earlier
  spellings still reads.

- In French,
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now keeps an amount or a percentage on one line. A no-break space goes
  between the groups of three digits of a number (`10 500`), before `%`
  and between an amount and the currency code `CHF`, `EUR` or `USD`
  before or after it. A no-break space typed in LimeSurvey came out as a
  plain space, so that `CHF` could end a line and `2'500` start the next
  one. `50%` stays as written.

- [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now prints a label that is its own code once, in the column of the
  codes. A scale whose ends alone are named (`Not at all`, `2`, `3`,
  `4`, `Completely`) read `2 2`, `3 3` and `4 4`. With
  `show_codes = FALSE`, the label is printed as before. The table of
  quotas of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  likewise reads `Q = 2` where it read `Q = 2 (2)`, and gives the label
  of an answer without its HTML.

- [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  now keeps a no-break space typed in a text or a label, such as the one
  Word puts before `?` and `:` in French. It read it as a plain space.
  In a key, a code, a filter or a reserved word, a no-break space still
  reads as a space.

- In the table layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  a help text now stands between the quotation marks of its own
  language: `« »` with no-break spaces in French, `„ “` in German, `« »`
  in Spanish and Italian, `“ ”` in any other language. Every language
  had `« »` with plain spaces.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the name of a group as written in LimeSurvey. It removed a
  number typed in front of the name (`1. Studies` read `Studies`), and
  the table layout added a running number of its own. In the cards
  layout, a document in several languages now gives the name of the
  group in each language under its heading. The entry of a group in the
  table of contents reads like its heading: a group without a name in
  the first language takes the name of the next one.

- The table of contents of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now gives the numbers of the questions of each group
  (`questions 1 to 10`). In the table layout its group entries lead to
  the group rows, where they led nowhere. With `show_groups = FALSE` it
  lists no group.

- The document rendered by
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now gives its section and group headings an outline level: Word lists
  them in its navigation pane and the PDF carries bookmarks
  ([\#8](https://github.com/amaltawfik/lssdoc/issues/8)). In the table
  layout the groups are table rows and stay out of the pane.

- The running header, the footer and the page counter of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  are now set in one size, `base_size - 2`, as in
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  ([\#12](https://github.com/amaltawfik/lssdoc/issues/12)). The counter
  was two points larger. The audit report and the Word form of
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  follow.

- The quotas table of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  joined two answers of the same question with `AND`. They are
  alternatives and now read `Q1 ∈ {1, 2}`.

- In the quotas table of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  the message of a quota now names its language only when the document
  has several.

- The data protection and consent block of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the message shown when the box is not ticked
  (`surveyls_policy_error`), in each language of the document.

- The data protection and consent block of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now shows the consent box wherever LimeSurvey draws it. A survey that
  asks for consent without a label of its own had no box in the
  document, and a language without a label had an empty cell. LimeSurvey
  shows a sentence of its own there, and the document says so with
  “LimeSurvey’s default text”. It does the same in a language without a
  message for a box that is not ticked, when another language has one.
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  shows the box and that mention in the same places.

- With `show_privacy_settings = TRUE`, the cover of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now says whether respondents may save their answers and resume later,
  in a row “Save and resume”. The row read a field LimeSurvey does not
  write, so it never printed. A setting the survey inherits (`I`) has no
  row, where the cover printed the letter: the file does not say what
  applies. With `show_admin_settings = TRUE`, the row “Active” is gone,
  since LimeSurvey leaves that field out of a `.lss` file.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  no longer adds a note on audit findings to the heading of a card. The
  note printed only in the cards layout with `show_item_heading = TRUE`,
  in English whatever the language of the document, and not on every
  card concerned. The audit section lists every finding in both layouts,
  as before.

- The table layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now prints the attributes named in `show_attrs`, such as a prefix or a
  suffix, as the cards layout does. Their rows come under the row of the
  question or of the subquestion. The table printed the formula of a
  computed question only.

- The table layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  now keeps the formatting of the texts, as the cards layout does: bold,
  italic, underline, superscript and subscript, and the bullets of a
  list. It printed the question, the subquestion, the help, the answer
  labels and the attributes as plain text, and the prompt of an “Other”
  field with its HTML tags.

- In the table layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  the rows of an “Other” field and of the comment field of a list with
  comment now show `[text]` in the Value cell, which was empty. The
  comment field is labelled “Comment”. Its row no longer repeats the
  help of the question, and its Mandatory cell reads “No”, as on the
  card.

- In the table layout, a question text, a subquestion or a help missing
  in one language of the document now shows the empty marker in its
  place. The marker used to appear only when the whole cell was empty.

- In the table layout, the Field column is now wide enough for the
  longest word of its labels. A label such as “Commentaire” or
  “Begrüßungstext” broke inside the word. The extra width comes from the
  language columns.

- In the table layout, the Variable column is now wide enough for the
  longest variable name, and the Filter column for the longest word of
  its conditions. A name such as `eservices[HEALTHcomment]` and a long
  code in a condition broke inside the word. In the cards layout the
  Label column follows the same rule, with one width for every card of a
  document: with `base_size = 12`, a label such as “Commentaire” broke
  inside the word. The extra width comes from the language columns,
  which give up 15% of their width at most. Beyond that limit a word
  breaks, as before.

- In the table layout, the rows that read together are now marked to
  stay on the same page. The rows of a group (its name, its condition,
  its randomization group and its description) stay with the first row
  of its first question. The row of a question or of a subquestion stays
  with the first of the rows that describe it (an attribute, a value, an
  option), and the last of those rows no longer opens a page alone. In a
  multiple choice with comments, an option stays with its comment.

- In the cards layout of
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md),
  the variable bar of a card no longer ends a page while its table
  starts the next one. The bar was meant to stay with its table, but the
  option it used wrote nothing in the document. The heading of a group,
  its condition and the names of the group also stay with its first
  card.

- A short row of a table in
  [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  no longer breaks across two pages, in either layout. A row of more
  than about ten lines can still break, since Word cuts the text of an
  unbreakable row taller than a page. In the cards layout, the row that
  opens a section of a card (`Value`, `Options`) now stays with the row
  under it, as does the row of a scale in the table layout
  (`Value (scale 1)`).

- [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  no longer cuts a label that ends with its code when the code is a
  word: an option “Smart TV” with the code `TV` was printed “Smart”. A
  number a label repeats at its end is still dropped (“Very satisfied
  10” with the code `10`).

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  now reads a file of LimeSurvey 7.14.0 or 7.15.0 (both DBVersion 724)
  without a warning. It warned on any file above DBVersion 700. A file
  of a later release of LimeSurvey 7 (DBVersion 725 to 799) is read
  without a warning too, unless it holds a section that LimeSurvey
  7.15.0 does not export: the warning `lssdoc_newer_dbversion` then
  names that section, which lssdoc does not read. LimeSurvey raises its
  DBVersion every week or two, mostly without changing the export of a
  survey, and a warning on every newer file would have said nothing.
  From DBVersion 800 on, the warning comes as before. It names
  LimeSurvey 7.15.0, and the error on a file below DBVersion 400 names
  LimeSurvey 4.0, where it named 3.x.

- [`render_documentation()`](https://amaltawfik.github.io/lssdoc/reference/render_documentation.md)
  and
  [`render_questionnaire()`](https://amaltawfik.github.io/lssdoc/reference/render_questionnaire.md)
  now print the condition “No answer” as written by LimeSurvey 7.14.0.
  On a list, a gender, a yes/no or a five-point question, the condition
  designer of 7.14.0 turns it into `is_noanswer(Q1.NAOK, Q1.sgqa)`,
  where earlier releases wrote `is_empty(Q1.NAOK)`. Both documents
  printed the new form as an expression. They now print it as the
  earlier one: “Q1 is empty”.

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now converts a ranking exported by LimeSurvey 7, whose items are
  subquestions. It refused such a ranking. The order of the items is
  handed as `subquestion_order`, the attribute LimeSurvey 7.14.0 reads,
  whatever the attribute that held it in the file.

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now reads the conditions of LimeSurvey’s condition designer, such as
  `(((!is_empty(Q1.NAOK) && (Q1.NAOK == 1))))`, when they select the
  same respondents as a condition of the spec: `Q1 = 1`, or
  `Q1 in [1, 2]` for several values of one question
  ([\#2](https://github.com/amaltawfik/lssdoc/issues/2)). It refused
  them. A condition on two questions, an inequality or an empty value is
  still refused.

- The filters of a specification gain two forms
  ([\#3](https://github.com/amaltawfik/lssdoc/issues/3)). `Q != v` shows
  the question when `Q` was not answered or was answered with another
  code. `Q[o] = Y` and `Q[o] != Y` test the box of option `o` of a
  multiple choice, ticked or not, `o` written as in the variable names
  of the documents.
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  writes them in ExpressionScript, and
  [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  reads them back from that form and from the spellings of LimeSurvey’s
  condition designer. The Word form takes them in its Filter row, `≠`
  reading as `!=`.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  gains a field `encrypted` per question
  ([\#6](https://github.com/amaltawfik/lssdoc/issues/6)). `TRUE` makes
  LimeSurvey store the answers to the question encrypted.
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  writes it, and
  [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now reads it from a question stored encrypted, which it refused. The
  Word form shows it in an `Encrypted` row after `Mandatory`. A form
  written by an earlier version has no such row and reads as not
  encrypted. LimeSurvey applies the flag of a question to every column
  of its answers and never reads the flag of a subquestion, so a
  subquestion flag other than `"N"` is now noted, no longer refused.

- The Word form now carries the template version 2, for the `Encrypted`
  row and the values added since 0.3.0.
  [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  reads the versions 1 and 2. lssdoc 0.3.0 refuses a form of version 2.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  now refuses a `mandatory` that is not `TRUE` or `FALSE`, such as
  `"yes"` or `1`
  ([\#24](https://github.com/amaltawfik/lssdoc/issues/24)). It read such
  a value as `FALSE` without a word, which left the question optional.
  The flags `other` and `exclusive` of an option follow the same rule.

- [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  now converts a single choice whose “Other” option has the position
  `"default"`, the one LimeSurvey gives a single choice: it refused it
  ([\#1](https://github.com/amaltawfik/lssdoc/issues/1)). The spec
  leaves the position unset, and
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  writes none, so LimeSurvey applies its default again: before the “No
  answer” option. The Word form of
  [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  showed an unset position as “End” on every question, and
  [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  read it back as `"end"`, which moved “Other” after “No answer” on a
  single choice. On a single choice the form now names that position
  after the option LimeSurvey shows, `Before "No answer"` in English,
  and reads it back as unset, as it reads LimeSurvey’s own caption of
  the value.

- [`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
  no longer reports a forward reference by mistake when a subquestion
  has the code of an earlier question. The check now knows the names
  LimeSurvey gives its variables: the ranks of a ranking (`Q_1`), the
  two scales of a dual scale (`Q_SQ_0`, `Q_SQ_1`), the cells of an array
  of numbers or of texts (`Q_ROW_COL`), an “Other” field and a comment.
  A condition on one of them, asked later, was skipped and is now
  reported. The code of a subquestion alone and the code of an item of a
  ranking are no longer read as variables.

- [`audit_lss()`](https://amaltawfik.github.io/lssdoc/reference/audit_lss.md)
  now looks for forward references in the conditions of groups and of
  subquestions and in the array filters, besides the conditions of
  questions ([\#14](https://github.com/amaltawfik/lssdoc/issues/14)). It
  reports a group whose condition names a variable of the group or of a
  later one, a subquestion whose condition names a later question, and
  an array filter whose source is asked at or after its question. The
  names of a condition are read whatever its form: a condition typed by
  hand without the `.NAOK` suffix (`workstatus == 1`,
  `count(Q5, Q6) > 1`) was skipped and is now checked. The message no
  longer gives the positions of the two questions, which did not match
  the numbers of the documents.

- The demo survey `demo_survey.lss` now follows the structure of
  LimeSurvey 7.14.0 (DBVersion 724): the items of its ranking are
  subquestions. Imported into LimeSurvey 7.14.0 and exported again, it
  comes back with every row as shipped. `audit_demo.lss` carries the
  same DBVersion. The demo gains a multiple choice with comments,
  `eservices`, and a help on two questions, one with words in bold, the
  other in italic. It has 45 questions, where it had 44.

  Questions of the demo also gain the settings the documentation now
  prints, so that a render of it shows them. A group and two
  subquestions have a condition, besides the question that had one.
  `screentime` asks about a device only if the respondent ranked it in
  `devicerank` (an array filter). `langhome` keeps its code 5 last when
  its answers are sorted and pre-selects the language in which the
  survey is taken, except Spanish, which its list does not offer.
  `healthself` and `lifesatisfaction5pt` share a randomization group.

## lssdoc 0.3.0

CRAN release: 2026-09-16

### New features

- Write a questionnaire in Word and turn it into a LimeSurvey file, with
  a new experimental set of functions:
  [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md)
  writes a blank form to fill in,
  [`read_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/read_form_docx.md)
  reads a filled one back, and
  [`check_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/check_form_docx.md)
  reports everything wrong with it in one pass. Blank forms can also be
  downloaded from the package website, for authors who do not use R.

- [`write_form_docx()`](https://amaltawfik.github.io/lssdoc/reference/write_form_docx.md)
  renders a specification as that same form, and
  [`as_lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/as_lss_spec.md)
  turns an existing survey into a specification, so a questionnaire can
  leave LimeSurvey, be edited in Word and come back.

- [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  now writes every declared language, not only the first.

- [`lss_template_docx()`](https://amaltawfik.github.io/lssdoc/reference/lss_template_docx.md)
  can write a blank form for a multilingual questionnaire, independently
  of the language of the form’s own labels.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  gains an optional group `description` and quota `limit`.

### Minor improvements and bug fixes

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  is about ten times faster on a large survey.

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  now fails with a clear error on a malformed, truncated or non-UTF-8
  file, instead of terminating the R session on some platforms.

## lssdoc 0.2.0

CRAN release: 2026-09-13

### New features

- New experimental authoring layer.
  [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  describes a questionnaire in R – groups, 21 question kinds, answer
  options (including “other” and exclusive choices), display conditions
  and quotas – and validates it against what LimeSurvey accepts.
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  then writes it as a LimeSurvey 6 `.lss` file ready to import. Both
  functions are experimental and their interface may change.

- [`lss_spec()`](https://amaltawfik.github.io/lssdoc/reference/lss_spec.md)
  accepts texts in several languages (`languages = c("fr", "en")`, each
  text given as a named vector), but
  [`write_lss()`](https://amaltawfik.github.io/lssdoc/reference/write_lss.md)
  emits the primary language only for now. Multilingual output is
  planned for 0.3.0.

### Minor improvements and bug fixes

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  now warns (class `lssdoc_newer_dbversion`) when a file comes from a
  newer LimeSurvey than the package targets, instead of reading it
  silently.

- In the table layout, the “Type” column no longer wraps one-word labels
  such as “Computed” onto a second line.

## lssdoc 0.1.1

CRAN release: 2026-06-18

- [`read_lss()`](https://amaltawfik.github.io/lssdoc/reference/read_lss.md)
  now returns a clear error on a non-XML or empty file, instead of, on
  some systems, crashing the R session.

## lssdoc 0.1.0

CRAN release: 2026-06-15

- Initial CRAN release.
