#' Translate a survey outside LimeSurvey with a translation file
#'
#' `r lifecycle::badge("experimental")`
#'
#' \strong{Experimental.} Have a survey translated by someone who has no
#' LimeSurvey account. `write_translation_file()` writes the file to send to
#' the translator: one line per text of the survey, with the text in the
#' language `from`, the translation the survey already has in the language
#' `to`, if any, and an empty cell for the translation.
#' `check_translation_file()` reads the file once it is filled in, compares
#' it with the survey and lists every problem in one pass, without writing
#' anything.
#' `apply_translation_file()` writes a new `.lss` file that holds the
#' language `to`, ready to import into LimeSurvey.
#'
#' @section The translation file:
#' The extension of `output` chooses the format:
#'
#' * `.xlsx`, for a translator who works in Excel or LibreOffice. It needs
#'   the \pkg{openxlsx2} package. The translator fills in the column
#'   `translation` and may write remarks in the column `comment`; the other
#'   cells are locked.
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
#' copy. Groups have no code: their key is their rank in the survey.
#'
#' The file shows the translation the survey already has in the language
#' `to`. A text that only repeats the source text is not a translation:
#' LimeSurvey fills a language it has just added with the texts of the base
#' language. The file shows such a text as not translated, with an empty
#' cell in the column `current` or an empty target in an XLIFF file, so
#' that a translation tool counts it as work to do.
#'
#' @section The new `.lss` file:
#' `to` may be a language the survey does not have yet, or one it already
#' has, to complete or to correct:
#'
#' * A new language is added to the survey, complete. A text without
#'   translation holds the text of the language `from`, as in LimeSurvey when
#'   a language is added.
#' * In a language the survey already has, only the texts with a
#'   translation in the file change. An empty cell changes nothing.
#'
#' A translation identical to the source text counts as no translation.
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
#'   source text has changed since the file was written, the expressions in
#'   braces (such as `{TOKEN:FIRSTNAME}`) or the HTML tags are not those of
#'   the source text, or the code of a new language is not one LimeSurvey
#'   knows.
#' * Notes: a text stays without translation, a text of the survey is not
#'   in the file, or the file was written from a survey with another id.
#'
#' `apply_translation_file()` writes the new file in every case and warns
#' when there are errors or warnings.
#'
#' @param input Path to a `.lss` file, or an `lss` object from [read_lss()].
#'   The file the object was read from is then read again.
#' @param output For `write_translation_file()`, the path of the translation
#'   file to write, ending in `.xlsx`, `.xlf` or `.xliff`. For
#'   `apply_translation_file()`, the path of the new `.lss` file.
#' @param to Language code of the translation, as LimeSurvey writes it:
#'   `"de"`, `"de-informal"`, `"pt-BR"`. A code LimeSurvey does not know
#'   gives a warning.
#' @param from Language code of the source texts. Defaults to the base
#'   language of the survey.
#' @param translation Path of a filled-in translation file. The languages
#'   `from` and `to` are read from it.
#'
#' @return `write_translation_file()` returns `output`, invisibly.
#'
#'   `check_translation_file()` returns an object of class
#'   `lss_translation_check`, a list with:
#'   * `translation` and `input`, the paths of the two files;
#'   * `from` and `to`, the languages;
#'   * `problems`, a data frame with the columns `severity` (`"error"`,
#'     `"warning"` or `"note"`), `problem`, `key` and `message`, also given
#'     by `as.data.frame()`;
#'   * `counts`: the number of texts of the survey (`texts`), of texts the
#'     file translates (`translated`), of texts that stay without
#'     translation (`untranslated`) and of lines of the file that are
#'     ignored (`ignored`);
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
#' @seealso [read_lss()] and [audit_lss()], which reports the texts a
#'   language lacks.
#' @name translation_file
NULL

#' @rdname translation_file
#' @export
write_translation_file <- function(input, output, to, from = NULL) {
  src <- tr_input_path(input)
  format <- tr_file_format(output, arg = "output")
  doc <- tr_read_doc(src)
  info <- tr_doc_info(doc)
  from <- from %||% info$base
  tr_check_language_arg(from, "from")
  tr_check_language_arg(to, "to")
  tr_check_pair(from, to, info)
  if (format == "xlsx") {
    tr_need_openxlsx2()
  }
  tx <- tr_texts(doc, from, to)
  t <- tx$texts
  # The source text standing in the language `to` is no translation yet.
  done <- tr_is_translated(t$source, t$current)
  current <- t$current
  current[!done] <- NA_character_
  n_todo <- sum(!done & tr_has_words(t$source))
  table <- data.frame(
    kind = t$kind,
    context = t$context,
    source = t$source,
    current = current,
    translation = rep("", nrow(t)),
    comment = rep("", nrow(t)),
    key = t$key,
    hash = tr_hash(t$source),
    stringsAsFactors = FALSE
  )
  meta <- tr_meta(doc, info, tx, from, to)
  tr_write_file(table, meta, output, format, original = basename(src))
  n <- nrow(table)
  cli::cli_alert_success(
    "Wrote {.path {output}} ({n} text{?s}, {n_todo} without translation, {.val {from}} to {.val {to}})."
  )
  if (!to %in% info$languages) {
    tr_warn_language(to)
  }
  invisible(output)
}

#' @rdname translation_file
#' @export
check_translation_file <- function(translation, input) {
  tr_run(input, translation)$check
}

#' @rdname translation_file
#' @export
apply_translation_file <- function(input, translation, output) {
  src <- tr_input_path(input)
  tr_check_output(output, src)
  run <- tr_run(src, translation, validated = TRUE)
  tr_write_language(run$doc, run$tx, run$check$from, run$check$to, run$values)
  tr_write_doc(run$doc, output)
  chk <- run$check
  cnt <- chk$counts
  cli::cli_alert_success("Wrote {.path {output}}.")
  cli::cli_text(
    "{cnt[['translated']]} text{?s} translated, ",
    "{cnt[['untranslated']]} without translation, ",
    "{cnt[['ignored']]} line{?s} of the file ignored."
  )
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
tr_check_pair <- function(from, to, info, call = rlang::caller_env()) {
  if (!from %in% info$languages) {
    lssdoc_abort(
      c(
        "The source language {.val {from}} is not a language of the survey.",
        "i" = "The survey has {.val {info$languages}}."
      ),
      class = "lssdoc_unknown_language",
      call = call,
      .envir = environment()
    )
  }
  if (identical(from, to)) {
    lssdoc_abort(
      "The target language must differ from the source language ({.val {from}}).",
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
  norm <- function(p) {
    p <- normalizePath(p, winslash = "/", mustWork = FALSE)
    if (.Platform$OS.type == "windows") tolower(p) else p
  }
  if (identical(norm(output), norm(input))) {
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
  invisible(output)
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

#' Read both files and run the checks
#' @return A list: `check` (the `lss_translation_check`), `values` (the
#'   translations to write, by key), `doc` and `tx`.
#' @keywords internal
#' @noRd
tr_run <- function(
  input,
  translation,
  validated = FALSE,
  call = rlang::caller_env()
) {
  src <- if (validated) input else tr_input_path(input, call = call)
  tf <- tr_read_file(translation, call = call)
  doc <- tr_read_doc(src, call = call)
  info <- tr_doc_info(doc)
  from <- tf$meta$from
  to <- tf$meta$to
  tr_check_pair(from, to, info, call = call)
  tx <- tr_texts(doc, from, to)
  res <- tr_check_table(tx$texts, tf$table, tf$meta, info)
  check <- structure(
    list(
      translation = translation,
      input = src,
      from = from,
      to = to,
      problems = res$problems,
      counts = res$counts,
      n_errors = sum(res$problems$severity == "error"),
      n_warnings = sum(res$problems$severity == "warning"),
      n_notes = sum(res$problems$severity == "note")
    ),
    class = "lss_translation_check"
  )
  list(check = check, values = res$values, doc = doc, tx = tx)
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
  has_text <- !is.na(current) & nzchar(trimws(current))
  has_text & (current != source | !tr_has_words(source))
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

#' A text with every run of white space reduced to one space
#' @keywords internal
#' @noRd
tr_squish <- function(x) trimws(gsub("[[:space:]]+", " ", x))

#' Compare the table of a translation file with the texts of the survey
#'
#' A line of the file gives a new translation when its translation is not
#' empty, differs from the source text and differs from the text the survey
#' already has in the target language. Only these lines are checked against
#' the source text and written.
#'
#' @return A list: `problems` (data frame, errors first, then warnings, then
#'   notes), `counts` and `values` (the translations to write, by key).
#' @keywords internal
#' @noRd
tr_check_table <- function(texts, tab, meta, info) {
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
        "."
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
  empty_now <- !is.na(texts$current) & !nzchar(trimws(texts$current))
  untranslated <- is.na(texts$current) |
    empty_now |
    (!is.na(texts$current) & texts$current == texts$source)
  written <- rep(FALSE, n_texts)
  values <- character(0)
  for (i in which(valid)) {
    j <- match(keys[i], texts$key)
    src_now <- texts$source[j]
    cur_now <- texts$current[j]
    tr <- tab$translation[i]
    if (!nzchar(tr) || identical(tr, src_now)) {
      next
    }
    if (!is.na(cur_now) && identical(tr, cur_now)) {
      next
    }
    h <- tab$hash[i]
    changed <- if (!is.na(h) && nzchar(h)) {
      !identical(h, tr_hash(src_now))
    } else if (nzchar(tab$source[i])) {
      !identical(tr_squish(tab$source[i]), tr_squish(src_now))
    } else {
      FALSE
    }
    if (changed) {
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
          tr_list(e_src),
          tr_list(e_tr)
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
          tr_list(t_src),
          tr_list(t_tr)
        )
      )
    }
    values[[keys[i]]] <- tr
    written[j] <- TRUE
  }

  # texts that stay without translation once the file is applied
  left <- !written & untranslated & tr_has_words(texts$source)
  in_file <- texts$key %in% keys[valid]
  for (j in which(left & in_file)) {
    add(
      "note",
      "not_translated",
      texts$key[j],
      if (empty_now[j]) {
        sprintf("No translation: the text stays empty in \"%s\".", to)
      } else {
        sprintf("No translation: the text stays in \"%s\".", meta$from)
      }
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
      translated = sum(written),
      untranslated = sum(left),
      ignored = sum(!valid)
    ),
    values = values
  )
}

#' A short printable list of strings
#' @keywords internal
#' @noRd
tr_list <- function(x) {
  if (!length(x)) {
    return("none")
  }
  paste(unique(x), collapse = ", ")
}

#' @param x An `lss_translation_check` object.
#' @param n Maximum number of problems to print; `Inf` for all.
#' @param ... Ignored.
#' @rdname translation_file
#' @export
print.lss_translation_check <- function(x, ..., n = 20L) {
  cli::cli_h1("lssdoc translation check")
  cli::cli_text("{.field Translation file}: {.path {x$translation}}")
  cli::cli_text("{.field Survey file}: {.path {x$input}}")
  cli::cli_text("{.field Languages}: {.val {x$from}} to {.val {x$to}}")
  cnt <- x$counts
  cli::cli_text(
    "{.field Texts}: {cnt[['texts']]} in the survey, ",
    "{cnt[['translated']]} translated by the file, ",
    "{cnt[['untranslated']]} without translation. ",
    "{cnt[['ignored']]} line{?s} of the file ignored."
  )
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
