rich_theme <- function(font_code = NULL) {
  theme <- lss_render_theme()
  theme$chrome <- lss_chrome_strings("en")
  theme$chrome_lang <- "en"
  theme$lang_tags <- c(fr = "fr-FR", en = "en-GB")
  if (!is.null(font_code)) {
    theme$font_code <- font_code
  }
  theme
}

kinds <- function(runs) vapply(runs, \(r) r$kind, "")
texts <- function(runs) vapply(runs, \(r) r$text %||% "\n", "")

test_that("a run declares its language, a run of code is left out of proofing", {
  theme <- rich_theme()
  expect_null(lss_run("a", theme, "fr")$lang)
  expect_identical(lss_run("a", theme, "en")$lang, "en-GB")
  expect_identical(lss_run("a", theme, "chrome")$lang, "en-GB")
  code <- lss_run("x == 1", theme, "en", font = "code")
  expect_true(code$noproof)
  expect_null(code$lang)
  expect_true(lss_run("A1", theme, "code")$noproof)
  same <- rich_theme(font_code = theme$font_body)
  run <- lss_run("x", same, "en", font = "code")
  expect_null(run$noproof)
  expect_identical(run$lang, "en-GB")
  expect_true(lss_run("A1", same, "code")$noproof)
})

test_that("the marks of the author are kept", {
  theme <- rich_theme()
  runs <- lss_rich_runs(
    "a <b>b</b> <u>u</u> x<sup>2</sup> H<sub>2</sub> <b><i>bi</i></b>",
    theme,
    role = "en"
  )
  by_text <- stats::setNames(runs, texts(runs))
  expect_true(by_text$b$bold)
  expect_true(by_text$u$underline)
  expect_identical(by_text[["2"]]$vert, "super")
  expect_identical(runs[[length(runs) - 1]]$vert, "sub")
  expect_true(by_text$bi$bold)
  expect_true(by_text$bi$italic)
  expect_null(by_text[["a "]]$bold)
  expect_identical(by_text$b$size, theme$size_question)
  expect_identical(by_text$b$color, theme$color_text)
  expect_identical(by_text$b$lang, "en-GB")
})

test_that("an italic of the author is upright in an italic base", {
  theme <- rich_theme()
  runs <- lss_rich_runs("plain <i>em</i>", theme, italic = TRUE)
  expect_true(runs[[1]]$italic)
  expect_null(runs[[2]]$italic)
  bold <- lss_rich_runs("x", theme, bold = TRUE, size = 8, color = "#123456")
  expect_true(bold[[1]]$bold)
  expect_identical(bold[[1]]$size, 8)
  expect_identical(bold[[1]]$color, "#123456")
})

test_that("blocks are separated by a line break, list items get a marker", {
  theme <- rich_theme()
  runs <- lss_rich_runs(
    "<p>Intro</p><ol><li>one</li><li>two<ul><li>sub</li></ul></li></ol>a<br>b",
    theme,
    italic = TRUE
  )
  expect_identical(
    texts(runs),
    c(
      "Intro",
      "\n",
      "1. ",
      "one",
      "\n",
      "2. ",
      "two",
      "\n",
      "  \u2022 ",
      "sub",
      "\n",
      "a",
      "\n",
      "b"
    )
  )
  expect_null(runs[[3]]$italic)
  expect_true(runs[[4]]$italic)
  # in a bold base the marker is bold too
  bold <- lss_rich_runs("<ul><li>one</li></ul>", theme, bold = TRUE)
  expect_true(bold[[1]]$bold)
})

test_that("the empty blocks at the ends of a text draw no line", {
  theme <- rich_theme()
  expect_identical(
    texts(lss_rich_runs("\n<p>a</p>\n<p>b</p>\n", theme)),
    c("a", "\n", "\n", "b")
  )
  expect_identical(
    texts(lss_rich_runs("<p>a</p>\n<p>&nbsp;</p>", theme)),
    c("a", "\n", "\n", "\u00a0")
  )
  expect_identical(
    texts(lss_rich_runs("<ul><li>a</li><li> </li></ul>", theme)),
    c("\u2022 ", "a", "\n", "\u2022 ")
  )
  expect_identical(
    texts(lss_rich_runs("<p> </p>\n<p> </p>", theme)),
    theme$empty_marker
  )
})

test_that("an empty text prints the muted marker, or nothing when asked", {
  theme <- rich_theme()
  for (empty in list(NULL, NA_character_, "", "  ", "<p></p>")) {
    runs <- lss_rich_runs(empty, theme, size = 9, role = "en")
    expect_length(runs, 1)
    expect_identical(runs[[1]]$text, theme$empty_marker)
    expect_identical(runs[[1]]$color, theme$color_muted)
    expect_identical(runs[[1]]$size, 9)
    expect_identical(runs[[1]]$lang, "en-GB")
    expect_identical(lss_rich_runs(empty, theme, empty = NULL), list())
  }
})

test_that("a plain text is not read as HTML and keeps its line breaks", {
  theme <- rich_theme()
  runs <- lss_plain_runs("a <b>b</b>\nc", theme, bold = TRUE, role = "fr")
  expect_identical(kinds(runs), c("text", "break", "text"))
  expect_identical(runs[[1]]$text, "a <b>b</b>")
  expect_true(runs[[3]]$bold)
  expect_identical(runs[[1]]$size, theme$size_meta)
  empty <- lss_plain_runs(NA, theme, italic = TRUE)
  expect_identical(empty[[1]]$text, theme$empty_marker)
  expect_identical(empty[[1]]$color, theme$color_muted)
  expect_true(empty[[1]]$italic)
  expect_identical(lss_plain_runs(NULL, theme, empty = NULL), list())
})

test_that("the lines of a condition: label, plain, raw in the code font", {
  theme <- rich_theme()
  lines <- list(
    list(label = "Group", plain = "age \u2265 18", raw = "age >= 18"),
    list(label = "Question", plain = "same", raw = "same")
  )
  plain <- list(size = 10, color = theme$color_text)
  raw <- list(size = 8, color = theme$color_muted, italic = TRUE)
  label <- list(size = 10, color = theme$color_muted)
  runs <- lss_filter_runs(lines, theme, plain, raw, label, show_raw = TRUE)
  expect_identical(
    kinds(runs),
    c("text", "text", "break", "text", "break", "text", "text")
  )
  expect_identical(
    runs[[1]]$text,
    sprintf(theme$chrome$filter_level_fmt, "Group", "")
  )
  expect_identical(runs[[1]]$color, theme$color_muted)
  expect_identical(runs[[2]]$color, theme$color_text)
  expect_identical(runs[[4]]$font, "code")
  expect_true(runs[[4]]$noproof)
  expect_true(runs[[4]]$italic)
  expect_identical(runs[[4]]$size, 8)
  short <- lss_filter_runs(lines, theme, plain, raw, label)
  expect_identical(kinds(short), c("text", "text", "break", "text", "text"))
  one <- lss_filter_runs(
    list(list(plain = "All", raw = "1")),
    theme,
    plain,
    raw
  )
  expect_identical(texts(one), "All")
})

test_that("the rules of a family, one line each, in their faces", {
  theme <- rich_theme()
  lines <- list(
    list(label = "Min", text = "x > 1", face = "code"),
    list(label = "Max", text = "10", face = "plain"),
    list(label = "Switch"),
    list(label = "Kw", text = "On submit", face = "chrome")
  )
  label <- list(size = 10, color = theme$color_muted, italic = TRUE)
  code <- list(size = 8, color = theme$color_text)
  plain <- list(size = 10, color = theme$color_text)
  runs <- lss_attr_rule_runs(lines, theme, label, code, plain)
  expect_identical(
    kinds(runs),
    c(
      "text",
      "text",
      "break",
      "text",
      "text",
      "break",
      "text",
      "break",
      "text",
      "text"
    )
  )
  expect_identical(runs[[2]]$font, "code")
  expect_true(runs[[2]]$noproof)
  expect_null(runs[[5]]$font)
  expect_identical(runs[[7]]$text, "Switch")
  expect_true(runs[[10]]$italic)
})

test_that("the note of a randomization group, muted and in italic", {
  theme <- rich_theme()
  runs <- lss_random_group_runs("Shared group g", theme, size = 7)
  expect_length(runs, 1)
  expect_true(runs[[1]]$italic)
  expect_identical(runs[[1]]$color, theme$color_muted)
  expect_identical(runs[[1]]$size, 7)
})

test_that("the conditions of the options, one line per option", {
  theme <- rich_theme()
  subq <- list(
    list(code = "A1", relevance = "1"),
    list(code = "A2", relevance = "age >= 18")
  )
  runs <- lss_option_filter_runs(subq, theme, show_raw = TRUE)
  expect_identical(
    runs[[1]]$text,
    sprintf(theme$chrome$filter_level_fmt, "A2", "")
  )
  expect_true(all(vapply(
    runs[kinds(runs) == "text"],
    \(r) isTRUE(r$italic),
    TRUE
  )))
  raw <- runs[[length(runs)]]
  expect_identical(raw$font, "code")
  expect_identical(raw$size, theme$size_question - 2L)
  expect_null(lss_option_filter_runs(subq[1], theme))
})
