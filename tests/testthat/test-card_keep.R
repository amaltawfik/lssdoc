# The cards keep the variable bar of a card with its item table, so that a
# page break does not leave the bar alone at the foot of a page: every
# paragraph of the bar carries w:keepNext, and so does the gap paragraph
# under it, down to the first row of the item table. The item table itself
# carries none: a long card may break across pages inside it. The heading of
# a group and what follows it (its condition, its randomization line, the
# table of its names, its description) carry it too, down to the bar of its
# first card.

# The top-level blocks of the body of a rendered document (parity_render()),
# one row each: its kind ("p" or "tbl"), its text, its first row (a table)
# as text, its numbers of rows, of paragraphs and of paragraphs that carry
# w:keepNext, whether it is the bar of a card, whether it is the heading of
# a group.
ck_blocks <- function(doc) {
  kids <- xml2::xml_find_all(doc$xml, "/w:document/w:body/*", parity_w)
  count <- function(k, path) length(xml2::xml_find_all(k, path, parity_w))
  mark <- ".//w:bookmarkStart[starts-with(@w:name, 'lssdoc_group_')]"
  first <- vapply(kids, function(k) {
    if (xml2::xml_name(k) != "tbl") return("")
    paste(parity_table_rows(k)[[1]], collapse = " | ")
  }, "")
  data.frame(
    kind = xml2::xml_name(kids),
    text = vapply(kids, parity_node_text, ""),
    first = first,
    rows = vapply(kids, count, 0L, path = "w:tr"),
    paras = vapply(kids, count, 0L, path = "descendant-or-self::w:p"),
    kept = vapply(kids, count, 0L,
                  path = "descendant-or-self::w:p[w:pPr/w:keepNext]"),
    bar = first == "No | Variable | Type | Mandatory | Filter",
    group = vapply(kids, count, 0L, path = mark) > 0L,
    stringsAsFactors = FALSE
  )
}

# The blocks from the heading of each group down to the bar of its first
# card, one data frame per group.
ck_group_runs <- function(b) {
  bars <- which(b$bar)
  lapply(which(b$group), function(h) b[h:min(bars[bars > h]), ])
}

test_that("cards: the bar of a card is kept with the first row of its table", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  b <- ck_blocks(parity_render(demo_lss(), "cards", key = "demo"))
  bars <- which(b$bar)
  expect_gt(length(bars), 40L)
  # Every paragraph of every row of the bar, the line under the bar of a
  # hidden question included.
  expect_identical(b$kept[bars], b$paras[bars])
  expect_true(any(b$rows[bars] == 3L))
  # The gap under the bar: one paragraph, kept with the item table.
  gap <- bars + 1L
  expect_true(all(b$kind[gap] == "p"))
  expect_identical(b$kept[gap], rep(1L, length(gap)))
  # The item table, opened by its row of language names, carries none: a
  # long card may break between any two of its rows.
  item <- bars + 2L
  expect_true(all(b$kind[item] == "tbl"))
  expect_true(all(startsWith(b$first[item], "Language | English")))
  expect_true(all(b$rows[item] >= 2L))
  expect_identical(b$kept[item], rep(0L, length(item)))
})

test_that("cards: a group heading is kept with the bar of its first card", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  b <- ck_blocks(parity_render(demo_lss(), "cards", key = "demo"))
  runs <- ck_group_runs(b)
  expect_length(runs, 6L)
  for (r in runs) {
    expect_identical(r$kept, r$paras, info = r$text[1])
  }
  # The heading, the table of the names in the two languages, the spacer
  # of the card and its bar; a group with a condition has its line too.
  sizes <- vapply(runs, nrow, 0L)
  expect_true(all(sizes >= 4L))
  expect_true(any(sizes > 4L))
})

# small_lss() in English and French: every group with a description and a
# condition, all in one randomization group.
ck_lss <- function() {
  lss <- small_lss(c("en", "fr"))
  gl <- lss$group_l10ns
  gl$description <- sprintf("Intro of group %s (%s)", gl$gid, gl$language)
  lss$group_l10ns <- gl
  lss$groups$grelevance <- "((age >= 18))"
  lss$groups$randomization_group <- "G1"
  lss
}

test_that("cards: what a group prints before its first card is kept with it", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  for (langs in list("en", c("en", "fr"))) {
    doc <- parity_render(ck_lss(), "cards", languages = langs,
                         show_item_heading = TRUE)
    runs <- ck_group_runs(ck_blocks(doc))
    expect_length(runs, 2L)
    for (r in runs) {
      lab <- paste(c(langs, r$text[1]), collapse = " ")
      # The heading, the line of its condition, the line of its
      # randomization group, the table of its description (under its
      # names, with two languages), the spacer of the card, the heading
      # of the card and its bar.
      expect_identical(r$kind, c("p", "p", "p", "tbl", "p", "p", "tbl"),
                       info = lab)
      expect_match(r$text[2], "age", info = lab)
      expect_match(r$text[3], "G1", info = lab)
      expect_match(r$text[4], "Intro of group", info = lab)
      expect_identical(r$kept, r$paras, info = lab)
    }
  }
})
