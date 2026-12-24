typst_blocks <- function(blocks, ...) {
  typst_data(doc_fixture(blocks, ...), tempdir())[["blocks"]]
}

warning_classes <- function(expr) {
  seen <- character()
  withCallingHandlers(
    expr,
    warning = function(w) {
      seen <<- c(seen, class(w)[[1]])
      invokeRestart("muffleWarning")
    }
  )
  seen
}

test_that("typst_json() writes objects, arrays, strings, flags and numbers", {
  expect_identical(
    typst_json(list(a = list(1, "x"), b = list(), c = TRUE, d = FALSE)),
    "{\"a\":[1,\"x\"],\"b\":[],\"c\":true,\"d\":false}"
  )
  expect_identical(
    typst_json("caf\u00e9 \"q\" a\\b"),
    "\"caf\u00e9 \\\"q\\\" a\\\\b\""
  )
  old <- options(OutDec = ",")
  on.exit(options(old), add = TRUE)
  expect_identical(typst_json(list(1.23456, 0.5, 10)), "[1.2346,0.5,10]")
})

test_that("a measure lands on the twentieth of a point, a size on the half", {
  expect_equal(typst_pt(c(595.44, 70.56, 28.8)), c(595.45, 70.55, 28.8))
  expect_equal(typst_size(c(10.2, 10.3, 11)), c(10, 10.5, 11))
})

test_that("typst_lang() gives a language and a region of two letters", {
  st <- new.env()
  st$langs <- list()
  expect_identical(typst_lang("fr", st), list(lang = "fr"))
  expect_identical(typst_lang("fr-CH", st), list(lang = "fr", region = "CH"))
  expect_identical(
    typst_lang("de-Latn-CH", st),
    list(lang = "de", region = "CH")
  )
  expect_identical(typst_lang("zh-Hans", st), list(lang = "zh"))
  expect_identical(typst_lang("es-419", st), list(lang = "es"))
})

test_that("typst_font() takes the family or one with the same metrics", {
  calibri <- list(top = 0.952, bottom = 0.269)
  # the installed fonts are not known: Typst tries them all
  all <- c("Calibri", "Carlito", typst_font_stand_ins$sans)
  expect_identical(
    typst_font("Calibri"),
    c(list(family = as.list(all)), calibri)
  )
  expect_identical(
    typst_font("Calibri", c("calibri", "carlito")),
    c(list(family = list("Calibri")), calibri)
  )
  expect_identical(
    typst_font("Calibri", "carlito"),
    c(list(family = list("Carlito")), calibri)
  )
})

test_that("a missing font leaves its place to installed fonts of its kind", {
  guess <- list(top = 0.93, bottom = 0.27)
  expect_identical(
    typst_font("Calibri", c("helvetica", "arial", "times new roman")),
    c(
      list(family = list("Calibri", "Arial", "Helvetica")),
      guess,
      list(missing = list("Calibri", "Carlito"))
    )
  )
  expect_identical(
    typst_font("Cambria", c("arial", "libertinus serif")),
    c(
      list(family = list("Cambria", "Libertinus Serif")),
      guess,
      list(missing = list("Cambria", "Caladea"))
    )
  )
  expect_identical(
    typst_font("Fira Sans", c("arial", "dejavu sans mono"), kind = "mono"),
    c(
      list(family = list("Fira Sans", "DejaVu Sans Mono")),
      guess,
      list(missing = list("Fira Sans"))
    )
  )
  # none of its kind is installed: Typst is left to choose
  expect_identical(typst_font("Calibri", "courier")$family, list("Calibri"))
})

test_that("the kind of a family is read from its name or from the list", {
  kinds <- c(
    Calibri = "sans",
    "Open Sans" = "sans",
    "MS Sans Serif" = "sans",
    Cambria = "serif",
    "Noto Serif" = "serif",
    Consolas = "mono",
    "Courier New" = "mono",
    "Fira Code" = "mono"
  )
  for (family in names(kinds)) {
    expect_identical(typst_font_kind(family), kinds[[family]], info = family)
  }
})

test_that("typst_warn_fonts() warns once for each missing font", {
  fonts <- list(
    body = typst_font("Calibri", "arial"),
    code = typst_font("Consolas", "arial")
  )
  expect_identical(
    warning_classes(typst_warn_fonts(fonts)),
    rep("lssdoc_missing_font", 2L)
  )
  # the warning names the font and the one that stands in, if there is one
  w <- expect_warning(
    typst_warn_fonts(fonts["body"]),
    class = "lssdoc_missing_font"
  )
  expect_identical(c(w$font, w$used), c("Calibri", "Arial"))
  w <- expect_warning(
    typst_warn_fonts(fonts["code"]),
    class = "lssdoc_missing_font"
  )
  expect_identical(c(w$font, w$used), c("Consolas", NA))
  expect_silent(typst_warn_fonts(list(body = typst_font("Calibri"))))
})

test_that("typst_data() gives the page, the language and the first page", {
  doc <- doc_fixture()
  doc$meta$lang <- "fr-CH"
  data <- typst_data(doc, tempdir())
  expect_identical(
    data$meta,
    list(title = "A survey", lang = "fr", region = "CH")
  )
  expect_equal(
    data$page,
    list(
      width = 595.45,
      height = 841.7,
      top = 72,
      right = 70.55,
      bottom = 72,
      left = 70.55,
      header = 28.8,
      footer = 28.8
    )
  )
  expect_false(data$first_page)
  expect_null(data$header_first)
  doc$meta$author <- "Ada"
  expect_identical(typst_data(doc, tempdir())$meta$author, "Ada")
  # Without a color of its own the text is black.
  expect_null(doc$defaults$color)
  expect_identical(data$color, "#000000")

  data <- typst_data(
    doc_fixture(
      header = list(doc_par("Head")),
      footer = list(doc_par("Foot")),
      header_first = list()
    ),
    tempdir()
  )
  expect_true(data$first_page)
  expect_identical(data$header_first, list())
  expect_identical(data$footer_first, data$footer)
  expect_identical(
    data$footer,
    list(list(
      kind = "par",
      segs = list(list(list(kind = "text", text = "Foot")))
    ))
  )
})

test_that("a paragraph takes its style and leaves out the defaults", {
  styles <- list(doc_style(
    "Q",
    level = 2,
    par = list(space_before = 6, indent = 20, hanging = 10, align = "center"),
    run = list(bold = TRUE)
  ))
  par <- doc_par(
    "a",
    style = "Q",
    space_after = 3,
    align = "left",
    keep_next = TRUE,
    keep_lines = TRUE,
    rule_below = doc_rule(0.6, "#133B52"),
    id = "q1",
    dir = "rtl"
  )
  expect_identical(
    typst_blocks(list(par), styles = styles)[[1]],
    list(
      kind = "par",
      segs = list(list(list(kind = "text", text = "a", bold = TRUE))),
      above = 6,
      below = 3,
      start = 10,
      hang = 10,
      sticky = TRUE,
      whole = TRUE,
      rule = list(width = 0.625, color = "#133B52"),
      id = "q1",
      level = 2,
      rtl = TRUE
    )
  )
  plain <- list(
    kind = "par",
    segs = list(list(list(kind = "text", text = "a")))
  )
  expect_identical(
    typst_blocks(list(
      doc_par("a"),
      doc_par(
        "a",
        space_before = 0,
        space_after = 0,
        indent = 0,
        align = "left"
      )
    )),
    list(plain, plain)
  )
})

test_that("a style takes what its parent gives and keeps what it states", {
  styles <- typst_styles(list(
    doc_style("Base", level = 1, run = list(bold = TRUE, size = 9)),
    doc_style("Sub", based_on = "Base", run = list(size = 11))
  ))
  expect_identical(styles$Sub$run, list(bold = TRUE, size = 11))
  expect_identical(styles$Sub$level, 1)
})

test_that("an empty paragraph states the size of its line", {
  blocks <- typst_blocks(list(
    doc_par(list(), size = 8),
    doc_par("a", size = 8),
    doc_par(list())
  ))
  expect_identical(blocks[[1L]][["size"]], 8)
  expect_null(blocks[[2L]][["size"]])
  expect_null(blocks[[3L]][["size"]])
  skip_if_no_typst()
  doc <- doc_fixture(list(doc_par(list(), size = 8), "Text."))
  expect_identical(quiet_fonts(typst_pages(doc)), 1L)
})

test_that("a run keeps what differs from the default text", {
  styles <- list(doc_style(
    "Note",
    run = list(italic = TRUE, color = "#6E6E6E", size = 9)
  ))
  runs <- typst_blocks(
    list(
      doc_par(list(
        doc_text(
          "a",
          bold = TRUE,
          italic = TRUE,
          underline = TRUE,
          color = "#FF0000",
          size = 11.2,
          font = "code",
          vert = "super",
          lang = "fr-CH"
        ),
        doc_text("b", color = "#000000", size = 10, lang = "en", font = "body")
      )),
      doc_par(
        list("c", doc_text("d", italic = FALSE, size = 10)),
        style = "Note"
      )
    ),
    styles = styles
  )
  expect_identical(
    runs[[1]]$segs[[1]],
    list(
      list(
        kind = "text",
        text = "a",
        bold = TRUE,
        italic = TRUE,
        underline = TRUE,
        color = "#FF0000",
        size = 11,
        font = "code",
        vert = "super",
        lang = "fr",
        region = "CH"
      ),
      list(kind = "text", text = "b")
    )
  )
  expect_identical(
    runs[[2]]$segs[[1]],
    list(
      list(
        kind = "text",
        text = "c",
        italic = TRUE,
        color = "#6E6E6E",
        size = 9
      ),
      list(kind = "text", text = "d", color = "#6E6E6E")
    )
  )
})

test_that("tabs cut the runs into segments, each with its stop", {
  par <- doc_par(
    list(
      "1.",
      doc_tab(),
      "Text",
      doc_tab(),
      "x",
      doc_tab(),
      doc_text("9", bold = TRUE)
    ),
    indent = 30,
    hanging = 10,
    tabs = list(doc_tabstop(100), doc_tabstop("end", "right", "dot"))
  )
  block <- typst_blocks(list(par))[[1]]
  expect_length(block$segs, 4L)
  expect_identical(
    block$segs[[4]],
    list(list(kind = "text", text = "9", bold = TRUE))
  )
  expect_identical(
    block$stops,
    list(
      list(width = 10),
      list(width = 70),
      list(end = TRUE, dots = TRUE, bold = TRUE)
    )
  )
  dotted <- doc_par(
    list("a", doc_tab(), "b"),
    tabs = list(doc_tabstop("end", "right", "dot"))
  )
  expect_identical(
    typst_blocks(list(dotted))[[1]]$stops,
    list(list(end = TRUE, dots = TRUE))
  )
  plain <- doc_par(
    list("a", doc_tab(), "b"),
    tabs = list(doc_tabstop("end", "right"))
  )
  expect_identical(typst_blocks(list(plain))[[1]]$stops, list(list(end = TRUE)))
})

test_that("the run after a tab is found inside a link, or is none", {
  url <- "https://example.org"
  bold <- doc_text("b", bold = TRUE)
  runs <- list(doc_tab(), doc_link(url, list(doc_tab())), doc_link(url, bold))
  expect_identical(typst_next_run(runs, 1L), bold)
  expect_null(typst_next_run(runs[1:2], 1L))
  expect_identical(typst_look(NULL, NULL, NULL), list())
})

test_that("a running header repeats the text of breaks and links", {
  runs <- list(
    doc_text("a"),
    doc_break(),
    doc_link("https://example.org", "b"),
    doc_tab(),
    doc_text("c")
  )
  expect_identical(typst_plain(runs), "a b c")
})

test_that("a field states the anchor it points to", {
  blocks <- typst_blocks(list(
    doc_par("Group", id = "g1"),
    doc_par(doc_field("pageref", target = "g1"))
  ))
  expect_identical(
    blocks[[2]]$segs[[1]][[1]],
    list(kind = "field", type = "pageref", target = "g1")
  )
})

test_that("a space, a page break and a running mark are blocks of their own", {
  blocks <- typst_blocks(
    list(
      doc_space(0.01),
      doc_space(6, keep_next = TRUE),
      doc_page_break(),
      doc_par(list("Group ", doc_text("one", bold = TRUE)), style = "Group")
    ),
    styles = list(doc_style("Group")),
    header = list(doc_par(doc_field("running", style = "Group")))
  )
  expect_identical(blocks[[1]], list(kind = "space", height = 0.05))
  expect_identical(blocks[[2]], list(kind = "space", height = 6, sticky = TRUE))
  expect_identical(blocks[[3]], list(kind = "page_break"))
  expect_identical(blocks[[4]]$mark, "Group")
  expect_identical(blocks[[4]]$mark_text, "Group one")
  expect_identical(
    typst_blocks(list(doc_space(14.1, space_before = 14)))[[1]],
    list(kind = "space", height = 14.1, above = 14)
  )
})

test_that("a line break that ends a paragraph has the line of the mark after it", {
  url <- "https://example.org"
  blocks <- typst_blocks(
    list(
      doc_par(list("a", doc_break())),
      doc_par(list(doc_text("a", size = 8), doc_break(), doc_break())),
      doc_par(list(
        doc_text("a", size = 8),
        doc_link(url, doc_text("b", font = "code")),
        doc_break()
      )),
      doc_par(list(doc_break()), style = "Small"),
      doc_par(list("a", doc_break(), "b"))
    ),
    styles = list(doc_style("Small", run = list(size = 8)))
  )
  expect_identical(blocks[[1]]$tail, list(size = 10))
  expect_identical(blocks[[2]]$tail, list(size = 8))
  expect_identical(blocks[[3]]$tail, list(size = 10, font = "code"))
  expect_identical(blocks[[4]]$tail, list(size = 8))
  expect_null(blocks[[5]]$tail)
  skip_if_no_calibri()
  # Lines of 8 pt in Calibri are 9.77 pt tall, and a page holds 697.7 pt of
  # text. Two lines a paragraph: 35 paragraphs fit, 36 do not. Without the
  # line of the mark 36 would fit, with a line of 10 pt 35 would not.
  par <- doc_par(list(doc_text("a", size = 8), doc_break()))
  pages <- function(n) quiet_fonts(typst_pages(doc_fixture(rep(list(par), n))))
  expect_identical(pages(35), 1L)
  expect_identical(pages(36), 2L)
})

test_that("a line that holds only a line break is as tall as the break", {
  seg <- function(...) typst_blocks(list(doc_par(list(...))))[[1]]$segs[[1]]
  small <- doc_text("a", size = 8)
  between <- seg(small, doc_break(), doc_break(), "b")
  expect_identical(between[[2]], list(kind = "break"))
  expect_identical(between[[3]], list(kind = "break", line = list(size = 8)))
  first <- seg(doc_break(), doc_text("a", font = "code"))
  expect_identical(
    first[[1]],
    list(kind = "break", line = list(size = 10, font = "code"))
  )
  skip_if_no_calibri()
  # Three lines of 9.77 pt a paragraph on a page of 697.7 pt: 23 paragraphs
  # fit, 24 do not. With an empty line of 10 pt, 22 would not fit.
  par <- doc_par(list(small, doc_break(), doc_break(), small))
  pages <- function(n) quiet_fonts(typst_pages(doc_fixture(rep(list(par), n))))
  expect_identical(pages(23), 1L)
  expect_identical(pages(24), 2L)
})

test_that("a line break inside a link stays a break of the link", {
  link <- doc_link("https://example.org", list("a", doc_break(), "b"))
  seg <- typst_blocks(list(doc_par(list(link))))[[1]]$segs[[1]]
  expect_identical(seg[[1]]$runs[[2]], list(kind = "break"))
})

test_that("an image is copied once into the folder", {
  png <- doc_png_file()
  jpg <- tempfile(fileext = ".jpg")
  writeBin(as.raw(c(0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10)), jpg)
  dir <- tempfile("typst")
  dir.create(dir)
  on.exit(unlink(c(png, jpg, dir), recursive = TRUE), add = TRUE)
  doc <- doc_fixture(list(
    doc_par(list(doc_image(png, 72, 36, "Logo"), doc_image(png, 10, 10))),
    doc_par(doc_image(jpg, 10, 10))
  ))
  blocks <- typst_data(doc, dir)$blocks
  expect_identical(sort(list.files(dir)), c("image-1.png", "image-2.jpg"))
  expect_identical(
    blocks[[1]]$segs[[1]],
    list(
      list(
        kind = "image",
        path = "image-1.png",
        width = 72,
        height = 36,
        alt = "Logo"
      ),
      list(
        kind = "image",
        path = "image-1.png",
        width = 10,
        height = 10,
        alt = ""
      )
    )
  )
  expect_identical(blocks[[2]]$segs[[1]][[1]]$path, "image-2.jpg")
})

test_that("typst_chains() gives the rows that must share a page", {
  expect_identical(typst_chains(c(FALSE, FALSE, FALSE), 0L), c(0L, 0L, 0L))
  expect_identical(
    typst_chains(c(FALSE, TRUE, TRUE, FALSE, FALSE), 0L),
    c(0L, 3L, 0L, 0L, 0L)
  )
  expect_identical(typst_chains(c(FALSE, TRUE, TRUE), 0L), c(0L, 2L, 0L))
  expect_identical(
    typst_chains(c(TRUE, FALSE, FALSE, TRUE, FALSE), 0L),
    c(2L, 0L, 0L, 2L, 0L)
  )
  expect_identical(
    typst_chains(c(TRUE, TRUE, TRUE, FALSE), 2L),
    c(2L, 0L, 2L, 0L)
  )
})

test_that("a table states its columns, padding, header, grid and side", {
  plain <- list(
    cells = list(list(
      blocks = list(list(
        kind = "par",
        segs = list(list(list(kind = "text", text = "a")))
      ))
    ))
  )
  expect_identical(
    typst_blocks(list(doc_table(100, list(doc_row(list("a"))))))[[1]],
    list(
      kind = "table",
      cols = list(100),
      pad = list(0, 0, 0, 0),
      rows = list(plain)
    )
  )
  table <- typst_blocks(list(doc_table(
    c(50.01, 25),
    list(doc_row(list("a", "b")), doc_row(list("c", "d"), keep_next = TRUE)),
    header_rows = 1,
    grid = doc_rule(0.6, "#D3DCE2"),
    vlines = FALSE,
    align = "center",
    padding = c(1, 2, 3, 4)
  )))[[1]]
  expect_identical(
    table[setdiff(names(table), "rows")],
    list(
      kind = "table",
      cols = list(50, 25),
      pad = list(1, 2, 3, 4),
      header = 1,
      grid = list(width = 0.625, color = "#D3DCE2"),
      vlines = FALSE,
      align = "center",
      sticky = TRUE
    )
  )
})

test_that("a row states what differs from the table", {
  rule <- doc_rule(1, "#133B52")
  rows <- typst_blocks(list(doc_table(
    100,
    list(
      doc_row(list("a"), padding = c(1, 1, 1, 1), rule_above = FALSE),
      doc_row(
        list("b"),
        keep_together = TRUE,
        keep_next = TRUE,
        rule_below = rule
      ),
      doc_row(list("c"))
    )
  )))[[1]]$rows
  drop_cells <- \(row) row[names(row) != "cells"]
  expect_identical(
    drop_cells(rows[[1]]),
    list(pad = list(1, 1, 1, 1), top = FALSE)
  )
  expect_identical(
    drop_cells(rows[[2]]),
    list(
      bottom = list(width = 1, color = "#133B52"),
      whole = TRUE,
      chain = 2L
    )
  )
  expect_identical(
    drop_cells(rows[[3]]),
    list(top = list(width = 1, color = "#133B52"))
  )
})

test_that("a cell states its span, fill, alignment and anchor", {
  cells <- typst_blocks(list(doc_table(
    c(50, 50, 50),
    list(doc_row(list(
      doc_cell(
        list(doc_par("a", keep_next = TRUE), "b"),
        colspan = 2,
        fill = "#E9F2F6",
        valign = "bottom",
        id = "c1"
      ),
      doc_cell("c", valign = "top")
    )))
  )))[[1]]$rows[[1]]$cells
  expect_identical(
    cells[[1]][names(cells[[1]]) != "blocks"],
    list(span = 2, fill = "#E9F2F6", valign = "bottom", id = "c1")
  )
  expect_identical(
    cells[[1]]$blocks,
    typst_blocks(list(doc_par("a", keep_next = TRUE), "b"))
  )
  expect_identical(names(cells[[2]]), "blocks")
})

test_that("the data of a table is one JSON object", {
  doc <- doc_fixture(list(doc_table(
    c(50, 50),
    list(doc_row(
      list("a", doc_cell("b", fill = "#FFFFFF")),
      rule_above = FALSE
    )),
    grid = doc_rule(0.5, "#000000")
  )))
  json <- typst_json(typst_data(doc, tempdir()))
  expect_length(json, 1L)
  expect_match(json, "^\\{.*\\}$")
  expect_match(json, "\"top\":false", fixed = TRUE)
})

test_that("a document with a table compiles", {
  skip_if_no_typst()
  doc <- doc_fixture(list(
    "Before.",
    doc_table(
      c(100, 200),
      list(
        doc_row(list("Code", "Label"), rule_below = doc_rule(1, "#133B52")),
        doc_row(list(doc_cell("both", colspan = 2, fill = "#E9F2F6")))
      ),
      header_rows = 1,
      grid = doc_rule(0.5, "#D3DCE2"),
      padding = c(2, 4, 2, 4)
    )
  ))
  expect_gte(quiet_fonts(typst_pages(doc)), 1L)
})

test_that("rows kept with the next that cannot share a page are let go", {
  skip_if_no_typst()
  rows <- lapply(seq_len(150L), \(i) {
    doc_row(list(as.character(i)), keep_next = TRUE)
  })
  doc <- doc_fixture(list(doc_table(100, rows)))
  expect_gt(quiet_fonts(typst_pages(doc)), 1L)
})

test_that("a row stays on its page while its line runs 0.07 pt into the margin", {
  skip_if_no_calibri()
  # As in Word. The rows need 50.37 pt on a page of 60 pt, of which 0.18 pt
  # stay free at the foot: they fit under a space of 9.4 pt and not under
  # one of 9.5 pt. With the whole line inside the page, 9.4 pt was too much.
  pages <- function(space) {
    rows <- lapply(1:3, \(i) doc_row(list(as.character(i))))
    doc <- doc_fixture(list(
      doc_space(space),
      doc_table(
        100,
        rows,
        grid = doc_rule(0.5, "#000000"),
        padding = c(2, 4, 2, 4)
      )
    ))
    doc$page <- doc_page(200, 100, c(20, 20, 20, 20), header = 10, footer = 10)
    quiet_fonts(typst_pages(doc))
  }
  expect_identical(pages(9.4), 1L)
  expect_identical(pages(9.5), 2L)
})

test_that("typst_write() checks the path before it looks for Typst", {
  local_mocked_bindings(typst_find = function(...) {
    stop("Typst was looked for.")
  })
  expect_error(
    typst_write(doc_fixture(), tempdir()),
    class = "lssdoc_cannot_write"
  )
})

test_that("typst_write() reports Typst that fails or cannot be found", {
  path <- tempfile(fileext = ".pdf")
  local_mocked_bindings(
    typst_find = function(...) {
      list(command = "typst", prefix = character(), version = "0.15.1")
    },
    typst_fonts = function(...) NULL,
    typst_run = function(...) list(status = 1L, output = c("error: no", ""))
  )
  expect_error(typst_write(doc_fixture(), path), class = "lssdoc_typst_failed")
  expect_false(file.exists(path))
})

test_that("typst_write() reports a PDF it cannot copy to the path", {
  path <- tempfile(fileext = ".pdf")
  local_mocked_bindings(
    typst_find = function(...) {
      list(command = "typst", prefix = character(), version = "0.15.1")
    },
    typst_fonts = function(...) NULL,
    typst_compile = function(...) tempfile(fileext = ".pdf")
  )
  expect_error(typst_write(doc_fixture(), path), class = "lssdoc_cannot_write")
  expect_false(file.exists(path))
})

test_that("typst_write() says when there is no Typst", {
  rm(list = ls(typst_cache), envir = typst_cache)
  on.exit(rm(list = ls(typst_cache), envir = typst_cache), add = TRUE)
  local_mocked_bindings(typst_candidates = function() list())
  expect_error(
    typst_write(doc_fixture(), tempfile(fileext = ".pdf")),
    class = "lssdoc_missing_typst"
  )
})

test_that("pdf_standard is NULL or ua-1", {
  expect_null(lss_validate_pdf_standard(NULL))
  expect_null(lss_validate_pdf_standard("ua-1"))
  for (bad in list("a-2b", c("ua-1", "ua-1"), NA_character_, 1, TRUE)) {
    expect_error(
      lss_validate_pdf_standard(bad),
      class = "lssdoc_bad_pdf_standard"
    )
  }
})

# A Typst that records its arguments, and fails when `fails(args)` holds.
fake_typst_run <- function(env, fails = function(args) FALSE, said = "") {
  function(typst, args, ...) {
    env$args <- c(env$args, list(args))
    if (fails(args)) {
      return(list(status = 1L, output = said))
    }
    file.create(file.path(env$dir, "lssdoc.pdf"))
    list(status = 0L, output = character())
  }
}

typst_fake <- list(command = "typst", prefix = character(), version = "0.15.1")

test_that("typst_compile() gives Typst the standard asked", {
  env <- new.env()
  env$dir <- tempfile("lssdoc-typst-")
  dir.create(env$dir)
  on.exit(unlink(env$dir, recursive = TRUE), add = TRUE)
  local_mocked_bindings(typst_run = fake_typst_run(env))
  typst_compile(typst_fake, env$dir, standard = "ua-1")
  args <- env$args[[1]]
  expect_identical(args[match("--pdf-standard", args) + 1L], "ua-1")
  env$args <- NULL
  typst_compile(typst_fake, env$dir)
  expect_false("--pdf-standard" %in% env$args[[1]])
})

test_that("typst_compile() tells a breach of the standard from a failure", {
  env <- new.env()
  env$dir <- tempfile("lssdoc-typst-")
  dir.create(env$dir)
  on.exit(unlink(env$dir, recursive = TRUE), add = TRUE)
  for (said in c("error: no", "error: {x}")) {
    local_mocked_bindings(
      typst_run = fake_typst_run(
        env,
        fails = \(args) "--pdf-standard" %in% args,
        said = said
      )
    )
    expect_error(
      typst_compile(typst_fake, env$dir, standard = "ua-1"),
      class = "lssdoc_pdf_standard"
    )
    expect_false(file.exists(file.path(env$dir, "lssdoc.pdf")))
    local_mocked_bindings(
      typst_run = fake_typst_run(env, fails = \(args) TRUE, said = said)
    )
    expect_error(
      typst_compile(typst_fake, env$dir, standard = "ua-1"),
      class = "lssdoc_typst_failed"
    )
  }
})

test_that("the lines of Typst travel without the folder of the render", {
  env <- new.env()
  env$dir <- tempfile("lssdoc-typst-")
  dir.create(env$dir)
  on.exit(unlink(env$dir, recursive = TRUE), add = TRUE)
  said <- "\\\\?\\C:\\Users\\someone\\lssdoc-typst-1\\lssdoc.typ:67:10: error: {x}"
  local_mocked_bindings(
    typst_run = fake_typst_run(
      env,
      fails = \(args) "--pdf-standard" %in% args,
      said = said
    )
  )
  cnd <- expect_error(
    typst_compile(typst_fake, env$dir, standard = "ua-1"),
    class = "lssdoc_pdf_standard"
  )
  expect_identical(cnd$diagnostics, "lssdoc.typ:67:10: error: {x}")
  seven <- paste("error: line", 1:7)
  local_mocked_bindings(
    typst_run = fake_typst_run(env, fails = \(args) TRUE, said = c(said, seven))
  )
  cnd <- expect_error(
    typst_compile(typst_fake, env$dir),
    class = "lssdoc_typst_failed"
  )
  expect_identical(cnd$diagnostics, c("lssdoc.typ:67:10: error: {x}", seven))
  local_mocked_bindings(
    typst_run = fake_typst_run(env, fails = \(args) TRUE, said = seven)
  )
  cnd <- expect_error(
    typst_compile(typst_fake, env$dir),
    class = "lssdoc_typst_failed"
  )
  expect_identical(cnd$diagnostics, seven)
})

test_that("typst_said() drops the folder and the empty lines", {
  expect_identical(
    typst_said(c(
      "/tmp/Rtmp1/lssdoc-typst-1/lssdoc.typ:3:1: error: no",
      "",
      "error: no path"
    )),
    c("lssdoc.typ:3:1: error: no", "error: no path")
  )
})

test_that("typst_write() writes a PDF that declares PDF/UA-1", {
  skip_if_no_typst()
  path <- tempfile(fileext = ".pdf")
  plain <- tempfile(fileext = ".pdf")
  on.exit(unlink(c(path, plain)), add = TRUE)
  quiet_fonts(typst_write(doc_fixture(), path, standard = "ua-1"))
  quiet_fonts(typst_write(doc_fixture(), plain))
  bytes <- readBin(path, "raw", file.size(path))
  expect_gt(length(grepRaw("pdfuaid:part", bytes, fixed = TRUE)), 0L)
  bytes <- readBin(plain, "raw", file.size(plain))
  expect_length(grepRaw("pdfuaid:part", bytes, fixed = TRUE), 0L)
})

test_that("typst_write() writes the same PDF twice", {
  skip_if_no_typst()
  path <- tempfile(fileext = ".pdf")
  again <- tempfile(fileext = ".pdf")
  on.exit(unlink(c(path, again)), add = TRUE)
  doc <- doc_fixture(
    list(doc_par("Group", style = "Group", level = 1), "Text."),
    styles = list(doc_style("Group", run = list(bold = TRUE))),
    footer = list(doc_par(doc_field("page")))
  )
  expect_identical(quiet_fonts(typst_write(doc, path)), path)
  expect_identical(readBin(path, "raw", 5L), charToRaw("%PDF-"))
  quiet_fonts(typst_write(doc, again))
  size <- file.size(path)
  expect_identical(readBin(path, "raw", size), readBin(again, "raw", size + 1))
})

test_that("typst_write() warns about a missing font and still writes", {
  skip_if_no_typst()
  path <- tempfile(fileext = ".pdf")
  on.exit(unlink(path), add = TRUE)
  doc <- doc_fixture()
  doc$defaults$font_body <- "No Such Font lssdoc"
  # The code font is one Typst carries: the body font alone is missing.
  doc$defaults$font_code <- "DejaVu Sans Mono"
  w <- expect_warning(typst_write(doc, path), class = "lssdoc_missing_font")
  expect_identical(w$font, "No Such Font lssdoc")
  # Typst carries the last family of the list: one always stands in.
  expect_true(w$used %in% typst_font_stand_ins$sans)
  expect_true(file.exists(path))
})

test_that("render_questionnaire() writes a PDF of the demo survey", {
  skip_if_no_typst()
  path <- tempfile(fileext = ".pdf")
  on.exit(unlink(path), add = TRUE)
  quiet_fonts(suppressMessages(render_questionnaire(
    system.file("extdata", "demo_survey.lss", package = "lssdoc"),
    path
  )))
  expect_identical(readBin(path, "raw", 5L), charToRaw("%PDF-"))
})

test_that("a paragraph kept whole and taller than a page goes on the next", {
  skip_if_no_typst()
  lines <- rep(list(doc_text("A line."), doc_break()), 80L)
  doc <- doc_fixture(list(doc_par(lines, keep_lines = TRUE)))
  expect_gt(typst_pages(doc), 1L)
})

test_that("a word wider than the line is cut and stays on the page", {
  skip_if_no_typst()
  doc <- doc_fixture(list(doc_par(doc_text(strrep("abcdefghij", 1200L)))))
  expect_gt(typst_pages(doc), 1L)
})
