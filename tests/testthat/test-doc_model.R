test_that("a node starts with its kind and leaves out what is NULL", {
  expect_identical(
    doc_text("a", bold = TRUE, italic = NULL),
    list(kind = "text", text = "a", bold = TRUE)
  )
  expect_identical(doc_text("a", bold = FALSE)$bold, FALSE)
  expect_identical(doc_in(1), 72)
})

test_that("doc_runs() takes strings, nodes, NULL and lists of them", {
  runs <- doc_runs(
    "a",
    NULL,
    list(doc_text("b", bold = TRUE), list("c", NULL)),
    c("d", "e")
  )
  expect_identical(vapply(runs, \(r) r$text, ""), c("a", "b", "c", "d", "e"))
  expect_true(runs[[2]]$bold)
  expect_null(names(runs))
  expect_identical(doc_runs(), list())
  expect_identical(doc_runs(NULL, list()), list())
  expect_identical(
    doc_runs(doc_tab(), doc_break()),
    list(doc_tab(), doc_break())
  )
})

test_that("doc_runs() refuses what is not a run", {
  expect_error(doc_runs(1), class = "lssdoc_bad_document")
  expect_error(doc_runs(list("a", TRUE)), class = "lssdoc_bad_document")
})

test_that("a line break in text becomes a break node", {
  runs <- doc_runs(doc_text("one\ntwo\r\nthree\rfour", italic = TRUE))
  expect_identical(
    vapply(runs, \(r) r$kind, ""),
    c("text", "break", "text", "break", "text", "break", "text")
  )
  expect_identical(
    vapply(runs[c(1, 3, 5, 7)], \(r) r$text, ""),
    c("one", "two", "three", "four")
  )
  expect_true(all(vapply(runs[c(1, 3, 5, 7)], \(r) r$italic, NA)))

  kinds <- \(x) vapply(doc_runs(x), \(r) r$kind, "")
  expect_identical(kinds("a\n"), c("text", "break"))
  expect_identical(kinds("\na"), c("break", "text"))
  expect_identical(kinds("a\n\nb"), c("text", "break", "break", "text"))
  expect_identical(kinds("\n"), "break")
})

test_that("text loses what a document cannot hold", {
  expect_identical(doc_runs("a\tb")[[1]]$text, "a b")
  expect_identical(doc_runs("a\fb\vc\001d")[[1]]$text, "abcd")
  expect_identical(doc_runs("a\u007fb\u0085c")[[1]]$text, "a\u007fb\u0085c")
  expect_identical(doc_runs("caf\u00e9\f")[[1]]$text, "caf\u00e9")
  expect_identical(doc_runs("x\uFFFEy\uFFFF")[[1]]$text, "xy")
  expect_identical(doc_runs("", "\f", doc_text("")), list())
})

test_that("text reaches the document in UTF-8", {
  latin1 <- iconv("caf\u00e9", "UTF-8", "latin1")
  run <- doc_runs(latin1)[[1]]
  expect_identical(Encoding(run$text), "UTF-8")
  expect_identical(run$text, "caf\u00e9")

  # So do the strings outside the paragraphs: a font, a title, a property.
  doc <- doc_fixture()
  doc <- doc_document(
    list(doc_par(doc_image("x.png", 10, 10, alt = latin1))),
    page = doc$page,
    defaults = list(font_body = latin1, font_code = "Consolas", size = 10),
    meta = list(
      title = latin1,
      lang = "fr",
      custom = stats::setNames(latin1, latin1)
    )
  )
  strings <- c(
    doc$defaults$font_body,
    doc$meta$title,
    doc$meta$custom,
    names(doc$meta$custom),
    doc$blocks[[1]]$runs[[1]]$alt,
    doc_link(paste0("https://example.org/", latin1), "a")$url
  )
  expect_identical(unique(Encoding(strings)), "UTF-8")
  expect_true(all(endsWith(strings, "caf\u00e9")))
  expect_identical(doc$defaults$size, 10)
  # A record that is no list is left for the checker.
  expect_identical(doc_utf8("x"), "x")
})

test_that("a value that is no string is left for the checker", {
  expect_identical(doc_text(1)$text, 1)
  expect_identical(doc_link(NA, "a")$url, NA)
  expect_identical(doc_image("x.png", 10, 10, alt = 1)$alt, 1)
})

test_that("doc_clean() makes one line of a text", {
  expect_identical(
    doc_clean(c("a\r\nb\tc", "x\fy", NA)),
    c("a b c", "xy", NA)
  )
})

test_that("doc_par() normalizes its runs", {
  par <- doc_par("a\nb", align = "center")
  expect_identical(par$kind, "par")
  expect_length(par$runs, 3)
  expect_identical(par$align, "center")
  expect_identical(doc_par()$runs, list())
  expect_identical(names(doc_par()), c("kind", "runs"))
})

test_that("doc_blocks() takes strings as paragraphs", {
  blocks <- doc_blocks("a", NULL, list(doc_space(6), list(doc_page_break())))
  expect_identical(
    vapply(blocks, \(b) b$kind, ""),
    c("par", "space", "page_break")
  )
  expect_error(doc_blocks(1), class = "lssdoc_bad_document")
})

test_that("a space states its space before when it has one", {
  expect_identical(doc_space(6), list(kind = "space", height = 6))
  expect_identical(
    doc_space(6, keep_next = TRUE, space_before = 14),
    list(kind = "space", height = 6, keep_next = TRUE, space_before = 14)
  )
})

test_that("a cell always holds a paragraph", {
  expect_identical(doc_cell()$blocks, list(doc_par()))
  expect_identical(doc_cell("a")$blocks, list(doc_par("a")))
  cell <- doc_cell(list("a", "b"), colspan = 2)
  expect_length(cell$blocks, 2)
  expect_identical(cell$colspan, 2)
})

test_that("rows and tables take plain lists", {
  row <- doc_row(list(a = "x", NULL, b = doc_cell("y", fill = "#FFFFFF")))
  expect_null(names(row$cells))
  expect_identical(vapply(row$cells, \(c) c$kind, ""), c("cell", "cell"))
  expect_identical(row$cells[[2]]$fill, "#FFFFFF")

  table <- doc_table(c(100, 100), list(first = row, NULL, row), header_rows = 0)
  expect_null(names(table$rows))
  expect_length(table$rows, 2)
  expect_null(table$header_rows)
  expect_identical(
    doc_table(c(100, 100), list(row, row), header_rows = 1)$header_rows,
    1
  )
})

test_that("a row keeps its own padding", {
  expect_identical(
    doc_row(list("a"), padding = c(1, 2, 3, 4))$padding,
    c(1, 2, 3, 4)
  )
  expect_null(doc_row(list("a"))$padding)
})

test_that("doc_table_edges() gives the line on each edge, the lower row first", {
  thin <- doc_rule(0.5, "#000000")
  thick <- doc_rule(2, "#133B52")
  plain <- doc_row(list("a"))
  expect_identical(doc_table_edges(list(plain, plain)), list(NULL, NULL, NULL))
  expect_identical(
    doc_table_edges(list(doc_row(list("a"), rule_below = thin), plain)),
    list(NULL, thin, NULL)
  )
  expect_identical(
    doc_table_edges(list(
      doc_row(list("a"), rule_below = thin),
      doc_row(list("b"), rule_above = thick)
    )),
    list(NULL, thick, NULL)
  )
  expect_identical(
    doc_table_edges(list(
      doc_row(list("a"), rule_above = FALSE, rule_below = thin),
      doc_row(list("b"), rule_above = FALSE, rule_below = FALSE)
    )),
    list(FALSE, FALSE, FALSE)
  )
  expect_length(doc_table_edges(list(plain, plain, plain)), 4L)
})

test_that("a document keeps an empty first-page header and drops an absent one", {
  doc <- doc_fixture(header = "Title", header_first = list())
  expect_identical(doc$header, list(doc_par("Title")))
  expect_identical(doc$header_first, list())
  expect_false("footer" %in% names(doc))
  expect_identical(names(doc)[1], "kind")
})

test_that("a page has its header and its footer half an inch from the edge", {
  page <- doc_page(595, 842, rep(72, 4))
  expect_identical(page$header, 36)
  expect_identical(page$footer, 36)
  expect_identical(doc_page(595, 842, rep(72, 4), header = 20)$header, 20)
})

test_that("doc_rtl() knows the languages written right to left", {
  rtl <- c("ar", "he", "fa-IR", "ur", "ckb", "AR-EG", "az-Arab", "ku-Arab-IQ")
  ltr <- c("fr", "de-CH", "ja", "ku", "ku-Latn", "sd-Deva", "de-1996")
  expect_true(all(vapply(rtl, doc_rtl, logical(1))))
  expect_false(any(vapply(ltr, doc_rtl, logical(1))))
})

test_that("doc_image_type() reads the signature of the file", {
  png <- doc_png_file()
  jpeg <- tempfile(fileext = ".jpg")
  other <- tempfile(fileext = ".png")
  on.exit(unlink(c(png, jpeg, other)), add = TRUE)
  writeBin(as.raw(c(0xFF, 0xD8, 0xFF, 0xE0)), jpeg)
  writeLines("not an image", other)

  expect_identical(doc_image_type(png), "png")
  expect_identical(doc_image_type(jpeg), "jpeg")
  expect_identical(doc_image_type(other), NA_character_)
  expect_identical(doc_image_type(tempfile()), NA_character_)
  expect_identical(doc_image_type(tempdir()), NA_character_)
})
