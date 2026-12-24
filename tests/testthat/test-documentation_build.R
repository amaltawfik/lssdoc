db_doc <- function(
  lss = flawed_lss(),
  template = "cards",
  page_format = "auto",
  audit = NULL,
  languages = NULL,
  ...
) {
  page_format <- lss_documentation_page_format(page_format, template)
  ctx <- lss_documentation_context(
    lss,
    languages = languages,
    page_format = page_format,
    show_attrs = c("prefix", "suffix", "validation", "equation", "time_limit")
  )
  lss_documentation_document(
    lss,
    ctx$model,
    ctx$theme,
    ctx$state,
    audit = audit,
    template = template,
    page_format = page_format,
    ...
  )
}

db_ids <- function(doc) {
  vapply(doc$blocks, function(b) b[["id"]] %||% "", character(1))
}

db_at <- function(doc, name) {
  which(db_ids(doc) == lss_section_bookmark(name))
}

db_texts <- function(x) {
  v <- unlist(x)
  unname(v[grepl("(^|[.])text$", names(v))])
}

db_kinds <- function(doc) {
  vapply(doc$blocks, function(b) b[["kind"]], character(1))
}

test_that("the blocks come in the order of the old engine, in both templates", {
  audit <- audit_lss(flawed_lss())
  for (template in c("cards", "table")) {
    doc <- db_doc(template = template, audit = audit)
    expect_no_error(doc_check(doc))
    kinds <- db_kinds(doc)
    at <- vapply(
      c("toc", "audit", "questionnaire", "index"),
      function(n) db_at(doc, n),
      integer(1)
    )
    expect_true(all(diff(at) > 0), info = template)
    expect_identical(kinds[[at[["toc"]] - 1L]], "page_break")
    expect_identical(kinds[[at[["audit"]] - 1L]], "page_break")
    expect_false(identical(kinds[[at[["audit"]] - 2L]], "page_break"))
    expect_identical(kinds[[at[["index"]] - 1L]], "page_break")
    # The cover opens the document, with the titles of the survey.
    title <- lss_header_titles(flawed_lss(), "en")[[1L]]
    expect_identical(db_texts(doc$blocks[[1L]]), title)
    expect_identical(sum(kinds == "page_break"), 3L)
    questionnaire <- seq(at[["questionnaire"]], at[["index"]] - 1L)
    if (template == "cards") {
      groups <- which(db_ids(doc) == lss_group_bookmark(1L))
      expect_true(groups > at[["questionnaire"]] && groups < at[["index"]])
    } else {
      expect_identical(sum(kinds[questionnaire] == "table"), 1L)
    }
  }
})

test_that("each show_ switch takes its part out", {
  audit <- audit_lss(flawed_lss())
  base <- db_doc(audit = audit)
  ids <- db_ids(base)
  expect_true(lss_section_bookmark("toc") %in% ids)
  expect_length(db_at(db_doc(audit = audit, show_toc = FALSE), "toc"), 0L)
  expect_length(db_at(db_doc(audit = NULL), "audit"), 0L)
  expect_length(db_at(db_doc(show_index = FALSE), "index"), 0L)
  no_groups <- db_doc(show_groups = FALSE)
  expect_false(any(grepl("^lssdoc_group_", db_ids(no_groups))))
  expect_no_error(doc_check(no_groups))
  expect_true(any(grepl("^lssdoc_group_", db_ids(base))))

  demo <- demo_lss()
  full <- db_doc(demo, template = "table", languages = "en")
  expect_length(db_at(full, "quotas"), 1L)
  off <- db_doc(demo, template = "table", languages = "en", show_quotas = FALSE)
  expect_length(db_at(off, "quotas"), 0L)
  # The demo survey has no assessment: the switch leaves nothing out.
  expect_length(db_at(full, "assessments"), 0L)

  # The flawed survey given the texts a respondent reads around the
  # questions, and a consent.
  texts <- flawed_lss()
  ls <- texts$survey_language_settings
  for (f in c(
    "surveyls_description",
    "surveyls_welcometext",
    "surveyls_endtext",
    "surveyls_policy_notice",
    "surveyls_policy_notice_label"
  )) {
    ls[[f]] <- paste(f, ls$surveyls_language)
  }
  texts$survey_language_settings <- ls
  texts$surveys$showsurveypolicynotice <- "2"
  chrome <- lss_chrome_strings("en")
  cards <- db_doc(texts, languages = "en")
  expect_length(db_at(cards, "consent"), 1L)
  expect_length(db_at(db_doc(texts, show_consent = FALSE), "consent"), 0L)
  titles <- c(
    show_description = chrome$description_title,
    show_welcome = chrome$welcome_text_title,
    show_endtext = chrome$end_text_title
  )
  for (switch in names(titles)) {
    expect_true(titles[[switch]] %in% db_texts(cards$blocks), info = switch)
    args <- stats::setNames(list(FALSE), switch)
    without <- do.call(db_doc, c(list(texts, languages = "en"), args))
    expect_false(titles[[switch]] %in% db_texts(without$blocks), info = switch)
  }
  without_source <- db_texts(
    db_doc(flawed_lss(), languages = "en", show_source = FALSE)$blocks
  )
  expect_true(chrome$cover_source_file %in% db_texts(cards$blocks))
  expect_false(chrome$cover_source_file %in% without_source)
})

test_that("a survey with fewer than two groups has no table of contents", {
  lss <- flawed_lss()
  first <- lss$groups$gid[[1L]]
  lss$groups <- lss$groups[lss$groups$gid == first, , drop = FALSE]
  lss$questions <- lss$questions[lss$questions$gid == first, , drop = FALSE]
  doc <- db_doc(lss)
  expect_length(db_at(doc, "toc"), 0L)
  # The cover is followed by one page break, and the index by its own.
  kinds <- db_kinds(doc)
  expect_identical(
    which(kinds == "page_break"),
    c(
      db_at(doc, "questionnaire") - 1L,
      db_at(doc, "index") - 1L
    )
  )
  expect_no_error(doc_check(doc))
})

test_that("the page follows page_format, and 'auto' the template", {
  for (template in c("cards", "table")) {
    auto <- db_doc(template = template)$page
    want <- if (template == "table") "A4-landscape" else "A4-portrait"
    expect_identical(auto, lss_doc_page(want), info = template)
    for (pf in c("A4-portrait", "A4-landscape", "A3")) {
      doc <- db_doc(template = template, page_format = pf)
      expect_identical(doc$page, lss_doc_page(pf), info = paste(template, pf))
      expect_no_error(doc_check(doc))
    }
  }
  expect_identical(lss_documentation_page_format("A3", "cards"), "A3")
})

test_that("the header shows the titles unless show_header_title is FALSE", {
  doc <- db_doc()
  titles <- lss_header_titles(flawed_lss(), c("en", "fr"))
  expect_identical(db_texts(doc$header), unname(titles))
  expect_null(db_doc(show_header_title = FALSE)$header)
  own <- db_doc(title = "My survey")
  expect_identical(db_texts(own$header), c("My survey", "My survey"))
  expect_identical(db_texts(doc$footer), "/")
})

test_that("Word updates the fields only for the pages of the contents", {
  expect_null(db_doc()$settings)
  expect_identical(
    db_doc(toc_page_numbers = TRUE)$settings,
    list(update_fields = TRUE)
  )
  expect_null(db_doc(toc_page_numbers = TRUE, show_toc = FALSE)$settings)
})

test_that("the properties name the survey and the language", {
  doc <- db_doc(languages = c("fr", "en"))
  chrome <- lss_chrome_strings("fr")
  title <- lss_header_titles(flawed_lss(), "fr")[[1L]]
  expect_identical(doc$meta$title, doc_clean(title))
  expect_identical(doc$meta$subject, chrome$cover_subtitle_review)
  expect_identical(doc$meta$lang, lss_proofing_tags(NULL, c("fr", "en"))[[1L]])
  expect_identical(doc$defaults$size, lss_render_theme()$size_question)
})

test_that("render_documentation() writes a .docx and a .pdf", {
  skip_on_cran()
  for (template in c("cards", "table")) {
    out <- tempfile(fileext = ".docx")
    suppressMessages(render_documentation(
      flawed_lss(),
      out,
      template = template
    ))
    expect_true(file.exists(out))
    expect_true("word/document.xml" %in% utils::unzip(out, list = TRUE)$Name)
    unlink(out)
  }
  skip_if_no_typst()
  out <- tempfile(fileext = ".pdf")
  quiet_fonts(suppressMessages(render_documentation(flawed_lss(), out)))
  expect_identical(readBin(out, "raw", 4L), charToRaw("%PDF"))
  unlink(out)
})

test_that("a logo larger than the page is refused", {
  logo <- tempfile(fileext = ".png")
  grDevices::png(logo, width = 100, height = 50)
  graphics::par(mar = rep(0, 4))
  graphics::plot.new()
  grDevices::dev.off()
  on.exit(unlink(logo), add = TRUE)
  expect_error(
    render_documentation(
      flawed_lss(),
      tempfile(fileext = ".docx"),
      logo = logo,
      logo_width = 20
    ),
    class = "lssdoc_bad_logo_size"
  )
})

test_that("a Swiss German tag gives the German labels and helps the Swiss spelling", {
  skip_on_cran()
  lss <- demo_lss()
  texts <- function(proofing_lang) {
    ctx <- lss_documentation_context(
      lss,
      languages = "de",
      proofing_lang = proofing_lang
    )
    db_texts(lss_documentation_document(
      lss,
      ctx$model,
      ctx$theme,
      ctx$state,
      template = "table"
    ))
  }
  swiss <- texts("de-CH")
  expect_true("Begr\u00FCssungstext" %in% swiss)
  expect_true("\u00AB" %in% swiss)
  expect_false("\u201E" %in% swiss)
  german <- texts(NULL)
  expect_true("Begr\u00FC\u00DFungstext" %in% german)
  expect_true("\u201E" %in% german)
})
