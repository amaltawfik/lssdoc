# Model, theme and state of the cards for `langs`, prepared as
# lss_documentation_context() prepares them.
cards_setup <- function(
  langs = NULL,
  lss = cards_demo(),
  show_raw_filter = FALSE,
  show_item_heading = FALSE,
  show_attrs = c("prefix", "suffix", "validation", "equation", "time_limit")
) {
  model <- lss_model(lss, languages = langs)
  langs <- model$languages
  theme <- lss_render_theme(10L)
  theme$content_width_in <- lss_content_width_in("auto")
  theme$variable_names <- "brackets"
  chrome_lang <- lss_resolve_chrome_lang(NULL, langs)
  theme$chrome <- lss_chrome_strings(chrome_lang)
  theme$chrome_lang <- chrome_lang
  theme$lang_tags <- stats::setNames(lss_proofing_tags(NULL, langs), langs)
  state <- lss_render_state(model)
  theme$meta_no_width_in <- max(
    0.35,
    lss_no_width(
      lss_cards_widest_label(model, state$numbers),
      theme$size_question,
      4
    )
  )
  theme$card_label_width_in <- lss_cards_label_width(
    model,
    theme,
    langs,
    show_attrs
  )
  state$show_raw_filter <- show_raw_filter
  state$show_item_heading <- show_item_heading
  state$show_attrs <- show_attrs
  list(model = model, langs = langs, theme = theme, state = state)
}

cards_demo_cache <- new.env()
cards_demo <- function() {
  if (is.null(cards_demo_cache$lss)) {
    cards_demo_cache$lss <- read_lss(
      system.file("extdata", "demo_survey.lss", package = "lssdoc")
    )
  }
  cards_demo_cache$lss
}

cards_langs <- function(n) {
  lss <- cards_demo()
  base <- lss$base_language
  c(base, setdiff(as.character(lss$languages), base))[seq_len(n)]
}

cards_question <- function(s, code) {
  for (g in s$model$groups) {
    for (q in g$questions) {
      if (identical(q$code, code)) return(q)
    }
  }
  NULL
}

cards_of <- function(s, q, show_help = TRUE) {
  lss_card_question(q, s$langs, s$theme, show_help, s$state$show_attrs, s$state)
}

kinds <- function(blocks) vapply(blocks, function(b) b$kind, "")

item_tables <- function(blocks) {
  tables <- Filter(function(b) identical(b$kind, "table"), blocks)
  tables[seq(2L, length(tables), by = 2L)]
}

row_labels <- function(table) {
  vapply(
    table$rows,
    function(r) {
      paste(
        vapply(r$cells[[1L]]$blocks[[1L]]$runs, function(x) x$text %||% "", ""),
        collapse = ""
      )
    },
    ""
  )
}

cell_text <- function(cell) {
  paste(
    vapply(cell$blocks[[1L]]$runs, function(x) x$text %||% "\n", ""),
    collapse = ""
  )
}

test_that("a group gives its banner, its names and its cards, in order", {
  s <- cards_setup(cards_langs(2))
  g <- s$model$groups[[1L]]
  blocks <- lss_group_blocks(
    g,
    s$langs,
    s$theme,
    TRUE,
    s$state$show_attrs,
    TRUE,
    TRUE,
    s$state
  )
  expect_identical(
    kinds(blocks)[1:6],
    c(
      "par",
      "table",
      "space",
      "table",
      "space",
      "table"
    )
  )
  expect_identical(blocks[[1L]]$id, "lssdoc_group_1")
  expect_identical(blocks[[1L]]$level, 2L)
  kept <- function(b) {
    if (identical(b$kind, "table")) {
      all(vapply(b$rows, function(r) isTRUE(r$keep_next), NA))
    } else {
      isTRUE(b$keep_next)
    }
  }
  expect_true(all(vapply(blocks[1:5], kept, NA)))
  expect_identical(s$state$group_index, 1L)
  expect_identical(s$state$index_entries[[1L]]$code, "respondentrole")
  expect_identical(
    s$state$index_entries[[2L]]$code,
    lss_other_variable(cards_question(s, "respondentrole"), "brackets")
  )
  expect_no_error(doc_check(doc_fixture(blocks)))
})

test_that("the groups of the demo survey fill the index and the group count", {
  s <- cards_setup(cards_langs(2))
  for (g in s$model$groups) {
    lss_group_blocks(
      g,
      s$langs,
      s$theme,
      TRUE,
      s$state$show_attrs,
      TRUE,
      TRUE,
      s$state
    )
  }
  expect_identical(s$state$group_index, 6L)
  e <- s$state$index_entries
  expect_length(e, 107L)
  codes <- vapply(e, function(x) x$code, "")
  expect_identical(
    codes[1:5],
    c("respondentrole", "respondentrole[other]", "education", "age", "gender")
  )
  expect_identical(
    codes[100:107],
    c(
      "eservices[SHOPcomment]",
      "eservices[othercomment]",
      "eservices[other]",
      "surveyinterest",
      "improvements",
      "finalcomments",
      "emailcontact",
      "thankyou"
    )
  )
  expect_identical(e[[1L]], list(code = "respondentrole", no = "1"))
  expect_identical(e[[2L]], list(code = "respondentrole[other]", no = "1"))
  expect_identical(e[[106L]], list(code = "emailcontact", no = "45"))
  expect_identical(e[[107L]], list(code = "thankyou", no = "\u2013"))
})

test_that("a group condition sits under the banner, a hidden banner still counts", {
  s <- cards_setup(cards_langs(1), show_raw_filter = TRUE)
  g <- s$model$groups[[3L]]
  blocks <- lss_group_blocks(
    g,
    s$langs,
    s$theme,
    TRUE,
    NULL,
    TRUE,
    TRUE,
    s$state
  )
  filter <- blocks[[2L]]
  expect_identical(filter$kind, "par")
  expect_true(filter$keep_next)
  expect_identical(filter$runs[[1L]]$color, s$theme$color_muted)
  expect_true(any(vapply(filter$runs, function(r) isTRUE(r$noproof), NA)))
  expect_identical(blocks[[3L]]$kind, "table")
  expect_identical(blocks[[4L]]$kind, "space")

  hidden <- lss_group_blocks(
    g,
    s$langs,
    s$theme,
    TRUE,
    NULL,
    FALSE,
    TRUE,
    s$state
  )
  expect_identical(hidden[[1L]]$kind, "space")
  expect_identical(s$state$group_index, 2L)
})

test_that("a description has its table, under the names with several languages", {
  s <- cards_setup(cards_langs(2))
  g <- s$model$groups[[1L]]
  g$descriptions <- stats::setNames(
    list("<p>Une <b>note</b> <em>vue</em></p>", NA),
    s$langs
  )
  ch <- s$theme$chrome
  one <- lss_group_blocks(g, s$langs, s$theme, TRUE, NULL, FALSE, TRUE, s$state)
  expect_identical(one[[1L]], lss_card_spacer())
  expect_identical(one[[2L]]$kind, "table")
  expect_identical(
    row_labels(one[[2L]]),
    c(ch$item_language, ch$description_title)
  )
  runs <- one[[2L]]$rows[[2L]]$cells[[2L]]$blocks[[1L]]$runs
  expect_false(isTRUE(runs[[1L]]$italic))
  expect_true(runs[[length(runs)]]$italic)
  both <- lss_group_blocks(g, s$langs, s$theme, TRUE, NULL, TRUE, TRUE, s$state)
  expect_identical(
    row_labels(both[[2L]]),
    c(ch$item_language, ch$item_group, ch$description_title)
  )
  none <- lss_group_blocks(
    g,
    s$langs,
    s$theme,
    TRUE,
    NULL,
    TRUE,
    FALSE,
    s$state
  )
  expect_identical(row_labels(none[[2L]]), c(ch$item_language, ch$item_group))
})

test_that("the table that opens a group has the shape of an item table", {
  s <- cards_setup(cards_langs(3))
  g <- s$model$groups[[1L]]
  g$descriptions <- stats::setNames(list("Note", NA, "Nota"), s$langs)
  tbl <- lss_group_names_table(g, s$langs, s$theme, TRUE)
  rows <- list(list(
    label = "x",
    texts = stats::setNames(list("a", "b", "c"), s$langs)
  ))
  expect_identical(tbl$widths, lss_item_table(rows, s$langs, s$theme)$widths)
  expect_length(tbl$widths, 4L)
  expect_identical(tbl$header_rows, 1L)
  ch <- s$theme$chrome
  expect_identical(
    vapply(tbl$rows[[1L]]$cells, cell_text, ""),
    c(ch$item_language, lss_language_label(s$langs))
  )
  expect_identical(
    row_labels(tbl),
    c(ch$item_language, ch$item_group, ch$description_title)
  )
  expect_true(all(vapply(tbl$rows, \(r) isTRUE(r$keep_next), NA)))
  label <- tbl$rows[[2L]]$cells[[1L]]$blocks[[1L]]$runs[[1L]]
  expect_true(label$bold)
  expect_identical(label$color, s$theme$color_primary)
  expect_identical(
    cell_text(tbl$rows[[2L]]$cells[[2L]]),
    g$names[[s$langs[1L]]]
  )
  s$theme$show_language_header <- FALSE
  off <- lss_group_names_table(g, s$langs, s$theme, FALSE)
  expect_null(off$header_rows)
  expect_identical(row_labels(off), ch$item_group)
})

test_that("one language: the description table has its label and no header", {
  s <- cards_setup(cards_langs(1))
  g <- s$model$groups[[1L]]
  g$descriptions <- stats::setNames(list("Note"), s$langs)
  blocks <- lss_group_blocks(
    g,
    s$langs,
    s$theme,
    TRUE,
    NULL,
    TRUE,
    TRUE,
    s$state
  )
  tbl <- Filter(\(b) identical(b$kind, "table"), blocks)[[1L]]
  expect_null(tbl$header_rows)
  expect_length(tbl$widths, 2L)
  expect_identical(row_labels(tbl), s$theme$chrome$description_title)
})

test_that("the label column fits the labels of the table of a group", {
  s <- cards_setup(cards_langs(1))
  width <- function(key) {
    th <- s$theme
    th$chrome[[key]] <- "Gruppenbezeichnung"
    lss_cards_label_width(s$model, th, s$langs, s$state$show_attrs)
  }
  expect_gt(width("item_group"), s$theme$card_label_width_in)
  expect_gt(width("description_title"), s$theme$card_label_width_in)
})

test_that("each kind of card has its rows", {
  s <- cards_setup(cards_langs(2))
  ch <- s$theme$chrome
  leaf <- cards_of(s, cards_question(s, "age"))
  expect_identical(kinds(leaf), c("space", "table", "space", "table"))
  # The gaps of the old documents: 14 pt before an empty line of 14.1 pt,
  # and an empty line between the band and the table.
  expect_identical(
    leaf[[1L]],
    list(kind = "space", height = 14.1, keep_next = TRUE, space_before = 14)
  )
  expect_identical(
    leaf[[3L]],
    list(kind = "space", height = 14.1, keep_next = TRUE)
  )
  leaf_labels <- row_labels(item_tables(leaf)[[1L]])
  expect_identical(leaf_labels[[2L]], ch$item_question)
  expect_true(ch$item_value %in% leaf_labels)

  subq <- cards_of(s, cards_question(s, "loneliness"))
  expect_length(item_tables(subq), 3L)
  expect_identical(row_labels(item_tables(subq)[[1L]])[3], ch$item_subquestion)

  multi <- cards_of(s, cards_question(s, "nationality"))
  labels <- row_labels(item_tables(multi)[[1L]])
  expect_true(any(startsWith(labels, ch$item_options)))
  expect_true("otherchecked" %in% labels)
  expect_length(item_tables(multi), 2L)

  rank <- row_labels(item_tables(cards_of(s, cards_question(s, "devicerank")))[[
    1L
  ]])
  expect_true(any(startsWith(rank, ch$item_positions)))

  comment <- item_tables(cards_of(s, cards_question(s, "langhome")))
  expect_identical(row_labels(comment[[2L]])[3], ch$item_comment)

  dual <- cards_of(s, cards_question(s, "trustinstitutions"))
  expect_length(item_tables(dual), 6L)
  expect_length(item_tables(cards_of(s, cards_question(s, "adaptability"))), 6L)

  q <- cards_question(s, "occupation")
  q$type <- "|"
  file <- item_tables(cards_of(s, q))
  expect_length(file, 2L)
  expect_match(
    cell_text(file[[2L]]$rows[[3L]]$cells[[2L]]),
    ch$value_file_count,
    fixed = TRUE
  )
})

test_that("the item table draws each kind of row", {
  s <- cards_setup(cards_langs(2))
  th <- s$theme
  rows <- list(
    list(
      label = "Value",
      texts = list(fr = "", en = ""),
      section_header = TRUE
    ),
    list(label = "1", texts = list(fr = "Oui", en = NA), value_row = TRUE),
    list(
      label = "F",
      texts = list(fr = "a+b", en = "a+b"),
      raw = TRUE,
      span_note = TRUE
    ),
    list(
      label = "D",
      texts = list(fr = "x\ny", en = "x\ny"),
      plain = TRUE,
      span_note = TRUE
    ),
    list(
      label = "R",
      span_note = TRUE,
      lines = list(list(label = "Min", text = "Q1 > 2", face = "code"))
    ),
    list(label = "N", texts = list(fr = "note", en = "note"), span_note = TRUE)
  )
  names(rows[[1]]$texts) <- s$langs
  names(rows[[2]]$texts) <- s$langs
  t <- lss_item_table(rows, s$langs, th)
  expect_identical(t$header_rows, 1L)
  expect_false(t$rows[[1L]]$rule_above)
  head <- t$rows[[2L]]
  expect_identical(head$cells[[2L]]$fill, th$color_band)
  expect_length(head$cells[[2L]]$blocks[[1L]]$runs, 0L)
  expect_true(head$keep_next)
  value <- t$rows[[3L]]
  expect_identical(value$cells[[1L]]$blocks[[1L]]$align, "right")
  expect_null(value$cells[[1L]]$blocks[[1L]]$runs[[1L]]$bold)
  expect_identical(cell_text(value$cells[[3L]]), th$empty_marker)
  raw <- t$rows[[4L]]$cells[[2L]]
  expect_identical(raw$colspan, 2L)
  expect_identical(raw$blocks[[1L]]$runs[[1L]]$font, "code")
  expect_true(raw$blocks[[1L]]$runs[[1L]]$noproof)
  expect_identical(cell_text(t$rows[[5L]]$cells[[2L]]), "x\ny")
  rule <- t$rows[[6L]]$cells[[2L]]$blocks[[1L]]$runs
  expect_identical(rule[[2L]]$font, "code")
  note <- t$rows[[7L]]$cells[[2L]]$blocks[[1L]]$runs[[1L]]
  expect_identical(note$lang, lss_proofing_tag(th, "chrome"))
  expect_true(all(vapply(t$rows, function(r) isTRUE(r$keep_together), NA)))

  s1 <- cards_setup(cards_langs(1))
  rows1 <- lapply(rows, function(r) {
    if (!is.null(r$texts)) {
      r$texts <- r$texts[1L]
    }
    r
  })
  t1 <- lss_item_table(rows1, s1$langs, s1$theme)
  expect_null(t1$header_rows)
  expect_null(t1$rows[[1L]]$rule_above)
  expect_length(t1$rows[[3L]]$cells, 2L)
  expect_null(t1$rows[[3L]]$cells[[2L]]$colspan)
})

test_that("the meta band carries its notes on rows of one cell", {
  s <- cards_setup(cards_langs(2))
  q <- cards_question(s, "imc")
  band <- cards_of(s, q)[[2L]]
  expect_length(band$rows, 3L)
  expect_identical(band$header_rows, 1L)
  expect_identical(band$rows[[3L]]$cells[[1L]]$colspan, 5L)
  expect_true(all(vapply(band$rows, function(r) isTRUE(r$keep_next), NA)))
  expect_true(all(vapply(
    band$rows[[2L]]$cells,
    function(cl) identical(cl$valign, "center"),
    NA
  )))
  var <- band$rows[[2L]]$cells[[2L]]$blocks[[1L]]$runs[[1L]]
  expect_identical(var$font, "code")
  expect_true(var$bold)
  q$encrypted <- "Y"
  band <- cards_of(s, q)[[2L]]
  expect_length(band$rows, 4L)
  expect_identical(
    cell_text(band$rows[[4L]]$cells[[1L]]),
    s$theme$chrome$item_encrypted
  )
  plain <- cards_of(s, cards_question(s, "age"))[[2L]]
  expect_length(plain$rows, 2L)
})

test_that("show_item_heading, show_raw_filter and show_help", {
  s <- cards_setup(
    cards_langs(1),
    show_item_heading = TRUE,
    show_raw_filter = TRUE
  )
  blocks <- cards_of(s, cards_question(s, "workhours"))
  expect_identical(kinds(blocks), c("space", "par", "table", "space", "table"))
  expect_match(blocks[[2L]]$runs[[1L]]$text, "workhours", fixed = TRUE)
  filter <- blocks[[3L]]$rows[[2L]]$cells[[5L]]$blocks[[1L]]$runs
  expect_true(any(vapply(filter, function(r) identical(r$font, "code"), NA)))

  s <- cards_setup(cards_langs(1))
  q <- cards_question(s, "height")
  with <- row_labels(item_tables(cards_of(s, q))[[1L]])
  without <- row_labels(item_tables(cards_of(s, q, show_help = FALSE))[[1L]])
  expect_true(s$theme$chrome$item_help %in% with)
  expect_false(s$theme$chrome$item_help %in% without)
})

test_that("order, option conditions and exclusive options make their rows", {
  s <- cards_setup(cards_langs(2), show_raw_filter = TRUE)
  ch <- s$theme$chrome
  order <- item_tables(cards_of(s, cards_question(s, "healthself")))[[1L]]
  i <- match(ch$item_order, row_labels(order))
  cell <- order$rows[[i]]$cells[[2L]]
  expect_identical(cell$colspan, 2L)
  expect_true(cell$blocks[[1L]]$runs[[1L]]$italic)

  q <- cards_question(s, "nationality")
  q$subquestions[[1L]]$relevance <- "age >= 18"
  q$attributes <- data.frame(
    attribute = "exclude_all_others",
    value = q$subquestions[[2L]]$code,
    language = NA_character_
  )
  labels <- row_labels(item_tables(cards_of(s, q))[[1L]])
  expect_true(all(c(ch$meta_filter, ch$item_exclusive) %in% labels))
})

test_that("one language writes no merged cell and the document is sound", {
  s <- cards_setup(cards_langs(1))
  blocks <- unlist(
    lapply(s$model$groups, function(g) {
      lss_group_blocks(
        g,
        s$langs,
        s$theme,
        TRUE,
        s$state$show_attrs,
        TRUE,
        TRUE,
        s$state
      )
    }),
    recursive = FALSE
  )
  spans <- unlist(lapply(item_tables(blocks), function(t) {
    lapply(t$rows, function(r) lapply(r$cells, function(cl) cl$colspan))
  }))
  expect_null(spans)
  expect_no_error(doc_check(doc_fixture(blocks)))
})
