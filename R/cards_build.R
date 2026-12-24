# The cards layout of the documentation, built in the model (R/doc_model.R):
# for each group a banner, the lines under it, the table of its names or of
# its description, then one card per variable (a spacer, an optional
# heading, the meta band, a gap and the item table). The rows of the item
# tables are the records of R/render_item.R.

#' The blocks of one group of the cards layout
#'
#' In this order: the banner, the condition of the group and its shared
#' randomization group (only with the banner), the table of the names
#' (several languages, with the banner) or of the description, then the
#' cards of each question. Without its banner the table of the description
#' opens the group, after the space of a card: two tables never touch. The
#' group index of `state` advances even when the banner is hidden, since
#' the table of contents counts the groups; the cards add their variables
#' to `state$index_entries`, in the order of the cards.
#'
#' @param state The environment of `lss_render_state()`, with
#'   `show_raw_filter`, `show_item_heading` and `show_attrs` set by the
#'   caller, as `theme$meta_no_width_in` and `theme$card_label_width_in`.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_group_blocks <- function(
  group,
  langs,
  theme,
  show_help,
  show_attrs,
  show_groups = TRUE,
  show_group_description = TRUE,
  state
) {
  state$group_index <- state$group_index + 1L
  blocks <- list()
  add <- function(x) blocks[[length(blocks) + 1L]] <<- x
  if (isTRUE(show_groups)) {
    add(lss_group_banner(
      theme,
      lss_group_title(group, langs),
      state$group_index
    ))
    if (lss_has_condition(group$relevance)) {
      add(lss_group_filter(
        group$relevance,
        theme,
        show_raw = isTRUE(state$show_raw_filter)
      ))
    }
    note <- lss_group_random_note(group, theme, state$random_groups$groups)
    if (!is.null(note)) {
      add(lss_group_random(note, theme))
    }
  }
  show_desc <- isTRUE(show_group_description) &&
    lss_any_present(group$descriptions)
  if (isTRUE(show_groups) && length(langs) > 1L) {
    add(lss_group_names_table(group, langs, theme, show_desc))
  } else if (show_desc) {
    if (!isTRUE(show_groups)) {
      add(lss_card_spacer())
    }
    add(lss_group_description_table(group, langs, theme))
  }
  for (q in group$questions) {
    blocks <- c(
      blocks,
      lss_card_question(q, langs, theme, show_help, show_attrs, state)
    )
  }
  blocks
}

#' The banner of a group
#'
#' A paragraph in the look of a heading of the second level: the name in
#' bold and in the primary color above a 1 pt line, 24 pt above it and
#' 8 pt below, kept with what follows. The anchor is the target of the
#' table of contents. The name declares no language.
#'
#' @param index The rank of the group in the document.
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_group_banner <- function(theme, text, index) {
  doc_par(
    doc_text(
      text,
      bold = TRUE,
      color = theme$color_primary,
      size = theme$size_heading1
    ),
    level = 2L,
    space_before = 24,
    space_after = 8,
    keep_next = TRUE,
    rule_below = doc_rule(1, theme$color_primary),
    id = lss_group_bookmark(index)
  )
}

#' The condition of a group, under its banner
#'
#' `sprintf(filter_level_fmt, meta_filter, plain)`: the label muted, the
#' readable expression in the color of the text, at the size of the cards,
#' and with `show_raw` the raw expression on a line of its own when it
#' differs.
#'
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_group_filter <- function(relevance, theme, show_raw = FALSE) {
  line <- lss_filter_lines(NA_character_, relevance, NULL, theme)[[1L]]
  line$label <- theme$chrome$meta_filter
  size <- theme$size_question
  doc_par(
    lss_filter_runs(
      list(line),
      theme,
      plain = list(size = size, color = theme$color_text),
      raw = list(size = size - 2L, color = theme$color_muted, italic = TRUE),
      label = list(size = size, color = theme$color_muted),
      show_raw = show_raw
    ),
    space_before = 0,
    space_after = 4,
    keep_next = TRUE
  )
}

#' The shared randomization group of a group, under its condition
#'
#' @param note The sentence of `lss_group_random_note()`.
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_group_random <- function(note, theme) {
  doc_par(
    lss_random_group_runs(note, theme),
    space_before = 0,
    space_after = 4,
    keep_next = TRUE
  )
}

#' The table of the names of a group in every language
#'
#' A table in the shape of an item table (`lss_group_table()`): a row
#' labeled `item_group` with the name in each language, bold at the size of
#' the description (the muted empty marker, not bold, for a language
#' without one), then, with `show_description`, a row labeled
#' `description_title` with the description in roman.
#'
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_group_names_table <- function(group, langs, theme, show_description) {
  names <- lapply(langs, function(lg) {
    name <- group$names[[lg]]
    present <- lss_any_present(list(name))
    lss_plain_runs(
      if (present) name else NA_character_,
      theme,
      size = theme$size_subq,
      bold = present,
      role = lg
    )
  })
  rows <- list(list(label = theme$chrome$item_group, cells = names))
  if (isTRUE(show_description)) {
    rows[[2L]] <- list(
      label = theme$chrome$description_title,
      cells = lss_group_description_cells(group, langs, theme)
    )
  }
  lss_group_table(rows, langs, theme)
}

#' The table of the description of a group: one row labeled
#' `description_title`, in the shape of an item table (`lss_group_table()`)
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_group_description_table <- function(group, langs, theme) {
  lss_group_table(
    list(list(
      label = theme$chrome$description_title,
      cells = lss_group_description_cells(group, langs, theme)
    )),
    langs,
    theme
  )
}

#' A table that opens a group, in the shape of an item table
#'
#' The column of labels and the language columns at the widths of
#' `lss_item_table()`, the row of language names first when
#' `lss_show_language_header()` says so (the header row of the table);
#' otherwise the first row carries the line of the grid on its top edge.
#' Each row: its label cell (`lss_card_label_cell()`), then one cell per
#' language. Every row is kept with the next block, down to the first card.
#'
#' @param rows A list of rows, each a list: `label`, and `cells`, the runs
#'   of each language in the order of `langs`.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_group_table <- function(rows, langs, theme) {
  label_w <- theme$card_label_width_in %||% 1.0
  lang_w <- (theme$content_width_in - label_w) / length(langs)
  widths <- doc_in(c(label_w, rep(lang_w, length(langs))))
  body <- lapply(rows, function(r) {
    cells <- lapply(r$cells, \(runs) doc_cell(doc_par(runs), valign = "top"))
    doc_row(
      c(list(lss_card_label_cell(r$label, theme)), cells),
      keep_next = TRUE
    )
  })
  header <- lss_show_language_header(theme, langs)
  if (header) {
    head <- lss_lang_header_row(
      theme,
      langs,
      size = theme$size_question,
      label = theme$chrome$item_language
    )
    head[["keep_next"]] <- TRUE
    body <- c(list(head), body)
  }
  lss_grid_table(widths, body, theme, header_rows = if (header) 1L)
}

#' The description of a group in each language, in roman; a run the author
#' set in italic stays italic
#' @keywords internal
#' @noRd
lss_group_description_cells <- function(group, langs, theme) {
  lapply(langs, function(lg) {
    lss_rich_runs(
      group$descriptions[[lg]],
      theme,
      size = theme$size_subq,
      role = lg
    )
  })
}

#' The cards of one question
#'
#' A ranking gives one card, a question with subquestions the cards of
#' `lss_card_compound()`, any other question one card of its own. Then, in
#' this order, the card of the "Other" field, of the comment of a list with
#' comment and of the number of files of a file upload.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_question <- function(q, langs, theme, show_help, show_attrs, state) {
  info <- lss_type_info(q$type)
  blocks <- if (identical(q$type, "R")) {
    lss_card_ranking(q, langs, theme, show_help, show_attrs, state)
  } else if (isTRUE(info$has_subquestions) && length(q$subquestions) > 0L) {
    lss_card_compound(q, langs, theme, show_help, show_attrs, info, state)
  } else {
    lss_card_leaf(q, langs, theme, show_help, show_attrs, state)
  }
  if (identical(q$other, "Y")) {
    blocks <- c(blocks, lss_card_other(q, langs, theme, state))
  }
  if (identical(q$type, "O")) {
    blocks <- c(blocks, lss_card_comment(q, langs, theme, state))
  }
  file_count <- lss_file_count_variable(q, theme$variable_names)
  if (!is.null(file_count)) {
    blocks <- c(
      blocks,
      lss_card_comment(
        q,
        langs,
        theme,
        state,
        variable = file_count,
        type_label = theme$chrome$type_number,
        label = theme$chrome$item_value,
        value = theme$chrome$value_file_count
      )
    )
  }
  blocks
}

#' The cards of a question with subquestions
#'
#' A multiple choice gives one card. A dual scale gives one card per
#' subquestion and scale, a two-dimensional array one per row and column,
#' any other question one per subquestion, numbered `<question>.<k>`.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_compound <- function(
  q,
  langs,
  theme,
  show_help,
  show_attrs,
  info,
  state
) {
  if (identical(info$family, "multiple")) {
    return(lss_card_multiple(q, langs, theme, show_help, show_attrs, state))
  }
  dual_scale <- isTRUE(info$has_scales) &&
    !is.null(q$scales) &&
    length(q$scales) > 1L
  sq_scale <- function(s) {
    if (is.null(s$scale_id) || is.na(s$scale_id)) {
      "0"
    } else {
      as.character(s$scale_id)
    }
  }
  two_d <- !dual_scale &&
    length(unique(vapply(q$subquestions, sq_scale, character(1)))) > 1L
  subq <- function(sq, code, k, scale = NULL, column = NULL) {
    lss_card_subq(
      q,
      sq,
      langs,
      theme,
      item_code = code,
      show_help = show_help,
      show_attrs = show_attrs,
      state = state,
      scale = scale,
      column = column,
      k = k
    )
  }
  blocks <- list()
  k <- 0L
  if (two_d) {
    rows_sq <- Filter(function(s) sq_scale(s) == "0", q$subquestions)
    cols_sq <- Filter(function(s) sq_scale(s) != "0", q$subquestions)
    for (rsq in rows_sq) {
      for (csq in cols_sq) {
        k <- k + 1L
        code <- lss_variable_name(
          q$code,
          paste0(rsq$code, "_", csq$code),
          style = theme$variable_names
        )
        blocks <- c(blocks, subq(rsq, code, k, column = csq))
      }
    }
    return(blocks)
  }
  for (sq in q$subquestions) {
    if (dual_scale) {
      for (si in seq_along(q$scales)) {
        k <- k + 1L
        code <- lss_variable_name(
          q$code,
          sq$code,
          si - 1L,
          theme$variable_names
        )
        scale <- list(
          answers = q$scales[[si]],
          header = lss_dualscale_header(q, si, langs),
          index = si
        )
        blocks <- c(blocks, subq(sq, code, k, scale = scale))
      }
    } else {
      k <- k + 1L
      code <- lss_variable_name(q$code, sq$code, style = theme$variable_names)
      blocks <- c(blocks, subq(sq, code, k))
    }
  }
  blocks
}

#' Add a variable to the index of the document
#' @keywords internal
#' @noRd
lss_card_index <- function(state, code, no) {
  state$index_entries[[length(state$index_entries) + 1L]] <- list(
    code = code,
    no = no
  )
  invisible(state)
}

#' The blocks of a card
#'
#' The spacer, the heading when `state$show_item_heading`, the meta band,
#' the gap and the item table: each kept with the next, so that a page
#' break never separates them from the first row of the item table. A
#' card without rows ends with its band.
#'
#' @param code The variable named by the heading.
#' @param band The meta band (`lss_card_band()`).
#' @param rows The row records of the item table.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_blocks <- function(theme, state, item_no, code, band, rows, langs) {
  table <- lss_item_table(rows, langs, theme)
  c(
    list(lss_card_spacer()),
    if (isTRUE(state$show_item_heading)) {
      list(lss_card_heading(theme, item_no, code))
    },
    list(band),
    if (!is.null(table)) list(lss_card_gap(), table)
  )
}

#' The space before a card: 14 pt and an empty line (`lss_blank_line`),
#' kept with the card
#'
#' The 14 pt are a space before: the 8 pt after a banner do not add to
#' them.
#' @return A `doc_space()`.
#' @keywords internal
#' @noRd
lss_card_spacer <- function() {
  doc_space(lss_blank_line, keep_next = TRUE, space_before = 14)
}

#' The space between the meta band and the item table: an empty line
#' (`lss_blank_line`), kept with the table
#' @return A `doc_space()`.
#' @keywords internal
#' @noRd
lss_card_gap <- function() {
  doc_space(lss_blank_line, keep_next = TRUE)
}

#' The heading of a card: "<no>. <variable>", bold, kept with the card
#'
#' Shown with `show_item_heading = TRUE`. No language is declared, as
#' before.
#'
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_card_heading <- function(theme, item_no, code) {
  doc_par(
    doc_text(
      lss_item_heading_text(item_no, code),
      bold = TRUE,
      color = theme$color_text,
      size = theme$size_heading2
    ),
    space_before = 8,
    space_after = 2,
    keep_next = TRUE
  )
}

#' The meta band of a card for a question
#'
#' The fields every card takes from its question: its condition, that of
#' its group, its array filters, whether it is hidden or encrypted.
#'
#' @param subq_relevance The conditions of the subquestion(s) the card
#'   stands for.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_card_band <- function(
  q,
  theme,
  state,
  item_no,
  variable,
  type_label,
  mandatory,
  subq_relevance = NULL
) {
  lss_meta_band(
    theme,
    item_no = item_no,
    variable = variable,
    type_label = type_label,
    mandatory = mandatory,
    relevance = q$relevance,
    show_raw_filter = isTRUE(state$show_raw_filter),
    hidden = lss_question_hidden(q$attributes),
    encrypted = lss_question_encrypted(q$encrypted),
    group_relevance = q$group_relevance,
    subq_relevance = subq_relevance,
    array_filter = lss_array_filter_sources(q)
  )
}

#' The meta band: number, variable, type, mandatory and filter
#'
#' Five columns under a dark header row (white bold chrome), a body row on
#' the light tint, then one row per note (hidden, then encrypted) in a cell
#' that spans the five columns, muted italic one point smaller. A thin line
#' on every edge but the top one, 2 pt of padding, every cell centered
#' vertically, every row kept with the next. The variable is bold in the
#' code font. The body texts take the color of the text of the theme. Every
#' cell is chrome.
#'
#' @param item_no The number of the card, `NA` for none.
#' @param type_label The label of the Type cell.
#' @param mandatory The stored value (`lss_yes_no()`).
#' @param relevance,group_relevance,subq_relevance,array_filter As
#'   `lss_filter_lines()` takes them.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_meta_band <- function(
  theme,
  item_no = NA_character_,
  variable,
  type_label,
  mandatory,
  relevance,
  show_raw_filter = FALSE,
  hidden = FALSE,
  encrypted = FALSE,
  group_relevance = NULL,
  subq_relevance = NULL,
  array_filter = NULL
) {
  chrome <- theme$chrome
  size <- theme$size_question
  no_w <- theme$meta_no_width_in %||% 0.35
  widths <- doc_in(c(
    no_w,
    2.30,
    1.10,
    0.95,
    theme$content_width_in - 4.70 - (no_w - 0.35)
  ))
  align <- c("right", "left", "center", "center", "left")
  cell <- function(runs, k, fill) {
    doc_cell(
      doc_par(runs, align = align[[k]], size = size),
      fill = fill,
      valign = "center"
    )
  }
  heads <- c(
    chrome$meta_no,
    chrome$meta_variable,
    chrome$meta_type,
    chrome$meta_mandatory,
    chrome$meta_filter
  )
  header <- doc_row(
    lapply(seq_along(heads), function(k) {
      cell(
        lss_run(
          heads[[k]],
          theme,
          "chrome",
          bold = TRUE,
          color = theme$color_white,
          size = size
        ),
        k,
        theme$color_band_dark
      )
    }),
    keep_next = TRUE
  )
  plain <- function(text, ...) {
    if (is.null(text) || is.na(text) || !nzchar(text)) {
      return(list())
    }
    lss_run(text, theme, "chrome", color = theme$color_text, size = size, ...)
  }
  lines <- lss_filter_lines(
    relevance,
    group_relevance,
    subq_relevance,
    theme,
    array_filter = array_filter
  )
  filter <- lss_filter_runs(
    lines,
    theme,
    plain = list(size = size, color = theme$color_text),
    raw = list(size = size - 2L, color = theme$color_muted, italic = TRUE),
    label = list(size = size, color = theme$color_muted),
    show_raw = isTRUE(show_raw_filter)
  )
  body_runs <- list(
    plain(if (is.null(item_no)) NA_character_ else as.character(item_no)),
    plain(variable, bold = TRUE, font = "code"),
    plain(type_label),
    plain(lss_yes_no(mandatory, theme, soft = TRUE)),
    filter
  )
  body <- doc_row(
    lapply(seq_along(body_runs), function(k) {
      cell(body_runs[[k]], k, theme$color_zebra)
    }),
    keep_next = TRUE
  )
  notes <- c(
    if (isTRUE(hidden)) chrome$item_hidden,
    if (isTRUE(encrypted)) chrome$item_encrypted
  )
  note_rows <- lapply(notes, function(note) {
    doc_row(
      list(doc_cell(
        doc_par(
          lss_run(
            note,
            theme,
            "chrome",
            italic = TRUE,
            color = theme$color_muted,
            size = size - 1L
          ),
          align = "left"
        ),
        colspan = 5L,
        fill = theme$color_zebra,
        valign = "center"
      )),
      keep_next = TRUE
    )
  })
  lss_grid_table(
    widths,
    c(list(header, body), note_rows),
    theme,
    header_rows = 1L,
    padding = c(2, 2, 2, 2)
  )
}

#' The texts of a question in each language, named by language
#' @keywords internal
#' @noRd
lss_card_texts <- function(q, langs, field = "question") {
  stats::setNames(lapply(langs, function(lg) q$texts[[lg]][[field]]), langs)
}

#' The Question row and, with `show_help` and a help text, the Help row
#' @keywords internal
#' @noRd
lss_card_stem_rows <- function(q, langs, theme, show_help) {
  rows <- list(list(
    label = theme$chrome$item_question,
    texts = lss_card_texts(q, langs),
    size = theme$size_question
  ))
  help <- lss_card_texts(q, langs, "help")
  if (isTRUE(show_help) && lss_any_present(help)) {
    rows[[2L]] <- list(
      label = theme$chrome$item_help,
      texts = help,
      size = theme$size_help,
      color = theme$color_muted,
      italic = TRUE
    )
  }
  rows
}

#' The "Order" row of a card for the shared randomization group of a
#' question
#'
#' A muted italic row labelled `item_order` that spans the language columns
#' and holds the sentence of `lss_random_group_note()`, given as runs
#' (`lss_random_group_runs()`).
#' @return A row record, or `NULL` when the question shares no
#'   randomization group.
#' @keywords internal
#' @noRd
lss_card_order_row <- function(q, langs, theme, state) {
  note <- lss_random_group_note(q, theme, state$random_groups$questions)
  if (is.null(note)) {
    return(NULL)
  }
  list(
    label = theme$chrome$item_order,
    texts = stats::setNames(rep(list(note), length(langs)), langs),
    size = theme$size_meta,
    color = theme$color_muted,
    italic = TRUE,
    span_note = TRUE,
    runs = lss_random_group_runs(note, theme)
  )
}

#' The row of the options that carry a condition of their own
#'
#' A muted italic row labelled `meta_filter` that spans the language columns
#' and holds one line for each option with a condition of its own, given as
#' runs (`lss_option_filter_runs()`).
#' @return A row record, or `NULL` when no option has a condition.
#' @keywords internal
#' @noRd
lss_card_option_filter_row <- function(
  subquestions,
  langs,
  theme,
  show_raw = FALSE
) {
  runs <- lss_option_filter_runs(subquestions, theme, show_raw = show_raw)
  if (is.null(runs)) {
    return(NULL)
  }
  list(
    label = theme$chrome$meta_filter,
    texts = stats::setNames(rep(list(""), length(langs)), langs),
    size = theme$size_meta,
    color = theme$color_muted,
    italic = TRUE,
    span_note = TRUE,
    runs = runs
  )
}

#' The value rows of a card
#'
#' The answers of the scale of a dual scale, else the answers of the
#' question, else the rows of a predefined scale, else the one row of its
#' implicit value; the order note on the header of the section.
#' @keywords internal
#' @noRd
lss_card_value_rows <- function(q, langs, theme, scale = NULL) {
  vrows <- if (!is.null(scale)) {
    lss_value_section_rows(scale$answers, langs, theme)
  } else if (length(q$answers) > 0L) {
    lss_answer_rows(q, langs, theme)
  } else {
    lss_predefined_value_rows(q, langs, theme) %||%
      lss_compact(list(lss_value_implicit_row(q, langs, theme)))
  }
  lss_apply_order_note(vrows, lss_order_note(q, theme), langs, theme)
}

#' Drop the `NULL` entries of a list of row records
#' @keywords internal
#' @noRd
lss_compact <- function(x) {
  Filter(Negate(is.null), x)
}

#' The card of a question without subquestions
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_leaf <- function(q, langs, theme, show_help, show_attrs, state) {
  item_no <- lss_item_label(state$numbers, q$qid)
  lss_card_index(state, q$code, item_no)
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = q$code,
    type_label = lss_localized_type_label(q, theme),
    mandatory = q$mandatory
  )
  rows <- c(
    lss_card_stem_rows(q, langs, theme, show_help),
    lss_attr_rows(q, langs, theme, show_attrs),
    list(
      lss_default_row(q, langs, theme, state$model$base_language),
      lss_card_order_row(q, langs, theme, state)
    ),
    lss_card_value_rows(q, langs, theme)
  )
  lss_card_blocks(theme, state, item_no, q$code, band, lss_compact(rows), langs)
}

#' The card of one subquestion of a question (one cell of a
#' two-dimensional array, one scale of a dual scale)
#'
#' @param item_code The variable of the card.
#' @param scale For a dual scale: `answers`, `header` and `index` of the
#'   scale.
#' @param column For a two-dimensional array: the subquestion of the
#'   column.
#' @param k The rank of the card among those of the question.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_subq <- function(
  q,
  sq,
  langs,
  theme,
  item_code,
  show_help,
  show_attrs,
  state,
  scale = NULL,
  column = NULL,
  k = NULL
) {
  item_no <- lss_item_label(state$numbers, q$qid, k)
  lss_card_index(state, item_code, item_no)
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = item_code,
    type_label = lss_localized_type_label(q, theme),
    mandatory = q$mandatory,
    subq_relevance = c(sq$relevance, column$relevance)
  )
  stem <- lss_card_stem_rows(q, langs, theme, show_help)
  subq_text <- lss_card_texts(sq, langs)
  merged <- lapply(langs, function(lg) {
    s <- subq_text[[lg]]
    f <- lss_subq_facet(scale, column, lg, theme)
    s_ok <- !is.null(s) && !is.na(s) && nzchar(lss_trim(s))
    if (is.null(f)) {
      s
    } else if (s_ok) {
      paste0(s, " (", f, ")")
    } else {
      f
    }
  })
  subq_row <- if (lss_any_present(merged)) {
    list(
      label = theme$chrome$item_subquestion,
      texts = stats::setNames(merged, langs),
      size = theme$size_subq
    )
  }
  rows <- c(
    stem[1L],
    list(subq_row),
    stem[-1L],
    lss_attr_rows(sq, langs, theme, show_attrs),
    lss_attr_rows(q, langs, theme, show_attrs),
    list(
      lss_exclusive_row(q, sq, langs, theme),
      lss_default_row(q, langs, theme, state$model$base_language, sq = sq),
      lss_card_order_row(q, langs, theme, state)
    ),
    lss_card_value_rows(q, langs, theme, scale = scale)
  )
  lss_card_blocks(
    theme,
    state,
    item_no,
    item_code,
    band,
    lss_compact(rows),
    langs
  )
}

#' The card of a multiple choice (M, P)
#'
#' One card for the question: the family of its variables in the meta
#' band, an "Options (n)" section with one row per option, the box of
#' "Other" of a type M, the conditions and the exclusive options, and the
#' value row. Every variable of the options goes to the index.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_multiple <- function(q, langs, theme, show_help, show_attrs, state) {
  chrome <- theme$chrome
  item_no <- lss_item_label(state$numbers, q$qid)
  comments <- identical(q$type, "P")
  for (sq in q$subquestions) {
    lss_card_index(
      state,
      lss_variable_name(q$code, sq$code, style = theme$variable_names),
      item_no
    )
    if (comments) {
      lss_card_index(
        state,
        lss_comment_variable(q, sq$code, theme$variable_names),
        item_no
      )
    }
  }
  checked <- lss_other_checked_variable(q, theme$variable_names)
  if (!is.null(checked)) {
    lss_card_index(state, checked, item_no)
  }
  if (comments && identical(q$other, "Y")) {
    lss_card_index(
      state,
      lss_comment_variable(q, "other", theme$variable_names),
      item_no
    )
  }
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = lss_variable_name(q$code, "*", style = theme$variable_names),
    type_label = lss_localized_type_label(q, theme),
    mandatory = q$mandatory
  )
  note <- lss_order_note(q, theme)
  options <- list(
    label = sprintf("%s (%d)", chrome$item_options, length(q$subquestions)),
    texts = stats::setNames(
      rep(list(if (is.null(note)) "" else note), length(langs)),
      langs
    ),
    size = theme$size_meta,
    section_header = TRUE,
    section_with_text = !is.null(note),
    span_note = !is.null(note),
    color = if (!is.null(note)) theme$color_muted,
    italic = !is.null(note)
  )
  option_rows <- lapply(q$subquestions, function(sq) {
    list(
      label = sq$code,
      texts = lss_card_texts(sq, langs),
      size = theme$size_answer,
      code_row = TRUE
    )
  })
  checked_row <- if (!is.null(checked)) {
    list(
      label = "otherchecked",
      texts = lss_other_checked_labels(langs, chrome),
      size = theme$size_answer,
      code_row = TRUE
    )
  }
  excl <- lss_exclusive_options_text(q, chrome)
  excl_row <- if (!is.null(excl)) {
    list(
      label = chrome$item_exclusive,
      texts = stats::setNames(rep(list(excl), length(langs)), langs),
      size = theme$size_meta,
      color = theme$color_muted,
      italic = TRUE,
      span_note = TRUE
    )
  }
  rows <- c(
    lss_card_stem_rows(q, langs, theme, show_help),
    lss_attr_rows(q, langs, theme, show_attrs),
    list(
      lss_default_row(q, langs, theme, state$model$base_language),
      lss_card_order_row(q, langs, theme, state),
      options
    ),
    option_rows,
    list(
      checked_row,
      lss_card_option_filter_row(
        q$subquestions,
        langs,
        theme,
        show_raw = isTRUE(state$show_raw_filter)
      ),
      excl_row,
      lss_value_implicit_row(q, langs, theme)
    )
  )
  lss_card_blocks(theme, state, item_no, q$code, band, lss_compact(rows), langs)
}

#' The card of a ranking (R)
#'
#' One card: the family of the rank columns in the meta band, a
#' "Positions (n)" section with one row per rank, a Value section with the
#' items, then the conditions of the items. Every rank column goes to the
#' index.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_ranking <- function(q, langs, theme, show_help, show_attrs, state) {
  chrome <- theme$chrome
  item_no <- lss_item_label(state$numbers, q$qid)
  n <- lss_ranking_positions(q)
  for (i in seq_len(n)) {
    lss_card_index(
      state,
      lss_variable_name(q$code, i, style = theme$variable_names),
      item_no
    )
  }
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = lss_variable_name(q$code, "*", style = theme$variable_names),
    type_label = lss_localized_type_label(q, theme),
    mandatory = q$mandatory
  )
  blank <- stats::setNames(as.list(rep("", length(langs))), langs)
  positions <- c(
    list(list(
      label = sprintf("%s (%d)", chrome$item_positions, n),
      texts = blank,
      size = theme$size_meta,
      section_header = TRUE
    )),
    lapply(seq_len(n), function(i) {
      list(
        label = as.character(i),
        texts = stats::setNames(
          rep(list(sprintf(chrome$item_rank_fmt, i)), length(langs)),
          langs
        ),
        size = theme$size_answer,
        code_row = TRUE,
        span_note = TRUE
      )
    })
  )
  vrows <- c(
    list(list(
      label = chrome$item_value,
      texts = blank,
      size = theme$size_meta,
      section_header = TRUE
    )),
    lapply(lss_ranking_items(q, langs), function(a) {
      list(
        label = a$code,
        texts = stats::setNames(
          lapply(langs, function(lg) a$labels[[lg]]),
          langs
        ),
        size = theme$size_answer,
        value_row = TRUE
      )
    })
  )
  vrows <- lss_apply_order_note(vrows, lss_order_note(q, theme), langs, theme)
  rows <- c(
    lss_card_stem_rows(q, langs, theme, show_help),
    lss_attr_rows(q, langs, theme, show_attrs),
    list(lss_card_order_row(q, langs, theme, state)),
    positions,
    vrows,
    list(lss_card_option_filter_row(
      q$subquestions,
      langs,
      theme,
      show_raw = isTRUE(state$show_raw_filter)
    ))
  )
  lss_card_blocks(theme, state, item_no, q$code, band, lss_compact(rows), langs)
}

#' The card of the "Other" field of a question
#'
#' The prompt of the field in each language, the default text of the
#' "Other" of a list, and the value of a short free text.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_other <- function(q, langs, theme, state) {
  item_no <- lss_item_label(state$numbers, q$qid)
  item_code <- lss_other_variable(q, theme$variable_names)
  lss_card_index(state, item_code, item_no)
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = item_code,
    type_label = theme$chrome$type_text_other,
    mandatory = "N"
  )
  rows <- list(
    list(
      label = theme$chrome$item_question,
      texts = stats::setNames(
        lapply(langs, function(lg) lss_other_prompt(q, lg, theme$chrome)),
        langs
      ),
      size = theme$size_question
    ),
    lss_default_row(
      q,
      langs,
      theme,
      state$model$base_language,
      other = TRUE
    ),
    list(
      label = theme$chrome$item_value,
      texts = stats::setNames(
        rep(list(theme$chrome$value_free_text_short), length(langs)),
        langs
      ),
      size = theme$size_answer,
      section_header = TRUE,
      section_with_text = TRUE,
      span_note = TRUE
    )
  )
  lss_card_blocks(
    theme,
    state,
    item_no,
    item_code,
    band,
    lss_compact(rows),
    langs
  )
}

#' The card of the comment of a list with comment (O), or of the number of
#' files of a file upload
#'
#' The defaults give the card of the comment; the card of the number of
#' files passes its `variable`, its `type_label`, and the `label` and
#' `value` of the row under the Question row.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_card_comment <- function(
  q,
  langs,
  theme,
  state,
  variable = lss_comment_variable(q, style = theme$variable_names),
  type_label = theme$chrome$type_text_short,
  label = theme$chrome$item_comment,
  value = theme$chrome$value_free_text_short
) {
  item_no <- lss_item_label(state$numbers, q$qid)
  lss_card_index(state, variable, item_no)
  band <- lss_card_band(
    q,
    theme,
    state,
    item_no,
    variable = variable,
    type_label = type_label,
    mandatory = "N"
  )
  rows <- list(
    list(
      label = theme$chrome$item_question,
      texts = lss_card_texts(q, langs),
      size = theme$size_question
    ),
    list(
      label = label,
      texts = stats::setNames(rep(list(value), length(langs)), langs),
      size = theme$size_answer,
      section_header = TRUE,
      section_with_text = TRUE,
      span_note = TRUE
    )
  )
  lss_card_blocks(theme, state, item_no, variable, band, rows, langs)
}

#' The item table of a card
#'
#' A column of labels, then one column per language. The row of language
#' names opens it when `lss_show_language_header()` says so; otherwise the
#' first row carries the line of the grid on its top edge. Each record of
#' `rows` gives one row (`lss_card_row()`). A row that opens a section is
#' kept with the next one (`lss_card_keep_rows()`), and the short rows are
#' kept on one page (`lss_keep_short_rows()`).
#'
#' @param rows The row records, in order.
#' @return A `doc_table()`, or `NULL` without rows.
#' @keywords internal
#' @noRd
lss_item_table <- function(rows, langs, theme) {
  if (length(rows) == 0L) {
    return(NULL)
  }
  label_w <- theme$card_label_width_in %||% 1.0
  lang_w <- (theme$content_width_in - label_w) / length(langs)
  widths <- doc_in(c(label_w, rep(lang_w, length(langs))))
  keep <- lss_card_keep_rows(rows)
  body <- lapply(seq_along(rows), function(i) {
    row <- lss_card_row(rows[[i]], langs, theme)
    if (keep[[i]]) {
      row[["keep_next"]] <- TRUE
    }
    row
  })
  header <- lss_show_language_header(theme, langs)
  if (header) {
    body <- c(
      list(lss_lang_header_row(
        theme,
        langs,
        size = theme$size_question,
        label = theme$chrome$item_language
      )),
      body
    )
  }
  body <- lss_keep_short_rows(
    body,
    widths,
    padding = c(2, 4, 2, 4),
    size = theme$size_question
  )
  lss_grid_table(widths, body, theme, header_rows = if (header) 1L)
}

#' One row of an item table from its record
#'
#' The label cell (`lss_card_label_cell()`): bold in the primary color at
#' the left, or in the regular weight at the right for the code of a value
#' or of an option. A row that opens a section is on the band across the
#' row. The language cells are merged into one when the record is a note
#' (`span_note`) and the document has several languages: that cell holds
#' the text of the first language.
#'
#' Languages: the label is chrome, each column is in its language, and a
#' note row (`span_note` but neither `raw` nor `plain`, or `chrome_note`)
#' is chrome in every column. A merged cell that is not a note is in the
#' language of the first column.
#'
#' @return A `doc_row()`.
#' @keywords internal
#' @noRd
lss_card_row <- function(r, langs, theme) {
  code <- isTRUE(r$value_row) || isTRUE(r$code_row)
  fill <- if (isTRUE(r$section_header)) theme$color_band
  label <- lss_card_label_cell(r$label, theme, code = code, fill = fill)
  chrome_row <- (isTRUE(r$span_note) && !isTRUE(r$raw) && !isTRUE(r$plain)) ||
    isTRUE(r$chrome_note)
  span <- isTRUE(r$span_note) && length(langs) > 1L
  cols <- if (span) langs[1L] else langs
  cells <- lapply(cols, function(lg) {
    role <- if (chrome_row) "chrome" else lg
    doc_cell(
      doc_par(
        lss_card_cell_runs(r, lg, role, theme),
        size = theme$size_question
      ),
      colspan = if (span) length(langs),
      fill = fill,
      valign = "top"
    )
  })
  doc_row(c(list(label), cells))
}

#' The label cell of a row of a card
#'
#' Chrome in the primary color at the size of the card body, at the top:
#' bold at the left, or in the regular weight at the right for a `code`.
#'
#' @param fill The fill of the cell, `NULL` for none.
#' @return A `doc_cell()`.
#' @keywords internal
#' @noRd
lss_card_label_cell <- function(label, theme, code = FALSE, fill = NULL) {
  doc_cell(
    doc_par(
      lss_run(
        label,
        theme,
        "chrome",
        bold = if (!code) TRUE,
        color = theme$color_primary,
        size = theme$size_question
      ),
      align = if (code) "right" else "left"
    ),
    fill = fill,
    valign = "top"
  )
}

#' The runs of one language cell of an item table
#'
#' Every run is at the size of the card body; the `size` of the record is
#' for the table layout. A record brings its own `runs` (the order and the
#' conditions of the options), the `lines` of a family of rules, a `plain`
#' text (a default value, as stored), a `raw` formula (code font, two
#' points smaller), or HTML texts. A section header without text and a
#' blank value row stay empty, with no empty marker.
#'
#' @param lg The language of the column, whose text the cell prints.
#' @param role The language the runs declare.
#' @return A list of runs.
#' @keywords internal
#' @noRd
lss_card_cell_runs <- function(r, lg, role, theme) {
  size <- theme$size_question
  color <- r$color %||% theme$color_text
  text <- r$texts[[lg]]
  if (!is.null(r$runs)) {
    r$runs
  } else if (!is.null(r$lines)) {
    lss_attr_rule_runs(
      r$lines,
      theme,
      label = list(size = size, color = color, italic = TRUE),
      code = list(size = size - 2L, color = theme$color_text),
      plain = list(size = size, color = theme$color_text),
      role = role
    )
  } else if (isTRUE(r$plain)) {
    absent <- is.null(text) || is.na(text) || !nzchar(lss_trim(text))
    lss_plain_runs(
      if (absent) NA_character_ else text,
      theme,
      size = size,
      role = role
    )
  } else if (isTRUE(r$raw)) {
    doc_runs(lss_run(
      text %||% "",
      theme,
      role,
      font = "code",
      size = size - 2L,
      color = theme$color_text
    ))
  } else if (
    (isTRUE(r$section_header) && !isTRUE(r$section_with_text)) ||
      isTRUE(r$blank)
  ) {
    list()
  } else {
    lss_rich_runs(
      text,
      theme,
      size = size,
      color = color,
      italic = isTRUE(r$italic),
      role = role
    )
  }
}
