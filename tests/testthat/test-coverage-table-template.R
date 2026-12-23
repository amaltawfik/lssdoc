# Coverage for the dense "table" (codebook) template: the row-builder
# closures (dual-scale / 2-D array, multiple-choice exclusive note,
# array "Other") and the render-side branches (scale-header rows, empty
# group name, empty answer label, the exclusive Field marker). Each test
# either calls an internal helper directly with a crafted model or a
# crafted row list, or asserts on the row kinds produced.

mk_theme_tt <- function(lang = "en") {
  th <- lss_render_theme()
  th$chrome <- lss_chrome_strings(lang)
  th
}
L2 <- c("en", "fr")

# ---- lss_dense_blocks: empty rows guard ------------------------------------

test_that("lss_dense_blocks returns no block for empty rows", {
  th <- mk_theme_tt()
  state <- lss_render_state(NULL)
  expect_identical(lss_dense_blocks(list(), L2, th, TRUE, state), list())
})

# ---- lss_dense_blocks: crafted mixed rows ----------------------------------
# The branches that never fire for a clean demo: a scale_header row, a group
# row with an empty name, a value row with an empty label, an mc_exclusive
# row (Field "Exclusive").

test_that("lss_dense_blocks renders scale-header, empty-name, empty-label and exclusive rows", {
  th <- mk_theme_tt()
  state <- lss_render_state(NULL)
  rows <- list(
    list(kind = "group", name_by_lang = list(en = "", fr = "")),
    list(kind = "scale_header", text = "Value (scale 1)"),
    list(kind = "value", code = "1", labels = list(en = "", fr = "")),
    list(kind = "mc_exclusive", text = "When checked, clears others")
  )
  out <- lss_dense_blocks(rows, L2, th, TRUE, state)
  expect_length(out, 1L)
  text <- function(cell) {
    paste(
      vapply(cell$blocks[[1]]$runs, function(r) r$text %||% "\n", ""),
      collapse = ""
    )
  }
  body <- lapply(out[[1]]$rows[-1], function(r) vapply(r$cells, text, ""))
  expect_length(body, 4L)
  expect_identical(body[[1]][8:9], rep(th$empty_marker, 2L))
  expect_identical(body[[2]][[7]], "Value (scale 1)")
  expect_identical(body[[3]][8:9], rep(th$empty_marker, 2L))
  expect_identical(body[[4]][[1]], "Exclusive")
})

# ---- lss_table_text_row: NULL / empty language settings (line 305) -------

test_that("lss_table_text_row returns NULL when the survey has no language settings", {
  lss_no_ls <- list(survey_language_settings = NULL)
  expect_null(
    lss_table_text_row(lss_no_ls, L2, "surveyls_welcometext", "welcome")
  )
  lss_zero <- list(
    survey_language_settings = data.frame(
      surveyls_language = character(0),
      surveyls_welcometext = character(0),
      stringsAsFactors = FALSE
    )
  )
  expect_null(
    lss_table_text_row(lss_zero, L2, "surveyls_welcometext", "welcome")
  )
})

# ---- row builder: multi-scale value rows (lines 435, 440-443) ------------
# A leaf question whose $scales carries two bundles, the second empty, so
# emit_value_rows_for() emits a "scale_header" row (440-443) for the first
# and skips the empty second bundle with `next` (435).

test_that("emit_value_rows_for emits a scale-header row and skips an empty scale", {
  th <- mk_theme_tt()
  a1 <- list(
    code = "1",
    labels = list(en = "Low", fr = "Bas"),
    aid = "10",
    scale_id = "0",
    sortorder = "0"
  )
  q <- list(
    type = "L",
    code = "qA",
    mandatory = "N",
    relevance = NULL,
    other = "N",
    texts = list(
      en = list(question = "Stem A", help = NULL),
      fr = list(question = "Tige A", help = NULL)
    ),
    answers = list(a1),
    scales = list(list(a1), list()), # scale 1: one answer; scale 2: empty
    subquestions = NULL,
    attributes = NULL
  )
  g <- list(questions = list(q))
  state <- lss_render_state(NULL)
  rows <- lss_table_template_rows_for_group(
    g,
    L2,
    th,
    show_help = TRUE,
    state = state,
    show_groups = FALSE
  )
  kinds <- vapply(rows, function(r) as.character(r$kind), character(1L))
  expect_true("scale_header" %in% kinds)
  # exactly one value row survives (the empty scale contributed none)
  expect_identical(sum(kinds == "value"), 1L)
})

# ---- row builder: non-dual array subquestions -> sq_scale (line 592) -----
# and the array-level "Other" free-text row (lines 657-664).

test_that("a non-dual array with subquestions and Other builds sq/value/other rows", {
  th <- mk_theme_tt()
  mk_sq <- function(code, q, fr) {
    list(
      code = code,
      scale_id = "0",
      texts = list(
        en = list(question = q, help = NULL),
        fr = list(question = fr, help = NULL)
      )
    )
  }
  q <- list(
    type = "F",
    code = "qF",
    mandatory = "N",
    relevance = NULL,
    other = "Y",
    texts = list(
      en = list(question = "Array stem", help = NULL),
      fr = list(question = "Tige", help = NULL)
    ),
    answers = list(
      list(code = "1", labels = list(en = "Yes", fr = "Oui")),
      list(code = "2", labels = list(en = "No", fr = "Non"))
    ),
    scales = NULL,
    subquestions = list(
      mk_sq("SQ1", "Row 1", "Ligne 1"),
      mk_sq("SQ2", "Row 2", "Ligne 2")
    ),
    attributes = NULL
  )
  g <- list(questions = list(q))
  state <- lss_render_state(NULL)
  rows <- lss_table_template_rows_for_group(
    g,
    L2,
    th,
    show_help = TRUE,
    state = state,
    show_groups = FALSE
  )
  kinds <- vapply(rows, function(r) as.character(r$kind), character(1L))
  expect_true("subq" %in% kinds)
  expect_true("other" %in% kinds)
})

# ---- row builder: dual-scale array, no dualscale header (lines 635-637) --
# A type "1" question whose $scales has two bundles (dual_scale = TRUE) but
# no dualscale_header* attribute, so lss_dualscale_header() returns NULL and
# the "Scale N" fallback header is used.

test_that("a dual-scale array without a header attribute falls back to 'Scale N'", {
  th <- mk_theme_tt()
  a0 <- list(code = "1", labels = list(en = "Low", fr = "Bas"), scale_id = "0")
  a1 <- list(code = "1", labels = list(en = "A", fr = "A"), scale_id = "1")
  q <- list(
    type = "1",
    code = "qD",
    mandatory = "N",
    relevance = NULL,
    other = "N",
    texts = list(
      en = list(question = "Dual stem", help = NULL),
      fr = list(question = "Tige duale", help = NULL)
    ),
    answers = list(a0, a1),
    scales = list("0" = list(a0), "1" = list(a1)), # length 2 -> dual scale
    subquestions = list(list(
      code = "SQ1",
      scale_id = "0",
      texts = list(
        en = list(question = "Sub 1", help = NULL),
        fr = list(question = "Sous 1", help = NULL)
      )
    )),
    attributes = NULL # no dualscale_headerA/B -> NULL header -> fallback
  )
  g <- list(questions = list(q))
  state <- lss_render_state(NULL)
  rows <- lss_table_template_rows_for_group(
    g,
    L2,
    th,
    show_help = TRUE,
    state = state,
    show_groups = FALSE
  )
  subq_rows <- Filter(function(r) identical(r$kind, "subq"), rows)
  expect_true(length(subq_rows) >= 1L)
  # chrome$item_scale (en) is "Scale"; fallback header reads "Scale 1"
  expect_match(subq_rows[[1]]$scale_header[["en"]], "^Scale ")
})

# ---- row builder: multiple-choice exclusive note (lines 528-531) ---------

test_that("emit_multiple_choice emits an exclusive-option note row", {
  th <- mk_theme_tt()
  mk_sq <- function(code, q, fr) {
    list(
      code = code,
      texts = list(
        en = list(question = q, help = NULL),
        fr = list(question = fr, help = NULL)
      )
    )
  }
  q <- list(
    type = "M",
    code = "qM",
    mandatory = "N",
    relevance = NULL,
    other = "N",
    texts = list(
      en = list(question = "MC stem", help = NULL),
      fr = list(question = "Tige MC", help = NULL)
    ),
    answers = NULL,
    scales = NULL,
    subquestions = list(
      mk_sq("SQ1", "Opt 1", "Opt 1 fr"),
      mk_sq("SQ2", "Opt 2", "Opt 2 fr")
    ),
    attributes = data.frame(
      attribute = "exclude_all_others",
      value = "SQ1",
      language = "",
      stringsAsFactors = FALSE
    )
  )
  g <- list(questions = list(q))
  state <- lss_render_state(NULL)
  rows <- lss_table_template_rows_for_group(
    g,
    L2,
    th,
    show_help = TRUE,
    state = state,
    show_groups = FALSE
  )
  kinds <- vapply(rows, function(r) as.character(r$kind), character(1L))
  expect_true("mc_exclusive" %in% kinds)
})

# ---- lss_dense_question_runs: subq facet + empty add_line ----------------
# Facet present but subquestion label empty: the cell shows just the facet.
# A subq row whose label AND facet are both empty adds no line.

test_that("lss_dense_question_runs handles a facet-only subq and an empty subq label", {
  th <- mk_theme_tt()
  # facet present, subq label empty -> the facet alone
  facet_only <- list(
    kind = "subq",
    parent_text = list(en = "Stem"),
    subq_text = list(en = ""),
    scale_header = list(en = "Trust"),
    help = NULL
  )
  p1 <- ta_cell(facet_only, "en", th, show_help = FALSE)
  expect_identical(p1$txt, c("Stem", "\n", "Trust"))
  # subq label empty AND no facet -> no line
  empty_subq <- list(
    kind = "subq",
    parent_text = list(en = "Stem"),
    subq_text = list(en = ""),
    scale_header = NULL,
    help = NULL
  )
  p2 <- ta_cell(empty_subq, "en", th, show_help = FALSE)
  expect_identical(p2$txt, "Stem")
})

# ---- %||_% null-coalesce helper (line 1214) ------------------------------

test_that("%||_% returns the fallback for NULL / empty and the value otherwise", {
  expect_identical(`%||_%`(NULL, "fallback"), "fallback")
  expect_identical(`%||_%`("", "fallback"), "fallback")
  expect_identical(`%||_%`("x", "fallback"), "x")
})
