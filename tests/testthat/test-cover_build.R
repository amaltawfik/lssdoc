test_that("lss_text_urls() cuts a text at its web addresses", {
  expect_identical(lss_text_urls(""), list())
  expect_identical(
    lss_text_urls("No address."),
    list(list(text = "No address."))
  )
  url <- "https://example.org/a"
  expect_identical(lss_text_urls(url), list(list(text = url, url = url)))
  expect_identical(
    lss_text_urls("(see https://example.org/a). Next"),
    list(
      list(text = "(see "),
      list(text = url, url = url),
      list(text = ")."),
      list(text = " Next")
    )
  )
  expect_identical(
    lss_text_urls("http://a.b and https://c.d/"),
    list(
      list(text = "http://a.b", url = "http://a.b"),
      list(text = " and "),
      list(text = "https://c.d/", url = "https://c.d/")
    )
  )
})

test_that("lss_cover_fields() gives the rows of the demo in order", {
  s <- cover_setup(demo_lss())
  ch <- s$theme$chrome
  fields <- lss_cover_fields(s$lss, s$model, s$theme)
  expected <- c(
    ch$cover_source_file,
    ch$cover_survey_id,
    ch$cover_languages,
    ch$cover_groups,
    ch$cover_questions,
    ch$type_display,
    ch$type_computed,
    ch$cover_subquestions,
    ch$cover_answer_options,
    ch$cover_last_modified,
    ch$cover_generated
  )
  expect_identical(names(fields), expected)
  expect_identical(
    unlist(fields[1:10], use.names = FALSE),
    c(
      "demo_survey.lss",
      "354814",
      "English (en), Deutsch (de), Espa\u00f1ol (es), Fran\u00e7ais (fr)",
      "6",
      "45",
      "2 (not numbered)",
      "1 (not numbered)",
      "63",
      "60",
      "2026-06-03 10:31:14"
    )
  )
  hidden <- lss_cover_fields(s$lss, s$model, s$theme, show_source = FALSE)
  expect_identical(names(hidden), expected[-(1:2)])
})

test_that("the cover has a title for each language, then a space and a table", {
  s <- cover_setup(demo_lss())
  blocks <- lss_cover_blocks(s$lss, s$model, s$theme)
  titles <- unname(lss_header_titles(s$lss, s$model$languages))
  expect_length(blocks, length(titles) + 3L)
  expect_identical(
    vapply(blocks[seq_along(titles)], cover_par_text, ""),
    titles
  )
  expect_null(blocks[[1]]$runs[[1]]$lang)
  expect_identical(blocks[[2]]$runs[[1]]$lang, "de-DE")
  expect_identical(
    cover_par_text(blocks[[length(titles) + 1L]]),
    s$theme$chrome$cover_subtitle_review
  )
  n <- length(blocks)
  expect_identical(blocks[[n - 1L]]$kind, "space")
  expect_identical(blocks[[n]]$kind, "table")
  expect_identical(blocks[[n]]$align, "center")
  expect_length(blocks[[n]]$rows, 11L)
})

test_that("a title missing in a language falls back on a placeholder", {
  s <- cover_setup(demo_lss(), languages = c("en", "fr"))
  blocks <- lss_cover_blocks(
    s$lss,
    s$model,
    s$theme,
    titles = c(en = "", fr = NA)
  )
  expect_identical(
    vapply(blocks[1:2], cover_par_text, ""),
    rep("(untitled survey)", 2L)
  )
})

test_that("the logo comes first, and only when given", {
  s <- cover_setup(small_lss())
  plain <- lss_cover_blocks(s$lss, s$model, s$theme)
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  with_logo <- lss_cover_blocks(s$lss, s$model, s$theme, logo = png)
  expect_length(with_logo, length(plain) + 1L)
  image <- with_logo[[1]]$runs[[1]]
  expect_identical(image$kind, "image")
  expect_identical(image$width, doc_in(1.5))
  expect_identical(image$height, doc_in(0.75))
  is_image <- \(b) any(vapply(b$runs, \(r) identical(r$kind, "image"), NA))
  expect_false(any(vapply(plain, is_image, NA)))
})

test_that("each author has a line, and an ORCID a line linked to orcid.org", {
  s <- cover_setup(small_lss())
  authors <- lss_normalize_authors(list(
    list(name = "Ada", affiliation = "Lab", orcid = "0000-0002-1825-0097"),
    list(name = "Bob")
  ))
  out <- lss_cover_authors(authors, s$theme, 14)
  expect_length(out, 3L)
  expect_identical(cover_par_text(out[[1]]), "Ada  \u2014  Lab")
  link <- out[[2]]$runs[[2]]
  expect_identical(link$kind, "link")
  expect_identical(link$url, "https://orcid.org/0000-0002-1825-0097")
  expect_true(link$runs[[1]]$noproof)
  expect_identical(cover_par_text(out[[3]]), "Bob")
  expect_length(out[[3]]$runs, 1L)
  expect_identical(lss_cover_authors(NULL, s$theme, 14), list())

  blocks <- lss_cover_blocks(s$lss, s$model, s$theme, authors = authors)
  plain <- lss_cover_blocks(s$lss, s$model, s$theme)
  expect_length(blocks, length(plain) + 3L)
})

test_that("each line of the description is a paragraph, an address a link", {
  s <- cover_setup(small_lss())
  out <- lss_cover_description(
    "First line.\n\nSee https://example.org.",
    s$theme,
    14
  )
  expect_length(out, 2L)
  expect_identical(cover_par_text(out[[1]]), "First line.")
  expect_identical(cover_par_text(out[[2]]), "See https://example.org.")
  link <- Filter(\(r) r$kind == "link", out[[2]]$runs)
  expect_length(link, 1L)
  expect_identical(link[[1]]$url, "https://example.org")
  expect_identical(lss_cover_description(NULL, s$theme, 14), list())
  expect_identical(lss_cover_description("  ", s$theme, 14), list())
})

test_that("a full cover passes doc_check() inside a document", {
  s <- cover_setup(demo_lss(), languages = c("fr", "en"))
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  blocks <- lss_cover_blocks(
    s$lss,
    s$model,
    s$theme,
    subtitle = "Audit",
    logo = png,
    show_privacy_settings = TRUE,
    show_admin_settings = TRUE,
    authors = lss_normalize_authors(list(
      list(name = "Ada", affiliation = "Lab", orcid = "0000-0002-1825-0097")
    )),
    description = "Notes at https://example.org/x."
  )
  expect_no_error(doc_check(doc_fixture(blocks)))
})
