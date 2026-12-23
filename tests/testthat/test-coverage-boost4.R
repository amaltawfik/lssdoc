# Direct unit tests for the render_table_template helpers, targeting the
# value/filter/question paragraph branches and the implicit-coding and
# "Other:" prompt logic that the fixture data does not fully exercise.

mk_theme4 <- function(lang = "en") {
  th <- lss_render_theme()
  th$chrome <- lss_chrome_strings(lang)
  th
}
ans4 <- function(code) list(code = code, labels = list(en = code, fr = code))

test_that("lss_table_value_codes collapses sequential codes and lists the rest", {
  expect_identical(lss_table_value_codes(lapply(1:5, ans4)), "1-5")
  expect_identical(
    lss_table_value_codes(list(ans4("1"), ans4("2"), ans4("99"))),
    "1, 2, 99"
  )
  expect_identical(lss_table_value_codes(list()), "")
  expect_identical(lss_table_value_codes(list(ans4("a"), ans4("b"))), "a, b")
})

test_that("lss_other_prompt resolves the customized prompt or falls back", {
  ch <- lss_chrome_strings("en")
  expect_identical(
    lss_other_prompt(list(attributes = NULL), "en", ch),
    "Other:"
  )
  q_none <- list(
    attributes = data.frame(
      attribute = "prefix",
      value = "x",
      language = "",
      stringsAsFactors = FALSE
    )
  )
  expect_identical(lss_other_prompt(q_none, "en", ch), "Other:")
  q_lang <- list(
    attributes = data.frame(
      attribute = "other_replace_text",
      value = c("Please specify", "Bitte"),
      language = c("en", "de"),
      stringsAsFactors = FALSE
    )
  )
  expect_identical(lss_other_prompt(q_lang, "en", ch), "Please specify")
  q_empty <- list(
    attributes = data.frame(
      attribute = "other_replace_text",
      value = "Autre, precisez",
      language = "",
      stringsAsFactors = FALSE
    )
  )
  expect_identical(lss_other_prompt(q_empty, "fr", ch), "Autre, precisez")
  q_blank <- list(
    attributes = data.frame(
      attribute = "other_replace_text",
      value = "",
      language = "en",
      stringsAsFactors = FALSE
    )
  )
  expect_identical(lss_other_prompt(q_blank, "en", ch), "Other:")
})

# The text of runs, read back from a written paragraph.
runs_text4 <- function(runs) {
  if (length(runs) == 0L) {
    return("")
  }
  read_docx_summary(blocks_docx(list(doc_par(runs))))$text
}

test_that("lss_dense_value_runs covers every value-domain branch", {
  th <- mk_theme4()
  value <- function(row) runs_text4(lss_dense_value_runs(row, th, 9))
  leaf <- function(ty, answers = list()) {
    list(kind = "leaf", q = list(type = ty, answers = answers))
  }
  # MC-parent rows, enumerated answers and predefined labelled -> empty cell.
  expect_identical(
    value(list(
      kind = "subq",
      mc_parent = TRUE,
      q = list(type = "M", answers = list())
    )),
    ""
  )
  expect_identical(value(leaf("L", list(ans4("1")))), "")
  expect_identical(value(leaf("Y")), "")
  # The Other field takes the token of a short free text.
  expect_identical(value(list(kind = "other")), "[text]")
  # Short implicit tokens.
  short <- c(M = "Y/blank", P = "Y/blank", "5" = "1-5", A = "1-5", B = "1-10")
  for (ty in names(short)) {
    expect_identical(value(leaf(ty)), short[[ty]], info = ty)
  }
  # Open-ended descriptors + the X em-dash + the default fallback.
  desc <- c(
    N = "[num]",
    K = "[num]",
    S = "[text]",
    T = "[text]",
    U = "[text]",
    ";" = "[text]",
    Q = "[text]",
    D = "[date]",
    "*" = "[calc]",
    R = "[rank]",
    "|" = "[file]",
    X = "\u2014",
    ZZZ = "\u2014"
  )
  for (ty in names(desc)) {
    expect_identical(value(leaf(ty)), desc[[ty]], info = ty)
  }
  expect_true(nzchar(value(leaf(":"))))
})

test_that("lss_dense_filter_runs shows the humanized form and optional raw", {
  th <- mk_theme4()
  filter <- function(rel, show_raw) {
    runs_text4(lss_dense_filter_runs(
      list(kind = "leaf", relevance = rel),
      th,
      show_raw
    ))
  }
  # Trivial / absent relevance -> "All", with "1" as its raw line.
  all <- th$chrome$filter_all
  expect_identical(filter(NULL, TRUE), paste0(all, "\n1"))
  expect_identical(filter("1", TRUE), paste0(all, "\n1"))
  expect_identical(filter("1", FALSE), all)
  # Non-trivial relevance whose humanized form differs -> raw line added.
  with_raw <- filter('workstatus == "1"', TRUE)
  without <- filter('workstatus == "1"', FALSE)
  expect_match(with_raw, '\nworkstatus == "1"', fixed = TRUE)
  expect_false(grepl('workstatus == "1"', without, fixed = TRUE))
})

test_that("lss_dense_question_runs stacks stem, subq+facet, help and the empty marker", {
  th <- mk_theme4()
  question <- function(row) {
    runs_text4(lss_dense_question_runs(row, "en", th, TRUE, th$size_meta))
  }
  # Subquestion row WITH a second-axis facet (scale_header) + help.
  row_subq <- list(
    kind = "subq",
    parent_text = list(en = "How much do you trust ...?"),
    subq_text = list(en = "Parliament"),
    scale_header = list(en = "Trust"),
    help = list(en = "Pick one")
  )
  txt <- question(row_subq)
  for (part in c(
    "How much do you trust ...?",
    "Parliament",
    "(Trust)",
    "Pick one"
  )) {
    expect_match(txt, part, fixed = TRUE)
  }
  # Other row -> uses the Other prompt path.
  row_other <- list(
    kind = "other",
    other_q = list(attributes = NULL),
    parent_text = list(en = "x")
  )
  expect_match(question(row_other), "Other:", fixed = TRUE)
  # Empty everything -> the muted empty marker branch.
  row_empty <- list(
    kind = "leaf",
    parent_text = list(en = ""),
    help = list(en = "")
  )
  expect_identical(question(row_empty), th$empty_marker)
})
