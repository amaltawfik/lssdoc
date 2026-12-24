RA_W <- c(w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main")

# The body and the styles of a written .docx.
ra_parts <- function(path) {
  dir <- tempfile()
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(path, exdir = dir)
  list(
    doc = xml2::read_xml(file.path(dir, "word", "document.xml")),
    styles = xml2::read_xml(file.path(dir, "word", "styles.xml"))
  )
}

ra_audit <- function(lss, ...) {
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(render_audit(lss, out, ...))
  ra_parts(out)
}

# The text of a cell of the model.
ra_cell_text <- function(cell) cover_par_text(cell$blocks[[1]])

test_that("render_audit rejects bad inputs", {
  expect_error(
    render_audit(list(), tempfile(fileext = ".docx")),
    class = "lssdoc_bad_input"
  )
  lss <- demo_lss()
  expect_error(render_audit(lss, 123), class = "lssdoc_bad_output")
  expect_error(render_audit(lss, c("a", "b")), class = "lssdoc_bad_output")
  expect_error(
    render_audit(lss, tempfile(fileext = ".txt")),
    class = "lssdoc_bad_output_ext"
  )
})

test_that("render_audit refuses a logo wider than the text", {
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  out <- tempfile(fileext = ".docx")
  expect_error(
    render_audit(flawed_lss(), out, logo = png, logo_width = 7),
    class = "lssdoc_bad_logo_size"
  )
  expect_error(
    render_audit(flawed_lss(), out, logo = png, logo_width = -1),
    class = "lssdoc_bad_logo_size"
  )
  expect_false(file.exists(out))
})

test_that("the findings have a table for each severity present", {
  s <- cover_setup(flawed_lss())
  audit <- audit_lss(flawed_lss())
  blocks <- lss_audit_blocks(audit, s$theme)
  ch <- s$theme$chrome
  expect_identical(blocks[[1]]$level, 1L)
  expect_identical(cover_par_text(blocks[[1]]), ch$audit_findings_title)
  tables <- Filter(\(b) b$kind == "table", blocks)
  severities <- unique(audit$findings$severity)
  expect_length(tables, length(severities))
  expect_length(blocks, 2L + 2L * length(severities))
  headings <- blocks[seq(3L, length(blocks), by = 2L)]
  expect_true(all(vapply(headings, \(b) identical(b$level, 2L), NA)))
  expect_identical(
    vapply(headings, cover_par_text, ""),
    sprintf(
      "%s (%d)",
      unlist(ch[paste0("audit_severity_", severities)], use.names = FALSE),
      as.integer(table(audit$findings$severity)[severities])
    )
  )
  n <- vapply(severities, \(x) sum(audit$findings$severity == x), 1L)
  expect_identical(lengths(lapply(tables, `[[`, "rows")), unname(n) + 1L)
})

test_that("a table of findings: header, widths, proofing", {
  s <- cover_setup(flawed_lss(), chrome_lang = "fr")
  audit <- audit_lss(flawed_lss())
  filled <- stats::complete.cases(audit$findings) &
    nzchar(audit$findings$location) &
    nzchar(audit$findings$language)
  found <- audit$findings[filled, , drop = FALSE]
  expect_gt(nrow(found), 0L)
  tbl <- lss_audit_table(found, s$theme)
  ch <- s$theme$chrome
  expect_length(tbl$rows, nrow(found) + 1L)
  expect_identical(tbl$header_rows, 1L)
  expect_false(tbl$vlines)
  expect_equal(sum(tbl$widths), doc_in(6.30))
  head <- tbl$rows[[1]]
  expect_identical(
    vapply(head$cells, ra_cell_text, ""),
    c(
      ch$audit_col_check,
      ch$audit_col_location,
      ch$audit_col_language,
      ch$audit_col_message
    )
  )
  expect_false(head$rule_above)
  expect_identical(head$cells[[1]]$blocks[[1]]$runs[[1]]$lang, "fr-FR")
  row <- tbl$rows[[2]]
  expect_identical(
    vapply(row$cells, ra_cell_text, ""),
    unlist(
      found[1L, c("check", "location", "language", "message")],
      use.names = FALSE
    )
  )
  run <- \(j) row$cells[[j]]$blocks[[1]]$runs[[1]]
  expect_true(run(1)$noproof)
  expect_true(run(3)$noproof)
  expect_null(run(2)$noproof)
  expect_null(run(4)$noproof)
  expect_null(run(1)$lang)
})

test_that("an audit with no finding gives the heading and one line", {
  s <- cover_setup(flawed_lss())
  audit <- audit_lss(flawed_lss())
  audit$findings <- audit$findings[0, , drop = FALSE]
  audit$n_findings <- 0L
  audit$n_errors <- 0L
  audit$n_warnings <- 0L
  audit$n_notes <- 0L
  blocks <- lss_audit_blocks(audit, s$theme)
  expect_length(blocks, 2L)
  expect_identical(
    cover_par_text(blocks[[2]]),
    s$theme$chrome$audit_no_anomalies
  )
})

test_that("the audit document passes doc_check()", {
  s <- cover_setup(flawed_lss())
  doc <- lss_audit_document(
    flawed_lss(),
    s$model,
    s$theme,
    audit_lss(flawed_lss()),
    authors = lss_normalize_authors("Ada"),
    description = "See https://example.org."
  )
  expect_identical(doc$kind, "document")
  expect_no_error(doc_check(doc))
  expect_identical(doc$meta$subject, s$theme$chrome$cover_subtitle_audit)
  expect_true(any(vapply(doc$blocks, \(b) b$kind == "page_break", NA)))
})

test_that("the audit of a survey without a title takes the subtitle as title", {
  lss <- flawed_lss()
  lss$survey_language_settings$surveyls_title <- ""
  s <- cover_setup(lss)
  doc <- lss_audit_document(lss, s$model, s$theme, audit_lss(lss))
  expect_identical(doc$meta$title, s$theme$chrome$cover_subtitle_audit)
})

test_that("render_audit writes a .docx with a table for each severity", {
  skip_on_cran()
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  res <- suppressMessages(render_audit(flawed_lss(), out, chrome_lang = "en"))
  expect_identical(res, out)
  parts <- ra_parts(out)
  ch <- lss_chrome_strings("en")
  head <- c(
    ch$audit_col_check,
    ch$audit_col_location,
    ch$audit_col_language,
    ch$audit_col_message
  )
  tbls <- xml2::xml_find_all(parts$doc, "/w:document/w:body/w:tbl", RA_W)
  found <- Filter(\(t) identical(parity_table_rows(t)[[1]], head), tbls)
  expect_length(found, 2L)
  expect_length(
    xml2::xml_find_all(found[[1]], "w:tr[1]/w:trPr/w:tblHeader", RA_W),
    1L
  )
})

test_that("render_audit writes a PDF with Typst", {
  skip_if_no_typst()
  out <- tempfile(fileext = ".pdf")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(quiet_fonts(render_audit(flawed_lss(), out)))
  expect_true(file.exists(out))
  expect_identical(readBin(out, "raw", 4L), charToRaw("%PDF"))
  s <- cover_setup(flawed_lss())
  doc <- lss_audit_document(
    flawed_lss(),
    s$model,
    s$theme,
    audit_lss(flawed_lss())
  )
  expect_gte(quiet_fonts(typst_pages(doc)), 2L)
})

test_that("the audit declares the chrome language and proofing_lang", {
  skip_on_cran()
  ch <- lss_chrome_strings("fr")
  parts <- ra_audit(demo_lss(), chrome_lang = "fr")
  default <- \(p) {
    xml2::xml_attr(
      xml2::xml_find_first(p$styles, "//w:docDefaults//w:lang", RA_W),
      "w:val",
      RA_W
    )
  }
  expect_identical(default(parts), "en-GB")
  lang_of <- \(p, text) {
    runs <- xml2::xml_find_all(p$doc, "//w:body//w:r[w:t]", RA_W)
    hit <- runs[xml2::xml_text(runs) == text]
    xml2::xml_attr(
      xml2::xml_find_first(hit, "w:rPr/w:lang", RA_W),
      "w:val",
      RA_W
    )
  }
  expect_true(all(lang_of(parts, ch$audit_findings_title) == "fr-FR"))
  expect_true(all(lang_of(parts, ch$audit_col_check) == "fr-FR"))

  parts <- ra_audit(
    flawed_lss(),
    languages = c("fr", "en"),
    proofing_lang = c(fr = "fr-CH")
  )
  expect_identical(default(parts), "fr-CH")
})

# ---- pdf_standard ------------------------------------------------------------

test_that("render_audit() hands pdf_standard to the PDF writer", {
  got <- NULL
  local_mocked_bindings(
    typst_write = function(doc, path, standard = NULL, ...) {
      got <<- standard
      invisible(path)
    }
  )
  suppressMessages(render_audit(
    demo_lss(),
    tempfile(fileext = ".pdf"),
    pdf_standard = "ua-1"
  ))
  expect_identical(got, "ua-1")
})

test_that("render_audit() refuses a wrong pdf_standard, for a .docx too", {
  out <- tempfile(fileext = ".docx")
  expect_error(
    render_audit(demo_lss(), out, pdf_standard = "a-2b"),
    class = "lssdoc_bad_pdf_standard"
  )
  expect_false(file.exists(out))
})

test_that("an argument error of render_audit() names the function", {
  skip_on_cran()
  lss <- demo_lss()
  out <- tempfile(fileext = ".docx")
  bad <- list(
    output = tempfile(fileext = ".txt"),
    languages = "xx",
    logo = "no-such-file.png",
    logo_width = -1,
    font = 1,
    colors = 1,
    authors = 1,
    description = 1,
    chrome_lang = "xx",
    pdf_standard = "x"
  )
  for (arg in names(bad)) {
    args <- utils::modifyList(list(input = lss, output = out), bad[arg])
    cnd <- rlang::catch_cnd(
      rlang::inject(render_audit(!!!args)),
      "error"
    )
    expect_identical(
      rlang::call_name(conditionCall(cnd)),
      "render_audit",
      info = arg
    )
  }
  expect_false(file.exists(out))
})

test_that("the audit document meets PDF/UA-1", {
  skip_if_no_typst()
  out <- tempfile(fileext = ".pdf")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(quiet_fonts(
    render_audit(flawed_lss(), out, pdf_standard = "ua-1")
  ))
  expect_identical(readBin(out, "raw", 4L), charToRaw("%PDF"))
})
