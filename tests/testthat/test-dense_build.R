dense_cache <- new.env()

# The rows of the demo survey, prepared as render_documentation() prepares
# them, in one language or in four.
dense_demo <- function(n = 1L, width = 9.72) {
  key <- paste(n, width)
  if (!is.null(dense_cache[[key]])) {
    return(dense_cache[[key]])
  }
  d <- read_lss(system.file("extdata", "demo_survey.lss", package = "lssdoc"))
  langs <- c(
    d$base_language,
    setdiff(as.character(d$languages), d$base_language)
  )
  model <- lss_model(d, languages = langs[seq_len(n)])
  langs <- model$languages
  theme <- lss_render_theme(10L)
  theme$content_width_in <- width
  theme$variable_names <- "brackets"
  theme$chrome_lang <- lss_resolve_chrome_lang(NULL, langs)
  theme$chrome <- lss_chrome_strings(theme$chrome_lang)
  theme$lang_tags <- stats::setNames(lss_proofing_tags(NULL, langs), langs)
  state <- lss_render_state(model)
  state$show_attrs <- c("prefix", "suffix", "validation", "equation")
  rows <- list(lss_table_text_row(d, langs, "surveyls_welcometext", "welcome"))
  for (g in model$groups) {
    rows <- c(
      rows,
      lss_table_template_rows_for_group(
        g,
        langs,
        theme,
        show_help = TRUE,
        state = state
      )
    )
  }
  rows <- c(
    rows,
    list(lss_table_text_row(d, langs, "surveyls_endtext", "endtext"))
  )
  table <- lss_dense_blocks(rows, langs, theme, TRUE, state)[[2]]
  out <- list(
    rows = rows,
    langs = langs,
    theme = theme,
    table = table,
    kinds = vapply(rows, `[[`, "", "kind")
  )
  dense_cache[[key]] <- out
  out
}

dense_theme <- function(width = 9.72) {
  th <- lss_render_theme()
  th$chrome <- lss_chrome_strings("en")
  th$chrome_lang <- "en"
  th$lang_tags <- c(fr = "fr-FR", en = "en-GB")
  th$content_width_in <- width
  th
}
dense_runs <- function(cell) cell$blocks[[1]]$runs
dense_body <- function(x) x$table$rows[-1]

test_that("no row gives no block", {
  expect_identical(
    lss_dense_blocks(list(), "en", dense_theme(), TRUE, list()),
    list()
  )
})

test_that("a legend opens the table, its text following show_help", {
  th <- dense_theme()
  rows <- list(list(kind = "group_random", text = "Shuffled."))
  blocks <- lss_dense_blocks(rows, c("en", "fr"), th, TRUE, list())
  expect_length(blocks, 2L)
  expect_identical(blocks[[1]]$kind, "par")
  expect_true(blocks[[1]]$keep_next)
  expect_identical(blocks[[2]]$kind, "table")
  run <- blocks[[1]]$runs[[1]]
  expect_identical(run$text, th$chrome$table_legend)
  expect_identical(run$color, th$color_muted)
  expect_identical(run$size, th$size_meta)
  no_help <- lss_dense_blocks(rows, c("en", "fr"), th, FALSE, list())
  expect_identical(
    no_help[[1]]$runs[[1]]$text,
    th$chrome$table_legend_no_help
  )
})

test_that("the header row repeats, on the dark band, in white bold", {
  x <- dense_demo(4L)
  expect_identical(x$table$header_rows, 1L)
  head <- x$table$rows[[1]]
  expect_length(head$cells, 11L)
  expect_false(head$rule_above)
  expect_true(head$keep_together)
  run <- dense_runs(head$cells[[9]])[[1]]
  expect_identical(head$cells[[9]]$fill, x$theme$color_band_dark)
  expect_identical(head$cells[[9]]$valign, "center")
  expect_true(run$bold)
  expect_identical(run$color, x$theme$color_white)
  expect_identical(run$size, x$theme$size_lang_header - 1L)
  expect_identical(run$lang, x$theme$lang_tags[[2]])
  expect_identical(head$cells[[2]]$blocks[[1]]$align, "right")
})

test_that("each kind of row of the demo has its fill, padding and rules", {
  x <- dense_demo(1L)
  body <- dense_body(x)
  th <- x$theme
  first <- function(kind) body[[which(x$kinds == kind)[1]]]
  welcome <- first("welcome")
  expect_null(welcome$rule_above)
  expect_identical(welcome$rule_below, doc_rule(1, th$color_accent))
  expect_identical(welcome$padding, c(8, 4, 8, 4))
  end <- first("endtext")
  expect_identical(end$rule_above, doc_rule(1, th$color_accent))
  group <- first("group")
  expect_identical(group$padding, c(6, 4, 6, 4))
  expect_null(group$rule_above) # after the welcome row, its accent line stays
  later <- body[[which(x$kinds == "group")[2]]]
  expect_identical(later$rule_above, doc_rule(1, th$color_primary))
  expect_identical(later$cells[[1]]$fill, th$color_band)
  gf <- first("group_filter")
  expect_identical(gf$padding, c(4, 4, 6, 4))
  expect_identical(gf$cells[[8]]$fill, th$color_band)
  leaf <- first("leaf")
  expect_identical(leaf$cells[[1]]$fill, th$color_zebra)
  expect_null(leaf$padding)
  expect_null(first("value")$cells[[1]]$fill)
  expect_identical(dense_runs(leaf$cells[[3]])[[1]]$noproof, TRUE)
  expect_false(isTRUE(dense_runs(leaf$cells[[3]])[[1]]$font == "code"))
})

test_that("the kinds the demo lacks are built too", {
  th <- dense_theme()
  rows <- list(
    list(
      kind = "group_description",
      text_by_lang = list(en = "<p>Intro</p>", fr = NA_character_)
    ),
    list(kind = "group_random", text = "Shuffled with group 2."),
    list(kind = "scale_header", text = "Value (scale 1)"),
    list(kind = "mc_exclusive", text = "Exclusive: A1"),
    list(
      kind = "default",
      label = "Default",
      texts = list(en = "x", fr = "x"),
      merge = TRUE,
      chrome_note = TRUE
    )
  )
  tbl <- lss_dense_blocks(rows, c("en", "fr"), th, TRUE, list())[[2]]
  body <- tbl$rows[-1]
  expect_identical(
    dense_runs(body[[1]]$cells[[1]])[[1]]$text,
    th$chrome$description_title
  )
  expect_identical(body[[1]]$cells[[8]]$fill, th$color_band)
  expect_identical(body[[1]]$padding, c(4, 4, 6, 4))
  expect_identical(dense_runs(body[[1]]$cells[[9]])[[1]]$text, th$empty_marker)
  expect_identical(body[[2]]$cells[[8]]$colspan, 2L)
  expect_true(dense_runs(body[[2]]$cells[[8]])[[1]]$italic)
  sh <- dense_runs(body[[3]]$cells[[7]])[[1]]
  expect_true(sh$bold)
  expect_identical(body[[3]]$cells[[1]]$fill, th$color_zebra)
  expect_identical(body[[4]]$cells[[8]]$colspan, 2L)
  expect_identical(dense_runs(body[[5]]$cells[[8]])[[1]]$lang, "en-GB")
  expect_identical(dense_runs(body[[5]]$cells[[1]])[[1]]$lang, "en-GB")
})

test_that("a row without a label or a variable leaves its cell empty", {
  rows <- list(
    list(kind = "default"),
    list(kind = "order_note", field_label = NA_character_)
  )
  expect_identical(lss_dense_field_labels(rows, dense_theme()), c("", ""))
  expect_identical(lss_dense_variable(list(kind = "leaf")), "")
  expect_identical(
    lss_dense_variable(list(kind = "subq", variable = NA_character_)),
    ""
  )
})

test_that("language cells merge only with more than one language", {
  one <- dense_body(dense_demo(1L))
  four <- dense_demo(4L)
  i <- which(four$kinds %in% c("group_filter", "order_note"))
  expect_true(all(vapply(one[i], function(r) length(r$cells), 1L) == 8L))
  expect_true(all(
    vapply(dense_body(four)[i], function(r) length(r$cells), 1L) == 8L
  ))
  expect_identical(dense_body(four)[[i[1]]]$cells[[8]]$colspan, 4L)
  g <- which(four$kinds == "group")[1]
  expect_length(dense_body(four)[[g]]$cells, 11L)
})

test_that("group rows carry their bookmark on the Field cell", {
  x <- dense_demo(1L)
  ids <- vapply(
    dense_body(x)[x$kinds == "group"],
    function(r) r$cells[[1]]$id,
    ""
  )
  expect_identical(ids, lss_group_bookmark(seq_along(ids)))
  expect_null(dense_body(x)[[which(x$kinds == "group")[1]]]$cells[[8]]$id)
})

test_that("kept rows follow lss_table_keep_rows() and short rows keep together", {
  x <- dense_demo(1L)
  keep <- vapply(dense_body(x), function(r) isTRUE(r$keep_next), NA)
  expect_identical(keep, lss_table_keep_rows(x$rows))
  together <- vapply(dense_body(x), function(r) isTRUE(r$keep_together), NA)
  expect_true(mean(together) > 0.9)
})

test_that("the body size steps down from three languages", {
  run <- function(x) {
    i <- which(x$kinds == "leaf")[1]
    dense_runs(dense_body(x)[[i]]$cells[[8]])[[1]]$size
  }
  expect_identical(run(dense_demo(1L)), dense_demo(1L)$theme$size_meta)
  expect_identical(run(dense_demo(4L)), dense_demo(4L)$theme$size_meta - 1L)
})

test_that("the widths add up to the text width", {
  x <- dense_demo(4L)
  for (w in c(6.30, 9.72, 14.56)) {
    th <- x$theme
    th$content_width_in <- w
    for (n in 1:4) {
      widths <- lss_dense_widths(x$rows, x$langs[seq_len(n)], th, 7)
      expect_length(widths, 7L + n)
      expect_equal(sum(widths), w)
    }
  }
  expect_equal(sum(x$table$widths), doc_in(9.72))
})

test_that("the growth is given back before the table outgrows the text", {
  rows <- list(list(
    kind = "mc_option",
    no = "1.1",
    variable = "averyveryverylongvariablenameindeed_SQ001",
    value_token = "Y/blank",
    labels = list(en = "A", fr = "A")
  ))
  th <- dense_theme(14.56)
  wide <- lss_dense_widths(rows, c("en", "fr"), th, 8)
  expect_gt(wide[["Variable"]], 1.30)
  th$content_width_in <- 6.30
  narrow <- lss_dense_widths(rows, c("en", "fr", "en", "fr"), th, 8)
  expect_equal(sum(narrow), 6.30)
  expect_true(all(narrow[8:11] >= 0.40 - 1e-9))
  expect_lt(narrow[["Variable"]], wide[["Variable"]])
})

test_that("a page too narrow for the languages stops", {
  x <- dense_demo(4L)
  th <- x$theme
  th$content_width_in <- 4.6
  expect_error(
    lss_dense_widths(x$rows, x$langs, th, 7),
    class = "lssdoc_page_too_narrow"
  )
})
