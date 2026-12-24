# write_translation_file(previous = ): a new file for a new version of the
# survey, from a file filled in for an earlier one.

# The demo survey without one of its answer options, found by its English
# text.
tr_without_answer <- function(path, text) {
  doc <- tr_read_doc(path)
  row <- xml2::xml_find_first(
    doc,
    sprintf(
      "/document/answer_l10ns/rows/row[language='en'][answer='%s']",
      text
    ),
    ns = character()
  )
  stopifnot(!inherits(row, "xml_missing"))
  aid <- xml2::xml_text(xml2::xml_child(row, "aid"))
  for (section in c("answer_l10ns", "answers")) {
    xml2::xml_remove(xml2::xml_find_all(
      doc,
      sprintf("/document/%s/rows/row[aid='%s']", section, aid),
      ns = character()
    ))
  }
  out <- tempfile(fileext = ".lss")
  tr_write_doc(doc, out)
  out
}

# Write a comment in the cells of some keys of an Excel file.
tr_comment_xlsx <- function(path, comments, sheet = 1L) {
  df <- tr_xlsx_sheet(path, sheet)
  rows <- match(names(comments), df$key) + 1L
  stopifnot(!anyNA(rows))
  wb <- openxlsx2::wb_load(path)
  for (i in seq_along(rows)) {
    wb$add_data(
      sheet = sheet,
      x = comments[[i]],
      start_col = 5,
      start_row = rows[i],
      col_names = FALSE
    )
  }
  wb$save(path, overwrite = TRUE)
  invisible(path)
}

# The messages of a call, on one line each: cli breaks long lines.
tr_said <- function(expr) {
  gsub("[[:space:]]+", " ", testthat::capture_messages(expr))
}

# The translation the end-to-end tests type: the source prefixed, and the
# title kept as the source text, as for a name that reads the same in both
# languages.
tr_fill_pt <- function(source, key) {
  if (key == "survey:title") source else paste0("[pt] ", source)
}

en_row <- "/document/surveys_languagesettings/rows/row[surveyls_language='en']"

# A file filled in for Portuguese, with two comments, and the survey whose
# English description has changed since.
tr_previous_fixture <- function() {
  src <- tr_demo_path()
  x1 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(src, x1, to = "pt", from = "en"))
  tr_fill_xlsx(x1, tr_fill_pt)
  tr_comment_xlsx(
    x1,
    c("survey:welcometext" = "Check the tone", "survey:endtext" = "Short")
  )
  later <- tr_edited_copy(
    src,
    en_row,
    "surveyls_description",
    "A new description"
  )
  list(src = src, x1 = x1, later = later)
}

test_that("a new file keeps the translations, the comments and the texts that read as the source", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  f <- tr_previous_fixture()
  x2 <- tempfile(fileext = ".xlsx")
  said <- tr_said(write_translation_file(f$later, x2, previous = f$x1))
  expect_true(any(grepl(
    "215 translations kept, 1 to check because the source text changed",
    said,
    fixed = TRUE
  )))
  old <- tr_read_file(f$x1)$table
  new <- tr_read_file(x2)$table
  expect_identical(new$key, old$key)
  # every translation comes back, the title that reads as the source text
  # too, which a survey cannot record
  expect_true(all(nzchar(new$translation)))
  expect_identical(
    new$translation[new$key == "survey:title"],
    old$source[old$key == "survey:title"]
  )
  same <- new$key != "survey:description"
  expect_identical(new$translation[same], old$translation[same])
  expect_identical(new$comment[new$comment != ""], c("Check the tone", "Short"))
  # the description is to check: it keeps the hash of the source text its
  # translation was made for
  expect_identical(new$key[!is.na(new$basis)], "survey:description")
  expect_identical(
    new$basis[new$key == "survey:description"],
    old$hash[old$key == "survey:description"]
  )
  expect_identical(
    new$translation[new$key == "survey:description"],
    old$translation[old$key == "survey:description"]
  )
  # the source language comes from the previous file, not from the base
  # language of the survey
  expect_identical(tr_read_file(x2)$meta$from, "en")
})

test_that("a translation made for an earlier source text is checked until it is revised", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  f <- tr_previous_fixture()
  x2 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(f$later, x2, previous = f$x1))
  changed <- function(chk) {
    p <- chk$problems
    p$key[p$problem == "source_changed"]
  }
  chk <- check_translation_file(x2, f$later)
  expect_identical(changed(chk), "survey:description")
  expect_match(
    chk$problems$message[chk$problems$problem == "source_changed"],
    "since this translation was made"
  )
  expect_identical(chk$counts$same_as_source, 1L)
  out <- tempfile(fileext = ".lss")
  expect_warning(
    tr_apply_quiet(f$later, x2, out),
    class = "lssdoc_translation_problems"
  )
  # the next file still says it, as long as nobody revised the translation
  x3 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(f$later, x3, previous = x2))
  expect_identical(
    tr_read_file(x3)$table$key[!is.na(tr_read_file(x3)$table$basis)],
    "survey:description"
  )
  # the translator changes the translation
  typed <- tempfile(fileext = ".xlsx")
  tr_fill_xlsx(
    x2,
    function(source, key) {
      if (key == "survey:description") "[pt] revised" else NA
    },
    out = typed
  )
  expect_length(changed(check_translation_file(typed, f$later)), 0L)
  # or confirms it by writing OK in its comment, which is then spent
  ok <- tempfile(fileext = ".xlsx")
  file.copy(x2, ok)
  tr_comment_xlsx(ok, c("survey:description" = "ok"))
  expect_length(changed(check_translation_file(ok, f$later)), 0L)
  read <- tr_read_file(ok)$table
  expect_true(all(is.na(read$basis)))
  expect_identical(read$comment[read$key == "survey:description"], "")
  x4 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(f$later, x4, previous = ok))
  expect_true(all(is.na(tr_read_file(x4)$table$basis)))
})

test_that("a new text comes empty and a text the survey no longer has is left out", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  before <- tr_without_answer(src, "Teacher or researcher")
  after <- tr_without_answer(src, "Student")
  x1 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(before, x1, to = "pt", from = "en"))
  tr_fill_xlsx(x1, tr_fill_pt)
  x2 <- tempfile(fileext = ".xlsx")
  said <- tr_said(write_translation_file(after, x2, previous = x1))
  expect_true(any(grepl(
    "1 new text, 1 text no longer in the survey",
    said,
    fixed = TRUE
  )))
  old <- tr_read_file(x1)$table
  new <- tr_read_file(x2)$table
  expect_false("answer:respondentrole:0:ST" %in% new$key)
  expect_identical(
    new$translation[new$key == "answer:respondentrole:0:TE"],
    ""
  )
  kept <- intersect(old$key, new$key)
  expect_identical(
    new$translation[match(kept, new$key)],
    old$translation[match(kept, old$key)]
  )
  expect_true(all(is.na(new$basis)))
})

test_that("a translation of the survey and one of the previous file follow the rule of apply", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  de_row <- "/document/surveys_languagesettings/rows/row[surveyls_language='de']"
  x1 <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(src, x1, to = "de", from = "en"))
  # the translator changes the title and leaves the description
  tr_fill_xlsx(
    x1,
    function(source, key) if (key == "survey:title") "Neuer Titel" else NA
  )
  # then the description is corrected in LimeSurvey
  later <- tr_edited_copy(
    src,
    de_row,
    "surveyls_description",
    "Korrigiert"
  )
  x2 <- tempfile(fileext = ".xlsx")
  said <- tr_said(write_translation_file(later, x2, previous = x1))
  expect_true(any(grepl(
    "1 translation of the survey kept in place of the file",
    said,
    fixed = TRUE
  )))
  new <- tr_read_file(x2)$table
  expect_identical(new$translation[new$key == "survey:title"], "Neuer Titel")
  expect_identical(
    new$translation[new$key == "survey:description"],
    "Korrigiert"
  )
  expect_true(all(is.na(new$basis)))
})

test_that("the XLIFF file marks a translation to check by its state", {
  skip_on_cran()
  src <- tr_demo_path()
  xlf1 <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(src, xlf1, to = "pt", from = "en"))
  tr_fill_xliff(xlf1, tr_fill_pt)
  # a note of the translator
  doc <- xml2::read_xml(xlf1)
  unit <- function(doc, key) {
    xml2::xml_find_first(
      doc,
      sprintf("//*[local-name()='trans-unit'][@resname='%s']", key)
    )
  }
  remark <- xml2::xml_add_child(unit(doc, "survey:welcometext"), "note")
  xml2::xml_text(remark) <- "Check the tone"
  xml2::write_xml(doc, xlf1)
  later <- tr_edited_copy(
    src,
    en_row,
    "surveyls_description",
    "A new description"
  )
  xlf2 <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(later, xlf2, previous = xlf1))
  doc <- xml2::read_xml(xlf2)
  target <- function(key) {
    xml2::xml_find_first(unit(doc, key), "./*[local-name()='target']")
  }
  expect_identical(
    xml2::xml_attr(target("survey:description"), "state"),
    "needs-review-translation"
  )
  expect_identical(
    xml2::xml_attr(target("survey:title"), "state"),
    "translated"
  )
  read <- tr_read_file(xlf2)$table
  expect_identical(read$key[!is.na(read$basis)], "survey:description")
  expect_identical(
    read$translation[read$key == "survey:title"],
    read$source[read$key == "survey:title"]
  )
  # the note of the translator comes back as a comment
  expect_identical(read$comment[read$comment != ""], "Check the tone")
  chk <- check_translation_file(xlf2, later)
  expect_identical(
    chk$problems$key[chk$problems$problem == "source_changed"],
    "survey:description"
  )
  # a translation tool marks it as translated
  xml2::xml_set_attr(target("survey:description"), "state", "translated")
  xml2::write_xml(doc, xlf2)
  chk <- check_translation_file(xlf2, later)
  expect_false("source_changed" %in% chk$problems$problem)
})

test_that("several previous files, or a file of several languages, give the languages", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_demo_path()
  both <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(
    src,
    both,
    to = c("pt", "it"),
    from = "en"
  ))
  tr_fill_xlsx(both, tr_fill_pt, sheet = 1L)
  tr_fill_xlsx(both, tr_prefix, sheet = 2L)
  later <- tr_edited_copy(
    src,
    en_row,
    "surveyls_description",
    "A new description"
  )
  # one file of two sheets, the languages taken from the previous file
  again <- tempfile(fileext = ".xlsx")
  said <- tr_said(write_translation_file(later, again, previous = both))
  expect_true(any(grepl("one sheet per language", said, fixed = TRUE)))
  expect_length(grep("1 to check", said, fixed = TRUE), 2L)
  units <- tr_read_units(again)
  expect_identical(
    vapply(units, function(u) u$meta$to, character(1)),
    c("pt", "it")
  )
  for (u in units) {
    expect_identical(u$table$key[!is.na(u$table$basis)], "survey:description")
  }
  # one language only, in a file of its own
  it <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(
    later,
    it,
    to = "it",
    previous = both
  ))
  read <- tr_read_file(it)$table
  expect_identical(
    read$translation[read$key == "survey:welcometext"],
    units[[2]]$table$translation[units[[2]]$table$key == "survey:welcometext"]
  )
  # a later file takes the place of an earlier one for a text it translates
  pt <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(src, pt, to = "pt", from = "en"))
  tr_fill_xlsx(
    pt,
    function(source, key) if (key == "survey:endtext") "[pt] fim" else NA
  )
  last <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(
    later,
    last,
    to = "pt",
    previous = c(both, pt)
  ))
  read <- tr_read_file(last)$table
  typed <- tr_read_file(pt)$table
  expect_identical(
    read$translation[read$key == "survey:endtext"],
    typed$translation[typed$key == "survey:endtext"]
  )
  expect_true(startsWith(
    read$translation[read$key == "survey:welcometext"],
    "[pt] "
  ))
})

test_that("the previous files and the paths are checked", {
  skip_on_cran()
  src <- tr_demo_path()
  xlf <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(src, xlf, to = "pt", from = "en"))
  expect_error(
    write_translation_file(src, tempfile(fileext = ".xlf")),
    class = "lssdoc_bad_language"
  )
  expect_error(
    write_translation_file(src, xlf, previous = xlf),
    class = "lssdoc_bad_output"
  )
  expect_error(
    write_translation_file(
      src,
      tempfile(fileext = ".xlf"),
      from = "fr",
      previous = xlf
    ),
    class = "lssdoc_bad_language"
  )
  expect_error(
    write_translation_file(src, tempfile(fileext = ".xlf"), previous = 1),
    class = "lssdoc_bad_path"
  )
  expect_error(
    write_translation_file(
      src,
      tempfile(fileext = ".xlf"),
      previous = tempfile(fileext = ".csv")
    ),
    "previous",
    class = "lssdoc_bad_output_ext"
  )
  # a file written without a previous one has nothing to check
  read <- tr_read_file(xlf)$table
  expect_true(all(is.na(read$basis)))
})

test_that("tr_carry() keeps what a survey cannot record and marks what to check", {
  hash <- function(x) tr_hash(x)
  # the new file after the previous one was applied: a text kept, a text
  # whose source changed, a name that reads as the source text (shown empty
  # by the survey), a new text, a text the survey translated its own way
  table <- data.frame(
    source = c("Yes", "No more", "Bachelor", "New text", "Other"),
    translation = c("Sim", "Nao", "", "", "Novo"),
    comment = "",
    key = c("k1", "k2", "k3", "k4", "k6"),
    hash = hash(c("Yes", "No more", "Bachelor", "New text", "Other")),
    basis = "",
    stringsAsFactors = FALSE
  )
  prev <- data.frame(
    key = c("k1", "k2", "k3", "k5", "k6"),
    source = c("Yes", "No", "Bachelor", "Gone", "Other"),
    translation = c("Sim", "Nao", "Bachelor", "Ido", "Antigo"),
    comment = c("nice", "", "", "", ""),
    hash = hash(c("Yes", "No", "Bachelor", "Gone", "Other")),
    # typed by the translator, except the last one, left as written
    initial = hash(c("", "", "", "", "Antigo")),
    confirmed = TRUE,
    basis = NA_character_,
    stringsAsFactors = FALSE
  )
  got <- tr_carry(table, list(list(table = prev, meta = list(to = "pt"))))
  expect_identical(
    got$table$translation,
    c("Sim", "Nao", "Bachelor", "", "Novo")
  )
  expect_identical(got$table$comment, c("nice", "", "", "", ""))
  expect_identical(got$table$basis, c("", hash("No"), "", "", ""))
  expect_identical(
    got$counts,
    c(kept = 2L, review = 1L, new = 1L, removed = 1L, survey = 1L)
  )
  # a line still to check in the previous file keeps its earlier source
  prev$basis[2] <- hash("Non")
  prev$initial[2] <- hash("Nao")
  got <- tr_carry(table, list(list(table = prev, meta = list(to = "pt"))))
  expect_identical(got$table$basis[2], hash("Non"))
  # the source text a tool copied into a target it left untranslated
  copy <- prev[5, ]
  copy$translation <- "Other"
  copy$confirmed <- FALSE
  table$translation[5] <- ""
  got <- tr_carry(table, list(list(table = copy, meta = list(to = "pt"))))
  expect_identical(got$table$translation[5], "")
})

test_that("a sheet taken out of a file of several languages is left out", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  both <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(
    tr_demo_path(),
    both,
    to = c("pt", "it"),
    from = "en"
  ))
  wb <- openxlsx2::wb_load(both)
  wb$remove_worksheet(2L)
  wb$save(both, overwrite = TRUE)
  got <- tr_read_previous(both)
  expect_identical(vapply(got, \(u) u$meta$to, character(1)), "pt")
})

test_that("a line to check that the translator did not revise gives a warning", {
  texts <- data.frame(
    key = c("a", "b"),
    source = c("No more", "Yes"),
    current = NA_character_,
    stringsAsFactors = FALSE
  )
  tab <- data.frame(
    key = c("a", "b"),
    source = c("No more", "Yes"),
    translation = c("Nao", "Sim"),
    comment = "",
    hash = tr_hash(c("No more", "Yes")),
    initial = tr_hash(c("Nao", "Sim")),
    confirmed = TRUE,
    basis = c(tr_hash("No"), NA),
    stringsAsFactors = FALSE
  )
  meta <- list(to = "pt", from = "en", sid = NA)
  info <- list(languages = "en", sid = NA)
  changed <- function(tab) {
    p <- tr_check_table(texts, tab, meta, info)$problems
    p[p$problem == "source_changed", , drop = FALSE]
  }
  got <- changed(tab)
  expect_identical(got$key, "a")
  expect_match(got$message, "since this translation was made")
  # revised by the translator
  tab2 <- tab
  tab2$translation[1] <- "Nao mais"
  expect_identical(nrow(changed(tab2)), 0L)
  # made for the source text the survey has
  tab3 <- tab
  tab3$basis[1] <- tr_hash("No more")
  expect_identical(nrow(changed(tab3)), 0L)
})

test_that("the message says what came from the previous files", {
  counts <- c(kept = 3L, review = 1L, new = 0L, removed = 2L, survey = 0L)
  said <- tr_said(tr_carry_message(counts, 2L))
  expect_true(any(grepl(
    paste(
      "From the previous files: 3 translations kept, 1 to check because",
      "the source text changed, 0 new texts, 2 texts no longer in the survey."
    ),
    said,
    fixed = TRUE
  )))
  counts[["survey"]] <- 1L
  said <- tr_said(tr_carry_message(counts, 1L, lang = "de"))
  expect_true(any(grepl("from the previous file: 3", said, fixed = TRUE)))
  expect_true(any(grepl(
    "1 translation of the survey kept in place of the file",
    said,
    fixed = TRUE
  )))
  said <- tr_said(tr_carry_message(NULL, 0L, lang = "es"))
  expect_true(any(grepl(
    "no previous file for this language, it starts from the survey alone",
    said,
    fixed = TRUE
  )))
  said <- tr_said(tr_carry_message(NULL, 0L))
  expect_true(any(grepl(
    "No previous file for this language: it starts from the survey alone",
    said,
    fixed = TRUE
  )))
  expect_silent(tr_carry_message(NULL, NULL))
})
