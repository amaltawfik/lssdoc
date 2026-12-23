# The sections of the documentation built in the model.

sb_theme <- function(langs, page_format = "A4-portrait", chrome = "en") {
  th <- lss_render_theme(10L)
  th$content_width_in <- lss_content_width_in(page_format)
  th$chrome <- lss_chrome_strings(chrome)
  th$chrome_lang <- chrome
  th$lang_tags <- stats::setNames(lss_proofing_tags(NULL, langs), langs)
  th
}

sb_kinds <- function(blocks) vapply(blocks, function(b) b$kind, "")

sb_text <- function(par) {
  runs <- lss_flat_runs(par$runs)
  paste(vapply(runs, function(r) r$text %||% "", ""), collapse = "")
}

sb_tables <- function(blocks) Filter(function(b) b$kind == "table", blocks)

sb_runs <- function(x) {
  if (is.list(x) && identical(x$kind, "text")) {
    return(list(x))
  }
  if (is.list(x) && identical(x$kind, "field")) {
    return(list(x))
  }
  out <- list()
  if (is.list(x)) {
    for (el in x) {
      out <- c(out, sb_runs(el))
    }
  }
  out
}

sb_doc <- function(blocks, page_format = "A4-portrait") {
  doc_document(
    c(list(doc_par("Start")), blocks, list(doc_par("End"))),
    page = lss_doc_page(page_format),
    defaults = list(font_body = "Calibri", font_code = "Consolas", size = 10),
    meta = list(title = "T", lang = "fr-FR")
  )
}

test_that("the table of contents links the sections and the groups", {
  d <- demo_lss()
  m <- lss_model(d, languages = c("fr", "en"))
  th <- sb_theme(m$languages)
  secs <- list(audit = TRUE, consent = TRUE, quotas = TRUE, index = TRUE)
  b <- lss_toc_blocks(m, th, secs)
  expect_identical(b[[1]]$id, lss_section_bookmark("toc"))
  refs <- vapply(b[-1], function(p) p$runs[[1]]$target, "")
  expect_identical(
    refs,
    c(
      lss_section_bookmark(c("audit", "consent", "questionnaire")),
      lss_group_bookmark(seq_along(m$groups)),
      lss_section_bookmark(c("quotas", "index"))
    )
  )
  grp <- b[[5]]
  expect_identical(grp$indent, 18)
  expect_length(grp$tabs, 1L)
  expect_identical(grp$runs[[2]]$kind, "tab")
  expect_null(grp$runs[[1]]$runs[[1]]$lang)
  expect_true(isTRUE(b[[2]]$runs[[1]]$runs[[1]]$bold))
  expect_null(b[[2]]$tabs)

  pn <- lss_toc_blocks(m, th, secs, page_numbers = TRUE)
  last <- pn[[5]]$tabs[[2]]
  expect_identical(last, doc_tabstop("end", "right", "dot"))
  field <- pn[[5]]$runs[[length(pn[[5]]$runs)]]
  expect_identical(field$type, "pageref")
  expect_identical(field$target, lss_group_bookmark(1))
  expect_true(field$noproof)

  off <- lss_toc_blocks(m, th, list(), show_groups = FALSE)
  expect_length(off, 2L)
  expect_identical(
    off[[2]]$runs[[1]]$target,
    lss_section_bookmark("questionnaire")
  )
})

test_that("the audit section has its heading, its line and its table", {
  a <- flawed_lss()
  au <- audit_lss(a)
  th <- sb_theme(a$languages)
  b <- lss_audit_section_blocks(au, th)
  expect_identical(sb_kinds(b), c("par", "par", "table"))
  expect_identical(b[[1]]$id, lss_section_bookmark("audit"))
  tb <- b[[3]]
  expect_identical(tb$header_rows, 1L)
  expect_length(tb$rows, nrow(au$findings) + 1L)
  expect_false(tb$rows[[1]]$rule_above)
  sev <- tb$rows[[2]]$cells[[1]]$blocks[[1]]$runs[[1]]
  expect_identical(sev$text, au$findings$severity[[1]])
  expect_identical(sev$color, th[[paste0("color_", sev$text)]])
  lang <- tb$rows[[2]]$cells[[3]]$blocks[[1]]
  expect_identical(lang$align, "center")
  expect_equal(sum(tb$widths), doc_in(th$content_width_in))
})

test_that("the consent block follows the setting of the survey", {
  d <- demo_lss()
  for (langs in list("fr", c("fr", "en"))) {
    th <- sb_theme(langs)
    b <- lss_consent_blocks(d, langs, th)
    expect_identical(b[[1]], doc_space(14.1))
    expect_identical(b[[2]]$id, lss_section_bookmark("consent"))
    tabs <- sb_tables(b)
    expect_length(tabs, 2L)
    expect_identical(is.null(tabs[[1]]$header_rows), length(langs) == 1L)
    expect_length(tabs[[1]]$rows, 2L + (length(langs) > 1L))
    k <- which(sb_kinds(b) == "table")
    expect_false(any(diff(k) == 1L))
  }
  none <- d
  none$surveys$showsurveypolicynotice <- "0"
  expect_identical(lss_consent_blocks(none, "fr", sb_theme("fr")), list())
})

test_that("the notes and the text blocks", {
  th <- sb_theme("fr")
  n <- lss_survey_notes_blocks(c("a", "b"), th)
  expect_length(n, 2L)
  expect_true(n[[1]]$keep_next)
  expect_identical(n[[1]]$space_after, 4)
  expect_true(n[[1]]$runs[[1]]$italic)
  expect_identical(lss_survey_notes_blocks(character(0), th), list())

  d <- demo_lss()
  for (langs in list("fr", c("fr", "en", "de", "es"))) {
    th <- sb_theme(langs)
    b <- lss_welcome_blocks(d, langs, th)
    expect_identical(sb_kinds(b), c("space", "par", "table"))
    expect_identical(sb_text(b[[2]]), th$chrome$welcome_text_title)
    expect_true(b[[2]]$keep_next)
    expect_length(b[[3]]$widths, length(langs))
  }
  empty <- d
  empty$survey_language_settings$surveyls_endtext <- ""
  expect_identical(lss_endtext_blocks(empty, "fr", sb_theme("fr")), list())
  expect_length(lss_description_blocks(d, "fr", sb_theme("fr")), 3L)
})

test_that("a section with nothing to show gives no block", {
  th <- sb_theme("fr")
  audit <- audit_lss(flawed_lss())
  audit$findings <- audit$findings[0L, , drop = FALSE]
  expect_identical(lss_audit_section_blocks(audit, th), list())
  expect_identical(lss_audit_section_blocks(NULL, th), list())
  expect_identical(lss_index_blocks(list(), th), list())
})

test_that("the quotas: one row per quota, one line per language", {
  d <- demo_lss()
  th <- sb_theme(c("fr", "en"))
  b <- lss_quotas_blocks(d, c("fr", "en"), th)
  expect_identical(sb_kinds(b), c("page_break", "par", "table"))
  tb <- b[[3]]
  expect_length(tb$rows, nrow(d$quotas) + 1L)
  msg <- tb$rows[[2]]$cells[[5]]$blocks[[1]]$runs
  expect_identical(
    vapply(msg, function(r) r$kind, ""),
    c("text", "text", "break", "text", "text")
  )
  expect_identical(msg[[4]]$lang, th$lang_tags[["en"]])
  one <- lss_quotas_blocks(d, "fr", sb_theme("fr"))
  msg1 <- one[[3]]$rows[[2]]$cells[[5]]$blocks[[1]]$runs
  expect_length(msg1, 1L)
  no <- d
  no$quotas <- no$quotas[0, ]
  expect_identical(lss_quotas_blocks(no, "fr", th), list())
})

test_that("the assessments: note, rules, gap, scores", {
  d <- demo_lss()
  d$surveys$assessments <- "Y"
  d$assessments <- data.frame(
    id = c("10", "10"),
    sid = d$surveys$sid,
    scope = "T",
    gid = "0",
    name = c("Overall", "Global"),
    minimum = "0",
    maximum = "10",
    message = c("Total <b>{TOTAL}</b>", "Total : {TOTAL}"),
    language = c("en", "fr"),
    stringsAsFactors = FALSE
  )
  qid <- d$questions$qid[d$questions$title == "respondentrole"]
  d$answers$assessment_value[d$answers$qid == qid][1] <- "2"
  m <- lss_model(d, languages = c("fr", "en"))
  th <- sb_theme(m$languages)
  b <- lss_assessments_blocks(d, m, m$languages, th)
  expect_identical(
    sb_kinds(b),
    c("page_break", "par", "par", "table", "space", "table")
  )
  expect_identical(b[[2]]$id, lss_section_bookmark("assessments"))
  expect_identical(b[[5]], doc_space(14.1))
  sc <- b[[6]]$rows[[2]]$cells
  expect_true(sc[[1]]$blocks[[1]]$runs[[1]]$noproof)
  expect_identical(sc[[1]]$blocks[[1]]$runs[[1]]$font, "code")
  expect_true(sc[[2]]$blocks[[1]]$runs[[1]]$noproof)
  msg <- b[[4]]$rows[[2]]$cells[[4]]$blocks[[1]]$runs
  expect_identical(msg[[1]]$text, "Fran\u00e7ais  ")

  m0 <- lss_model(demo_lss(), languages = "fr")
  expect_identical(lss_assessments_blocks(demo_lss(), m0, "fr", th), list())
})

test_that("the index is sorted, in the code font, with lines across only", {
  th <- sb_theme("fr")
  e <- list(list(code = "b", no = "2"), list(code = "A", no = NA))
  b <- lss_index_blocks(e, th)
  expect_identical(sb_kinds(b), c("page_break", "par", "table"))
  tb <- b[[3]]
  expect_false(tb$vlines)
  expect_identical(tb$padding, c(2, 2, 2, 2))
  codes <- vapply(
    tb$rows[-1],
    function(r) r$cells[[1]]$blocks[[1]]$runs[[1]]$text,
    ""
  )
  expect_identical(codes, c("A", "b"))
  expect_true(tb$rows[[2]]$cells[[1]]$blocks[[1]]$runs[[1]]$noproof)
  expect_length(tb$rows[[2]]$cells[[2]]$blocks[[1]]$runs, 0L)
  expect_identical(tb$rows[[2]]$cells[[2]]$blocks[[1]]$size, th$size_question)
  expect_identical(tb$rows[[3]]$cells[[2]]$blocks[[1]]$align, "right")
})

test_that("the sections fit the text in every page format", {
  d <- demo_lss()
  a <- flawed_lss()
  langs <- c("fr", "en", "de", "es")
  for (pf in c("A4-portrait", "A4-landscape", "A3")) {
    th <- sb_theme(langs, pf)
    m <- lss_model(d, languages = langs)
    blocks <- c(
      lss_audit_section_blocks(audit_lss(a), th),
      lss_consent_blocks(d, langs, th),
      lss_description_blocks(d, langs, th),
      lss_quotas_blocks(d, langs, th),
      lss_index_blocks(list(list(code = "x", no = "1")), th)
    )
    for (tb in sb_tables(blocks)) {
      expect_lte(sum(tb$widths), doc_in(th$content_width_in) + 1e-6)
    }
    toc <- lss_toc_blocks(m, th, list(audit = TRUE), page_numbers = TRUE)
    anchors <- c(
      list(doc_par("q", id = lss_section_bookmark("questionnaire"))),
      lapply(seq_along(m$groups), function(i) {
        doc_par("g", id = lss_group_bookmark(i))
      })
    )
    expect_no_error(doc_check(sb_doc(c(toc, blocks, anchors), pf)))
  }
})
