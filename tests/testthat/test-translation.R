# End-to-end: write a file, fill it, apply it.
tr_apply_quiet <- function(...) suppressMessages(apply_translation_file(...))

tr_new_language <- function(ext, fill) {
  src <- tr_rich_path()
  file <- tempfile(fileext = ext)
  write_translation_file(src, file, to = "it", from = "en")
  fill(file, tr_prefix)
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, file, out)
  list(src = src, out = out, check = chk)
}

tr_expect_new_language <- function(res) {
  expect_s3_class(res$check, "lss_translation_check")
  expect_identical(res$check$n_errors, 0L)
  expect_identical(res$check$n_warnings, 0L)
  lss <- read_lss(res$out)
  expect_true("it" %in% lss$languages)
  before <- tr_texts(tr_read_doc(res$src), "en", "it")$texts
  after <- tr_texts(tr_read_doc(res$out), "en", "it")$texts
  expect_identical(after$key, before$key)
  expect_identical(after$current, paste0("[it] ", before$source))
  expect_identical(res$check$counts[["translated"]], nrow(before))
  # the rows of the other languages are unchanged
  orig <- read_lss(res$src)
  for (s in c(
    "question_l10ns",
    "answer_l10ns",
    "group_l10ns",
    "survey_language_settings",
    "quota_languagesettings"
  )) {
    lang <- if (s == "survey_language_settings") {
      "surveyls_language"
    } else if (s == "quota_languagesettings") {
      "quotals_language"
    } else {
      "language"
    }
    a <- orig[[s]]
    b <- lss[[s]][lss[[s]][[lang]] != "it", , drop = FALSE]
    row.names(a) <- row.names(b) <- NULL
    expect_identical(b, a, info = s)
  }
  audit <- as.data.frame(audit_lss(lss))
  missing_it <- audit$check == "missing_translation" & audit$language %in% "it"
  missing_en <- audit$check == "missing_translation" & audit$language %in% "en"
  expect_lte(sum(missing_it), sum(missing_en))
}

test_that("a new language is written from a filled XLIFF file", {
  tr_expect_new_language(tr_new_language(".xlf", tr_fill_xliff))
})

test_that("a new language is written from a filled Excel file", {
  skip_if_not_installed("openxlsx2")
  tr_expect_new_language(tr_new_language(".xlsx", tr_fill_xlsx))
})

test_that("quotas, assessments and attributes are translated", {
  res <- tr_new_language(".xlf", tr_fill_xliff)
  lss <- read_lss(res$out)
  as <- lss$assessments[lss$assessments$language == "it", ]
  expect_identical(as$name, c("[it] Rule 4 en", "[it] Rule 9 en"))
  expect_identical(as$id, c("4", "9"))
  ql <- lss$quota_languagesettings
  expect_true(all(startsWith(
    ql$quotals_message[ql$quotals_language == "it"],
    "[it] "
  )))
  qa <- lss$question_attributes
  expect_identical(
    qa$value[qa$attribute == "rank_title" & qa$language == "it"],
    "[it] Ranking (en)"
  )
})

test_that("an empty file applied to an existing language changes no byte", {
  for (f in c("demo_survey.lss", "audit_demo.lss")) {
    src <- system.file("extdata", f, package = "lssdoc")
    langs <- read_lss(src)$languages
    xlf <- tempfile(fileext = ".xlf")
    write_translation_file(src, xlf, to = langs[2], from = langs[1])
    # an empty target leaves the current text
    tr_fill_xliff(xlf, function(source, key) "")
    out <- tempfile(fileext = ".lss")
    chk <- tr_apply_quiet(src, xlf, out)
    expect_identical(chk$counts[["translated"]], 0L)
    expect_identical(tr_bytes(out), tr_bytes(src), info = f)
  }
})

test_that("an existing language: three corrections change nothing else", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  keys <- c(
    "survey:title",
    "question:respondentrole:text",
    "answer:respondentrole:0:ST"
  )
  tr_fill_xliff(xlf, function(source, key) {
    if (key %in% keys) paste("Neu:", key) else NA
  })
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$counts[["translated"]], 3L)
  before <- tr_texts(tr_read_doc(src), "en", "de")$texts
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  changed <- after$key[after$current != before$current]
  expect_setequal(changed, keys)
  for (l in c("fr", "es")) {
    expect_identical(
      tr_texts(tr_read_doc(out), "en", l)$texts,
      tr_texts(tr_read_doc(src), "en", l)$texts
    )
  }
  a <- readLines(src, encoding = "UTF-8")
  b <- readLines(out, encoding = "UTF-8")
  expect_identical(length(a), length(b))
  expect_identical(sum(a != b), 3L)
})

test_that("input may be an lss object, and a vanished file is an error", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(read_lss(src), xlf, to = "it")
  chk <- check_translation_file(xlf, read_lss(src))
  expect_identical(chk$from, "fr")
  gone <- read_lss(src)
  gone$file <- tempfile(fileext = ".lss")
  expect_error(
    write_translation_file(gone, xlf, to = "it"),
    class = "lssdoc_file_not_found"
  )
  expect_error(
    write_translation_file(42, xlf, to = "it"),
    class = "lssdoc_bad_input"
  )
})

test_that("fatal errors stop everything", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  expect_error(
    write_translation_file(src, tempfile(fileext = ".ods"), "it"),
    class = "lssdoc_bad_output_ext"
  )
  expect_error(
    write_translation_file(src, xlf, to = "fr"),
    class = "lssdoc_same_language"
  )
  expect_error(
    write_translation_file(src, xlf, to = "it", from = "xx"),
    class = "lssdoc_unknown_language"
  )
  expect_error(
    write_translation_file(src, xlf, to = "not a code"),
    class = "lssdoc_bad_language"
  )
  write_translation_file(src, xlf, to = "it")
  expect_error(
    apply_translation_file(src, xlf, src),
    class = "lssdoc_bad_output"
  )
  expect_error(
    apply_translation_file(src, xlf, tempfile(fileext = ".xml")),
    class = "lssdoc_bad_output_ext"
  )
  doc <- xml2::read_xml(xlf)
  file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
  xml2::xml_set_attr(file, "source-language", "xx")
  xml2::write_xml(doc, xlf)
  expect_error(
    check_translation_file(xlf, src),
    class = "lssdoc_unknown_language"
  )
  xml2::xml_set_attr(file, "source-language", "en")
  xml2::xml_set_attr(file, "target-language", "en")
  xml2::write_xml(doc, xlf)
  expect_error(check_translation_file(xlf, src), class = "lssdoc_same_language")
})

# One problem of each kind in a single file.
tr_problem_check <- function() {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  doc <- xml2::read_xml(xlf)
  file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
  xml2::xml_set_attr(
    file,
    "lssdoc:sid",
    "999999",
    ns = c(lssdoc = TR_LSSDOC_NS)
  )
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  resname <- xml2::xml_attr(units, "resname")
  unit <- function(key) units[[which(resname == key)]]
  set_target <- function(key, value) {
    tgt <- xml2::xml_find_first(unit(key), "./*[local-name()='target']")
    xml2::xml_text(tgt) <- value
  }
  src_of <- function(key) {
    xml2::xml_text(xml2::xml_find_first(
      unit(key),
      "./*[local-name()='source']"
    ))
  }
  # unknown key
  xml2::xml_set_attr(unit("survey:description"), "resname", "survey:nope")
  # duplicate key: two lines with the key of the title
  xml2::xml_set_attr(unit("survey:policy_error"), "resname", "survey:title")
  # source changed
  set_target(
    "survey:welcometext",
    paste0("[it] ", src_of("survey:welcometext"))
  )
  src_node <- xml2::xml_find_first(
    unit("survey:welcometext"),
    "./*[local-name()='source']"
  )
  xml2::xml_text(src_node) <- "An older text"
  # expressions and tags
  email <- "survey:email_invite"
  set_target(email, "Ciao, <b>nessuna espressione</b>")
  # missing from the file
  xml2::xml_remove(unit("survey:policy_notice_label"))
  xml2::write_xml(doc, xlf)
  check_translation_file(xlf, src)
}

test_that("each problem of the checks is reported with its severity", {
  chk <- tr_problem_check()
  p <- as.data.frame(chk)
  got <- function(problem) p[p$problem == problem, , drop = FALSE]
  expect_identical(got("unknown_key")$key, "survey:nope")
  expect_identical(got("unknown_key")$severity, "error")
  expect_identical(got("duplicate_key")$key, "survey:title")
  expect_identical(got("duplicate_key")$severity, "error")
  expect_identical(got("source_changed")$key, "survey:welcometext")
  expect_identical(got("source_changed")$severity, "warning")
  expect_identical(got("expressions_differ")$key, "survey:email_invite")
  expect_identical(got("tags_differ")$key, "survey:email_invite")
  expect_identical(got("tags_differ")$severity, "warning")
  expect_true("survey:policy_notice" %in% got("not_translated")$key)
  expect_true(all(got("not_translated")$severity == "note"))
  expect_true(all(
    c(
      "survey:policy_notice_label",
      "survey:description",
      "survey:policy_error"
    ) %in%
      got("missing_from_file")$key
  ))
  expect_identical(got("other_survey")$severity, "note")
  expect_identical(
    p$severity,
    sort(factor(
      p$severity,
      levels = c("error", "warning", "note")
    )) |>
      as.character()
  )
  expect_identical(chk$counts[["ignored"]], 3L)
  expect_identical(chk$counts[["translated"]], 2L)
})

test_that("the Excel file detects a changed source by its hash", {
  skip_if_not_installed("openxlsx2")
  src <- tr_demo_path()
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "it", from = "en")
  # a changed source matters only for a text the file translates
  tr_fill_xlsx(xlsx, function(source, key) {
    if (key %in% c("survey:title", "survey:description")) "Nuovo" else NA
  })
  doc <- tr_read_doc(src)
  row <- xml2::xml_find_first(
    doc,
    "/document/surveys_languagesettings/rows/row[surveyls_language='en']"
  )
  tr_set_field(row, "surveyls_title", "A new title")
  changed <- tempfile(fileext = ".lss")
  tr_write_doc(doc, changed)
  p <- as.data.frame(check_translation_file(xlsx, changed))
  expect_identical(p$key[p$problem == "source_changed"], "survey:title")
})

test_that("apply_translation_file() warns when problems remain", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "<b>Titolo</b>" else NA
  })
  out <- tempfile(fileext = ".lss")
  msgs <- testthat::capture_messages(
    expect_warning(
      apply_translation_file(src, xlf, out),
      class = "lssdoc_translation_problems"
    )
  )
  expect_true(any(grepl("1 text translated", msgs, fixed = TRUE)))
  expect_true(file.exists(out))
})

test_that("print() summarizes the check and caps the problems", {
  chk <- tr_problem_check()
  out <- paste(cli::cli_fmt(print(chk)), collapse = "\n")
  expect_match(out, "translation check")
  expect_match(out, "more problem")
  full <- paste(cli::cli_fmt(print(chk, n = Inf)), collapse = "\n")
  expect_no_match(full, "more problem")
})

test_that("a new language on a file with carriage returns keeps every other line", {
  for (kind in c("crlf", "mixed")) {
    src <- tr_cr_path(kind)
    xlf <- tempfile(fileext = ".xlf")
    write_translation_file(src, xlf, to = "it", from = "en")
    expect_false(any(tr_bytes(xlf) == as.raw(0x0d)), info = kind)
    tr_fill_xliff(xlf, tr_prefix)
    out <- tempfile(fileext = ".lss")
    chk <- tr_apply_quiet(src, xlf, out)
    expect_identical(chk$n_errors + chk$n_warnings, 0L, info = kind)
    a <- tr_byte_lines(src)
    a <- a[!grepl("<additional_languages>", a, fixed = TRUE, useBytes = TRUE)]
    expect_true(tr_lines_kept(a, tr_byte_lines(out)), info = kind)
    expect_false(
      grepl(
        intToUtf8(0xe000),
        rawToChar(tr_bytes(out)),
        fixed = TRUE,
        useBytes = TRUE
      ),
      info = kind
    )
    expect_true("it" %in% read_lss(out)$languages, info = kind)
  }
})

test_that("an empty file applied to a file with carriage returns changes no byte", {
  for (kind in c("crlf", "mixed", "bom")) {
    src <- tr_cr_path(kind)
    xlf <- tempfile(fileext = ".xlf")
    write_translation_file(src, xlf, to = "de", from = "en")
    out <- tempfile(fileext = ".lss")
    chk <- tr_apply_quiet(src, xlf, out)
    expect_identical(chk$counts[["translated"]], 0L, info = kind)
    expect_identical(tr_bytes(out), tr_bytes(src), info = kind)
  }
})

test_that("only the texts that stay without translation are noted", {
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "Neuer Titel" else NA
  })
  chk <- check_translation_file(xlf, src)
  p <- as.data.frame(chk)
  same <- texts$key[texts$current == texts$source & tr_has_words(texts$source)]
  expect_setequal(p$key[p$problem == "not_translated"], same)
  expect_identical(chk$counts[["untranslated"]], length(same))
  expect_identical(chk$counts[["translated"]], 1L)
  expect_lt(length(same), nrow(texts) / 10)

  # a new language and an empty file: every text with words is noted
  write_translation_file(src, xlf, to = "it", from = "en")
  chk <- check_translation_file(xlf, src)
  p <- as.data.frame(chk)
  expect_identical(
    sum(p$problem == "not_translated"),
    sum(tr_has_words(texts$source))
  )
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
})

test_that("an XLIFF target that would repeat the source text is left empty", {
  # LimeSurvey fills a language it has just added with the texts of the base
  # language: a translation tool must count them as work to do.
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  xlf <- tempfile(fileext = ".xlf")
  todo <- sum(
    !tr_is_translated(texts$source, texts$current) &
      tr_has_words(texts$source)
  )
  expect_message(
    write_translation_file(src, xlf, to = "de", from = "en"),
    sprintf("%d without translation", todo),
    fixed = TRUE
  )
  doc <- xml2::read_xml(xlf)
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  target <- xml2::xml_find_first(units, "./*[local-name()='target']")
  empty <- !nzchar(xml2::xml_text(target))
  expect_identical(xml2::xml_attr(units, "id"), texts$key)
  expect_identical(
    xml2::xml_attr(target, "state") == "needs-translation",
    empty
  )
  absent <- is.na(texts$current) | !nzchar(trimws(texts$current))
  same <- !absent & texts$current == texts$source & tr_has_words(texts$source)
  expect_gt(sum(same), 0)
  expect_identical(empty, absent | same)

  # they are the texts the check notes as left without translation
  p <- as.data.frame(check_translation_file(xlf, src))
  expect_setequal(
    p$key[p$problem == "not_translated"],
    texts$key[empty & tr_has_words(texts$source)]
  )
})

test_that("the Excel file shows a copy of the source text as no translation", {
  skip_if_not_installed("openxlsx2")
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "de", from = "en")
  df <- openxlsx2::wb_to_df(
    xlsx,
    sheet = "Translation",
    convert = FALSE,
    detect_dates = FALSE
  )
  done <- tr_is_translated(texts$source, texts$current)
  expect_gt(sum(!done), 0)
  expect_identical(is.na(df[["current (de)"]]), !done)
  expect_identical(df[["current (de)"]][done], texts$current[done])
})

test_that("a source text copied into the target is no translation", {
  # Translation tools often write the source text in the targets they
  # leave untranslated.
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "Titolo" else source
  })
  chk <- check_translation_file(xlf, src)
  expect_identical(chk$counts[["translated"]], 1L)
  expect_identical(chk$counts[["ignored"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
})

test_that("tr_has_words() tells a text to translate from digits and markup", {
  expect_identical(
    tr_has_words(c(
      "1",
      "10-15",
      "{TOKEN:FIRSTNAME}",
      "<p>&nbsp;</p>",
      "<b>Oui</b>",
      "\u00e9t\u00e9",
      "5 (max)"
    )),
    c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE)
  )
})

test_that("a new language LimeSurvey does not know gives a warning", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  expect_warning(
    write_translation_file(src, xlf, to = "de-CH", from = "en"),
    class = "lssdoc_unknown_limesurvey_language"
  )
  expect_true(file.exists(xlf))
  p <- as.data.frame(check_translation_file(xlf, src))
  code <- p[p$problem == "unknown_language_code", , drop = FALSE]
  expect_identical(code$severity, "warning")
  expect_match(code$message, "de-informal", fixed = TRUE)
  expect_no_warning(write_translation_file(src, xlf, to = "it", from = "en"))
  p <- as.data.frame(check_translation_file(xlf, src))
  expect_false("unknown_language_code" %in% p$problem)
  expect_identical(tr_near_languages("pt-PT"), c("pt", "pt-BR"))
  expect_true(all(c("de", "en", "fr", "it") %in% LSS_LANGUAGES))
  expect_identical(anyDuplicated(LSS_LANGUAGES), 0L)
})

test_that("an XLIFF file tells a reworded source from other white space", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  doc <- xml2::read_xml(xlf, options = "NONET")
  rewrite <- function(key, source, target) {
    unit <- xml2::xml_find_first(
      doc,
      sprintf("//*[local-name()='trans-unit'][@resname='%s']", key)
    )
    s <- xml2::xml_find_first(unit, "./*[local-name()='source']")
    xml2::xml_text(s) <- source(xml2::xml_text(s))
    t <- xml2::xml_find_first(unit, "./*[local-name()='target']")
    xml2::xml_text(t) <- target
  }
  rewrite("survey:title", function(x) gsub(" ", "  \n ", x), "Titolo")
  rewrite("survey:description", function(x) paste(x, "and more"), "Testo")
  xml2::write_xml(doc, xlf)
  p <- as.data.frame(check_translation_file(xlf, src))
  expect_identical(p$key[p$problem == "source_changed"], "survey:description")
})
