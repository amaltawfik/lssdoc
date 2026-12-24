test_that("a sound document passes and comes back", {
  doc <- doc_fixture()
  expect_invisible(doc_check(doc))
  expect_identical(doc_check(doc), doc)
  expect_no_error(doc_check(doc_fixture(list())))
})

test_that("a document that uses every node passes", {
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  styles <- list(
    doc_style(
      "Base",
      par = list(space_after = 4),
      run = list(color = "#222222")
    ),
    doc_style(
      "Group",
      name = "Question group",
      based_on = "Base",
      level = 1,
      par = list(keep_next = TRUE, indent = 20, hanging = 20),
      run = list(bold = TRUE, size = 13)
    )
  )
  row <- doc_row(
    list(doc_cell("Code", fill = "#E9F2F6"), doc_cell("Label")),
    keep_together = TRUE,
    rule_below = doc_rule(1, "#133B52")
  )
  blocks <- list(
    doc_par(
      list("A", doc_tab(), "Group one"),
      style = "Group",
      id = "g1"
    ),
    doc_par(
      list(
        doc_ref("g1", "Group one"),
        doc_tab(),
        doc_field("pageref", target = "g1")
      ),
      tabs = list(doc_tabstop("end", "right", "dot"))
    ),
    doc_par(
      list(
        doc_text("Q1", font = "code", noproof = TRUE),
        doc_tab(),
        doc_text("How old are you?\nIn years.", lang = "en-GB"),
        doc_link(
          "https://example.org/a?b=1",
          doc_text("more", underline = TRUE)
        ),
        doc_image(png, 20, 10, alt = "Logo")
      ),
      indent = 40,
      hanging = 40,
      tabs = list(doc_tabstop(120)),
      keep_lines = TRUE,
      rule_below = doc_rule(0.5, "#D3DCE2")
    ),
    doc_space(6, keep_next = TRUE, space_before = 14),
    doc_table(
      c(100, 200),
      list(
        row,
        doc_row(list(doc_cell(
          "both",
          colspan = 2,
          valign = "center",
          id = "c1"
        ))),
        row
      ),
      header_rows = 1,
      grid = doc_rule(0.5, "#D3DCE2"),
      vlines = FALSE,
      padding = c(2, 4, 2, 4)
    ),
    doc_page_break(),
    doc_par("\u0645\u0631\u062d\u0628\u0627", dir = "rtl", align = "right")
  )
  doc <- doc_fixture(
    blocks,
    styles = styles,
    header = doc_par(doc_field("running", style = "Group")),
    footer = doc_par(
      list("Survey", doc_tab(), doc_field("page"), " / ", doc_field("pages")),
      tabs = list(doc_tabstop("end", "right"))
    ),
    header_first = list(),
    settings = list(hyphenate = TRUE, update_fields = TRUE)
  )
  expect_no_error(doc_check(doc))
})

test_that("the parts of a document are checked", {
  doc <- doc_fixture()
  expect_error(doc_check(list()), class = "lssdoc_bad_document")
  expect_error(doc_check(doc[-1]), class = "lssdoc_bad_document")
  expect_breach(doc[names(doc) != "meta"], "document")
  expect_breach(c(doc, list(extra = 1)), "document")

  bad <- doc
  bad$page$margin <- c(72, 300, 72, 300)
  expect_breach(bad, "page$margin")
  bad <- doc
  bad$page$width <- -1
  expect_breach(bad, "page$width")
  bad <- doc
  bad$page$header <- NULL
  expect_breach(bad, "page")
  bad <- doc
  bad$meta$lang <- "english language"
  expect_breach(bad, "meta$lang")
  bad <- doc
  bad$meta$title <- "two\nlines"
  expect_breach(bad, "meta$title")
  bad <- doc
  bad$meta$title <- NULL
  expect_breach(bad, "meta")
  bad <- doc
  bad$defaults$size <- 0
  expect_breach(bad, "defaults$size")
  bad <- doc
  bad$settings <- list(hyphenate = "yes")
  expect_breach(bad, "settings$hyphenate")
  bad <- doc
  bad$blocks <- list(a = doc_par("x"))
  expect_breach(bad, "blocks")
})

test_that("custom properties are a named character vector", {
  good <- doc_fixture()
  good$meta$custom <- c(
    "lssdoc-template-version" = "2",
    "lssdoc-chrome-lang" = "fr"
  )
  expect_no_error(doc_check(good))
  for (custom in list(
    c("a", "b"),
    c(a = "1", A = "2"),
    c(a = NA),
    list(a = "1"),
    character()
  )) {
    bad <- good
    bad$meta$custom <- custom
    expect_breach(bad, "meta$custom")
  }
})

test_that("a node holds only the fields of its kind, with sound values", {
  expect_breach(doc_fixture(list(list(kind = "figure"))), "blocks[[1]]")
  expect_breach(
    doc_fixture(list(list(text = "a", kind = "par"))),
    "blocks[[1]]"
  )
  expect_breach(
    doc_fixture(list(c(doc_par("a"), list(colour = "#000000")))),
    "blocks[[1]]"
  )
  expect_breach(doc_fixture(list(list(kind = "par"))), "blocks[[1]]")
  expect_breach(
    doc_fixture(list(c(doc_par("a"), list(align = "left", align = "left")))),
    "blocks[[1]]"
  )
  expect_breach(
    doc_fixture(list(list(kind = "par", runs = list(), align = NULL))),
    "blocks[[1]]$align"
  )
  expect_no_error(doc_check(doc_fixture(list(doc_par(list(), size = 8)))))
  expect_breach(
    doc_fixture(list(doc_par(list(), size = 0))),
    "blocks[[1]]$size"
  )

  run_with <- function(...) doc_fixture(list(doc_par(doc_text("a", ...))))
  expect_breach(run_with(bold = NA), "blocks[[1]]$runs[[1]]$bold")
  expect_breach(run_with(bold = "yes"), "blocks[[1]]$runs[[1]]$bold")
  expect_breach(run_with(color = "red"), "blocks[[1]]$runs[[1]]$color")
  expect_breach(run_with(color = "#12345"), "blocks[[1]]$runs[[1]]$color")
  expect_breach(run_with(size = 0), "blocks[[1]]$runs[[1]]$size")
  expect_breach(run_with(size = c(10, 11)), "blocks[[1]]$runs[[1]]$size")
  expect_breach(run_with(size = Inf), "blocks[[1]]$runs[[1]]$size")
  expect_breach(run_with(font = "Arial"), "blocks[[1]]$runs[[1]]$font")
  expect_breach(run_with(vert = "above"), "blocks[[1]]$runs[[1]]$vert")
  expect_breach(run_with(lang = "fr_CH"), "blocks[[1]]$runs[[1]]$lang")

  par_with <- function(...) doc_fixture(list(doc_par("a", ...)))
  expect_breach(par_with(level = 10), "blocks[[1]]$level")
  expect_breach(par_with(level = 1.5), "blocks[[1]]$level")
  expect_breach(par_with(align = "centre"), "blocks[[1]]$align")
  expect_breach(par_with(space_before = -1), "blocks[[1]]$space_before")
  expect_breach(par_with(dir = "ltr"), "blocks[[1]]$dir")
  expect_breach(par_with(id = "1a"), "blocks[[1]]$id")
  expect_breach(par_with(id = strrep("a", 41)), "blocks[[1]]$id")
  expect_breach(
    par_with(rule_below = list(width = 1)),
    "blocks[[1]]$rule_below"
  )
  for (width in c(0, 0.2, 13)) {
    expect_breach(
      par_with(rule_below = doc_rule(width, "#000000")),
      "blocks[[1]]$rule_below$width"
    )
  }
  expect_breach(doc_fixture(list(doc_space(0))), "blocks[[1]]$height")
  expect_breach(
    doc_fixture(list(doc_space(4, space_before = -1))),
    "blocks[[1]]$space_before"
  )
})

test_that("a measure stays within what the file can hold", {
  run_with <- function(...) doc_fixture(list(doc_par(doc_text("a", ...))))
  expect_no_error(doc_check(run_with(size = 1)))
  expect_no_error(doc_check(run_with(size = 1638)))
  expect_breach(run_with(size = 0.9), "blocks[[1]]$runs[[1]]$size")
  expect_breach(run_with(size = 1639), "blocks[[1]]$runs[[1]]$size")
  expect_no_error(doc_check(doc_fixture(list(doc_space(0.05)))))
  expect_breach(doc_fixture(list(doc_space(0.04))), "blocks[[1]]$height")
  expect_breach(doc_fixture(list(doc_space(1585))), "blocks[[1]]$height")
  expect_breach(
    doc_fixture(list(doc_par("a", space_after = 1585))),
    "blocks[[1]]$space_after"
  )
  expect_breach(
    doc_fixture(list(doc_par("a", tabs = list(doc_tabstop(2e8))))),
    "blocks[[1]]$tabs[[1]]$pos"
  )
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  expect_breach(
    doc_fixture(list(doc_par(doc_image(png, 2e5, 10)))),
    "blocks[[1]]$runs[[1]]$width"
  )
  bad <- doc_fixture()
  bad$page$margin <- c(72, 72, 72, 1585)
  expect_breach(bad, "page$margin")
  row <- doc_row(list(doc_cell("a")))
  expect_breach(
    doc_fixture(list(doc_table(1585, list(row)))),
    "blocks[[1]]$widths"
  )
})

test_that("a paragraph is hyphenated only where the document is", {
  par <- doc_par("a", hyphenate = TRUE)
  on <- list(hyphenate = TRUE)
  expect_no_error(doc_check(doc_fixture(list(par), settings = on)))
  expect_no_error(doc_check(doc_fixture(list(doc_par("a", hyphenate = FALSE)))))
  expect_breach(doc_fixture(list(par)), "blocks[[1]]$hyphenate")
  expect_breach(
    doc_fixture(list(par), settings = list(hyphenate = FALSE)),
    "blocks[[1]]$hyphenate"
  )
  style <- doc_style("Body", par = list(hyphenate = TRUE))
  expect_no_error(doc_check(doc_fixture(styles = list(style), settings = on)))
  expect_breach(doc_fixture(styles = list(style)), "styles[[1]]$par$hyphenate")
})

test_that("text must have gone through doc_runs()", {
  raw_par <- function(text) {
    doc_fixture(list(list(
      kind = "par",
      runs = list(list(kind = "text", text = text))
    )))
  }
  expect_breach(raw_par("a\nb"), "blocks[[1]]$runs[[1]]$text")
  expect_breach(raw_par("a\tb"), "blocks[[1]]$runs[[1]]$text")
  expect_breach(raw_par(""), "blocks[[1]]$runs[[1]]$text")
  expect_breach(raw_par(NA_character_), "blocks[[1]]$runs[[1]]$text")
  expect_breach(raw_par(c("a", "b")), "blocks[[1]]$runs[[1]]$text")
  expect_breach(
    raw_par(rawToChar(as.raw(c(0x61, 0xE9)))),
    "blocks[[1]]$runs[[1]]$text"
  )
  expect_breach(
    doc_fixture(list(doc_par(NA_character_))),
    "blocks[[1]]$runs[[1]]$text"
  )
  expect_breach(
    doc_fixture(list(list(kind = "par", runs = list(a = doc_text("a"))))),
    "blocks[[1]]$runs"
  )
  expect_breach(
    doc_fixture(list(list(kind = "par", runs = list(doc_par("a"))))),
    "blocks[[1]]$runs[[1]]"
  )
})

test_that("anchors are distinct and every reference has one", {
  expect_no_error(doc_check(doc_fixture(list(
    doc_par(doc_ref("later", "see below")),
    doc_par("target", id = "later")
  ))))
  expect_breach(
    doc_fixture(list(doc_par("a", id = "Q1"), doc_par("b", id = "q1"))),
    "blocks[[2]]$id"
  )
  expect_breach(
    doc_fixture(list(
      doc_par("a", id = "x"),
      doc_table(100, list(doc_row(list(doc_cell("b", id = "x")))))
    )),
    "blocks[[2]]$rows[[1]]$cells[[1]]$id"
  )
  expect_breach(
    doc_fixture(list(doc_par(doc_ref("nowhere", "text")))),
    "blocks[[1]]$runs[[1]]"
  )
  expect_breach(
    doc_fixture(list(doc_par("a", id = "Q1"), doc_par(doc_ref("q1", "text")))),
    "blocks[[2]]$runs[[1]]"
  )
  expect_breach(
    doc_fixture(list(doc_par(doc_field("pageref", target = "nowhere")))),
    "blocks[[1]]$runs[[1]]"
  )
  expect_breach(
    doc_fixture(list(doc_par(doc_field("pageref")))),
    "blocks[[1]]$runs[[1]]"
  )
  expect_breach(
    doc_fixture(list(
      doc_par("a", id = "x"),
      doc_par(doc_field("page", target = "x"))
    )),
    "blocks[[2]]$runs[[1]]$target"
  )
})

test_that("links hold text and an address", {
  link <- function(url, runs = "text") {
    doc_fixture(list(doc_par(doc_link(url, runs))))
  }
  expect_no_error(doc_check(link("mailto:someone@example.org")))
  long <- paste0("https://example.org/?q=", strrep("a", 12000))
  expect_no_error(doc_check(link(long)))
  expect_breach(link(paste(long, "b")), "blocks[[1]]$runs[[1]]$url")
  expect_breach(link("example.org"), "blocks[[1]]$runs[[1]]$url")
  expect_breach(link("https://example.org/a b"), "blocks[[1]]$runs[[1]]$url")
  expect_breach(link("javascript:alert(1)"), "blocks[[1]]$runs[[1]]$url")
  expect_breach(link(1), "blocks[[1]]$runs[[1]]$url")
  expect_breach(
    link("https://example.org", list()),
    "blocks[[1]]$runs[[1]]$runs"
  )
  expect_breach(
    link("https://example.org", list("a", doc_tab())),
    "blocks[[1]]$runs[[1]]$runs[[2]]"
  )
  expect_breach(
    link("https://example.org", doc_link("https://example.org", "inner")),
    "blocks[[1]]$runs[[1]]$runs[[1]]"
  )
  expect_breach(
    link("https://example.org", doc_field("pageref", target = "nowhere")),
    "blocks[[1]]$runs[[1]]$runs[[1]]"
  )
})

test_that("an image is a PNG or a JPEG file that exists", {
  other <- tempfile(fileext = ".png")
  on.exit(unlink(other), add = TRUE)
  writeLines("not an image", other)
  image <- function(path, ...) {
    doc_fixture(list(doc_par(doc_image(path, 20, 10, ...))))
  }
  expect_breach(image(tempfile()), "blocks[[1]]$runs[[1]]$path")
  expect_breach(image(other), "blocks[[1]]$runs[[1]]$path")
  expect_breach(image(other, alt = NA_character_), "blocks[[1]]$runs[[1]]$alt")
  expect_breach(
    doc_fixture(list(doc_par(list(
      kind = "image",
      path = other,
      width = 1,
      height = 1
    )))),
    "blocks[[1]]$runs[[1]]"
  )
})

test_that("the cells of a row cover the columns of the table", {
  table <- function(...) doc_fixture(list(doc_table(...)))
  row <- doc_row(list("a", "b"))
  expect_no_error(doc_check(table(c(100, 100), list(row))))
  expect_breach(
    table(c(100, 100), list(row, doc_row(list("a")))),
    "blocks[[1]]$rows[[2]]"
  )
  expect_breach(
    table(c(100, 100), list(doc_row(list(doc_cell("a", colspan = 2), "b")))),
    "blocks[[1]]$rows[[1]]"
  )
  expect_breach(
    table(c(100, 100), list(doc_row(list(doc_cell("a", colspan = 1.5), "b")))),
    "blocks[[1]]$rows[[1]]$cells[[1]]$colspan"
  )
  expect_breach(table(c(100, 100), list()), "blocks[[1]]$rows")
  expect_breach(
    table(c(100, 100), list(doc_row(list()))),
    "blocks[[1]]$rows[[1]]$cells"
  )
  expect_breach(table(c(100, 0), list(row)), "blocks[[1]]$widths")
  expect_breach(table(numeric(), list(row)), "blocks[[1]]$widths")
  expect_breach(
    table(c(100, 100), list(row), header_rows = 1),
    "blocks[[1]]$header_rows"
  )
  expect_no_error(doc_check(table(
    c(100, 100),
    list(row, row),
    header_rows = 1
  )))
  expect_breach(
    table(c(100, 100), list(row), padding = c(1, 2)),
    "blocks[[1]]$padding"
  )
  expect_breach(
    table(c(100, 100), list(row), align = "right"),
    "blocks[[1]]$align"
  )
})

test_that("a row states a line or none on its edges, and four paddings", {
  row_with <- function(...) {
    doc_fixture(list(doc_table(100, list(doc_row(list("a"), ...)))))
  }
  expect_no_error(doc_check(row_with(rule_above = FALSE, rule_below = FALSE)))
  expect_no_error(doc_check(row_with(
    rule_above = doc_rule(1, "#133B52"),
    rule_below = doc_rule(0.5, "#000000")
  )))
  expect_breach(row_with(rule_above = TRUE), "blocks[[1]]$rows[[1]]$rule_above")
  expect_breach(
    row_with(rule_below = doc_rule(13, "#000000")),
    "blocks[[1]]$rows[[1]]$rule_below$width"
  )
  expect_no_error(doc_check(row_with(padding = c(1, 2, 3, 4))))
  expect_breach(row_with(padding = c(1, 2)), "blocks[[1]]$rows[[1]]$padding")
})

test_that("a table fits between the margins", {
  row <- doc_row(list("a", "b"))
  width <- doc_in(8.27 - 2 * 0.98)
  expect_no_error(doc_check(doc_fixture(list(doc_table(
    c(width / 2, width / 2),
    list(row)
  )))))
  expect_breach(
    doc_fixture(list(doc_table(c(width / 2, width / 2 + 1), list(row)))),
    "blocks[[1]]$widths"
  )
})

test_that("a cell holds paragraphs only, and at least one", {
  cell_of <- function(blocks) {
    cell <- doc_cell("a")
    cell$blocks <- blocks
    doc_fixture(list(doc_table(100, list(doc_row(list(cell))))))
  }
  expect_breach(cell_of(list()), "blocks[[1]]$rows[[1]]$cells[[1]]$blocks")
  expect_breach(
    cell_of(list(doc_space(4))),
    "blocks[[1]]$rows[[1]]$cells[[1]]$blocks[[1]]"
  )
  expect_breach(
    cell_of(list(doc_par("a"), doc_table(50, list(doc_row(list("b")))))),
    "blocks[[1]]$rows[[1]]$cells[[1]]$blocks[[2]]"
  )
  expect_breach(
    cell_of(list(doc_par(doc_text("a", size = -1)))),
    "blocks[[1]]$rows[[1]]$cells[[1]]$blocks[[1]]$runs[[1]]$size"
  )
})

test_that("two tables need a block between them", {
  table <- doc_table(100, list(doc_row(list("a"))))
  expect_breach(doc_fixture(list(table, table)), "blocks[[2]]")
  expect_no_error(doc_check(doc_fixture(list(table, doc_space(4), table))))
})

test_that("a page break sits between two blocks", {
  expect_no_error(doc_check(doc_fixture(list("a", doc_page_break(), "b"))))
  expect_breach(doc_fixture(list(doc_page_break(), "a")), "blocks[[1]]")
  expect_breach(doc_fixture(list("a", doc_page_break())), "blocks[[2]]")
  expect_breach(
    doc_fixture(list("a", doc_page_break(), doc_page_break(), "b")),
    "blocks[[3]]"
  )
})

test_that("each tab has a stop", {
  par <- function(n, ...) {
    doc_fixture(list(doc_par(c(list("a"), rep(list(doc_tab(), "b"), n)), ...)))
  }
  expect_breach(par(1), "blocks[[1]]")
  expect_no_error(doc_check(par(1, tabs = list(doc_tabstop(100)))))
  expect_breach(par(2, tabs = list(doc_tabstop(100))), "blocks[[1]]")
  expect_no_error(doc_check(par(1, indent = 30, hanging = 30)))
  expect_no_error(doc_check(par(
    2,
    indent = 30,
    hanging = 30,
    tabs = list(doc_tabstop(100))
  )))
  expect_breach(par(1, indent = 30, hanging = 0), "blocks[[1]]")
  expect_no_error(doc_check(par(
    2,
    tabs = list(doc_tabstop(100), doc_tabstop("end", "right", "dot"))
  )))
})

test_that("tab stops go from left to right, the one at the end last", {
  par <- function(...) {
    doc_fixture(list(doc_par(list("a", doc_tab(), "b"), ...)))
  }
  expect_breach(
    par(tabs = list(doc_tabstop("end", "right"), doc_tabstop(100))),
    "blocks[[1]]$tabs[[1]]"
  )
  expect_breach(
    par(tabs = list(doc_tabstop(200), doc_tabstop(100))),
    "blocks[[1]]$tabs[[2]]$pos"
  )
  expect_breach(
    par(indent = 100, tabs = list(doc_tabstop(100))),
    "blocks[[1]]$tabs[[1]]$pos"
  )
  expect_breach(
    par(tabs = list(doc_tabstop(100, "right"))),
    "blocks[[1]]$tabs[[1]]$pos"
  )
  expect_breach(
    par(tabs = list(doc_tabstop("end", "left"))),
    "blocks[[1]]$tabs[[1]]$align"
  )
  expect_breach(
    par(tabs = list(doc_tabstop(100, leader = "dot"))),
    "blocks[[1]]$tabs[[1]]$leader"
  )
  expect_breach(par(tabs = list(doc_tabstop(-5))), "blocks[[1]]$tabs[[1]]$pos")
  expect_breach(par(tabs = list(list(pos = 100))), "blocks[[1]]$tabs[[1]]")
  expect_breach(par(tabs = list()), "blocks[[1]]")
  bad <- par(tabs = list(doc_tabstop(100)))
  bad$blocks[[1]]$tabs <- list()
  expect_breach(bad, "blocks[[1]]$tabs")
  expect_breach(par(indent = 10, hanging = 20), "blocks[[1]]$hanging")
})

test_that("a paragraph takes its indent from its style", {
  styles <- list(doc_style("Item", par = list(indent = 40, hanging = 40)))
  tabbed <- doc_par(list("a", doc_tab(), "b"), style = "Item")
  expect_no_error(doc_check(doc_fixture(list(tabbed), styles = styles)))
  expect_breach(
    doc_fixture(
      list(doc_par(list("a", doc_tab(), "b"), style = "Item", indent = 10)),
      styles = styles
    ),
    "blocks[[1]]$hanging"
  )
  expect_breach(
    doc_fixture(
      list(doc_par(
        list("a", doc_tab(), "b"),
        style = "Item",
        tabs = list(doc_tabstop(30))
      )),
      styles = styles
    ),
    "blocks[[1]]$tabs[[1]]$pos"
  )
})

test_that("styles are distinct, exist and do not loop", {
  with_styles <- function(...) doc_fixture(styles = list(...))
  expect_breach(
    doc_fixture(list(doc_par("a", style = "Missing"))),
    "blocks[[1]]$style"
  )
  expect_breach(
    with_styles(doc_style("A"), doc_style("a", name = "Other")),
    "styles[[2]]$id"
  )
  expect_breach(
    with_styles(doc_style("A", name = "Same"), doc_style("B", name = "same")),
    "styles[[2]]$name"
  )
  expect_breach(with_styles(doc_style("normal")), "styles[[1]]$id")
  expect_breach(
    with_styles(doc_style("Body", name = "Normal")),
    "styles[[1]]$name"
  )
  expect_breach(
    with_styles(doc_style("A", based_on = "B")),
    "styles[[1]]$based_on"
  )
  expect_breach(
    with_styles(doc_style("A", based_on = "B"), doc_style("B", based_on = "A")),
    "styles[[1]]$based_on"
  )
  expect_breach(
    with_styles(doc_style("A", based_on = "A")),
    "styles[[1]]$based_on"
  )
  expect_breach(
    with_styles(doc_style("A", name = "Say \"this\"")),
    "styles[[1]]$name"
  )
  expect_breach(
    with_styles(doc_style("A", par = list(runs = list()))),
    "styles[[1]]$par"
  )
  expect_breach(
    with_styles(doc_style("A", par = list(align = "middle"))),
    "styles[[1]]$par$align"
  )
  expect_breach(
    with_styles(doc_style("A", run = list(lang = "fr"))),
    "styles[[1]]$run"
  )
  expect_breach(
    with_styles(doc_style("A", par = list(hanging = 10))),
    "styles[[1]]$par$hanging"
  )
  expect_breach(
    with_styles(
      doc_style("A", par = list(indent = 5)),
      doc_style("B", based_on = "A", par = list(hanging = 10))
    ),
    "styles[[2]]$par$hanging"
  )
  bad <- doc_fixture()
  bad$styles <- list(Item = doc_style("Item"))
  expect_breach(bad, "styles")
})

test_that("a running text sits in a header or a footer and names a style", {
  styles <- list(doc_style("Group"))
  running <- doc_par(doc_field("running", style = "Group"))
  expect_no_error(doc_check(doc_fixture(styles = styles, header = running)))
  expect_no_error(doc_check(doc_fixture(
    styles = styles,
    footer_first = running
  )))
  expect_breach(
    doc_fixture(list(running), styles = styles),
    "blocks[[1]]$runs[[1]]"
  )
  expect_breach(doc_fixture(header = running), "header[[1]]$runs[[1]]$style")
  expect_breach(
    doc_fixture(styles = styles, header = doc_par(doc_field("running"))),
    "header[[1]]$runs[[1]]"
  )
  expect_breach(
    doc_fixture(
      styles = styles,
      header = doc_par(doc_field("page", style = "Group"))
    ),
    "header[[1]]$runs[[1]]$style"
  )
  expect_breach(
    doc_fixture(header = doc_par(doc_field("date"))),
    "header[[1]]$runs[[1]]$type"
  )
})

test_that("headers and footers hold paragraphs without anchors", {
  table <- doc_table(100, list(doc_row(list("a"))))
  expect_breach(doc_fixture(header = table), "header[[1]]")
  expect_breach(doc_fixture(footer = doc_par("a", id = "x")), "footer[[1]]$id")
  expect_breach(doc_fixture(footer_first = doc_space(4)), "footer_first[[1]]")
  bad <- doc_fixture()
  bad$header <- doc_par("not in a list")
  expect_breach(bad, "header")
})
