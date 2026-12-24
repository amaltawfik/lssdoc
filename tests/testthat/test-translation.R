# End-to-end: write a file, fill it, apply it.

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
  skip_on_cran()
  tr_expect_new_language(tr_new_language(".xlf", tr_fill_xliff))
})

test_that("a new language is written from a filled Excel file", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  tr_expect_new_language(tr_new_language(".xlsx", tr_fill_xlsx))
})

test_that("quotas, assessments and attributes are translated", {
  skip_on_cran()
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
  skip_on_cran()
  for (f in c("demo_survey.lss", "audit_demo.lss")) {
    src <- system.file("extdata", f, package = "lssdoc")
    langs <- read_lss(src)$languages
    xlf <- tempfile(fileext = ".xlf")
    write_translation_file(src, xlf, to = langs[2], from = langs[1])
    # the file as it was written says nothing new
    out <- tempfile(fileext = ".lss")
    chk <- tr_apply_quiet(src, xlf, out)
    expect_identical(chk$counts[["translated"]], 0L)
    expect_identical(tr_bytes(out), tr_bytes(src), info = f)
    # an empty target leaves the current text
    tr_fill_xliff(xlf, function(source, key) "")
    chk <- tr_apply_quiet(src, xlf, out)
    expect_identical(chk$counts[["translated"]], 0L)
    expect_identical(tr_bytes(out), tr_bytes(src), info = f)
  }
})

test_that("a translation deleted in the file is noted and kept in the survey", {
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "" else NA
  })
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlf, out)
  p <- as.data.frame(chk)
  gone <- p[p$problem == "translation_deleted", , drop = FALSE]
  expect_identical(gone$key, "survey:title")
  expect_identical(gone$severity, "note")
  expect_identical(tr_bytes(out), tr_bytes(src))
})

test_that("a cell left as written does not replace a translation of the survey", {
  skip_on_cran()
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  # the German title is corrected in LimeSurvey after the file was written
  de_row <- "/document/surveys_languagesettings/rows/row[surveyls_language='de']"
  later <- tr_edited_copy(src, de_row, "surveyls_title", "Titel von heute")
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(later, xlf, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(tr_bytes(out), tr_bytes(later))

  # the translator changes the title too: the file wins, with a warning
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "Titel der Uebersetzerin" else NA
  })
  chk <- suppressWarnings(tr_apply_quiet(later, xlf, out))
  p <- as.data.frame(chk)
  hit <- p[p$problem == "translation_changed", , drop = FALSE]
  expect_identical(hit$key, "survey:title")
  expect_identical(hit$severity, "warning")
  expect_identical(chk$counts[["translated"]], 1L)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(
    after$current[after$key == "survey:title"],
    "Titel der Uebersetzerin"
  )

  # a file that lost the record of its targets is read as if every target
  # had been touched: the title of the file comes back, with a warning
  # that it replaces a translation of the survey
  write_translation_file(src, xlf, to = "de", from = "en")
  tr_drop_initial(xlf)
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
  chk <- suppressWarnings(tr_apply_quiet(later, xlf, out))
  expect_identical(chk$counts[["translated"]], 1L)
  p <- as.data.frame(chk)
  hit <- p[p$severity != "note", , drop = FALSE]
  expect_identical(hit$problem, "translation_replaced")
  expect_identical(hit$key, "survey:title")
  expect_identical(hit$severity, "warning")
})

test_that("a file applies to a copy of the survey that lacks the language", {
  skip_on_cran()
  src <- tr_demo_path()
  bare <- tr_without_language(src, "de")
  expect_false("de" %in% read_lss(bare)$languages)
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(bare, xlf, out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  before <- tr_texts(tr_read_doc(src), "en", "de")$texts
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(after$key, before$key)
  # every translation of the file is there, the rest holds the source text
  done <- tr_is_translated(before$source, before$current)
  expect_identical(after$current[done], before$current[done])
  expect_identical(after$current[!done], before$source[!done])
  expect_identical(
    chk$counts[["translated"]],
    sum(done & before$current != before$source)
  )
})

test_that("a text without a word needs no translator", {
  skip_on_cran()
  src <- tr_demo_path()
  # an answer that is a number in English
  aid <- "/document/answer_l10ns/rows/row[language='en'][answer='French']"
  one <- tr_edited_copy(src, aid, "answer", "1")
  texts <- tr_texts(tr_read_doc(one), "en", "it")$texts
  key <- texts$key[texts$source == "1"]
  expect_length(key, 1L)
  xlf_new <- tempfile(fileext = ".xlf")
  # a new language: the target comes filled in, and nothing is left to do
  expect_message(
    write_translation_file(one, xlf_new, to = "it", from = "en"),
    sprintf("%d without translation", nrow(texts) - 1L),
    fixed = TRUE
  )
  got <- tr_read_file(xlf_new)$table
  expect_identical(got$translation[got$key == key], "1")
  p <- as.data.frame(check_translation_file(xlf_new, one))
  expect_false(key %in% p$key)

  # a language the survey has, with this answer left empty: it is work to do
  de <- sprintf(
    "/document/answer_l10ns/rows/row[language='de'][aid='%s']",
    xml2::xml_text(xml2::xml_find_first(
      tr_read_doc(src),
      paste0(aid, "/aid"),
      ns = character()
    ))
  )
  empty <- tr_edited_copy(one, de, "answer", "")
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(empty, xlf, to = "de", from = "en")
  got <- tr_read_file(xlf)$table
  expect_identical(got$translation[got$key == key], "")
  p <- as.data.frame(check_translation_file(xlf, empty))
  note <- p[p$key %in% key, , drop = FALSE]
  expect_identical(note$problem, "not_translated")
  expect_match(note$message, "stays empty", fixed = TRUE)
  tr_fill_xliff(xlf, function(source, key) if (source == "1") "1" else NA)
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(empty, xlf, out)
  expect_identical(chk$counts[["translated"]], 1L)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(after$current[after$key == key], "1")
})

test_that("an existing language: three corrections change nothing else", {
  skip_on_cran()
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
  skip_on_cran()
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
  expect_error(
    apply_translation_file(src, xlf, NA_character_),
    class = "lssdoc_bad_path"
  )
  expect_error(
    tr_check_pair("en", "en", list(languages = "en"), file = "a.xlf"),
    class = "lssdoc_same_language"
  )
  # languages the survey cannot take, given by the caller or by the file
  expect_error(
    check_translation_file(xlf, src, from = "xx"),
    class = "lssdoc_unknown_language"
  )
  expect_error(
    check_translation_file(xlf, src, to = "fr"),
    class = "lssdoc_same_language"
  )
  doc <- xml2::read_xml(xlf)
  file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
  ns <- c(lssdoc = TR_LSSDOC_NS)
  xml2::xml_set_attr(file, "lssdoc:from", "xx", ns = ns)
  xml2::write_xml(doc, xlf)
  expect_error(
    check_translation_file(xlf, src),
    class = "lssdoc_unknown_language"
  )
  xml2::xml_set_attr(file, "lssdoc:from", "en", ns = ns)
  xml2::xml_set_attr(file, "lssdoc:to", "en", ns = ns)
  xml2::write_xml(doc, xlf)
  expect_error(check_translation_file(xlf, src), class = "lssdoc_same_language")
})

test_that("two paths that differ by their case are one file on Windows", {
  expect_identical(
    tr_path_key("Dir/File.LSS", windows = TRUE),
    tolower(tr_path_key("Dir/File.LSS", windows = FALSE))
  )
  expect_match(
    tr_path_key("Dir/File.LSS", windows = FALSE),
    "File.LSS",
    fixed = TRUE
  )
})

test_that("an output that cannot be written gives one error", {
  skip_on_cran()
  src <- tr_demo_path()
  dir <- tempfile("tr_out_")
  dir.create(dir)
  xlf <- file.path(dir, "t.xlf")
  write_translation_file(src, xlf, to = "it")
  # a folder that does not exist
  expect_error(
    write_translation_file(src, file.path(dir, "none", "t.xlf"), to = "it"),
    class = "lssdoc_cannot_write"
  )
  expect_error(
    apply_translation_file(src, xlf, file.path(dir, "none", "out.lss")),
    class = "lssdoc_cannot_write"
  )
  # a folder under the name of the file: nothing is written inside it
  for (name in c("folder.xlf", "folder.xlsx")) {
    folder <- file.path(dir, name)
    dir.create(folder)
    expect_error(
      write_translation_file(src, folder, to = "it"),
      class = "lssdoc_cannot_write"
    )
    expect_length(list.files(folder), 0L)
  }
  folder <- file.path(dir, "folder.lss")
  dir.create(folder)
  expect_error(
    apply_translation_file(src, xlf, folder),
    class = "lssdoc_cannot_write"
  )
  # a write that fails, as on a file left open in Excel: one error, which
  # keeps the cause, and no warning beside it
  out <- file.path(dir, "locked.lss")
  err <- expect_no_warning(expect_error(
    tr_save(out, function(p) {
      warning("Permission denied")
      stop("cannot open the connection")
    }),
    class = "lssdoc_cannot_write"
  ))
  expect_match(conditionMessage(err$parent), "cannot open the connection")
  # the warnings of a write that succeeds are passed on
  expect_warning(
    tr_save(out, function(p) {
      warning("kept")
      writeLines("a", p)
    }),
    "kept"
  )
  expect_true(file.exists(out))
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

test_that("a line without a key is ignored, a line without a source is applied", {
  texts <- data.frame(
    key = "a",
    source = "Yes",
    current = NA_character_,
    stringsAsFactors = FALSE
  )
  tab <- data.frame(
    key = c("", "a"),
    source = "",
    translation = c("Oui", "Sim"),
    comment = "",
    hash = NA_character_,
    initial = NA_character_,
    confirmed = TRUE,
    stringsAsFactors = FALSE
  )
  meta <- list(to = "pt", from = "en", sid = NA)
  got <- tr_check_table(texts, tab, meta, list(languages = "en", sid = NA))
  p <- got$problems
  expect_identical(p$problem[p$severity == "error"], "unknown_key")
  expect_true(is.na(p$key[p$problem == "unknown_key"]))
  expect_false("source_changed" %in% p$problem)
  expect_identical(got$values, c(a = "Sim"))
})

test_that("the Excel file detects a changed source by its hash", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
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
  skip_on_cran()
  chk <- tr_problem_check()
  out <- paste(cli::cli_fmt(print(chk)), collapse = "\n")
  expect_match(out, "translation check")
  expect_match(out, "more problem")
  full <- paste(cli::cli_fmt(print(chk, n = Inf)), collapse = "\n")
  expect_no_match(full, "more problem")
})

test_that("a new language on a file with carriage returns keeps every other line", {
  skip_on_cran()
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
  skip_on_cran()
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
  skip_on_cran()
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
  # the other targets hold the translation of the survey, and each unit
  # records the text its target started with
  expect_identical(xml2::xml_text(target)[!empty], texts$current[!empty])
  expect_identical(
    xml2::xml_attr(units, "lssdoc:initial", ns = c(lssdoc = TR_LSSDOC_NS)),
    tr_hash(xml2::xml_text(target))
  )

  # they are the texts the check notes as left without translation
  p <- as.data.frame(check_translation_file(xlf, src))
  expect_setequal(
    p$key[p$problem == "not_translated"],
    texts$key[empty & tr_has_words(texts$source)]
  )
})

test_that("the Excel file shows a copy of the source text as no translation", {
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "de", from = "en")
  df <- tr_xlsx_sheet(xlsx)
  done <- tr_is_translated(texts$source, texts$current)
  expect_gt(sum(!done), 0)
  expect_identical(is.na(df[["Translation (de)"]]), !done)
  # a cell shows its text without its paragraph and line break tags, and
  # reads back as the text of the survey
  expect_identical(
    tr_read_file(xlsx)$table$translation[done],
    texts$current[done]
  )
  # the hidden column keeps the text each cell started with
  expect_identical(df[["initial"]], df[["Translation (de)"]])
})

test_that("a source text copied into the target is no translation", {
  skip_on_cran()
  # Translation tools often write the source text in the targets they
  # leave untranslated: with no state, with the state of a new text, or
  # with the state the file was written with.
  src <- tr_demo_path()
  for (state in list(NULL, "new", NA)) {
    xlf <- tempfile(fileext = ".xlf")
    write_translation_file(src, xlf, to = "it", from = "en")
    tr_fill_xliff(
      xlf,
      function(source, key) if (key == "survey:title") "Titolo" else source,
      state = state
    )
    chk <- check_translation_file(xlf, src)
    expect_identical(chk$counts[["translated"]], 1L)
    expect_identical(chk$counts[["same_as_source"]], 0L)
    expect_identical(chk$counts[["ignored"]], 0L)
    expect_identical(chk$n_errors + chk$n_warnings, 0L)
    # each copy is a text left without translation, and the note says why
    p <- as.data.frame(chk)
    expect_identical(sum(p$problem == "not_translated"), nrow(p))
    expect_identical(nrow(p), chk$counts[["untranslated"]])
    expect_true(all(grepl("not marked as translated", p$message, fixed = TRUE)))
  }
})

test_that("a source text a tool wrote in a target reads as an empty target", {
  skip_on_cran()
  # the translator emptied the German title in a tool, which wrote the
  # source text in its place
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  tr_fill_xliff(
    xlf,
    function(source, key) if (key == "survey:title") source else NA,
    state = "new"
  )
  run <- tr_run(src, xlf)
  p <- as.data.frame(run$check)
  title <- p[p$key %in% "survey:title", , drop = FALSE]
  expect_identical(title$problem, "translation_deleted")
  expect_match(title$message, "source text in place of the translation")
  expect_identical(run$check$counts[["translated"]], 0L)
  expect_length(run$values, 0L)

  # a file written before the survey had Italian, its targets filled with
  # the source texts by a tool: the Italian the survey has now is kept, and
  # nothing was deleted
  res <- tr_new_language(".xlf", tr_fill_xliff)
  write_translation_file(res$src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, function(source, key) source, state = NULL)
  run <- tr_run(res$out, xlf)
  expect_identical(nrow(as.data.frame(run$check)), 0L)
  expect_identical(run$check$counts[["translated"]], 0L)
  expect_identical(run$check$counts[["untranslated"]], 0L)
  expect_length(run$values, 0L)
})

test_that("an XLIFF target that repeats the source text is a translation by its state", {
  skip_on_cran()
  # a text that reads the same in both languages, which the translator
  # confirmed in a translation tool
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "it")$texts
  words <- tr_has_words(texts$source)
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:title") "Titolo" else source
  })
  chk <- check_translation_file(xlf, src)
  expect_identical(chk$counts[["translated"]], sum(words))
  expect_identical(chk$counts[["same_as_source"]], sum(words) - 1L)
  expect_identical(chk$counts[["untranslated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  p <- as.data.frame(chk)
  expect_identical(unique(p$problem), "same_as_source")
  expect_identical(unique(p$severity), "note")
  expect_setequal(p$key, setdiff(texts$key[words], "survey:title"))
  # the two summaries give the number of these texts
  said <- sprintf("(%d the same as the source text)", sum(words) - 1L)
  squish <- function(x) gsub("[[:space:]]+", " ", paste(x, collapse = " "))
  expect_match(squish(cli::cli_fmt(print(chk))), said, fixed = TRUE)
  out <- tempfile(fileext = ".lss")
  msgs <- testthat::capture_messages(apply_translation_file(src, xlf, out))
  expect_match(squish(msgs), said, fixed = TRUE)
  # the new language holds the title of the file and the source texts
  after <- tr_texts(tr_read_doc(out), "en", "it")$texts
  title <- after$key == "survey:title"
  expect_identical(after$current[title], "Titolo")
  expect_identical(after$current[!title], after$source[!title])

  # an approved unit says the same, whatever the state of its target
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, function(source, key) source, state = NULL)
  doc <- xml2::read_xml(xlf)
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  xml2::xml_set_attr(units, "approved", "yes")
  xml2::write_xml(doc, xlf)
  chk <- check_translation_file(xlf, src)
  expect_identical(chk$counts[["same_as_source"]], sum(words))
  expect_identical(chk$counts[["untranslated"]], 0L)
  # no count in the summary of a file that has none
  write_translation_file(src, xlf, to = "it", from = "en")
  chk <- check_translation_file(xlf, src)
  expect_no_match(squish(cli::cli_fmt(print(chk))), "the same as the source")
})

test_that("an Excel cell that repeats the source text is a translation", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  title <- "survey:title"
  expect_true(tr_is_translated(
    texts$source[texts$key == title],
    texts$current[texts$key == title]
  ))
  # the texts German lacks, some of them copies of the English ones
  todo <- texts$key[
    !tr_is_translated(texts$source, texts$current) & tr_has_words(texts$source)
  ]
  expect_gt(length(todo), 0)
  # the translator writes them as they are in English, and replaces the
  # German title with the English one
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "de", from = "en")
  tr_fill_xlsx(xlsx, function(source, key) {
    if (key %in% c(todo, title)) source else NA
  })
  expect_true(all(tr_read_file(xlsx)$table$confirmed))
  chk <- check_translation_file(xlsx, src)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$counts[["translated"]], length(todo) + 1L)
  expect_identical(chk$counts[["same_as_source"]], length(todo) + 1L)
  expect_identical(chk$counts[["untranslated"]], 0L)
  p <- as.data.frame(chk)
  expect_identical(unique(p$problem), "same_as_source")
  expect_setequal(p$key, c(todo, title))
  expect_identical(
    unique(p$message),
    "The translation is the same as the source text."
  )
  # only what the survey does not hold yet is written
  out <- tempfile(fileext = ".lss")
  tr_apply_quiet(src, xlsx, out)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  given <- after$key %in% c(todo, title)
  expect_identical(after$current[given], after$source[given])
  expect_identical(after$current[!given], texts$current[!given])
})

test_that("a copy of the source text is one, white space apart", {
  skip_on_cran()
  src <- tr_demo_path()
  texts <- tr_texts(tr_read_doc(src), "en", "it")$texts
  keys <- texts$key[grepl(" ", texts$source, fixed = TRUE)][1:2]
  # a copy that lost its ends or gained spaces, as a paste or a tool leaves it
  copy <- function(source, key) {
    if (key == keys[1]) {
      paste0("  ", source, "\n")
    } else if (key == keys[2]) {
      gsub(" ", "  ", source, fixed = TRUE)
    } else {
      NA
    }
  }
  # left by a tool: no translation
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, copy, state = NULL)
  chk <- check_translation_file(xlf, src)
  expect_identical(chk$counts[["translated"]], 0L)
  p <- as.data.frame(chk)
  expect_true(all(keys %in% p$key[p$problem == "not_translated"]))
  expect_false("same_as_source" %in% p$problem)
  # given as a translation: the same text, and nothing to write, since the
  # new language receives the source text of the survey
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, copy)
  run <- tr_run(src, xlf)
  expect_identical(run$check$counts[["translated"]], 2L)
  expect_identical(run$check$counts[["same_as_source"]], 2L)
  p <- as.data.frame(run$check)
  expect_setequal(p$key[p$problem == "same_as_source"], keys)
  expect_length(run$values, 0L)
  # the survey side follows the same rule
  expect_false(tr_is_translated("Yes or no", "Yes  or no\n"))
  expect_true(tr_is_translated("Yes or no", "Ja oder nein"))
})

test_that("a copy of a source text the survey has changed since follows its state", {
  skip_on_cran()
  src <- tr_demo_path()
  en_row <- "/document/surveys_languagesettings/rows/row[surveyls_language='en']"
  later <- tr_edited_copy(src, en_row, "surveyls_title", "A new title")
  copy <- function(source, key) if (key == "survey:title") source else NA
  # a tool wrote the source text in the target, then the survey changed it:
  # no translation
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, copy, state = NULL)
  chk <- check_translation_file(xlf, later)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  p <- as.data.frame(chk)
  expect_identical(p$problem[p$key %in% "survey:title"], "not_translated")
  # the translator gave the text as a translation: it is one of the older
  # source text, applied with a warning as any other
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, copy)
  chk <- check_translation_file(xlf, later)
  expect_identical(chk$counts[["translated"]], 1L)
  expect_identical(chk$counts[["same_as_source"]], 0L)
  p <- as.data.frame(chk)
  expect_identical(p$problem[p$key %in% "survey:title"], "source_changed")
})

test_that("the languages can be given when a translation tool rewrote them", {
  skip_on_cran()
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en")
  tr_fill_xliff(xlf, tr_prefix)
  # a tool writes "en-US" and "it-IT", and may drop the attributes of lssdoc
  rewritten <- function(keep) {
    doc <- xml2::read_xml(xlf)
    file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
    xml2::xml_set_attr(file, "source-language", "en-US")
    xml2::xml_set_attr(file, "target-language", "it-IT")
    if (!keep) {
      ns <- c(lssdoc = TR_LSSDOC_NS)
      xml2::xml_set_attr(file, "lssdoc:from", NULL, ns = ns)
      xml2::xml_set_attr(file, "lssdoc:to", NULL, ns = ns)
    }
    out <- tempfile(fileext = ".xlf")
    xml2::write_xml(doc, out)
    out
  }
  # the file keeps the codes of the survey in attributes of its own
  chk <- check_translation_file(rewritten(keep = TRUE), src)
  expect_identical(c(chk$from, chk$to), c("en", "it"))
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  # without them the codes of the tool are read, and the error says what to do
  lost <- rewritten(keep = FALSE)
  expect_error(
    check_translation_file(lost, src),
    class = "lssdoc_unknown_language"
  )
  expect_error(check_translation_file(lost, src), "translation tool")
  chk <- check_translation_file(lost, src, from = "en")
  expect_identical(c(chk$from, chk$to), c("en", "it-IT"))
  p <- as.data.frame(chk)
  code <- p[p$severity == "warning", , drop = FALSE]
  expect_identical(code$problem, "unknown_language_code")
  expect_match(code$message, "argument `to`", fixed = TRUE)
  chk <- check_translation_file(lost, src, to = "it", from = "en")
  expect_identical(c(chk$from, chk$to), c("en", "it"))
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, lost, out, to = "it", from = "en")
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_true("it" %in% read_lss(out)$languages)
  expect_false("it-IT" %in% read_lss(out)$languages)

  # a code the caller gives is not one a tool rewrote
  err <- tryCatch(
    check_translation_file(lost, src, from = "pt"),
    error = function(e) e
  )
  expect_s3_class(err, "lssdoc_unknown_language")
  expect_no_match(conditionMessage(err), "translation tool")
  p <- as.data.frame(check_translation_file(
    lost,
    src,
    to = "it-IT",
    from = "en"
  ))
  code <- p[p$problem == "unknown_language_code", , drop = FALSE]
  expect_identical(nrow(code), 1L)
  expect_no_match(code$message, "argument `to`", fixed = TRUE)
  # and it is a language code
  expect_error(
    check_translation_file(lost, src, to = "italian!"),
    class = "lssdoc_bad_language"
  )
  expect_error(
    apply_translation_file(src, lost, out, from = 1),
    class = "lssdoc_bad_language"
  )
})

test_that("a text without a word follows the file, or the source of the survey", {
  skip_on_cran()
  src <- tr_demo_path()
  aid <- xml2::xml_text(xml2::xml_find_first(
    tr_read_doc(src),
    "/document/answer_l10ns/rows/row[language='en'][answer='French']/aid",
    ns = character()
  ))
  row <- function(lang) {
    sprintf(
      "/document/answer_l10ns/rows/row[language='%s'][aid='%s']",
      lang,
      aid
    )
  }
  # an answer that is a number, written another way in German
  one <- tr_edited_copy(src, row("en"), "answer", "1.5")
  one <- tr_edited_copy(one, row("de"), "answer", "1,5")
  texts <- tr_texts(tr_read_doc(one), "en", "de")$texts
  key <- texts$key[texts$source == "1.5"]
  expect_length(key, 1L)
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(one, xlf, to = "de", from = "en")
  got <- tr_read_file(xlf)$table
  expect_identical(got$translation[got$key == key], "1,5")
  # applied to a copy of the survey without German: the number of the file
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(tr_without_language(one, "de"), xlf, out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(after$current[after$key == key], "1,5")

  # a new language: the target starts with the source text. The survey
  # changes the number afterwards, and the new language receives the new
  # one, whether the file kept its record or not
  later <- tr_edited_copy(one, row("en"), "answer", "2.5")
  for (keep_record in c(TRUE, FALSE)) {
    xlf_it <- tempfile(fileext = ".xlf")
    write_translation_file(one, xlf_it, to = "it", from = "en")
    if (!keep_record) {
      tr_drop_initial(xlf_it)
    }
    chk <- tr_apply_quiet(later, xlf_it, out)
    expect_identical(chk$n_errors + chk$n_warnings, 0L)
    after <- tr_texts(tr_read_doc(out), "en", "it")$texts
    expect_identical(after$current[after$key == key], "2.5")
  }
})

test_that("tr_shown() gives the text a translation cell starts with", {
  expect_identical(tr_shown("Title", "Titel"), "Titel")
  # a copy of the source text, or no text, is no translation
  expect_identical(tr_shown("Title", "Title"), "")
  expect_identical(tr_shown("Title", NA_character_), "")
  expect_identical(tr_shown("Title", " "), "")
  # a number: the new row will hold it, an empty row stays to fill in
  expect_identical(tr_shown("10", NA_character_), "10")
  expect_identical(tr_shown("10", ""), "")
  expect_identical(tr_shown("10", "10"), "10")
  expect_identical(tr_shown(character(0), character(0)), character(0))
})

test_that("tr_type_labels() names every type in the five languages", {
  types <- unique(tr_texts(tr_read_doc(tr_rich_path()), "en", "de")$texts$type)
  expect_true(all(
    c("title", "group_name", "question", "answer", "attribute:rank_title") %in%
      types
  ))
  for (lang in c("en", "fr", "de", "es", "it")) {
    labels <- tr_type_labels(types, lss_chrome_strings(lang))
    expect_false(anyNA(labels), info = lang)
    # no type is left as its identifier
    expect_false(any(labels == types), info = lang)
  }
  en <- lss_chrome_strings("en")
  expect_identical(
    tr_type_labels(
      c(
        "answer",
        "answer_scale:1",
        "subquestion_column",
        "attribute:prefix",
        "attribute:other_replace_text",
        "attribute:made_up",
        "email_invite_subj",
        "email_admin_responses",
        "email_made_up"
      ),
      en
    ),
    c(
      "Answer option",
      "Answer option (scale 2)",
      "Column",
      "Prefix",
      "Label of \"Other\"",
      "Setting: made_up",
      "Invitation e-mail: subject",
      "Detailed admin notification: text",
      "email_made_up"
    )
  )
  expect_identical(tr_type_labels(character(0), en), character(0))
})

test_that("the labels of the file follow chrome_lang, and the file reads back", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  xlsx <- tempfile(fileext = ".xlsx")
  for (lang in c("en", "fr", "de", "es", "it")) {
    chrome <- lss_chrome_strings(lang)
    write_translation_file(
      src,
      xlsx,
      to = "it",
      from = "en",
      chrome_lang = lang
    )
    df <- tr_xlsx_sheet(xlsx)
    expect_identical(
      names(df)[1:5],
      c(
        chrome$meta_type,
        chrome$form_code,
        paste(chrome$tr_source, "(en)"),
        paste(chrome$tr_translation, "(it)"),
        chrome$item_comment
      ),
      info = lang
    )
    expect_identical(df[[1]][1], chrome$form_title, info = lang)
    expect_identical(
      unname(openxlsx2::wb_get_sheet_names(openxlsx2::wb_load(xlsx)))[1:2],
      c(chrome$tr_translation, chrome$tr_sheet_readme),
      info = lang
    )
    tr_fill_xlsx(xlsx, tr_prefix)
    chk <- check_translation_file(xlsx, src)
    expect_identical(chk$counts[["translated"]], nrow(df), info = lang)
    expect_identical(chk$n_errors + chk$n_warnings, 0L, info = lang)
  }
  # the labels follow the source language, English when lssdoc has none
  write_translation_file(src, xlsx, to = "it")
  expect_identical(names(tr_xlsx_sheet(xlsx))[4], "Traduction (it)")
  write_translation_file(src, xlsx, to = "it", from = "es", chrome_lang = NULL)
  expect_identical(names(tr_xlsx_sheet(xlsx))[4], "Traducci\u00f3n (it)")
  expect_error(
    write_translation_file(src, xlsx, to = "it", chrome_lang = "ja"),
    class = "lssdoc_bad_chrome_lang"
  )
  # the note of an XLIFF unit says what the text is
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "it", from = "en", chrome_lang = "fr")
  notes <- xml2::xml_text(xml2::xml_find_all(
    xml2::read_xml(xlf),
    "//*[local-name()='note']"
  ))
  expect_identical(notes[1], "Titre")
  expect_true("Question [respondentrole]" %in% notes)
  expect_true("Modalit\u00e9 de r\u00e9ponse [respondentrole / ST]" %in% notes)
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
  skip_on_cran()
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
