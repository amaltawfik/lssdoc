# The table layout keeps some rows with the row under them, so that a page
# break does not separate them (w:keepNext on the paragraphs of the cells of
# the row). The table reads as blocks, the row of a question or of a
# subquestion and the rows under it: the rows of a group stay with the first
# row of its first question, the first row of a block stays with the second,
# the last row of a block does not open a page alone, and the row of a
# comment stays with the row above it.

tk_rows <- function() {
  q <- function(kind, qid) list(kind = kind, q = list(qid = qid))
  # The row of a comment: a question row with a Field label of its own.
  comment <- function(qid) {
    list(kind = "leaf", q = list(qid = qid), field = "Comment")
  }
  list(
    list(kind = "welcome"),
    list(kind = "group"), list(kind = "group_filter"),
    list(kind = "group_random"), list(kind = "group_description"),
    q("leaf", "1"), list(kind = "value"), list(kind = "value"),
    list(kind = "value"),
    q("leaf", "2"),
    q("leaf", "3"), list(kind = "attr"),
    q("subq", "4"), q("subq", "4"), q("subq", "4"), list(kind = "value"),
    list(kind = "value"), list(kind = "order_note"),
    q("leaf", "5"), q("other", "5"),
    list(kind = "group"),
    q("leaf", "6"), list(kind = "mc_option"), comment("6"),
    list(kind = "mc_option"), comment("6"), q("other", "6"), comment("6"),
    list(kind = "endtext")
  )
}

test_that("lss_table_keep_rows() says which rows stay with the next one", {
  keep <- lss_table_keep_rows(tk_rows())
  expect_identical(keep, c(
    FALSE,                          # welcome
    TRUE, TRUE, TRUE, TRUE,         # the rows of the group
    TRUE, FALSE, TRUE, FALSE,       # question 1: its row, then its last two
    FALSE,                          # question 2: one row
    TRUE, FALSE,                    # question 3: two rows
    FALSE, FALSE,                   # question 4, an array: a row alone
    TRUE, FALSE, TRUE, FALSE,       # its last row, with values and a note
    TRUE, FALSE,                    # question 5: its row and its "Other"
    TRUE,                           # the next group
    # Question 6, a multiple choice with comments: its row with its first
    # option, each option and its "Other" with their comment. No comment is
    # kept with the option under it.
    TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, FALSE,
    FALSE                           # end text
  ))
  expect_identical(lss_table_keep_rows(list()), logical(0))
  # The last row of the table is never kept with a row that does not exist.
  expect_identical(lss_table_keep_rows(list(list(kind = "group"))), FALSE)
})

test_that("table: the paragraphs of a kept row carry w:keepNext", {
  skip_on_cran()
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  lss <- small_lss()
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(suppressWarnings(render_documentation(
    lss, out, languages = c("fr", "de"), template = "table",
    chrome_lang = "en", show_audit = FALSE
  )))
  doc <- parity_read_docx(out)
  tbls <- xml2::xml_find_all(
    doc$xml, "//w:tbl[w:tblGrid[count(w:gridCol) = 9]]", parity_w
  )
  expect_length(tbls, 1L)
  trs <- xml2::xml_find_all(tbls[[1]], "w:tr", parity_w)
  field <- vapply(trs, function(tr) {
    parity_node_text(xml2::xml_find_first(tr, "w:tc", parity_w))
  }, "")
  # Each row: is every paragraph of its cells kept with the next, or none?
  kept <- vapply(trs, function(tr) {
    n <- length(xml2::xml_find_all(tr, ".//w:p", parity_w))
    k <- length(xml2::xml_find_all(tr, ".//w:p/w:pPr/w:keepNext", parity_w))
    if (k == 0L) "none" else if (k == n) "all" else "some"
  }, "")
  expect_false("some" %in% kept)
  body <- seq_along(trs)[-1L]
  # The header row is left as flextable writes it.
  expect_identical(kept[[1]], "none")
  groups <- body[field[body] == "Group"]
  expect_length(groups, 2L)
  expect_true(all(kept[groups] == "all"))
  # The row under each banner (its description) is kept too. The first
  # question of the first group has rows of values: its row is kept with
  # them. The question of the second group is one row, followed by the end
  # text: nothing keeps it.
  first_q <- vapply(groups, function(g) {
    body[body > g & field[body] == "Question"][1]
  }, 0L)
  expect_true(all(kept[(groups + 1L)] == "all"))
  expect_identical(kept[first_q], c("all", "none"))
  # The welcome text and the end text stand alone; the last row is not kept.
  expect_identical(kept[field == "Welcome text"], "none")
  expect_identical(kept[field == "End text"], "none")
  expect_identical(kept[[length(kept)]], "none")
})
