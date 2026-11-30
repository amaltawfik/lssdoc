# The show_consent data-protection / consent front-matter block.

test_that("show_consent renders the policy notice and consent checkbox", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  render_documentation(path, out, chrome_lang = "en")
  txt <- paste(
    officer::docx_summary(officer::read_docx(out))$text, collapse = " | "
  )
  expect_true(grepl("Data protection and consent", txt, fixed = TRUE))
  # The consent checkbox glyph precedes the localized label.
  expect_true(grepl("□", txt))
  expect_true(grepl("I have read and accept", txt, fixed = TRUE))
  # The notice text itself is surfaced.
  expect_true(grepl("does not collect any real data", txt, fixed = TRUE))
})

test_that("show_consent = FALSE omits the consent block", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  render_documentation(path, out, chrome_lang = "en", show_consent = FALSE)
  txt <- paste(
    officer::docx_summary(officer::read_docx(out))$text, collapse = " | "
  )
  expect_false(grepl("Data protection and consent", txt, fixed = TRUE))
})

# ---- the box LimeSurvey draws without a label ------------------------------

# small_lss() in English and French with `showsurveypolicynotice` set to
# `show` (NULL drops the column), and the label and the notice of the box in
# each language (English then French).
cs_lss <- function(show, labels = c("", ""), notices = c("", "")) {
  lss <- small_lss(c("en", "fr"))
  lss$surveys$showsurveypolicynotice <- show
  ls <- lss$survey_language_settings
  ix <- match(ls$surveyls_language, c("en", "fr"))
  ls$surveyls_policy_notice <- notices[ix]
  ls$surveyls_policy_notice_label <- labels[ix]
  lss$survey_language_settings <- ls
  lss
}

# Render `lss` in English and French, read back by parity_read_docx().
cs_render <- function(lss, template = "cards", chrome_lang = "en") {
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(suppressWarnings(render_documentation(
    lss, out, languages = c("en", "fr"), template = template,
    chrome_lang = chrome_lang, show_audit = FALSE
  )))
  parity_read_docx(out)
}

# The paragraphs of the body whose whole text is `text` (an entry of the
# table of contents, a heading).
cs_paragraphs <- function(doc, text) {
  ps <- xml2::xml_find_all(doc$xml, "/w:document/w:body/w:p", parity_w)
  sum(vapply(ps, parity_node_text, "") == text)
}

# The text of a run.
cs_run_text <- function(r) {
  paste(xml2::xml_text(xml2::xml_find_all(r, "w:t", parity_w)), collapse = "")
}

# TRUE when the run `r` sets the property `tag` ("b", "i") on: the element
# is there and its w:val, if any, is not "0" or "false".
cs_on <- function(r, tag) {
  x <- xml2::xml_find_first(r, paste0("w:rPr/w:", tag), parity_w)
  if (inherits(x, "xml_missing")) return(FALSE)
  v <- xml2::xml_attr(x, "val")
  is.na(v) || !(v %in% c("0", "false"))
}

test_that("consent_default_label in the five chrome languages", {
  expect_identical(
    vapply(c("en", "fr", "de", "es", "it"),
           function(lg) lss_chrome_strings(lg)$consent_default_label, ""),
    c(en = "LimeSurvey's default text",
      fr = "Texte par d\u00e9faut de LimeSurvey",
      de = "Standardtext von LimeSurvey",
      es = "Texto predeterminado de LimeSurvey",
      it = "Testo predefinito di LimeSurvey")
  )
})

test_that("lss_consent_present() follows showsurveypolicynotice", {
  langs <- c("en", "fr")
  expect_true(lss_consent_present(cs_lss("1"), langs))
  expect_true(lss_consent_present(cs_lss("2"), langs))
  expect_false(lss_consent_present(
    cs_lss("0", labels = c("I agree", "J'accepte"), notices = c("N", "A")),
    langs
  ))
  # Without the column: a notice or a label in one language, as before.
  expect_false(lss_consent_present(cs_lss(NULL), langs))
  expect_true(lss_consent_present(cs_lss(NULL, labels = c("I agree", "")),
                                  langs))
})

test_that("the setting at 1 or 2 without any text prints the box and the marker, both layouts", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  cell <- paste0("\u25a1  ", ch$consent_default_label)
  for (show in c("1", "2")) {
    for (tpl in c("cards", "table")) {
      doc <- cs_render(cs_lss(show), tpl)
      expect_identical(
        doc$consent,
        c(ch$consent_title, "English", "Fran\u00e7ais", cell, cell),
        info = paste(show, tpl)
      )
      # The table of contents lists the block it points to.
      expect_identical(cs_paragraphs(doc, ch$consent_title), 2L,
                       info = paste(show, tpl))
    }
  }
  doc <- cs_render(cs_lss("1"))
  # The marker reads like a note: muted italic, not bold.
  rs <- xml2::xml_find_all(doc$xml, "//w:r[w:t]", parity_w)
  marker <- rs[vapply(rs, cs_run_text, "") == ch$consent_default_label]
  expect_length(marker, 2L)
  for (r in marker) {
    expect_true(cs_on(r, "i"))
    expect_false(cs_on(r, "b"))
    expect_identical(
      toupper(xml2::xml_attr(xml2::xml_find_first(r, "w:rPr/w:color",
                                                  parity_w), "val")),
      toupper(sub("^#", "", lss_render_theme()$color_muted))
    )
  }
  # In French the marker is French.
  doc <- cs_render(cs_lss("1"), chrome_lang = "fr")
  fr <- lss_chrome_strings("fr")
  expect_identical(doc$consent[4:5],
                   rep(paste0("\u25a1  ", fr$consent_default_label), 2L))
})

test_that("a label in one language of two: the other has the marker", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  doc <- cs_render(cs_lss("1", labels = c("I agree", "")))
  expect_identical(
    doc$consent,
    c(ch$consent_title, "English", "Fran\u00e7ais", "\u25a1  I agree",
      paste0("\u25a1  ", ch$consent_default_label))
  )
  # The label of the survey stays bold; the marker is not.
  rs <- xml2::xml_find_all(doc$xml, "//w:r[w:t]", parity_w)
  lab <- rs[vapply(rs, cs_run_text, "") == "I agree"]
  expect_length(lab, 1L)
  expect_true(cs_on(lab[[1]], "b"))
})

test_that("the setting at 0 prints no block, whatever the texts", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  doc <- cs_render(cs_lss("0", labels = c("I agree", "J'accepte"),
                          notices = c("Notice", "Avis")))
  expect_length(doc$consent, 0L)
  expect_identical(cs_paragraphs(doc, ch$consent_title), 0L)
})

test_that("without the column the box is printed as before", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  doc <- cs_render(cs_lss(NULL, labels = c("I agree", "")))
  expect_identical(
    doc$consent,
    c(ch$consent_title, "English", "Fran\u00e7ais", "\u25a1  I agree", "")
  )
  doc <- cs_render(cs_lss(NULL))
  expect_length(doc$consent, 0L)
})

# ---- the message of a box left unticked, and what counts as no text --------

# The texts of the body cells of the consent block of `lss`, rendered alone
# in English and French: the row of the box, then the row of the message
# when the block has one.
cs_cells <- function(lss) {
  theme <- lss_render_theme()
  theme$chrome <- lss_chrome_strings("en")
  doc <- lss_render_consent(officer::read_docx(), lss, c("en", "fr"), theme)
  sm <- officer::docx_summary(doc)
  sm$text[sm$content_type %in% "table cell" & sm$is_header %in% FALSE]
}

# `lss` with `errors` (English then French) as the message shown when the
# box is not ticked.
cs_errors <- function(lss, errors) {
  ls <- lss$survey_language_settings
  ls$surveyls_policy_error <- errors[match(ls$surveyls_language,
                                           c("en", "fr"))]
  lss$survey_language_settings <- ls
  lss
}

test_that("a language without a message of its own reads the marker", {
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  both <- c("\u25a1  I agree", "\u25a1  J'accepte")
  lss <- cs_lss("1", labels = c("I agree", "J'accepte"))
  # LimeSurvey shows its own sentence where the survey has no message.
  expect_identical(cs_cells(cs_errors(lss, c("Tick the box", ""))),
                   c(both, "Tick the box", ch$consent_default_label))
  expect_identical(cs_cells(cs_errors(lss, c(NA, "Cochez la case"))),
                   c(both, ch$consent_default_label, "Cochez la case"))
  # No message in any language: no row.
  expect_identical(cs_cells(cs_errors(lss, c("", ""))), both)
  # Without the setting, the empty marker as before.
  lss <- cs_errors(cs_lss(NULL, labels = c("I agree", "J'accepte")),
                   c("Tick the box", ""))
  expect_identical(cs_cells(lss),
                   c(both, "Tick the box", lss_render_theme()$empty_marker))
})

test_that("only a text PHP reads as empty takes LimeSurvey's sentence", {
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  ch <- lss_chrome_strings("en")
  marker <- paste0("\u25a1  ", ch$consent_default_label)
  # An empty text, a missing one and "0" are empty for PHP.
  expect_identical(cs_cells(cs_lss("1", labels = c("0", NA))),
                   c(marker, marker))
  expect_identical(cs_cells(cs_lss("2", labels = c("", "J'accepte"))),
                   c(marker, "\u25a1  J'accepte"))
  # A label without a visible character is a label: the box alone.
  expect_identical(trimws(cs_cells(cs_lss("1", labels = c("<br />", " ")))),
                   c("\u25a1", "\u25a1"))
})
