# The rows of the table layout of the documentation, as records that
# R/dense_build.R draws: the welcome and end text rows, the rows of each
# group, the lines of the Filter cell, the rows kept with the next one, and
# the widths of the Field column and of the columns that grow.

#' Build the Welcome / End text row for the table, when
#' the survey has non-empty content in at least one displayed
#' language. Returns `NULL` if all languages are empty.
#'
#' `field` is the `survey_language_settings` column (typically
#' `surveyls_welcometext` or `surveyls_endtext`); `kind` is the row
#' marker ("welcome" / "endtext") used by the rendering loop.
#' @keywords internal
#' @noRd
lss_table_text_row <- function(lss, langs, field, kind) {
  ls <- lss$survey_language_settings
  if (is.null(ls) || nrow(ls) == 0L) return(NULL)
  vals <- vapply(langs, function(lg) {
    v <- ls[[field]][ls$surveyls_language == lg]
    if (length(v) == 0L) NA_character_ else v[1]
  }, character(1))
  if (!any(!is.na(vals) & nzchar(lss_trim(vals)))) return(NULL)
  list(
    kind = kind,
    text_by_lang = stats::setNames(as.list(vals), langs)
  )
}

#' Walk the model and produce the flat list of rows that will become
#' the table -- alternating "section" markers (group
#' banners) and "item" rows (one per variable).
#'
#' Each "item" row is normalized in this builder so the main
#' renderer never has to look at the question structure again:
#' `no`, `variable` (the LimeSurvey data column, `parent_subq` for
#' compound subqs), `type_label`, `mandatory_label`, `relevance`,
#' `group_relevance`, `subq_relevance` (the condition of the
#' subquestion(s) a row stands for), `array_filter` (the sources of the
#' array filters of the question, `lss_array_filter_sources()`), `hidden`,
#' `encrypted` (`lss_question_encrypted()`),
#' plus pre-extracted texts per language (`parent_text`, `subq_text`,
#' `help`) and the
#' question/subquestion model objects so
#' the cell composer can pull the answer scale or the implicit-coding
#' descriptor at render time.
#'
#' `no` is the number label read from `state$numbers` (see
#' `lss_item_label()`): the question's number on a leaf row, on the
#' parent row of a multiple choice or a ranking and on an "Other" or
#' comment row; `<question>.<k>` on the k-th row standing for one
#' subquestion (array row, option, rank position); an en dash throughout
#' an unnumbered question.
#'
#' The group row holds the name of the group in each language as the
#' author wrote it, with no number: `NA` (printed as the empty marker)
#' for a language without a name when another language has one,
#' "Group <gid>" in every column when none has one.
#'
#' Also advances `state$group_index`, which names the bookmark of the
#' group row (`lss_group_bookmark()`), the target of the table of
#' contents. The progress bar is updated at each group boundary.
#'
#' @keywords internal
#' @noRd
lss_table_template_rows_for_group <- function(g, langs, theme,
                                              show_help, state,
                                              show_groups = TRUE,
                                              show_group_description = TRUE) {
  chrome <- theme$chrome
  rows <- list()
  # The group index advances even when the row itself is hidden, so
  # that the bookmarks of the groups keep the count of the cards.
  state$group_index <- state$group_index + 1L
  if (isTRUE(show_groups)) {
    # Group row: Field = "Group" label, language columns hold the
    # name as written, NA (the empty marker) where a language has none,
    # "Group <gid>" in every column when no language has one.
    group_names <- stats::setNames(
      lapply(langs, function(lg) {
        raw <- g$names[[lg]]
        if (lss_any_present(list(raw))) raw else NA_character_
      }),
      langs
    )
    if (!lss_any_present(group_names)) {
      group_names[] <- list(lss_group_title(g, langs))
    }
    rows[[length(rows) + 1L]] <- list(
      kind = "group",
      name_by_lang = group_names,
      group_index = state$group_index
    )
    # The group's condition, when it has one: a row right under the
    # banner, before the description, drawn like the description row.
    if (lss_has_condition(g$relevance)) {
      rows[[length(rows) + 1L]] <- list(
        kind = "group_filter",
        relevance = g$relevance
      )
    }
    # Its randomization group, when it is shared: a row after the
    # condition, drawn like it.
    shuffled <- lss_group_random_note(g, theme, state$random_groups$groups)
    if (!is.null(shuffled)) {
      rows[[length(rows) + 1L]] <- list(kind = "group_random", text = shuffled)
    }
    # Group description (when the author wrote one): a row right under
    # the banner carrying the localized intro text, mirroring what the
    # cards template renders below the group title. Skipped when every
    # language is blank, so a group without a description adds no row.
    desc_vals <- vapply(langs, function(lg) {
      v <- if (!is.null(g$descriptions[[lg]])) g$descriptions[[lg]] else NA_character_
      if (is.null(v) || is.na(v)) NA_character_ else as.character(v)
    }, character(1))
    if (isTRUE(show_group_description) &&
        any(!is.na(desc_vals) & nzchar(lss_trim(desc_vals)))) {
      rows[[length(rows) + 1L]] <- list(
        kind = "group_description",
        text_by_lang = stats::setNames(as.list(desc_vals), langs)
      )
    }
  }

  # Build one Question row per variable (carrying the meta and the
  # question/subq/help text) followed by N Value rows (one per
  # enumerated answer code, each carrying its label per language).
  # Variables with no enumerated answers produce only the Question
  # row -- the implicit-coding descriptor sits in their Value cell.
  emit_question_row <- function(kind, no, variable, q, sq = NULL,
                                other_q = NULL) {
    list(
      kind = kind, no = no, variable = variable,
      hidden = lss_question_hidden(q$attributes),
      encrypted = lss_question_encrypted(q$encrypted),
      type_label = if (identical(kind, "other")) chrome$type_text_other
                   else lss_localized_type_label(q, theme),
      mandatory_label = lss_yes_no(
        if (identical(kind, "other")) "N" else q$mandatory, theme,
        soft = TRUE
      ),
      relevance = q$relevance,
      group_relevance = q$group_relevance,
      # A row that stands for one subquestion carries its condition too
      # (a cell of a two-dimensional array adds its column's below).
      subq_relevance = if (!is.null(sq)) sq$relevance else NULL,
      # The array filters of the question, read before a comment row
      # changes the type of its copy of the question.
      array_filter = lss_array_filter_sources(q),
      parent_text = stats::setNames(
        lapply(langs, function(lg) q$texts[[lg]]$question), langs
      ),
      subq_text = if (!is.null(sq)) {
        stats::setNames(
          lapply(langs, function(lg) sq$texts[[lg]]$question), langs
        )
      } else NULL,
      help = if (identical(kind, "other")) NULL else {
        stats::setNames(
          lapply(langs, function(lg) q$texts[[lg]]$help), langs
        )
      },
      q = q, sq = sq, other_q = other_q
    )
  }

  emit_value_rows_for <- function(q) {
    # Predefined labelled scales (C/E/Y/G) store no answers in the .lss but
    # carry fixed localizable codes -- list them like a stored scale so the
    # dense table documents the value domain instead of leaving it blank.
    # Each language column takes the labels in its own language, or in the
    # chrome language when lssdoc has no strings for it.
    if (length(q$answers) == 0L) {
      labelled <- lss_predefined_labelled(q$type)
      if (is.null(labelled)) return(list())
      packs <- lapply(langs, lss_builtin_strings, chrome = chrome)
      out <- list()
      for (cl in labelled) {
        out[[length(out) + 1L]] <- list(
          kind = "value",
          code = cl[1],
          labels = stats::setNames(
            lapply(packs, function(p) p[[cl[2]]]), langs
          )
        )
      }
      return(out)
    }
    multi_scale <- !is.null(q$scales) && length(q$scales) > 1L
    bundles <- if (multi_scale) q$scales else list(q$answers)
    out <- list()
    for (si in seq_along(bundles)) {
      ans <- bundles[[si]]
      if (length(ans) == 0L) next
      if (multi_scale) {
        # Dual-scale separator: a tinted scale-header row carrying
        # "Value (scale N)" on the left so the reader sees a break
        # between the two response axes.
        out[[length(out) + 1L]] <- list(
          kind = "scale_header",
          text = sprintf(chrome$item_value_scale_fmt, si)
        )
      }
      for (a in ans) {
        out[[length(out) + 1L]] <- list(
          kind = "value",
          code = a$code,
          labels = stats::setNames(
            lapply(langs, function(lg) a$labels[[lg]]), langs
          )
        )
      }
    }
    out
  }

  # Value rows for a plain answer list (one scale of a dual-scale array),
  # without the "Value (scale N)" separators that emit_value_rows_for adds
  # for the combined view -- here each scale is its own single-choice row.
  emit_values <- function(ans) {
    out <- list()
    for (a in ans) {
      out[[length(out) + 1L]] <- list(
        kind = "value",
        code = a$code,
        labels = stats::setNames(
          lapply(langs, function(lg) a$labels[[lg]]), langs
        )
      )
    }
    out
  }

  # The attribute rows of `x` (a question or a subquestion): the rows
  # lss_attr_rows() gives the cards for the attributes of `show_attrs`, in
  # the same order, each with the name of its attribute (NULL for the rules
  # of a family), its kind (`attr_kind`), the `lines` of the rules of a
  # family, `raw` (TRUE for the formula of a computed question, drawn as
  # written in the code font) and `merge`, TRUE when its text is the same in
  # every language.
  attr_rows <- function(x) {
    lapply(lss_attr_rows(x, langs, theme, state$show_attrs), function(ar) {
      list(
        kind = "attr", attribute = ar$attribute, attr_kind = ar$kind,
        label = ar$label, texts = ar$texts, lines = ar$lines,
        raw = isTRUE(ar$raw),
        merge = length(unique(unlist(ar$texts))) == 1L
      )
    })
  }

  # The "Exclusive" row of a row that stands for subquestion `sq`, where
  # the card of that subquestion prints it (lss_exclusive_text()); an empty
  # list otherwise.
  exclusive_rows <- function(q, sq) {
    text <- lss_exclusive_text(q, sq, chrome)
    if (is.null(text)) return(list())
    list(list(kind = "mc_exclusive", text = text))
  }

  # The "Default value" row of the item (lss_default_row(): the question,
  # its subquestion `sq`, or its "Other" text), with `merge` TRUE when every
  # language has the same text; an empty list when it has none.
  default_rows <- function(q, sq = NULL, other = FALSE) {
    dr <- lss_default_row(q, langs, theme, state$model$base_language,
                          sq = sq, other = other)
    if (is.null(dr)) return(list())
    list(list(kind = "default", label = dr$label, texts = dr$texts,
              merge = isTRUE(dr$span_note),
              chrome_note = isTRUE(dr$chrome_note)))
  }

  # The "Order" row of question `q` (label item_order), or NULL: the order
  # of its items (lss_order_note()), then the randomization group of the
  # question when it is shared (lss_random_group_note()), each closed by a
  # full stop when another follows.
  order_note_row <- function(q) {
    notes <- c(lss_order_note(q, theme),
               lss_random_group_note(q, theme, state$random_groups$questions))
    if (length(notes) == 0L) return(NULL)
    list(kind = "order_note", text = paste(notes, collapse = ". "),
         field_label = chrome$item_order)
  }

  # The row of a comment variable, registered in the variable index under
  # `no`: a short free text (its Value cell takes the token of type S),
  # with the label "Comment" in the Field column, as on the card of the
  # comment of a list, never mandatory (a comment field is not, whatever
  # the question says, as the card of the comment and the "Other" row
  # print), and without the help of the question. The language
  # cells hold `texts`, by default the stem (the comment of a list with
  # comment); the comment of an option of a multiple choice with comments
  # passes the label of the option, the comment of its "Other" the prompt.
  # `sq`, the option, adds its condition to the Filter cell. The file count
  # of a file upload is built the same way, with its own `field`, `type`
  # (whose token the Value cell takes) and `type_label`.
  emit_comment_row <- function(q, no, variable, texts = NULL, sq = NULL,
                               field = chrome$item_comment, type = "S",
                               type_label = chrome$type_text_short) {
    state$index_entries[[length(state$index_entries) + 1L]] <- list(
      code = variable, no = no
    )
    cr <- emit_question_row("leaf", no, variable, q = q, sq = sq)
    cr$q$type <- type
    cr$q$answers <- list()
    cr$type_label <- type_label
    cr$mandatory_label <- lss_yes_no("N", theme)
    cr$field <- field
    cr$help <- NULL
    if (!is.null(texts)) cr$parent_text <- texts
    cr
  }

  # One grouped block for a multiple-choice question: a parent
  # Question row (stem once, Variable = parent_*, the implicit
  # "Y/blank" coding in the Value cell) followed by one row per option
  # carrying that option's FULL variable code -- so the dense table
  # keeps every exported variable on its own findable row -- with the
  # option label in the language columns. The parent row carries the
  # question's number (`28`), each option row its sub-item number
  # (`28.1`, `28.2`, ...), and each option variable is registered in the
  # variable index under that sub-item number. With comments (type P),
  # each option row and the "Other" row are followed by the row of their
  # comment variable, at the same number. A multiple choice (type M) with
  # "Other" has one more option row after those of the survey, the box of
  # "Other" (`lss_other_checked_variable()`), at the question's number.
  emit_multiple_choice <- function(q) {
    comments <- identical(q$type, "P")
    out <- list()
    parent_no <- lss_item_label(state$numbers, q$qid)
    # The parent row is a pure question header: stem, type, filter, but
    # NO variable code and NO value. In this dense table every option
    # row below is a real variable that carries its own name AND its own
    # value domain, so the header itself documents neither -- it is not a
    # data column. `mc_parent = TRUE` tells the renderer to leave its
    # Value cell blank (lss_dense_value_runs() would otherwise print the
    # type's implicit token here).
    prow <- emit_question_row("leaf", parent_no, "", q = q)
    prow$mc_parent <- TRUE
    out[[length(out) + 1L]] <- prow
    out <- c(out, attr_rows(q))
    # The options checked by default: one row for all of them.
    out <- c(out, default_rows(q))
    # Each option's binary coding token (Y = selected, blank = not).
    # Documented per option, in the Value column, so every variable row
    # is a self-contained dictionary entry (name | value domain | label).
    value_token <- "Y/blank"
    for (k in seq_along(q$subquestions)) {
      sq <- q$subquestions[[k]]
      item_code <- lss_variable_name(q$code, sq$code,
                                     style = theme$variable_names)
      option_no <- lss_item_label(state$numbers, q$qid, k)
      state$index_entries[[length(state$index_entries) + 1L]] <- list(
        code = item_code, no = option_no
      )
      labels <- stats::setNames(
        lapply(langs, function(lg) sq$texts[[lg]]$question), langs
      )
      out[[length(out) + 1L]] <- list(
        kind = "mc_option",
        no = option_no,
        variable = item_code,
        value_token = value_token,
        relevance = sq$relevance,
        labels = labels
      )
      if (comments) {
        out[[length(out) + 1L]] <- emit_comment_row(
          q, option_no, lss_comment_variable(q, sq$code, theme$variable_names),
          texts = labels, sq = sq
        )
      }
    }
    checked <- lss_other_checked_variable(q, theme$variable_names)
    if (!is.null(checked)) {
      state$index_entries[[length(state$index_entries) + 1L]] <- list(
        code = checked, no = parent_no
      )
      out[[length(out) + 1L]] <- list(
        kind = "mc_option",
        no = parent_no,
        variable = checked,
        value_token = value_token,
        labels = lss_other_checked_labels(langs, chrome)
      )
    }
    excl <- lss_exclusive_options_text(q, chrome)
    if (!is.null(excl)) {
      out[[length(out) + 1L]] <- list(kind = "mc_exclusive", text = excl)
    }
    onr <- order_note_row(q)
    if (!is.null(onr)) out[[length(out) + 1L]] <- onr
    if (identical(q$other, "Y")) {
      item_code <- lss_other_variable(q, theme$variable_names)
      state$index_entries[[length(state$index_entries) + 1L]] <- list(
        code = item_code, no = parent_no
      )
      out[[length(out) + 1L]] <- emit_question_row(
        "other", parent_no, item_code, q = q, other_q = q
      )
      if (comments) {
        out[[length(out) + 1L]] <- emit_comment_row(
          q, parent_no, lss_comment_variable(q, "other", theme$variable_names),
          texts = stats::setNames(
            lapply(langs, function(lg) lss_other_prompt(q, lg, chrome)), langs
          )
        )
      }
    }
    out
  }

  # One grouped block for a ranking question: a parent stem row (the
  # question's number), one row per rank column (named by the rank,
  # `code[1]`, carrying its rank and its sub-item number `28.1`, `28.2`,
  # ...; as many as lss_ranking_positions() gives), then the items as value
  # rows (the codes a rank column can hold).
  emit_ranking <- function(q) {
    out <- list()
    parent_no <- lss_item_label(state$numbers, q$qid)
    prow <- emit_question_row("leaf", parent_no, "", q = q)
    prow$mc_parent <- TRUE
    out[[length(out) + 1L]] <- prow
    out <- c(out, attr_rows(q))
    for (i in seq_len(lss_ranking_positions(q))) {
      item_code <- lss_variable_name(q$code, i, style = theme$variable_names)
      position_no <- lss_item_label(state$numbers, q$qid, i)
      state$index_entries[[length(state$index_entries) + 1L]] <- list(
        code = item_code, no = position_no
      )
      out[[length(out) + 1L]] <- list(
        kind = "mc_option", no = position_no,
        variable = item_code, value_token = "",
        labels = stats::setNames(
          rep(list(sprintf(chrome$item_rank_fmt, i)), length(langs)), langs
        )
      )
    }
    # The row of an item carries its own condition, which its Filter cell
    # prints (lss_table_filter_row_lines()).
    items <- emit_values(lss_ranking_items(q, langs))
    for (k in seq_along(items)) {
      items[[k]]$relevance <- q$subquestions[[k]]$relevance
    }
    out <- c(out, items)
    onr <- order_note_row(q)
    if (!is.null(onr)) out[[length(out) + 1L]] <- onr
    out
  }

  for (q in g$questions) {
      info <- lss_type_info(q$type)
      # The question's own number: leaf row, parent row, "Other" and
      # comment rows. A row standing for one subquestion gets the sub-item
      # number `<question>.<k>`, k counting the question's sub-item rows in
      # the order they are emitted.
      q_no <- lss_item_label(state$numbers, q$qid)
      if (identical(info$family, "multiple") &&
          length(q$subquestions) > 0L) {
        rows <- c(rows, emit_multiple_choice(q))
      } else if (identical(q$type, "R")) {
        rows <- c(rows, emit_ranking(q))
      } else if (isTRUE(info$has_subquestions) && length(q$subquestions) > 0L) {
        # Dual-scale arrays (type 1): one row per (subquestion x scale),
        # each a single-choice variable named `<q>_<subq>_<0|1>`, with the
        # scale (dualscale header) shown in the Question cell and just that
        # scale's answers below -- mirroring the cards layout.
        dual_scale <- isTRUE(info$has_scales) &&
          !is.null(q$scales) && length(q$scales) > 1L
        sq_scale <- function(s) {
          # Defensive default: a subquestion without a scale_id maps to scale
          # "0". covr cannot trace this closure because it is only ever invoked
          # through vapply()/Filter(), so its body reads as uncovered even when
          # the enclosing 2-D array path runs; excluded from coverage.
          # nocov start
          if (is.null(s$scale_id) || is.na(s$scale_id)) "0" else as.character(s$scale_id)
          # nocov end
        }
        two_d <- !dual_scale &&
          length(unique(vapply(q$subquestions, sq_scale, character(1)))) > 1L
        k <- 0L
        if (two_d) {
          # Two-dimensional array: rows (scale 0) x columns (scale 1) ->
          # one variable per cell, `parent[row_col]`, with the column label
          # in the Question cell (reusing the scale_header line).
          rows_sq <- Filter(function(s) sq_scale(s) == "0", q$subquestions)
          cols_sq <- Filter(function(s) sq_scale(s) != "0", q$subquestions)
          for (rsq in rows_sq) for (csq in cols_sq) {
            k <- k + 1L
            sub_no <- lss_item_label(state$numbers, q$qid, k)
            item_code <- lss_variable_name(
              q$code, paste0(rsq$code, "_", csq$code),
              style = theme$variable_names
            )
            state$index_entries[[length(state$index_entries) + 1L]] <- list(
              code = item_code, no = sub_no
            )
            qr <- emit_question_row("subq", sub_no, item_code,
                                    q = q, sq = rsq)
            qr$subq_relevance <- c(rsq$relevance, csq$relevance)
            qr$scale_header <- stats::setNames(
              lapply(langs, function(lg) csq$texts[[lg]]$question), langs
            )
            rows[[length(rows) + 1L]] <- qr
            # The attributes of the row subquestion, then the question's,
            # then the Exclusive row, as on the card of the cell.
            rows <- c(rows, attr_rows(rsq), attr_rows(q),
                      exclusive_rows(q, rsq), default_rows(q, rsq))
            rows <- c(rows, emit_value_rows_for(q))
          }
        } else {
        for (sq in q$subquestions) {
          if (dual_scale) {
            for (si in seq_along(q$scales)) {
              k <- k + 1L
              sub_no <- lss_item_label(state$numbers, q$qid, k)
              item_code <- lss_variable_name(q$code, sq$code, si - 1L,
                                             theme$variable_names)
              state$index_entries[[length(state$index_entries) + 1L]] <- list(
                code = item_code, no = sub_no
              )
              qr <- emit_question_row("subq", sub_no, item_code,
                                      q = q, sq = sq)
              hdr <- lss_dualscale_header(q, si, langs)
              qr$scale_header <- if (!is.null(hdr)) {
                hdr
              } else {
                stats::setNames(
                  rep(list(paste(chrome$item_scale, si)), length(langs)), langs
                )
              }
              rows[[length(rows) + 1L]] <- qr
              rows <- c(rows, attr_rows(sq), attr_rows(q),
                        exclusive_rows(q, sq), default_rows(q, sq))
              rows <- c(rows, emit_values(q$scales[[si]]))
            }
          } else {
            k <- k + 1L
            sub_no <- lss_item_label(state$numbers, q$qid, k)
            item_code <- lss_variable_name(q$code, sq$code,
                                           style = theme$variable_names)
            state$index_entries[[length(state$index_entries) + 1L]] <- list(
              code = item_code, no = sub_no
            )
            rows[[length(rows) + 1L]] <- emit_question_row(
              "subq", sub_no, item_code, q = q, sq = sq
            )
            # The attributes of the subquestion, then the question's, then
            # the Exclusive row and the default value, as on the card of the
            # subquestion.
            rows <- c(rows, attr_rows(sq), attr_rows(q),
                      exclusive_rows(q, sq), default_rows(q, sq))
            rows <- c(rows, emit_value_rows_for(q))
          }
        }
        }
        # The order of the subquestions and the randomization group: one
        # row after the rows of the last subquestion.
        onr <- order_note_row(q)
        if (!is.null(onr)) rows[[length(rows) + 1L]] <- onr
        if (identical(q$other, "Y")) {
          item_code <- lss_other_variable(q, theme$variable_names)
          state$index_entries[[length(state$index_entries) + 1L]] <- list(
            code = item_code, no = q_no
          )
          rows[[length(rows) + 1L]] <- emit_question_row(
            "other", q_no, item_code, q = q, other_q = q
          )
        }
      } else {
        state$index_entries[[length(state$index_entries) + 1L]] <- list(
          code = q$code, no = q_no
        )
        rows[[length(rows) + 1L]] <- emit_question_row(
          "leaf", q_no, q$code, q = q
        )
        rows <- c(rows, attr_rows(q), default_rows(q))
        rows <- c(rows, emit_value_rows_for(q))
        onr <- order_note_row(q)
        if (!is.null(onr)) rows[[length(rows) + 1L]] <- onr
        # Single-choice "Other" free-text column, then its default text.
        if (identical(q$other, "Y")) {
          item_code <- lss_other_variable(q, theme$variable_names)
          state$index_entries[[length(state$index_entries) + 1L]] <- list(
            code = item_code, no = q_no
          )
          rows[[length(rows) + 1L]] <- emit_question_row(
            "other", q_no, item_code, q = q, other_q = q
          )
          rows <- c(rows, default_rows(q, other = TRUE))
        }
        # List-with-comment (type O) free-text comment column, with the
        # stem in the language cells.
        if (identical(q$type, "O")) {
          rows[[length(rows) + 1L]] <- emit_comment_row(
            q, q_no, lss_comment_variable(q, style = theme$variable_names)
          )
        }
        # File upload: the column of the number of files uploaded, with the
        # stem in the language cells.
        file_count <- lss_file_count_variable(q, theme$variable_names)
        if (!is.null(file_count)) {
          rows[[length(rows) + 1L]] <- emit_comment_row(
            q, q_no, file_count, field = chrome$item_file_count,
            type = "N", type_label = chrome$type_number
          )
        }
      }
  }
  rows
}

#' The lines of the Filter cell of a table row
#'
#' The one rule, read by `lss_dense_filter_runs()` to fill the cell and by
#' `lss_dense_widths()` to size the column. A question row
#' (`leaf`, `subq`, `other`) prints the levels of its question, group and
#' subquestion(s) and the array filters of its question. An option of a
#' multiple choice, and an item of a ranking (a `value` row that carries the
#' `relevance` of its item), print the one line of their own condition, and
#' nothing without one (the parent row carries the group and question
#' lines). The value rows of the other types carry no `relevance`: an
#' answer option has no condition. Every other row leaves the cell empty.
#'
#' @return A list of `lss_filter_lines()` lines, or `NULL` when the cell
#'   stays empty.
#' @keywords internal
#' @noRd
lss_table_filter_row_lines <- function(r, theme) {
  if (r$kind %in% c("mc_option", "value")) {
    if (!lss_has_condition(r$relevance)) {
      return(NULL)
    }
    return(lss_filter_lines(NA_character_, NULL, r$relevance, theme))
  }
  if (!r$kind %in% c("leaf", "subq", "other")) {
    return(NULL)
  }
  lss_filter_lines(r$relevance, r$group_relevance, r$subq_relevance, theme,
                   array_filter = r$array_filter)
}

#' Text of the No cell of a table row: the number label, or empty when
#' the row carries none (`NULL` or `NA`)
#' @keywords internal
#' @noRd
lss_table_no_cell <- function(no) {
  if (is.null(no) || length(no) == 0L || is.na(no[1])) "" else as.character(no[1])
}

#' The label of the box of "Other" of a multiple choice, by language
#'
#' The built-in label `value_other_checked` in the language of each
#' column of `langs`, or in the chrome language when lssdoc has no strings
#' for it (`lss_builtin_strings()`). Shared by the cards and the table
#' layouts.
#' @param langs Character: the languages of the document.
#' @param chrome The chrome strings of the document.
#' @return A list of strings named by `langs`.
#' @keywords internal
#' @noRd
lss_other_checked_labels <- function(langs, chrome) {
  stats::setNames(lapply(langs, function(lg) {
    lss_builtin_strings(lg, chrome)$value_other_checked
  }), langs)
}

#' The prompt of the LimeSurvey "Other:" input in one language
#'
#' The `other_replace_text` of the question for `lg`, else its row
#' without a language, else the default prompt of LimeSurvey
#' (`value_other_prompt`) in `lg`, or in the chrome language when lssdoc
#' has no strings for `lg` (`lss_builtin_strings()`). Shared by the
#' cards and the table layouts.
#' @param q A question of the model.
#' @param lg Length-one character: the language of the column.
#' @param chrome The chrome strings of the document.
#' @keywords internal
#' @noRd
lss_other_prompt <- function(q, lg, chrome) {
  default <- lss_builtin_strings(lg, chrome)$value_other_prompt
  if (is.null(q$attributes) || nrow(q$attributes) == 0L) return(default)
  attrs <- q$attributes[q$attributes$attribute == "other_replace_text", ,
                        drop = FALSE]
  if (nrow(attrs) == 0L) return(default)
  lang_hit <- attrs$value[attrs$language == lg]
  if (length(lang_hit) > 0L && nzchar(lss_trim(lang_hit[1]))) return(lang_hit[1])
  empty_lang <- attrs$value[!nzchar(attrs$language)]
  if (length(empty_lang) > 0L && nzchar(lss_trim(empty_lang[1]))) {
    return(empty_lang[1])
  }
  default
}

#' The rows of the table kept with the row under them
#'
#' So that a page break does not separate them. The table reads as blocks:
#' the row of a question or of a subquestion (kinds `leaf` and `subq`) and
#' the rows under it, down to the next such row. Those are its attributes,
#' its default value, its values or its options, its notes, its "Other"
#' field, and the row of a comment or of a file count (a `leaf` row with a
#' `field` of its own), which goes with the row above it. Kept with the row
#' under them:
#'
#' * the rows of a group (its banner, its condition, its randomization
#'   group and its description), each with the next one, down to the first
#'   row of its first question;
#' * the first row of a block, with the second;
#' * the row above the last row of a block, so that the last row does not
#'   open a page alone;
#' * the row above the row of a comment or of a file count: the option of
#'   a multiple choice with comments stays with its comment;
#' * the row of a scale (kind `scale_header`, "Value (scale 1)" of a
#'   dual-scale array), with the first value under it, so that it does not
#'   end a page away from the values it heads.
#'
#' Two blocks are never kept together: each row of an array without values
#' is a block, and a page break may fall between any two of them. The
#' welcome, the description and the end text belong to no block. The last
#' row of the table is never kept.
#'
#' @param rows The rows of the table, in order.
#' @return A logical vector, one value per row.
#' @keywords internal
#' @noRd
lss_table_keep_rows <- function(rows) {
  n <- length(rows)
  if (n == 0L) {
    return(logical(0))
  }
  kinds <- vapply(rows, function(r) as.character(r$kind), character(1L))
  group_kinds <- c("group", "group_filter", "group_random",
                   "group_description")
  outside <- kinds %in% c(group_kinds, "welcome", "endtext", "description")
  # A block opens at the row of a question or of a subquestion. The row of
  # a comment or of a file count carries a `field` and opens none.
  comment <- kinds == "leaf" &
    !vapply(rows, function(r) is.null(r$field), logical(1L))
  opens <- kinds %in% c("leaf", "subq") & !comment
  block <- cumsum(opens | outside)
  block[outside] <- NA_integer_
  # Is the next row in the same block?
  same_next <- c(!is.na(block[-n]) & !is.na(block[-1L]) &
                   block[-n] == block[-1L], FALSE)
  # Is the row the first of its block? Is the next row the last of it, or
  # a comment?
  first <- c(TRUE, !same_next[-n])
  next_is_last <- c(!same_next[-1L], FALSE)
  next_comment <- c(comment[-1L], FALSE)
  keep <- kinds %in% group_kinds |
    (same_next & (first | next_is_last | next_comment |
                    kinds == "scale_header"))
  keep[n] <- FALSE
  keep
}

# Helpers ----------------------------------------------------------

#' Width of the Field column of the table, in inches
#'
#' 0.62 in, or more when the widest word of a label needs it, so that no
#' label breaks inside a word. The labels are measured as the body prints
#' them (body font, bold, `size`) by `lss_filter_label_width()`, with the
#' left and right padding of their row: 4 pt on each side for the rows of a
#' group and of its description, the description, the welcome and the end
#' text, 3 pt for the others.
#'
#' @param labels The texts of the Field column, one per body row.
#' @param kinds The kinds of the rows, in the same order.
#' @param size The size of the body, in points.
#' @param measure Passed to `lss_filter_label_width()`.
#' @keywords internal
#' @noRd
lss_table_field_width <- function(labels, kinds, theme, size, measure = NULL) {
  wide <- kinds %in%
    c("group", "group_description", "description", "welcome", "endtext")
  need <- function(x, padding) {
    lss_filter_label_width(x, theme$font_body, size, padding,
                           measure = measure, bold = TRUE)
  }
  max(0.62, need(labels[!wide], 6), need(labels[wide], 8))
}

#' Widths of columns that follow their content, within a budget
#'
#' Each column keeps its width, or gets the width its widest word needs.
#' The extra width comes from the language columns and is capped: the
#' columns take together at most `share` of `room`, the width the language
#' columns have before the growth. The columns are served in their order,
#' each taking what it needs from what the ones before it left. Beyond the
#' cap a word breaks.
#'
#' @param widths The widths of the columns, in inches.
#' @param needs What the widest word of each column needs, in inches, in
#'   the same order.
#' @param room The width of the language columns before the growth, in
#'   inches; no growth when it is not positive.
#' @param share The part of `room` the columns may take together.
#' @return `widths`, each one grown.
#' @keywords internal
#' @noRd
lss_grow_columns <- function(widths, needs, room, share = 0.15) {
  budget <- max(0, share * room)
  for (j in seq_along(widths)) {
    extra <- min(max(0, needs[[j]] - widths[[j]]), budget)
    widths[[j]] <- widths[[j]] + extra
    budget <- budget - extra
  }
  widths
}
