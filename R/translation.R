#' Translate a survey outside LimeSurvey with a translation file
#'
#' `r lifecycle::badge("experimental")`
#'
#' \strong{Experimental.} Have a survey translated by someone who has no
#' LimeSurvey account. `write_translation_file()` writes the file to send to
#' the translator: one line per text of the survey, with the text in the
#' language `from` and a cell for its translation in the language `to`. The
#' cell holds the translation the survey already has, if any.
#' `check_translation_file()` reads the file once it is filled in, compares
#' it with the survey and lists every problem in one pass, without writing
#' anything.
#' `apply_translation_file()` writes a new `.lss` file that holds the
#' language `to`, ready to import into LimeSurvey. The three functions take
#' one language or several. When the survey changes, `previous` carries the
#' work of a filled file over to the new file.
#'
#' @section The translation file:
#' The extension of `output` chooses the format:
#'
#' * `.xlsx`, for a translator who works in Excel or LibreOffice. It needs
#'   the \pkg{openxlsx2} package. The translator writes in the column
#'   "Translation" and may leave remarks in the column "Comment". The other
#'   cells are locked. A cell still to translate is yellow, and a cell the
#'   translator fills in or changes turns green. A cell to check, in a file
#'   written from a previous one, is orange. The columns "Type" and
#'   "Code" say what each text is, such as the answer option `2` of the
#'   question `Q01`. A line starts each question and a gray band each group.
#'   The headers, the types and the instructions of the sheet "Read me" are
#'   in the language `chrome_lang`.
#' * `.xlf` or `.xliff`, the XLIFF 1.2 format that translation tools read.
#'
#' The file lists the texts a respondent may read: the texts of the survey
#' (title, description, welcome and end texts, privacy policy), the groups,
#' the questions with their help, subquestions, answers and translatable
#' attributes, the messages of the quotas and of the assessment rules, and
#' the e-mail templates. It leaves out what is not a text to translate, such
#' as the URLs, the date and number formats and the default answers: a new
#' language receives those of the language `from`.
#'
#' Each text has a key built from the codes of the survey, such as
#' `question:Q01:text` or `answer:Q03:0:A2`, never from the ids of the
#' database. LimeSurvey renumbers the ids on every import and keeps the
#' codes, so a file written from one copy of a survey applies to another
#' copy. Groups have no code: their key is their rank in the survey. The
#' Excel file keeps the keys in a hidden column.
#'
#' A text of LimeSurvey is HTML. In the Excel file, a line break (`<br />`)
#' is a line break in the cell and a blank line separates the paragraphs
#' (`<p>`): the translator types plain text and the tags are put back when
#' the file is read. A text whose paragraphs or line breaks cannot be put
#' back exactly keeps its tags in the file. The other tags, such as
#' `<strong>`, stay in every text. In the XLIFF file each tag is an inline
#' code, which a translation tool shows as a protected tag.
#'
#' Where the survey already has a translation in the language `to`, the
#' translation cell shows it, to correct or to leave as it is. A text of
#' the survey that only repeats the source text is not a translation:
#' LimeSurvey fills a language it has just added with the texts of the base
#' language, and a survey has no place to record that a text reads the same
#' in both languages. The file shows such a text as not translated, with an
#' empty cell or an empty target in an XLIFF file, so that a translation
#' tool counts it as work to do. A text that holds no word, such as a
#' number, comes filled in with the source text for a new language.
#'
#' @section Several languages:
#' `to` may name several languages. `write_translation_file()` then writes:
#'
#' * one file per language, when `output` gives one path per language, in
#'   the order of `to`. Each translator receives a file of their own.
#' * one Excel file with one sheet per language, when `output` is a single
#'   `.xlsx` path. An XLIFF file holds one language.
#'
#' `check_translation_file()` and `apply_translation_file()` take the files
#' that came back in one call, Excel and XLIFF together, and
#' `apply_translation_file()` writes one `.lss` file with every language.
#' The files are applied in the order given. A file changes the texts it
#' translates and no other, so a language may come in several files, or in
#' a file filled in part. Where two files translate the same text of a
#' language differently, the last one is kept and a warning says so. In an
#' Excel file of several languages, a sheet that was renamed is still read,
#' and a sheet that was taken out gives a warning: the file does not
#' translate that language.
#'
#' @section A new version of the survey:
#' When the survey changes after a file was filled in, give the filled file
#' as `previous` to `write_translation_file()`. The new file then starts
#' from it, and not from the survey alone. This keeps a translation that
#' lives only in the file, as when the survey is generated by a script and
#' its `.lss` file is written again at each change. For each text of the
#' survey:
#'
#' * A text whose source text is unchanged keeps its translation and its
#'   comment, a translation that reads as the source text included.
#' * A text whose source text has changed keeps its earlier translation as
#'   a starting point, marked to check: orange in an Excel file, with the
#'   state `needs-review-translation` in an XLIFF file.
#'   `check_translation_file()` and `apply_translation_file()` warn that the
#'   source text has changed until the translator changes the translation,
#'   writes OK in its comment in an Excel file, or marks it as translated in
#'   a translation tool.
#' * A new text comes empty, and a text the survey no longer has is left
#'   out.
#'
#' The translations of the previous files are taken as
#' `apply_translation_file()` would apply them to `input`. Where the survey
#' has a translation of its own, a cell the translator did not touch gives
#' way to it. `previous` takes the same files as `translation`: Excel and
#' XLIFF, several files, or a file of several languages. `to` may then be
#' left out, for the languages of the previous files. A language of `to`
#' that no previous file translates starts from the survey alone. `output`
#' must be another file than the previous ones.
#'
#' @section The new `.lss` file:
#' `to` may be a language the survey does not have yet, or one it already
#' has, to complete or to correct:
#'
#' * A new language is added to the survey, complete. A text without
#'   translation holds the text of the language `from`, as in LimeSurvey when
#'   a language is added.
#' * In a language the survey already has, a text changes when its cell
#'   holds a translation the survey does not have. An empty cell changes
#'   nothing. A cell the translator did not touch never replaces a
#'   translation of the survey: a text corrected in LimeSurvey after the
#'   file was written is kept. For this the file records the text each cell
#'   started with.
#'
#' Some texts read the same in both languages, such as a unit or a brand
#' name. The translator says so by writing the text in the translation
#' cell: a cell that repeats the source text, white space apart, is a
#' translation, listed as a note. In an XLIFF file the state of the target
#' decides, because a translation tool often copies the source text into
#' the targets it leaves untranslated. Such a target is a translation when
#' its state is `translated`, `final`, `signed-off` or one of the three
#' `needs-review` states, or when its unit is approved. With another state,
#' or none, it is read as an empty target.
#'
#' The original file is never modified: `output` must be another file. In
#' the new file only the translated texts differ. The rest is written back
#' as it was, byte for byte for a file exported by LimeSurvey, and the survey
#' id stays the same.
#'
#' LimeSurvey imports a `.lss` file as a new survey. It gives it the survey
#' id of the file when that id is free, and another one otherwise. To keep
#' the link of a survey that has no response yet: export the survey, delete
#' it in LimeSurvey, then import the translated file. Deleting a survey
#' deletes its responses and its participants.
#'
#' @section Checks:
#' `check_translation_file()` and `apply_translation_file()` report three
#' kinds of problems:
#'
#' * Errors are lines of the file that are ignored: a key the survey does
#'   not have, or a key that appears twice.
#' * Warnings are translations that are applied and deserve a look: the
#'   source text has changed since the file was written, or since a
#'   translation carried over from a previous file was made, the survey has
#'   received another translation in the meantime, another file of the call
#'   translates the same text differently, the expressions in braces (such
#'   as `{TOKEN:FIRSTNAME}`) or the HTML tags are not those of the source
#'   text, or the code of a new language is not one LimeSurvey knows. A
#'   sheet taken out of an Excel file of several languages gives a warning
#'   too. A file that has lost the record of its starting texts, as a
#'   translation tool may leave it, cannot tell a text the translator
#'   changed from an older one: each translation of the survey it replaces
#'   gives a warning.
#' * Notes: a text stays without translation, a translation is the same as
#'   the source text or was deleted in the file, a text of the survey is not
#'   in the file, or the file was written from a survey with another id.
#'
#' `apply_translation_file()` writes the new file in every case and warns
#' when there are errors or warnings.
#'
#' @param input Path to a `.lss` file, or an `lss` object from [read_lss()].
#'   The file the object was read from is then read again.
#' @param output For `write_translation_file()`, the path of the translation
#'   file to write, ending in `.xlsx`, `.xlf` or `.xliff`: one path, or one
#'   path per language of `to`. For `apply_translation_file()`, the path of
#'   the new `.lss` file.
#' @param to Language code of the translation, as LimeSurvey writes it:
#'   `"de"`, `"de-informal"`, `"pt-BR"`. `write_translation_file()` takes
#'   several codes, and with `previous`, `NULL` (default) gives the
#'   languages of the previous files. A code LimeSurvey does not know gives a
#'   warning.
#'   `check_translation_file()` and `apply_translation_file()` read the code
#'   from the file by default (`NULL`). Give it when a translation tool has
#'   rewritten the code in the file, for instance `"it"` as `"it-IT"`: one
#'   code per file of `translation`, `NA` for a file whose code is right. An
#'   XLIFF file also keeps the two codes in attributes of its own, which are
#'   read first.
#' @param from Language code of the source texts. For
#'   `write_translation_file()`, `NULL` (default) is the source language of
#'   the previous files, or else the base language of the survey. The two
#'   other functions read the code from the file by default, as for `to`.
#' @param chrome_lang Language of the labels the file adds, such as the
#'   headers, the types and the instructions of the Excel file: one of
#'   `"en"`, `"fr"`, `"de"`, `"es"`, `"it"`. `NULL` (default) follows the
#'   language of `from` when it is one of them and falls back to `"en"`.
#' @param translation Path of a filled-in translation file, or the paths of
#'   several.
#' @param previous For `write_translation_file()`, the path of a filled-in
#'   translation file written for an earlier version of the survey, or the
#'   paths of several. See the section "A new version of the survey".
#'
#' @return `write_translation_file()` returns `output`, invisibly.
#'
#'   `check_translation_file()` returns an object of class
#'   `lss_translation_check`, a list with:
#'   * `translation` and `input`, the paths of the files;
#'   * `from` and `to`, the languages, one per file and language;
#'   * `problems`, a data frame with the columns `severity` (`"error"`,
#'     `"warning"` or `"note"`), `problem`, `key`, `message`, `file` and
#'     `to`, also given by `as.data.frame()`;
#'   * `counts`, a data frame with one row per file and language: the
#'     `file`, the languages `from` and `to`, the number of texts of the
#'     survey (`texts`), of texts the file translates (`translated`), of
#'     those whose translation is the same as the source text
#'     (`same_as_source`), of texts that stay without translation
#'     (`untranslated`) and of lines of the file that are ignored
#'     (`ignored`);
#'   * `n_errors`, `n_warnings` and `n_notes`.
#'
#'   `apply_translation_file()` returns the same object, invisibly.
#'
#' @examples
#' demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
#'
#' # The file to send to the translator, here from English to Italian
#' xlf <- tempfile(fileext = ".xlf")
#' write_translation_file(demo, xlf, to = "it", from = "en")
#'
#' # Once the file is back: nothing is translated yet in this example
#' check <- check_translation_file(xlf, demo)
#' check$counts
#'
#' # The new survey file, with Italian added
#' out <- tempfile(fileext = ".lss")
#' apply_translation_file(demo, xlf, out)
#' read_lss(out)$languages
#'
#' \donttest{
#' # Several languages: one file per language, all applied in one call
#' files <- file.path(tempdir(), c("demo_it.xlf", "demo_pt.xlf"))
#' write_translation_file(demo, files, to = c("it", "pt"), from = "en")
#' out_all <- tempfile(fileext = ".lss")
#' apply_translation_file(demo, files, out_all)
#' read_lss(out_all)$languages
#' }
#' @seealso [read_lss()] and [audit_lss()], which reports the texts a
#'   language lacks.
#' @name translation_file
NULL

#' @rdname translation_file
#' @export
write_translation_file <- function(
  input,
  output,
  to = NULL,
  from = NULL,
  chrome_lang = NULL,
  previous = NULL
) {
  src <- tr_input_path(input)
  prev <- tr_read_previous(previous)
  if (is.null(to)) {
    if (!length(prev)) {
      lssdoc_abort(
        c(
          "{.arg to} must give the language of the translation.",
          "i" = "It may be left out when {.arg previous} gives the files to start from."
        ),
        class = "lssdoc_bad_language"
      )
    }
    to <- unique(vapply(prev, function(u) u$meta$to, character(1)))
  }
  tr_check_languages_arg(to, "to")
  formats <- tr_check_outputs(output, to)
  tr_check_not_previous(output, previous)
  # the previous files of the languages asked for, which give the source
  # language unless the caller does
  prev <- Filter(function(u) u$meta$to %in% to, prev)
  if (is.null(from) && length(prev)) {
    from <- prev[[1]]$meta$from
  }
  doc <- tr_read_doc(src)
  info <- tr_doc_info(doc)
  from <- from %||% info$base
  tr_check_language_arg(from, "from")
  for (lang in to) {
    tr_check_pair(from, lang, info)
  }
  chrome <- lss_chrome_strings(
    lss_resolve_chrome_lang(chrome_lang, lss_builtin_lang(from))
  )
  if (any(formats == "xlsx")) {
    tr_need_openxlsx2()
  }
  # The translations of the previous files are applied to the survey held
  # in memory, as apply_translation_file() applies them: the new file starts
  # from what they give.
  for (u in prev) {
    tr_check_previous_from(u, from)
    tx <- tr_texts(doc, from, u$meta$to)
    res <- tr_check_table(tx$texts, u$table, u$meta, tr_doc_info(doc))
    tr_write_language(doc, tx, from, u$meta$to, res$values)
  }
  units <- lapply(to, function(lang) {
    tx <- tr_texts(doc, from, lang)
    t <- tx$texts
    # The translation cell starts with the translation the survey has. The
    # source text standing in the language `to` is no translation yet.
    table <- data.frame(
      type = t$type,
      label = tr_type_labels(t$type, chrome),
      code = t$code,
      block = t$block,
      source = t$source,
      translation = tr_shown(t$source, t$current),
      comment = rep("", nrow(t)),
      key = t$key,
      hash = tr_hash(t$source),
      basis = rep("", nrow(t)),
      stringsAsFactors = FALSE
    )
    # what the previous files keep and the survey cannot
    mine <- Filter(function(u) identical(u$meta$to, lang), prev)
    carried <- if (length(mine)) tr_carry(table, mine)
    list(
      table = carried$table %||% table,
      meta = tr_meta(doc, info, tx, from, lang),
      carried = carried$counts,
      n_previous = if (!is.null(previous)) length(mine)
    )
  })
  if (length(output) == length(to)) {
    # one file per language
    for (i in seq_along(to)) {
      table <- units[[i]]$table
      path <- output[i]
      lang <- to[i]
      tr_write_file(
        table,
        units[[i]]$meta,
        path,
        formats[i],
        original = basename(src),
        chrome = chrome
      )
      n <- nrow(table)
      n_todo <- sum(!nzchar(table$translation))
      cli::cli_alert_success(
        "Wrote {.path {path}} ({n} text{?s}, {n_todo} without translation, {.val {from}} to {.val {lang}})."
      )
      tr_carry_message(units[[i]]$carried, units[[i]]$n_previous)
    }
  } else {
    # one Excel file, one sheet per language
    tr_write_xlsx(units, chrome, output)
    n <- nrow(units[[1]]$table)
    cli::cli_alert_success(
      "Wrote {.path {output}} ({n} text{?s}, {.val {from}} to {.val {to}}, one sheet per language)."
    )
    for (i in seq_along(to)) {
      tr_carry_message(
        units[[i]]$carried,
        units[[i]]$n_previous,
        lang = to[i]
      )
    }
  }
  for (lang in to[!to %in% info$languages]) {
    tr_warn_language(lang)
  }
  invisible(output)
}

#' @rdname translation_file
#' @export
check_translation_file <- function(
  translation,
  input,
  to = NULL,
  from = NULL
) {
  tr_run(input, translation, to = to, from = from, write = FALSE)$check
}

#' @rdname translation_file
#' @export
apply_translation_file <- function(
  input,
  translation,
  output,
  to = NULL,
  from = NULL
) {
  src <- tr_input_path(input)
  tr_check_output(output, src)
  run <- tr_run(src, translation, to = to, from = from, validated = TRUE)
  tr_write_doc(run$doc, output)
  chk <- run$check
  cli::cli_alert_success("Wrote {.path {output}}.")
  labels <- tr_unit_labels(chk$counts)
  for (i in seq_len(nrow(chk$counts))) {
    cnt <- as.list(chk$counts[i, , drop = FALSE])
    cli::cli_text(
      labels[i],
      "{cnt[['translated']]} text{?s} translated",
      tr_same_count(cnt),
      ", {cnt[['untranslated']]} without translation, ",
      "{cnt[['ignored']]} line{?s} of the file ignored."
    )
  }
  if (chk$n_errors + chk$n_warnings > 0) {
    lssdoc_warn(
      c(
        "The translation file has {chk$n_errors} error{?s} and {chk$n_warnings} warning{?s}.",
        "i" = "Print the returned object, or run {.fn check_translation_file}, to see them."
      ),
      class = "lssdoc_translation_problems"
    )
  }
  invisible(chk)
}

#' The path of the `.lss` file behind `input`
#' @keywords internal
#' @noRd
tr_input_path <- function(input, arg = "input", call = rlang::caller_env()) {
  if (inherits(input, "lss")) {
    path <- input$file
    if (
      !is.character(path) ||
        length(path) != 1L ||
        is.na(path) ||
        !file.exists(path)
    ) {
      lssdoc_abort(
        c(
          "Cannot find the file the {.cls lss} object was read from.",
          "x" = "{.path {path}} no longer exists.",
          "i" = "Give the path of the {.file .lss} file instead."
        ),
        class = "lssdoc_file_not_found",
        call = call,
        .envir = environment()
      )
    }
    return(path)
  }
  if (is.character(input) && length(input) == 1L && !is.na(input)) {
    read_lss(input)
    return(input)
  }
  lssdoc_abort(
    c(
      "{.arg {arg}} must be a path to a {.file .lss} file or an {.cls lss} object from {.fn read_lss}.",
      "x" = "Got {.cls {class(input)[1]}}."
    ),
    class = "lssdoc_bad_input",
    call = call,
    .envir = environment()
  )
}

#' Is `x` written like a language code?
#' @keywords internal
#' @noRd
tr_is_language_code <- function(x) {
  is.character(x) &&
    length(x) == 1L &&
    !is.na(x) &&
    grepl("^[A-Za-z]{2,3}([-_][A-Za-z0-9]+)*$", x)
}

#' Refuse a language argument that is not a language code
#' @keywords internal
#' @noRd
tr_check_language_arg <- function(x, arg, call = rlang::caller_env()) {
  if (!tr_is_language_code(x)) {
    lssdoc_abort(
      "{.arg {arg}} must be a single language code, such as {.val de} or {.val pt-BR}.",
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  invisible(x)
}

#' Refuse target languages that are not language codes, or one named twice
#' @keywords internal
#' @noRd
tr_check_languages_arg <- function(x, arg, call = rlang::caller_env()) {
  ok <- is.character(x) &&
    length(x) > 0L &&
    all(vapply(x, tr_is_language_code, logical(1)))
  if (!ok) {
    lssdoc_abort(
      "{.arg {arg}} must be one language code or several, such as {.val de} or {.code c(\"de\", \"it\")}.",
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  twice <- unique(x[duplicated(tolower(x))])
  if (length(twice)) {
    lssdoc_abort(
      "{.arg {arg}} names {.val {twice}} more than once.",
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  invisible(x)
}

#' The language codes given for the translation files, one per file
#' @return A character vector as long as the files, `NA` where the code is
#'   the one of the file.
#' @keywords internal
#' @noRd
tr_language_overrides <- function(x, n, arg, call = rlang::caller_env()) {
  if (is.null(x)) {
    return(rep(NA_character_, n))
  }
  if (n == 1L) {
    tr_check_language_arg(x, arg, call = call)
    return(x)
  }
  ok <- (is.character(x) || all(is.na(x))) &&
    length(x) == n &&
    all(is.na(x) | vapply(x, tr_is_language_code, logical(1)))
  if (!ok) {
    lssdoc_abort(
      c(
        "{.arg {arg}} must give one language code per file of {.arg translation}.",
        "i" = "Write {.code NA} for a file whose code is right."
      ),
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  as.character(x)
}

#' Check the paths of the translation files to write
#'
#' One path per language, or a single path for the languages together,
#' which only an Excel file can hold.
#' @return The format of each path.
#' @keywords internal
#' @noRd
tr_check_outputs <- function(output, to, call = rlang::caller_env()) {
  ok <- is.character(output) &&
    length(output) > 0L &&
    !anyNA(output) &&
    all(nzchar(output))
  n_out <- length(output)
  n_to <- length(to)
  if (!ok || (n_out != 1L && n_out != n_to)) {
    lssdoc_abort(
      c(
        "{.arg output} must be one file path, or one path per language of {.arg to}.",
        "x" = if (ok) "Got {n_out} paths for {n_to} language{?s}."
      ),
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  formats <- vapply(
    output,
    tr_file_format,
    character(1),
    arg = "output",
    call = call,
    USE.NAMES = FALSE
  )
  if (n_out == 1L && n_to > 1L && formats == "xliff") {
    lssdoc_abort(
      c(
        "An XLIFF file holds one language, and {.arg to} names {n_to}.",
        "i" = "Give one path per language, or one {.file .xlsx} path for an Excel file with one sheet per language."
      ),
      class = "lssdoc_bad_output_ext",
      call = call,
      .envir = environment()
    )
  }
  norm <- normalizePath(output, winslash = "/", mustWork = FALSE)
  if (.Platform$OS.type == "windows") {
    norm <- tolower(norm)
  }
  if (anyDuplicated(norm)) {
    twice <- output[duplicated(norm)][1]
    lssdoc_abort(
      c(
        "{.arg output} names a file more than once.",
        "x" = "{.path {twice}}"
      ),
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  for (path in output) {
    tr_check_writable(path, call = call)
  }
  formats
}

#' The codes LimeSurvey has for the language of `code`
#' @keywords internal
#' @noRd
tr_near_languages <- function(code) {
  primary <- function(x) tolower(sub("[-_].*$", "", x))
  LSS_LANGUAGES[primary(LSS_LANGUAGES) == primary(code)]
}

#' Warn about a new language whose code LimeSurvey does not know
#' @keywords internal
#' @noRd
tr_warn_language <- function(to) {
  if (to %in% LSS_LANGUAGES) {
    return(invisible(TRUE))
  }
  near <- tr_near_languages(to)
  lssdoc_warn(
    c(
      "{.val {to}} is not a language code of LimeSurvey {LSS_LIMESURVEY_VERSION}.",
      "i" = if (length(near)) {
        "For this language LimeSurvey has {.val {near}}."
      },
      "i" = "LimeSurvey shows a survey only in the languages it knows: check the code before the file is translated."
    ),
    class = "lssdoc_unknown_limesurvey_language"
  )
  invisible(FALSE)
}

#' Refuse a pair of languages the survey cannot take
#' @keywords internal
#' @noRd
tr_check_pair <- function(
  from,
  to,
  info,
  from_file = FALSE,
  file = NULL,
  call = rlang::caller_env()
) {
  if (!from %in% info$languages) {
    lssdoc_abort(
      c(
        "The source language {.val {from}} is not a language of the survey.",
        "i" = "The survey has {.val {info$languages}}.",
        # a code read from a translation file
        "i" = if (from_file) {
          "If a translation tool rewrote the code in the file, give the language of the survey with {.arg from}."
        },
        # one file of several
        "i" = if (!is.null(file)) {
          "{.path {file}} translates from it. The files are applied in the order given: a file that adds a language comes before the files that translate from it."
        }
      ),
      class = "lssdoc_unknown_language",
      call = call,
      .envir = environment()
    )
  }
  if (identical(from, to)) {
    lssdoc_abort(
      c(
        "The target language must differ from the source language ({.val {from}}).",
        "i" = if (!is.null(file)) "In {.path {file}}."
      ),
      class = "lssdoc_same_language",
      call = call,
      .envir = environment()
    )
  }
  invisible(TRUE)
}

#' Refuse an output that is not a new `.lss` file
#' @keywords internal
#' @noRd
tr_check_output <- function(output, input, call = rlang::caller_env()) {
  if (
    !is.character(output) ||
      length(output) != 1L ||
      is.na(output) ||
      !nzchar(output)
  ) {
    lssdoc_abort(
      "{.arg output} must be a single file path.",
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  if (tolower(tools::file_ext(output)) != "lss") {
    lssdoc_abort(
      c(
        "{.arg output} must end in {.file .lss}.",
        "x" = "Got {.path {output}}."
      ),
      class = "lssdoc_bad_output_ext",
      call = call,
      .envir = environment()
    )
  }
  if (identical(tr_path_key(output), tr_path_key(input))) {
    lssdoc_abort(
      c(
        "{.arg output} must be another file than {.arg input}.",
        "i" = "The original {.file .lss} file is never modified."
      ),
      class = "lssdoc_bad_output",
      call = call,
      .envir = environment()
    )
  }
  tr_check_writable(output, call = call)
  invisible(output)
}

#' A path as the file system tells one file from another
#'
#' Windows opens the same file under names that differ only by their case.
#' @keywords internal
#' @noRd
tr_path_key <- function(path, windows = .Platform$OS.type == "windows") {
  path <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (windows) tolower(path) else path
}

#' Read the previous files of `write_translation_file()`
#' @return The languages of the files, as `tr_read_units()` gives them, each
#'   with the path of its file (`file`). A sheet taken out of an Excel file
#'   of several languages is left out.
#' @keywords internal
#' @noRd
tr_read_previous <- function(previous, call = rlang::caller_env()) {
  if (is.null(previous)) {
    return(list())
  }
  ok <- is.character(previous) &&
    length(previous) > 0L &&
    !anyNA(previous) &&
    all(nzchar(previous))
  if (!ok) {
    lssdoc_abort(
      "{.arg previous} must be the path of a translation file, or the paths of several.",
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  units <- list()
  for (path in previous) {
    for (u in tr_read_units(path, arg = "previous", call = call)) {
      if (isTRUE(u$missing)) {
        next
      }
      u$file <- path
      units[[length(units) + 1L]] <- u
    }
  }
  units
}

#' Refuse to write over a previous file, which holds the work of the
#' translator
#' @keywords internal
#' @noRd
tr_check_not_previous <- function(
  output,
  previous,
  call = rlang::caller_env()
) {
  if (is.null(previous)) {
    return(invisible(output))
  }
  hit <- output[tr_path_key(output) %in% tr_path_key(previous)]
  if (length(hit)) {
    lssdoc_abort(
      c(
        "{.arg output} must name other files than {.arg previous}.",
        "x" = "{.path {hit}} is a previous file.",
        "i" = "The previous file keeps the work of the translator."
      ),
      class = "lssdoc_bad_output",
      call = call,
      .envir = environment()
    )
  }
  invisible(output)
}

#' Refuse a previous file that translates from another language
#' @keywords internal
#' @noRd
tr_check_previous_from <- function(unit, from, call = rlang::caller_env()) {
  if (!identical(unit$meta$from, from)) {
    file <- unit$file
    was <- unit$meta$from
    lssdoc_abort(
      c(
        "{.path {file}} translates from {.val {was}}, not from {.val {from}}.",
        "i" = "Write the new file from the language of the previous one."
      ),
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  invisible(TRUE)
}

#' Carry the work of the previous files over to a new translation file
#'
#' The table holds already the translations the previous files give, applied
#' to the survey. What a survey cannot record is taken from the files: the
#' comments, a translation that reads as the source text, and the source
#' text each translation was made for. A translation the new file starts
#' with that was made for another source text is to check: its line keeps
#' the hash of that text (`basis`). The previous files are read in order,
#' a later file taking the place of an earlier one for a text it
#' translates.
#' @param table The table of the new file, with the columns `source`,
#'   `translation`, `comment`, `key`, `hash` and `basis`.
#' @param units The languages of the previous files for the language of the
#'   table, as `tr_read_previous()` gives them.
#' @return A list: `table` and `counts` (`kept`, `review`, `new`, `removed`,
#'   `survey`, the translations of the files that gave way to one of the
#'   survey).
#' @keywords internal
#' @noRd
tr_carry <- function(table, units) {
  n <- nrow(table)
  # by line of the new file: the translation of the previous files, the
  # hash of the source text it was made for, and whether that is the
  # source text of the survey
  p_tr <- rep(NA_character_, n)
  p_basis <- rep(NA_character_, n)
  p_same <- rep(TRUE, n)
  comment <- table$comment
  seen <- rep(FALSE, n)
  removed <- character(0)
  for (u in units) {
    tab <- u$table
    keys <- tab$key
    dup <- unique(keys[duplicated(keys)])
    valid <- nzchar(keys) & !keys %in% dup
    j <- match(keys, table$key)
    removed <- union(removed, keys[valid & is.na(j)])
    for (i in which(valid & !is.na(j))) {
      k <- j[i]
      seen[k] <- TRUE
      if (nzchar(tab$comment[i])) {
        comment[k] <- tab$comment[i]
      }
      tr <- tab$translation[i]
      if (!nzchar(tr)) {
        next
      }
      # a source text a translation tool copied into a target it left
      # untranslated
      copy <- !tab$confirmed[i] &&
        tr_has_words(tr) &&
        (tr_same_text(tr, table$source[k]) ||
          (nzchar(tab$source[i]) && tr_same_text(tr, tab$source[i])))
      if (copy) {
        next
      }
      p_tr[k] <- tr
      untouched <- !is.na(tab$initial[i]) &&
        identical(tr_hash(tr), tab$initial[i])
      h <- tab$hash[i]
      if (untouched && tr_has_basis(tab$basis[i])) {
        # still to check: made for the source text of an earlier file
        p_basis[k] <- tab$basis[i]
        p_same[k] <- identical(p_basis[k], table$hash[k])
      } else if (!is.na(h) && nzchar(h)) {
        p_basis[k] <- h
        p_same[k] <- identical(h, table$hash[k])
      } else {
        # an XLIFF file keeps the source text, not its hash: white space
        # a translation tool changed does not count
        p_basis[k] <- tr_hash(tab$source[i])
        p_same[k] <- tr_same_text(tab$source[i], table$source[k])
      }
    }
  }
  cell <- table$translation
  from_prev <- !is.na(p_tr) & lss_eol(cell) == p_tr
  # a translation that reads as the source text: the survey cannot record
  # it, the file can
  same <- !is.na(p_tr) &
    !nzchar(cell) &
    tr_same_text(p_tr, table$source) &
    tr_has_words(p_tr)
  cell[same] <- p_tr[same]
  from_prev <- from_prev | same
  review <- from_prev & !p_same
  table$translation <- cell
  table$comment <- comment
  table$basis <- ifelse(review, p_basis, "")
  list(
    table = table,
    counts = c(
      kept = sum(from_prev & !review),
      review = sum(review),
      new = sum(!seen),
      removed = length(removed),
      survey = sum(!is.na(p_tr) & !from_prev & nzchar(cell))
    )
  )
}

#' The line that tells what a new file took from the previous ones
#' @param counts The counts of `tr_carry()`.
#' @param n_files The number of previous files for the language, `NULL`
#'   without previous files.
#' @param lang The language, for a file of several languages.
#' @keywords internal
#' @noRd
tr_carry_message <- function(counts, n_files, lang = NULL) {
  if (is.null(n_files)) {
    return(invisible())
  }
  if (n_files == 0L) {
    cli::cli_text(
      if (is.null(lang)) {
        "No previous file for this language: "
      } else {
        "{.val {lang}}: no previous file for this language, "
      },
      "it starts from the survey alone."
    )
    return(invisible())
  }
  kept <- counts[["kept"]]
  review <- counts[["review"]]
  new <- counts[["new"]]
  removed <- counts[["removed"]]
  survey <- counts[["survey"]]
  cli::cli_text(
    if (is.null(lang)) {
      "From the previous "
    } else {
      "{.val {lang}}, from the previous "
    },
    "{cli::qty(n_files)}file{?s}: {kept} translation{?s} kept, ",
    "{review} to check because the source text changed, ",
    "{new} new text{?s}, {removed} text{?s} no longer in the survey",
    if (survey > 0L) {
      ", {survey} translation{?s} of the survey kept in place of the file"
    },
    "."
  )
  invisible()
}

#' The metadata written into a translation file
#' @keywords internal
#' @noRd
tr_meta <- function(doc, info, tx, from, to) {
  title <- NA_character_
  sls <- tx$sections[["surveys_languagesettings"]]
  if (
    !is.null(sls) && "surveyls_title" %in% sls$fields && length(sls$from_rows)
  ) {
    title <- sls$df$surveyls_title[sls$from_rows[1]]
  }
  list(
    format = TR_FORMAT,
    format_version = TR_FORMAT_VERSION,
    sid = info$sid,
    title = title,
    from = from,
    to = to,
    date = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    lssdoc_version = as.character(utils::packageVersion("lssdoc"))
  )
}

#' Read the files and run the checks
#'
#' The translation files are applied one after the other to the survey held
#' in memory, in the order given, so that each one is checked against the
#' survey as the files before it leave it: a language a file adds is there
#' for the next one, and a text two files translate is seen.
#' @param write `FALSE` to leave out the translations of the last file,
#'   which no file after it needs: for a check, which writes nothing.
#' @return A list: `check` (the `lss_translation_check`), `values` (the
#'   translations to write, by key) and `doc`, the survey with the
#'   translations of every file.
#' @keywords internal
#' @noRd
tr_run <- function(
  input,
  translation,
  to = NULL,
  from = NULL,
  validated = FALSE,
  write = TRUE,
  call = rlang::caller_env()
) {
  src <- if (validated) input else tr_input_path(input, call = call)
  ok <- is.character(translation) &&
    length(translation) > 0L &&
    !anyNA(translation) &&
    all(nzchar(translation))
  if (!ok) {
    lssdoc_abort(
      "{.arg translation} must be the path of a translation file, or the paths of several.",
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  # the languages are those of each file, unless the caller gives them
  to <- tr_language_overrides(to, length(translation), "to", call = call)
  from <- tr_language_overrides(from, length(translation), "from", call = call)
  given <- function(x) if (is.na(x)) NULL else x
  units <- list()
  # the languages whose sheet was taken out of an Excel file of several
  skipped <- list()
  for (i in seq_along(translation)) {
    read <- tr_read_units(
      translation[i],
      to = given(to[i]),
      from = given(from[i]),
      call = call
    )
    for (u in read) {
      if (isTRUE(u$missing)) {
        skipped[[length(skipped) + 1L]] <- data.frame(
          severity = "warning",
          problem = "sheet_missing",
          key = NA_character_,
          message = paste(
            "The sheet of this language is no longer in the file:",
            "the file does not translate it."
          ),
          file = translation[i],
          to = u$meta$to %||% NA_character_,
          stringsAsFactors = FALSE
        )
        next
      }
      u$file <- translation[i]
      u$to_file <- is.na(to[i])
      u$from_file <- is.na(from[i])
      units[[length(units) + 1L]] <- u
    }
  }
  doc <- tr_read_doc(src, call = call)
  problems <- vector("list", length(units))
  counts <- vector("list", length(units))
  values <- character(0)
  # by language, the file that wrote each text
  written <- list()
  for (k in seq_along(units)) {
    u <- units[[k]]
    lang <- u$meta$to
    info <- tr_doc_info(doc)
    tr_check_pair(
      u$meta$from,
      lang,
      info,
      from_file = u$from_file,
      file = if (length(translation) > 1L) u$file,
      call = call
    )
    tx <- tr_texts(doc, u$meta$from, lang)
    res <- tr_check_table(tx$texts, u$table, u$meta, info, to_file = u$to_file)
    p <- res$problems
    # a text an earlier file of the call translated too
    before <- written[[lang]]
    replaced <- c("translation_changed", "translation_replaced")
    twice <- p$problem %in% replaced & p$key %in% names(before)
    if (any(twice)) {
      p$problem[twice] <- "translated_twice"
      p$message[twice] <- sprintf(
        "The file \"%s\" translates this text too: the translation of this file replaces it.",
        basename(unname(before[p$key[twice]]))
      )
    }
    p$file <- rep(u$file, nrow(p))
    p$to <- rep(lang, nrow(p))
    problems[[k]] <- p
    counts[[k]] <- data.frame(
      file = u$file,
      from = u$meta$from,
      to = lang,
      as.list(res$counts),
      stringsAsFactors = FALSE
    )
    if (write || k < length(units)) {
      tr_write_language(doc, tx, u$meta$from, lang, res$values)
    }
    before[names(res$values)] <- u$file
    written[[lang]] <- before
    values <- c(values, res$values)
  }
  problems <- do.call(rbind, c(skipped, problems))
  ord <- order(
    match(problems$severity, c("error", "warning", "note")),
    seq_len(nrow(problems))
  )
  problems <- problems[ord, , drop = FALSE]
  row.names(problems) <- NULL
  counts <- do.call(rbind, counts)
  row.names(counts) <- NULL
  check <- structure(
    list(
      translation = translation,
      input = src,
      from = counts$from,
      to = counts$to,
      problems = problems,
      counts = counts,
      n_errors = sum(problems$severity == "error"),
      n_warnings = sum(problems$severity == "warning"),
      n_notes = sum(problems$severity == "note")
    ),
    class = "lss_translation_check"
  )
  list(check = check, values = values, doc = doc)
}

#' The expressions in braces of a text
#' @keywords internal
#' @noRd
tr_expressions <- function(x) {
  sort(regmatches(x, gregexpr("\\{[^{}]*\\}", x))[[1]])
}

#' The names of the opening HTML tags of a text
#' @keywords internal
#' @noRd
tr_tags <- function(x) {
  m <- regmatches(x, gregexpr("<[A-Za-z][A-Za-z0-9]*", x))[[1]]
  sort(tolower(substring(m, 2L)))
}

#' Is the text of the target language a translation?
#'
#' It is not when the target language has no text, or only the source text:
#' LimeSurvey fills a language it has just added with the texts of the base
#' language. A text without a word, such as a number or an image, needs no
#' translation: the same text in both languages is then a translation.
#' @keywords internal
#' @noRd
tr_is_translated <- function(source, current) {
  has_text <- !is.na(current) & nzchar(lss_trim(current))
  has_text & (!tr_same_text(current, source) | !tr_has_words(source))
}

#' The text a translation file shows as the translation of a text
#'
#' The text of the target language when it is a translation, an empty text
#' otherwise. A text without a word reads the same in every language: where
#' the target language has no row yet, the row it will receive holds the
#' source text, and the file shows it.
#' @keywords internal
#' @noRd
tr_shown <- function(source, current) {
  out <- rep("", length(source))
  done <- tr_is_translated(source, current)
  out[done] <- current[done]
  as_source <- is.na(current) & !tr_has_words(source)
  out[as_source] <- source[as_source]
  out
}

#' The types of the texts, in words
#'
#' @param type The column `type` of `tr_texts()`.
#' @param chrome The strings of `lss_chrome_strings()`.
#' @return A character vector as long as `type`. A question setting or an
#'   e-mail that lssdoc has no label for keeps its name as LimeSurvey stores
#'   it.
#' @keywords internal
#' @noRd
tr_type_labels <- function(type, chrome) {
  fixed <- c(
    title = "form_title",
    description = "description_title",
    welcometext = "welcome_text_title",
    policy_notice = "tr_type_policy_notice",
    policy_notice_label = "tr_type_policy_notice_label",
    policy_error = "consent_error",
    endtext = "end_text_title",
    urldescription = "cover_end_url_description",
    group_name = "item_group",
    group_description = "tr_type_group_description",
    question = "item_question",
    help = "item_help",
    subquestion = "item_subquestion",
    subquestion_column = "item_column",
    answer = "tr_type_answer",
    quota_message = "tr_type_quota_message",
    quota_urldescription = "tr_type_quota_url_description",
    assessment_name = "tr_type_assessment_name",
    assessment_message = "tr_type_assessment_message"
  )
  one <- function(ty) {
    if (ty %in% names(fixed)) {
      return(chrome[[fixed[[ty]]]])
    }
    if (startsWith(ty, "answer_scale:")) {
      scale <- tr_num(sub("^answer_scale:", "", ty))
      return(sprintf(chrome$tr_type_answer_scale_fmt, as.integer(scale) + 1L))
    }
    if (startsWith(ty, "attribute:")) {
      name <- sub("^attribute:", "", ty)
      # the label of the documents first, then the labels of this file
      label <- chrome[[paste0("attr_", name)]] %||%
        chrome[[paste0("tr_attr_", name)]]
      return(label %||% sprintf(chrome$tr_type_setting_fmt, name))
    }
    if (startsWith(ty, "email_")) {
      which <- sub("^email_", "", sub("_subj$", "", ty))
      name <- chrome[[paste0("tr_email_", which)]]
      if (!is.null(name)) {
        fmt <- if (endsWith(ty, "_subj")) {
          chrome$tr_email_subject_fmt
        } else {
          chrome$tr_email_body_fmt
        }
        return(sprintf(fmt, name))
      }
    }
    ty
  }
  kinds <- unique(type)
  labels <- vapply(kinds, one, character(1), USE.NAMES = FALSE)
  labels[match(type, kinds)]
}

#' Does a text hold words to translate?
#'
#' `FALSE` for a text made of digits, punctuation, expressions and tags only:
#' it reads the same in every language.
#' @keywords internal
#' @noRd
tr_has_words <- function(x) {
  x <- gsub("\\{[^{}]*\\}", " ", x)
  x <- gsub("<[^>]*>", " ", x)
  x <- gsub("&[#A-Za-z0-9]+;", " ", x)
  grepl("\\p{L}", x, perl = TRUE)
}

#' Does a text hold anything but tags and white space?
#' @keywords internal
#' @noRd
tr_has_content <- function(x) {
  x <- gsub("<[^>]*>", " ", x)
  x <- gsub("&(nbsp|#160|#x0*a0);", " ", x, ignore.case = TRUE)
  nzchar(lss_trim(x))
}

#' A text with every run of white space reduced to one space
#' @keywords internal
#' @noRd
tr_squish <- function(x) lss_trim(gsub("[[:space:]]+", " ", x))

#' Are two texts the same, white space apart?
#'
#' A copy of the source text often loses a final line break, and a
#' translation tool may rearrange the white space.
#' @keywords internal
#' @noRd
tr_same_text <- function(a, b) tr_squish(a) == tr_squish(b)

#' Compare the table of a translation file with the texts of the survey
#'
#' A line of the file gives a new translation when its translation is not
#' empty and differs from the text the survey already has in the target
#' language. Only these lines are checked against the source text and
#' written.
#'
#' A text that repeats the source text is a translation when the file gives
#' it as one (`confirmed`): the translator wrote it in the cell of an Excel
#' file, or the state of the XLIFF target says it is translated. Otherwise
#' a translation tool copied it into a target it left untranslated, and the
#' line is read as an empty target. The source text is then the one of the
#' survey or the one the file shows, which the survey may have changed
#' since.
#'
#' The file records the text each translation cell started with (`initial`,
#' a hash). A cell that still holds it was not touched by the translator: it
#' never replaces a translation of the survey, which was then set after the
#' file was written. It is written where the survey has no translation, as
#' when the file is applied to another copy of the survey. A file that has
#' lost this record is read as if every cell had been touched, and each
#' translation of the survey it replaces gives a warning.
#'
#' @param to_file Was the target language read from the file? A code the
#'   caller gave is not one a translation tool rewrote.
#' @return A list: `problems` (data frame, errors first, then warnings, then
#'   notes), `counts` and `values` (the translations to write, by key).
#' @keywords internal
#' @noRd
tr_check_table <- function(texts, tab, meta, info, to_file = TRUE) {
  probs <- list()
  add <- function(severity, problem, key, message) {
    probs[[length(probs) + 1L]] <<- list(
      severity = severity,
      problem = problem,
      key = key,
      message = message
    )
  }
  to <- meta$to
  if (!to %in% info$languages && !to %in% LSS_LANGUAGES) {
    near <- tr_near_languages(to)
    add(
      "warning",
      "unknown_language_code",
      NA_character_,
      paste0(
        sprintf(
          "\"%s\" is not a language code of LimeSurvey %s",
          to,
          LSS_LIMESURVEY_VERSION
        ),
        if (length(near)) {
          sprintf(", which has %s", paste(near, collapse = ", "))
        },
        ".",
        # a code read from the file
        if (to_file) {
          paste(
            " If a translation tool rewrote the code in the file, give the",
            "right one with the argument `to`."
          )
        }
      )
    )
  }
  keys <- tab$key
  counts_k <- table(keys[nzchar(keys)])
  dup <- names(counts_k)[counts_k > 1L]
  for (k in dup) {
    add(
      "error",
      "duplicate_key",
      k,
      sprintf(
        "The key appears %d times in the file: its lines are ignored.",
        counts_k[[k]]
      )
    )
  }
  known <- keys %in% texts$key
  for (i in which(!known)) {
    if (nzchar(keys[i])) {
      add(
        "error",
        "unknown_key",
        keys[i],
        "The key is not in the survey: the line is ignored."
      )
    } else {
      add(
        "error",
        "unknown_key",
        NA_character_,
        "A line has a translation but no key: it is ignored."
      )
    }
  }
  valid <- known & !keys %in% dup

  # the state of each text of the survey before the file is applied
  n_texts <- nrow(texts)
  empty_now <- !is.na(texts$current) & !nzchar(lss_trim(texts$current))
  untranslated <- is.na(texts$current) |
    empty_now |
    (!is.na(texts$current) & tr_same_text(texts$current, texts$source))
  # the translation the survey has of its own
  own_now <- ifelse(
    tr_is_translated(texts$source, texts$current),
    texts$current,
    ""
  )
  # what becomes of a text that neither the file nor the survey translates
  stays <- function(j) {
    if (empty_now[j]) {
      sprintf("the text stays empty in \"%s\"", to)
    } else {
      sprintf("the text stays in \"%s\"", meta$from)
    }
  }
  written <- rep(FALSE, n_texts)
  same <- rep(FALSE, n_texts)
  copy <- rep(FALSE, n_texts)
  confirmed <- tab$confirmed %||% rep(TRUE, nrow(tab))
  values <- character(0)
  for (i in which(valid)) {
    j <- match(keys[i], texts$key)
    src_now <- texts$source[j]
    cur_now <- texts$current[j]
    tr <- tab$translation[i]
    # does the text repeat the source text, as the survey has it or as the
    # file shows it?
    same_now <- tr_same_text(tr, src_now)
    same_file <- nzchar(tab$source[i]) && tr_same_text(tr, tab$source[i])
    words <- tr_has_words(tr)
    # a translation tool often writes the source text in the targets it
    # leaves untranslated: such a text is read as an empty target, unless
    # the file gives it as a translation
    if ((same_now || same_file) && words && !confirmed[i]) {
      tr <- ""
      copy[j] <- TRUE
    }
    init <- tab$initial[i]
    recorded <- !is.na(init)
    # tags and no text, where the source text has words: the text of the
    # target was deleted and its tags stayed, or a translation tool put the
    # tags of the source text in a target it left untranslated. A target
    # left as it was written is the text of the survey.
    bare <- nzchar(tr) &&
      tr_has_words(src_now) &&
      !tr_has_content(tr) &&
      !(recorded && identical(tr_hash(tr), init))
    if (bare) {
      tr <- ""
    }
    touched <- !recorded || !identical(tr_hash(tr), init)
    if (!nzchar(tr)) {
      if (recorded && touched && nzchar(own_now[j])) {
        add(
          "note",
          "translation_deleted",
          keys[i],
          if (copy[j]) {
            paste(
              "The target holds the source text in place of the translation",
              "and is not marked as translated: the survey keeps its text."
            )
          } else if (bare) {
            "The target holds tags and no text: the survey keeps its text."
          } else {
            "The translation was deleted in the file: the survey keeps its text."
          }
        )
      }
      next
    }
    # a translation carried over from a previous file and made for an
    # earlier source text, which the translator has not revised
    b <- if (is.null(tab$basis)) NA_character_ else tab$basis[i]
    outdated <- !touched &&
      tr_has_basis(b) &&
      !identical(b, tr_hash(src_now))
    if (outdated) {
      add(
        "warning",
        "source_changed",
        keys[i],
        paste(
          "The source text has changed since this translation was made,",
          "and the translation was not revised in the file."
        )
      )
    }
    # the same text in both languages, given as a translation
    is_same <- same_now && words
    note_same <- function() {
      same[j] <<- TRUE
      add(
        "note",
        "same_as_source",
        keys[i],
        "The translation is the same as the source text."
      )
    }
    # the language holds this text already, or will receive it
    if (is_same && (is.na(cur_now) || tr_same_text(cur_now, src_now))) {
      note_same()
      next
    }
    # the text the row of the target language holds, or will receive
    if (identical(tr, if (is.na(cur_now)) src_now else cur_now)) {
      next
    }
    # a text without a word that repeats the source text: the row the
    # language receives holds the source text of the survey
    if ((same_now || same_file) && !words && is.na(cur_now)) {
      next
    }
    # an untouched cell does not replace a translation of the survey
    if (!touched && nzchar(own_now[j])) {
      next
    }
    if (nzchar(own_now[j])) {
      if (!recorded) {
        add(
          "warning",
          "translation_replaced",
          keys[i],
          paste(
            "The translation of the file replaces the translation of the",
            "survey. The file no longer says whether the translator changed",
            "this text: check that it is not an older text."
          )
        )
      } else if (!identical(init, tr_hash(own_now[j]))) {
        add(
          "warning",
          "translation_changed",
          keys[i],
          paste(
            "The translation in the survey has changed since the file was",
            "written: the translation of the file replaces it."
          )
        )
      }
    }
    h <- tab$hash[i]
    changed <- if (!is.na(h) && nzchar(h)) {
      !identical(h, tr_hash(src_now))
    } else if (nzchar(tab$source[i])) {
      !identical(tr_squish(tab$source[i]), tr_squish(src_now))
    } else {
      FALSE
    }
    if (changed && !outdated) {
      add(
        "warning",
        "source_changed",
        keys[i],
        paste(
          "The source text has changed since the file was written:",
          "the translation is applied."
        )
      )
    }
    e_src <- tr_expressions(src_now)
    e_tr <- tr_expressions(tr)
    if (!identical(e_src, e_tr)) {
      add(
        "warning",
        "expressions_differ",
        keys[i],
        sprintf(
          "The expressions in braces differ from the source (source: %s; translation: %s).",
          tr_count_list(e_src),
          tr_count_list(e_tr)
        )
      )
    }
    t_src <- tr_tags(src_now)
    t_tr <- tr_tags(tr)
    if (!identical(t_src, t_tr)) {
      add(
        "warning",
        "tags_differ",
        keys[i],
        sprintf(
          "The HTML tags differ from the source (source: %s; translation: %s).",
          tr_count_list(t_src),
          tr_count_list(t_tr)
        )
      )
    }
    if (is_same) {
      note_same()
    }
    values[[keys[i]]] <- tr
    written[j] <- TRUE
  }

  # texts that stay without translation once the file is applied: a text
  # without a word needs none, unless its row is there and empty
  left <- !written &
    !same &
    untranslated &
    (tr_has_words(texts$source) | empty_now)
  in_file <- texts$key %in% keys[valid]
  for (j in which(left & in_file)) {
    add(
      "note",
      "not_translated",
      texts$key[j],
      paste0(
        if (copy[j]) {
          "The target repeats the source text and is not marked as translated: "
        } else {
          "No translation: "
        },
        stays(j),
        "."
      )
    )
  }
  for (k in texts$key[!texts$key %in% keys]) {
    add(
      "note",
      "missing_from_file",
      k,
      "The text is not in the file: it stays as it is."
    )
  }
  fsid <- meta$sid
  if (
    !is.null(fsid) &&
      !is.na(fsid) &&
      nzchar(fsid) &&
      !is.na(info$sid) &&
      !identical(as.character(fsid), info$sid)
  ) {
    add(
      "note",
      "other_survey",
      NA_character_,
      sprintf(
        "The file was written from survey %s; this survey is %s.",
        fsid,
        info$sid
      )
    )
  }

  cols <- c("severity", "problem", "key", "message")
  problems <- as.data.frame(
    stats::setNames(
      lapply(cols, function(cc) {
        vapply(probs, function(p) as.character(p[[cc]]), character(1))
      }),
      cols
    ),
    stringsAsFactors = FALSE
  )
  if (!length(probs)) {
    problems <- data.frame(
      severity = character(0),
      problem = character(0),
      key = character(0),
      message = character(0),
      stringsAsFactors = FALSE
    )
  }
  ord <- order(
    match(problems$severity, c("error", "warning", "note")),
    seq_len(nrow(problems))
  )
  problems <- problems[ord, , drop = FALSE]
  row.names(problems) <- NULL
  list(
    problems = problems,
    counts = c(
      texts = n_texts,
      translated = sum(written | same),
      same_as_source = sum(same),
      untranslated = sum(left),
      ignored = sum(!valid)
    ),
    values = values
  )
}

#' The label of each file and language, in front of its counts
#'
#' Empty for a single file of one language. Else the language, with the
#' name of the file where a language comes in several files.
#' @keywords internal
#' @noRd
tr_unit_labels <- function(counts) {
  if (nrow(counts) < 2L) {
    return(rep("", nrow(counts)))
  }
  shared <- counts$to %in% counts$to[duplicated(counts$to)]
  paste0(
    "{.val ",
    esc(counts$to),
    "}",
    ifelse(shared, paste0(" ({.path ", esc(basename(counts$file)), "})"), ""),
    ": "
  )
}

#' The number of translations that are the same as the source text, in words
#'
#' Empty when there is none. The count is in sight at each check: a file
#' whose translations are mostly the source text was not translated.
#' @keywords internal
#' @noRd
tr_same_count <- function(counts) {
  n <- counts[["same_as_source"]]
  if (n > 0L) {
    sprintf(" (%d the same as the source text)", n)
  } else {
    ""
  }
}

#' A short printable list of strings, each with its count when it repeats
#'
#' Two lists that differ by a count only must not print the same.
#' @keywords internal
#' @noRd
tr_count_list <- function(x) {
  if (!length(x)) {
    return("none")
  }
  n <- as.vector(table(factor(x, levels = unique(x))))
  paste0(ifelse(n > 1L, paste0(n, " "), ""), unique(x), collapse = ", ")
}

#' @param x An `lss_translation_check` object.
#' @param n Maximum number of problems to print; `Inf` for all.
#' @param ... Ignored.
#' @rdname translation_file
#' @export
print.lss_translation_check <- function(x, ..., n = 20L) {
  cli::cli_h1("lssdoc translation check")
  several <- nrow(x$counts) > 1L
  label <- if (length(x$translation) > 1L) {
    "Translation files"
  } else {
    "Translation file"
  }
  cli::cli_text("{.field {label}}: {.path {x$translation}}")
  cli::cli_text("{.field Survey file}: {.path {x$input}}")
  if (!several) {
    cli::cli_text("{.field Languages}: {.val {x$from}} to {.val {x$to}}")
  }
  labels <- tr_unit_labels(x$counts)
  for (i in seq_len(nrow(x$counts))) {
    cnt <- as.list(x$counts[i, , drop = FALSE])
    cli::cli_text(
      if (several) labels[i] else "{.field Texts}: ",
      "{cnt[['texts']]} in the survey, ",
      "{cnt[['translated']]} translated by the file",
      tr_same_count(cnt),
      ", {cnt[['untranslated']]} without translation. ",
      "{cnt[['ignored']]} line{?s} of the file ignored."
    )
  }
  total <- nrow(x$problems)
  if (!total) {
    cli::cli_alert_success("No problems found.")
    return(invisible(x))
  }
  cli::cli_text(
    "{.strong {total}} problem{?s}: {x$n_errors} error{?s}, ",
    "{x$n_warnings} warning{?s}, {x$n_notes} note{?s}."
  )
  cap <- if (is.finite(n)) min(as.integer(n), total) else total
  symbols <- c(error = "x", warning = "!", note = "i")
  for (i in seq_len(cap)) {
    p <- x$problems[i, , drop = FALSE]
    where <- if (is.na(p$key)) "" else paste0("{.strong ", esc(p$key), "}: ")
    if (several) {
      where <- paste0("{.val ", esc(p$to), "} ", where)
    }
    cli::cli_bullets(stats::setNames(
      paste0(where, esc(p$message)),
      symbols[[p$severity]]
    ))
  }
  if (cap < total) {
    remaining <- total - cap
    cli::cli_text(
      "{.emph \u2026 and {remaining} more problem{?s}.} ",
      "Use {.code as.data.frame(x)} to see them all, or ",
      "{.code print(x, n = Inf)} to expand here."
    )
  }
  invisible(x)
}

#' @export
as.data.frame.lss_translation_check <- function(x, ...) {
  x$problems
}
