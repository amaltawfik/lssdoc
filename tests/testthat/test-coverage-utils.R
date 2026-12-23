# Unit tests for the small render_utils helpers, plus an opt-in
# end-to-end PDF test that runs only when Typst is found.

test_that("lss_truncate_title handles empty, short and over-budget text", {
  expect_identical(lss_truncate_title(NULL), "")
  expect_identical(lss_truncate_title(NA_character_), "")
  expect_identical(lss_truncate_title(""), "")
  expect_identical(lss_truncate_title("short title"), "short title")
  out <- lss_truncate_title(strrep("a", 100), max_chars = 80L)
  expect_equal(nchar(out), 80L)
  expect_true(endsWith(out, "..."))
})

test_that("lss_yes_no localizes Y/N/S and passes other values through", {
  expect_identical(lss_yes_no(NA_character_), "—")
  expect_identical(lss_yes_no(""), "—")
  expect_identical(lss_yes_no("Y"), "Yes")
  expect_identical(lss_yes_no("N"), "No")
  expect_identical(lss_yes_no("S"), "No") # soft mandatory -> No
  expect_identical(lss_yes_no("weird"), "weird") # unknown -> passthrough
  theme <- lss_render_theme()
  theme$chrome <- lss_chrome_strings("fr")
  expect_identical(lss_yes_no("Y", theme), theme$chrome$mandatory_yes)
})

test_that("lss_language_label maps known codes and passes unknown ones through", {
  expect_identical(lss_language_label("fr"), "Français")
  expect_identical(lss_language_label("xx"), "xx") # unknown -> passthrough
})

test_that("lss_rich_runs renders lists, super/subscript and an empty placeholder", {
  theme <- lss_render_theme()
  txt <- function(runs) read_docx_summary(blocks_docx(list(doc_par(runs))))$text
  expect_identical(txt(lss_rich_runs("", theme)), theme$empty_marker)
  expect_match(
    txt(lss_rich_runs("<ul><li>one</li><li>two</li></ul>", theme)),
    "one\n.*two"
  )
  expect_match(
    txt(lss_rich_runs("<ol><li>a</li><li>b</li></ol>", theme)),
    "1. a\n2. b",
    fixed = TRUE
  )
  sup <- lss_rich_runs("E = mc<sup>2</sup>", theme)
  expect_identical(sup[[length(sup)]][["vert"]], "super")
  sub <- lss_rich_runs("H<sub>2</sub>O", theme)
  expect_identical(sub[[2L]][["vert"]], "sub")
  expect_identical(txt(lss_plain_runs("", theme)), theme$empty_marker)
  expect_identical(txt(lss_plain_runs("plain text", theme)), "plain text")
})

test_that("render_documentation produces a real PDF", {
  skip_if_no_typst()
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))
  out <- tempfile(fileext = ".pdf")
  on.exit(unlink(out), add = TRUE)
  quiet_fonts(render_documentation(
    small_lss(),
    out,
    chrome_lang = "en",
    languages = c("fr", "de")
  ))
  expect_true(file.exists(out))
  expect_gt(file.info(out)$size, 1000)
})
