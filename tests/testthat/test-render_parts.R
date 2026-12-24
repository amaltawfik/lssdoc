test_that("a section heading is a heading of the first level above a rule", {
  theme <- lss_render_theme()
  par <- lss_section_heading(theme, "Findings", id = "lssdoc_section_audit")
  expect_identical(par$level, 1L)
  expect_true(par$keep_next)
  expect_identical(par$id, "lssdoc_section_audit")
  expect_identical(par$rule_below, doc_rule(1, theme$color_primary))
  expect_identical(par$runs[[1]]$text, "Findings")
  expect_null(lss_section_heading(theme, "Findings")$id)
})

test_that("the page counter is the page, a slash and the number of pages", {
  theme <- lss_render_theme()
  par <- lss_page_counter(theme)
  expect_identical(par$align, "right")
  expect_identical(
    vapply(par$runs, \(run) run$kind, ""),
    c("field", "text", "field")
  )
  expect_identical(par$runs[[1]]$type, "page")
  expect_identical(par$runs[[3]]$type, "pages")
  expect_identical(par$runs[[2]]$size, theme$size_meta)
})

parts_theme <- function(langs = c("fr", "en")) {
  theme <- lss_render_theme()
  theme$chrome <- lss_chrome_strings("en")
  theme$chrome_lang <- "en"
  theme$lang_tags <- c(fr = "fr-FR", en = "en-GB", de = "de-DE")[langs]
  theme
}

test_that("the three page formats", {
  portrait <- lss_doc_page("A4-portrait")
  expect_identical(c(portrait$width, portrait$height), doc_in(c(8.27, 11.69)))
  expect_identical(portrait$margin, c(72, doc_in(0.98), 72, doc_in(0.98)))
  expect_identical(c(portrait$header, portrait$footer), doc_in(c(0.4, 0.4)))
  landscape <- lss_doc_page("A4-landscape")
  expect_identical(c(landscape$width, landscape$height), doc_in(c(11.69, 8.27)))
  a3 <- lss_doc_page("A3")
  expect_identical(c(a3$width, a3$height), doc_in(c(16.53, 11.69)))
  expect_identical(a3$margin, portrait$margin)
  expect_identical(lss_doc_page("auto"), portrait)
  expect_identical(lss_q_page(), portrait)
})

test_that("the header: one line per title, in its language", {
  theme <- parts_theme()
  one <- lss_doc_header(theme, "Titre", "fr")
  expect_length(one, 1)
  expect_identical(one[[1]]$align, "right")
  expect_identical(one[[1]]$runs[[1]]$size, theme$size_meta)
  expect_identical(one[[1]]$runs[[1]]$color, theme$color_muted)
  expect_null(one[[1]]$runs[[1]]$lang)
  two <- lss_doc_header(theme, c("Titre", strrep("x", 90)), c("fr", "en"))
  expect_length(two, 2)
  expect_identical(two[[2]]$runs[[1]]$lang, "en-GB")
  expect_identical(nchar(two[[2]]$runs[[1]]$text), 80L)
  skip <- lss_doc_header(theme, c("", "Title"), c("fr", "en"))
  expect_length(skip, 1)
  expect_identical(skip[[1]]$runs[[1]]$lang, "en-GB")
  expect_null(lss_doc_header(theme, character(0), c("fr", "en")))
  expect_null(lss_doc_header(theme, c(NA, " "), c("fr", "en")))
})

test_that("a language table with its row of names", {
  theme <- parts_theme()
  cells <- list(list(
    lss_rich_runs("Bonjour", theme, role = "fr"),
    lss_rich_runs("Hello", theme, role = "en")
  ))
  tbl <- lss_lang_table(cells, c("fr", "en"), theme, header = TRUE)
  expect_identical(tbl$widths, rep(doc_in(theme$content_width_in) / 2, 2))
  expect_identical(tbl$header_rows, 1L)
  expect_identical(tbl$grid, doc_rule(0.5, theme$color_grid))
  expect_identical(tbl$padding, c(2, 4, 2, 4))
  expect_null(tbl$vlines)
  head <- tbl$rows[[1]]
  expect_false(head$rule_above)
  expect_identical(head$cells[[1]]$fill, theme$color_band)
  expect_identical(head$cells[[1]]$valign, "center")
  expect_identical(head$cells[[2]]$blocks[[1]]$align, "center")
  run <- head$cells[[2]]$blocks[[1]]$runs[[1]]
  expect_identical(run$text, "English")
  expect_identical(run$lang, "en-GB")
  expect_true(run$bold)
  expect_identical(run$size, theme$size_lang_header)
  body <- tbl$rows[[2]]
  expect_null(body$rule_above)
  expect_identical(body$cells[[1]]$valign, "top")
  expect_null(body$cells[[1]]$fill)
  expect_identical(body$cells[[2]]$blocks[[1]]$runs[[1]]$text, "Hello")
  expect_null(body$keep_next)
})

test_that("a language table without its row of names", {
  theme <- parts_theme()
  cells <- list(
    list(list(doc_text("a")), list(doc_text("b"))),
    list(doc_par(doc_text("c")), NULL)
  )
  tbl <- lss_lang_table(cells, c("fr", "en"), theme, keep_next = TRUE)
  expect_null(tbl$header_rows)
  expect_length(tbl$rows, 2)
  expect_null(tbl$rows[[1]]$rule_above)
  expect_true(all(vapply(tbl$rows, \(r) isTRUE(r$keep_next), TRUE)))
  expect_identical(tbl$rows[[2]]$cells[[2]]$blocks[[1]]$runs, list())
  open <- lss_lang_table(cells, c("fr", "en"), theme, top_rule = FALSE)
  expect_false(open$rows[[1]]$rule_above)
  one <- lss_lang_table(cells[1], "fr", parts_theme("fr"))
  expect_identical(one$widths, doc_in(theme$content_width_in))
  keep <- lss_lang_table(
    cells,
    c("fr", "en"),
    theme,
    header = TRUE,
    keep_next = TRUE
  )
  expect_true(keep$rows[[1]]$keep_next)
})

test_that("the header row of an item table has a cell for its labels", {
  theme <- parts_theme()
  row <- lss_lang_header_row(
    theme,
    c("fr", "en"),
    size = 10,
    label = "Language"
  )
  expect_length(row$cells, 3)
  first <- row$cells[[1]]$blocks[[1]]
  expect_identical(first$align, "left")
  expect_identical(first$runs[[1]]$text, "Language")
  expect_identical(first$runs[[1]]$size, 10)
})

test_that("short rows are kept together, long rows may break", {
  widths <- c(100, 200)
  pad <- c(2, 4, 2, 4)
  short <- doc_row(list(doc_cell("a"), doc_cell("b")))
  long <- doc_row(list(
    doc_cell(doc_par(doc_text(strrep("x", 400), size = 10))),
    doc_cell("b")
  ))
  # 92 pt wide at 10 pt: 15 characters a line, 400 characters, 27 lines.
  stated <- doc_row(list(doc_cell("a"), doc_cell("b")), keep_together = FALSE)
  rows <- lss_keep_short_rows(list(short, long, stated), widths, pad, size = 10)
  expect_true(rows[[1]]$keep_together)
  expect_null(rows[[2]]$keep_together)
  expect_false(rows[[3]]$keep_together)
  # Ten lines of breaks stay together, eleven do not.
  ten <- doc_row(list(
    doc_cell(doc_par(rep(list("a", doc_break()), 9))),
    doc_cell("b")
  ))
  eleven <- doc_row(list(
    doc_cell(doc_par(rep(list("a", doc_break()), 10))),
    doc_cell("b")
  ))
  rows <- lss_keep_short_rows(list(ten, eleven), widths, pad, size = 10)
  expect_identical(lss_row_lines_model(ten, widths, pad, 10), 10)
  expect_true(rows[[1]]$keep_together)
  expect_null(rows[[2]]$keep_together)
  # the line breaks inside a link count as the others
  link <- doc_link("https://example.org", list("a", doc_break(), "b"))
  linked <- doc_row(list(doc_cell(doc_par(list(link))), doc_cell("b")))
  expect_identical(lss_row_lines_model(linked, widths, pad, 10), 2)
})

test_that("a spanning cell takes the width of its columns", {
  widths <- c(50, 50, 50)
  pad <- c(2, 4, 2, 4)
  text <- doc_par(doc_text(strrep("x", 100), size = 10))
  # One column: 42 pt, 7 characters a line, 15 lines. Three: 142 pt, 5 lines.
  alone <- doc_row(list(doc_cell(text), doc_cell(""), doc_cell("")))
  spans <- doc_row(list(doc_cell(text, colspan = 3L)))
  expect_identical(lss_row_lines_model(alone, widths, pad, 10), 15)
  expect_identical(lss_row_lines_model(spans, widths, pad, 10), 5)
  rows <- lss_keep_short_rows(list(alone, spans), widths, pad)
  expect_null(rows[[1]]$keep_together)
  expect_true(rows[[2]]$keep_together)
  # The padding of a row replaces that of the table; the width floor is 18.
  narrow <- doc_row(
    list(doc_cell(doc_par(doc_text("xxxx", size = 10)))),
    padding = c(0, 20, 0, 20)
  )
  expect_identical(lss_row_lines_model(narrow, 50, pad, 10), 2)
  # The largest run of the paragraph sets the size.
  mixed <- doc_row(list(doc_cell(doc_par(list(
    doc_text(strrep("x", 20), size = 8),
    doc_text("y", size = 20)
  )))))
  expect_identical(lss_row_lines_model(mixed, 100, pad, 10), 3)
})
