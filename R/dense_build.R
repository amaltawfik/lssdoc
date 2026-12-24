# The table layout of the documentation in the document model
# (R/doc_model.R): one dense table, a row for each variable, its meta in the
# first seven columns and one column per language. The rows come from
# lss_table_template_rows_for_group() and lss_table_text_row()
# (R/render_table_template.R).

# The meta columns of the table, in order.
lss_dense_meta <- c(
  "Field",
  "No",
  "Variable",
  "Type",
  "Mandatory",
  "Filter",
  "Value"
)

#' The table layout of the documentation
#'
#' A legend, then one `doc_table()`. The legend is a muted chrome paragraph
#' at the size of the meta, kept with the table, that says how a language
#' column reads (`table_legend`, or `table_legend_no_help` without the
#' help). The table: a header row repeated on every page, then one row for
#' each record of `rows`. A record of kind `group` carries the anchor of the
#' group (`lss_group_bookmark()`) on its Field cell, the target of the table
#' of contents.
#'
#' @param rows The row records of `lss_table_template_rows_for_group()` and
#'   `lss_table_text_row()`, in order.
#' @param langs The languages of the document, one column each.
#' @param show_help Whether a question cell shows the help text.
#' @param state The render state: `show_raw_filter` is read.
#' @return A list holding the legend and the table, or an empty list when
#'   there is no row.
#' @keywords internal
#' @noRd
lss_dense_blocks <- function(
  rows,
  langs,
  theme,
  show_help,
  state
) {
  if (length(rows) == 0L) {
    return(list())
  }
  size <- lss_dense_sizes(langs, theme)
  widths <- doc_in(lss_dense_widths(rows, langs, theme, size$body))
  show_raw <- isTRUE(state$show_raw_filter)
  keep <- lss_table_keep_rows(rows)
  body <- lapply(seq_along(rows), function(i) {
    row <- lss_dense_row(
      rows[[i]],
      langs,
      theme,
      size$body,
      show_help = show_help,
      show_raw = show_raw
    )
    if (keep[[i]]) {
      row[["keep_next"]] <- TRUE
    }
    row
  })
  table_rows <- c(list(lss_dense_header_row(langs, theme, size$header)), body)
  # The lines of a row are estimated on the whole width of its columns, as
  # in the documents of lssdoc 0.4, whose cells had no margins (the padding
  # was paragraph spacing), so the rows are measured before they get their
  # padding.
  table_rows <- lss_keep_short_rows(
    table_rows,
    widths,
    size = theme$size_question
  )
  looks <- c(list(list()), lss_dense_row_looks(rows, theme))
  for (i in seq_along(table_rows)) {
    for (field in names(looks[[i]])) {
      table_rows[[i]][[field]] <- looks[[i]][[field]]
    }
  }
  legend <- doc_par(
    lss_run(
      if (isTRUE(show_help)) {
        theme$chrome$table_legend
      } else {
        theme$chrome$table_legend_no_help
      },
      theme,
      "chrome",
      size = theme$size_meta,
      color = theme$color_muted
    ),
    space_before = 0,
    space_after = 4,
    keep_next = TRUE
  )
  list(
    legend,
    lss_grid_table(
      widths,
      table_rows,
      theme,
      header_rows = 1L,
      padding = c(2, 3, 2, 3)
    )
  )
}

#' The sizes of the table: body and header
#'
#' One point smaller from three languages on, the same for every cell, so
#' that the language columns keep room for their text.
#' @return A list: `body` and `header`, in points.
#' @keywords internal
#' @noRd
lss_dense_sizes <- function(langs, theme) {
  step <- if (length(langs) >= 3L) 1L else 0L
  list(
    body = theme$size_meta - step,
    header = theme$size_lang_header - step
  )
}

#' The widths of the columns of the table, in inches
#'
#' The Field, No and Filter columns as wide as their widest word needs,
#' above a minimum; Type, Mandatory and Value fixed; Variable and Filter
#' grown for their words within 15 % of the room of the languages
#' (`lss_grow_columns()`); the languages share the rest. A language column
#' keeps at least 0.40 in: when that floor binds, the growth of Filter, then
#' of Variable, is given back first, and the table never gets wider than
#' the text. When that is not enough the languages share what is left, down
#' to 0.25 in; below, the page is too narrow for that many languages.
#'
#' @param body_size The size of the body, in points.
#' @return A numeric vector named by column, the languages last.
#' @keywords internal
#' @noRd
lss_dense_widths <- function(rows, langs, theme, body_size) {
  n <- max(length(langs), 1L)
  no_labels <- vapply(rows, \(r) lss_table_no_cell(r$no), character(1L))
  no_w <- max(0.30, lss_no_width(no_labels, body_size, 6))
  fmt <- theme$chrome$filter_level_fmt
  filter_lines <- lapply(rows, lss_table_filter_row_lines, theme = theme)
  filter_labels <- unlist(lapply(filter_lines, function(lines) {
    lines <- Filter(\(ln) !is.null(ln$label), lines)
    vapply(lines, \(ln) lss_trim(sprintf(fmt, ln$label, "")), character(1L))
  }))
  filter_w <- max(
    0.58,
    lss_filter_label_width(filter_labels, theme$font_body, theme$size_meta, 6)
  )
  kinds <- vapply(rows, \(r) as.character(r$kind), character(1L))
  field_w <- lss_table_field_width(
    lss_dense_field_labels(rows, theme),
    kinds,
    theme,
    body_size
  )
  filter_plain <- unlist(lapply(filter_lines, function(lines) {
    vapply(lines, \(ln) as.character(ln$plain), character(1L))
  }))
  needs <- c(
    lss_filter_label_width(
      vapply(rows, lss_dense_variable, character(1L)),
      theme$font_body,
      body_size,
      6,
      bold = TRUE
    ),
    lss_filter_label_width(filter_plain, theme$font_body, theme$size_meta, 6)
  )
  base <- c(1.30, filter_w)
  fixed <- field_w + no_w + 0.62 + 0.50 + 0.55
  total <- theme$content_width_in
  grown <- lss_grow_columns(base, needs, total - fixed - sum(base))
  # Give back the growth, Filter first (it was served last), until the
  # languages reach their floor.
  short <- 0.40 * n - (total - fixed - sum(grown))
  for (j in c(2L, 1L)) {
    if (short <= 0) {
      break
    }
    give <- min(short, grown[[j]] - base[[j]])
    grown[[j]] <- grown[[j]] - give
    short <- short - give
  }
  lang_w <- (total - fixed - sum(grown)) / n
  if (lang_w < 0.25) {
    lssdoc_abort(
      c(
        paste(
          "The table layout does not fit the page with {n} language{?s}",
          "at this text size."
        ),
        "i" = paste(
          "Choose a wider {.arg page_format} ({.val A4-landscape},",
          "{.val A3}) or fewer languages."
        )
      ),
      class = "lssdoc_page_too_narrow"
    )
  }
  stats::setNames(
    c(
      field_w,
      no_w,
      grown[[1L]],
      0.62,
      0.50,
      grown[[2L]],
      0.55,
      rep(lang_w, n)
    ),
    c(lss_dense_meta, paste0("Q_", langs))
  )
}

#' The text of the Field column of each row
#' @return A character vector, one label per row, `""` for none.
#' @keywords internal
#' @noRd
lss_dense_field_labels <- function(rows, theme) {
  chrome <- theme$chrome
  vapply(
    rows,
    function(r) {
      label <- switch(
        r$kind,
        description = chrome$description_title,
        welcome = chrome$welcome_text_title,
        endtext = chrome$end_text_title,
        group = chrome$item_group,
        group_description = chrome$description_title,
        group_filter = ,
        group_random = ,
        scale_header = ,
        value = ,
        mc_option = "",
        mc_exclusive = chrome$item_exclusive,
        order_note = r$field_label,
        attr = ,
        default = r$label,
        r$field %||% chrome$item_question
      )
      if (length(label) == 0L || is.na(label[[1L]])) "" else label[[1L]]
    },
    character(1L)
  )
}

#' The text of the Variable column of a row
#' @keywords internal
#' @noRd
lss_dense_variable <- function(r) {
  if (r$kind %in% c("mc_option", "leaf", "subq", "other")) {
    v <- r$variable
    if (length(v) == 0L || is.na(v[[1L]])) "" else as.character(v[[1L]])
  } else {
    ""
  }
}

#' The header row: the meta labels and the language names
#'
#' White bold text on the dark band, centered vertically, repeated on each
#' page. The meta labels are chrome, each language name is in its language.
#'
#' @param size The size of the header, in points.
#' @return A `doc_row()`.
#' @keywords internal
#' @noRd
lss_dense_header_row <- function(langs, theme, size) {
  chrome <- theme$chrome
  labels <- c(
    chrome$item_field,
    chrome$meta_no,
    chrome$meta_variable,
    chrome$meta_type,
    chrome$meta_mandatory_short,
    chrome$meta_filter,
    chrome$item_value,
    lss_language_label(langs)
  )
  roles <- c(rep("chrome", 7L), langs)
  aligns <- c(
    "left",
    "right",
    "left",
    "center",
    "center",
    "left",
    "center",
    rep("center", length(langs))
  )
  doc_row(lapply(seq_along(labels), function(j) {
    lss_dense_cell(
      list(lss_run(
        labels[[j]],
        theme,
        roles[[j]],
        bold = TRUE,
        color = theme$color_white,
        size = size
      )),
      size,
      aligns[[j]],
      fill = theme$color_band_dark,
      valign = "center"
    )
  }))
}

#' One cell of the table: one paragraph
#' @param runs The runs of the paragraph; an empty list for an empty cell.
#' @param size The size of the text of the row, in points: an empty cell
#'   is as tall as a line of that size.
#' @keywords internal
#' @noRd
lss_dense_cell <- function(
  runs,
  size,
  align = "left",
  fill = NULL,
  colspan = NULL,
  id = NULL,
  valign = "top"
) {
  doc_cell(
    doc_par(
      runs,
      align = if (!identical(align, "left")) align,
      size = size
    ),
    colspan = colspan,
    fill = fill,
    valign = valign,
    id = id
  )
}

#' The row of one record: its meta cells and its language cells
#'
#' The cells only, with their fill. The padding and the rules of the row
#' come from `lss_dense_row_looks()`, the rows kept with the next from
#' `lss_table_keep_rows()`.
#'
#' @param r A row record.
#' @param size The size of the body, in points.
#' @param show_raw Whether the Filter cells add the raw expression.
#' @return A `doc_row()`.
#' @keywords internal
#' @noRd
lss_dense_row <- function(r, langs, theme, size, show_help, show_raw) {
  kind <- r$kind
  n <- length(langs)
  fill <- switch(
    kind,
    group = ,
    group_description = ,
    group_filter = ,
    group_random = theme$color_band,
    leaf = ,
    subq = ,
    other = ,
    scale_header = theme$color_zebra,
    NULL
  )
  meta <- lss_dense_meta_cells(r, theme, size, show_raw, fill)
  chrome_row <- lss_dense_chrome_row(r)
  lang_runs <- lapply(langs, function(lg) {
    lss_dense_lang_runs(
      r,
      lg,
      theme,
      size,
      role = if (chrome_row) "chrome" else lg,
      show_help = show_help,
      show_raw = show_raw
    )
  })
  merged <- n > 1L &&
    (kind %in%
      c("mc_exclusive", "order_note", "group_filter", "group_random") ||
      (kind %in% c("attr", "default") && isTRUE(r$merge)))
  lang_cells <- if (merged) {
    list(lss_dense_cell(lang_runs[[1L]], size, fill = fill, colspan = n))
  } else {
    lapply(lang_runs, \(runs) lss_dense_cell(runs, size, fill = fill))
  }
  doc_row(c(meta, lang_cells))
}

#' Whether every cell of a row reads in the chrome language
#'
#' The row of a group's condition or randomization group, of an exclusive
#' option, of an order note, of the rules of a family and of a default
#' that lssdoc words: a chrome sentence across the language columns.
#' @keywords internal
#' @noRd
lss_dense_chrome_row <- function(r) {
  r$kind %in%
    c("group_filter", "group_random", "mc_exclusive", "order_note") ||
    (identical(r$kind, "attr") && !is.null(r$lines)) ||
    isTRUE(r$chrome_note)
}

#' The seven meta cells of a row
#'
#' Field in bold and in the primary color; No, Type and Mandatory in the
#' text color; Variable in the body font, bold and primary, left out of
#' proofing; the Value column in the primary color, a scale header in bold,
#' a descriptor muted and in italic; the Filter cell from its lines.
#' @return A list of seven `doc_cell()`.
#' @keywords internal
#' @noRd
lss_dense_meta_cells <- function(r, theme, size, show_raw, fill) {
  kind <- r$kind
  question <- kind %in% c("leaf", "subq", "other")
  role <- if (lss_dense_chrome_row(r)) "chrome"
  plain <- function(text, role, ...) {
    if (length(text) == 0L || is.na(text[[1L]]) || !nzchar(text[[1L]])) {
      return(list())
    }
    list(lss_run(as.character(text[[1L]]), theme, role, size = size, ...))
  }
  field <- lss_dense_field_labels(list(r), theme)
  no <- if (question || kind == "mc_option") lss_table_no_cell(r$no) else ""
  value <- switch(
    kind,
    scale_header = plain(
      r$text,
      "chrome",
      bold = TRUE,
      color = theme$color_primary
    ),
    value = plain(as.character(r$code), "chrome", color = theme$color_primary),
    mc_option = plain(r$value_token, "chrome", color = theme$color_primary),
    leaf = ,
    subq = ,
    other = lss_dense_value_runs(r, theme, size),
    list()
  )
  filter <- if (question || kind %in% c("value", "mc_option")) {
    lss_dense_filter_runs(r, theme, show_raw)
  } else {
    list()
  }
  id <- if (identical(kind, "group") && !is.null(r$group_index)) {
    lss_group_bookmark(r$group_index)
  }
  text <- theme$color_text
  list(
    lss_dense_cell(
      plain(field, "chrome", bold = TRUE, color = theme$color_primary),
      size,
      fill = fill,
      id = id
    ),
    lss_dense_cell(plain(no, role, color = text), size, "right", fill = fill),
    lss_dense_cell(
      plain(
        lss_dense_variable(r),
        role %||% "code",
        bold = TRUE,
        color = theme$color_primary
      ),
      size,
      fill = fill
    ),
    lss_dense_cell(
      plain(if (question) r$type_label, "chrome", color = text),
      size,
      "center",
      fill = fill
    ),
    lss_dense_cell(
      plain(if (question) r$mandatory_label, "chrome", color = text),
      size,
      "center",
      fill = fill
    ),
    lss_dense_cell(filter, size, fill = fill),
    lss_dense_cell(value, size, "right", fill = fill)
  )
}

#' The runs of the Filter cell of a row
#'
#' The lines of `lss_table_filter_row_lines()`: the label muted, the
#' readable condition in the text color, both at the size of the meta
#' whatever the number of languages; the raw expression under it, muted, in
#' italic and in the code font, one point smaller, when `show_raw`.
#' @return A list of runs, empty when the cell stays empty.
#' @keywords internal
#' @noRd
lss_dense_filter_runs <- function(r, theme, show_raw) {
  lines <- lss_table_filter_row_lines(r, theme)
  if (length(lines) == 0L) {
    return(list())
  }
  lss_filter_runs(
    lines,
    theme,
    plain = list(size = theme$size_meta, color = theme$color_text),
    raw = list(
      size = theme$size_meta - 1L,
      color = theme$color_muted,
      italic = TRUE
    ),
    label = list(size = theme$size_meta, color = theme$color_muted),
    show_raw = show_raw
  )
}

#' The runs of the Value cell of a question row
#'
#' Empty for the parent row of a multiple choice or a ranking and for a
#' question whose values have their own rows; a short code ("Y/blank",
#' "1-5", the token of a cell of an array of numbers) in the primary color;
#' else a descriptor (`[num]`, `[text]`, ...) muted and in italic. The
#' "Other" field takes the token of a short free text.
#' @return A list of runs, empty for an empty cell.
#' @keywords internal
#' @noRd
lss_dense_value_runs <- function(row, theme, size) {
  if (isTRUE(row$mc_parent)) {
    return(list())
  }
  q <- if (identical(row$kind, "other")) list(type = "S") else row$q
  if (length(q$answers) > 0L || !is.null(lss_predefined_labelled(q$type))) {
    return(list())
  }
  code <- function(text) {
    list(lss_run(
      text,
      theme,
      "chrome",
      size = size,
      color = theme$color_primary
    ))
  }
  short_code <- switch(
    EXPR = q$type,
    "M" = "Y/blank",
    "P" = "Y/blank",
    "5" = "1-5",
    "A" = "1-5",
    "B" = "1-10",
    NULL
  )
  if (!is.null(short_code)) {
    return(code(short_code))
  }
  cell <- lss_number_cell(q)
  if (!is.null(cell) && !identical(cell$kind, "number")) {
    return(code(lss_number_token(cell)))
  }
  descriptor <- switch(
    EXPR = q$type,
    "N" = "[num]",
    "K" = "[num]",
    ":" = "[num]",
    "S" = "[text]",
    "T" = "[text]",
    "U" = "[text]",
    ";" = "[text]",
    "Q" = "[text]",
    "J" = lss_map_token(q),
    "D" = "[date]",
    "*" = "[calc]",
    "R" = "[rank]",
    "|" = "[file]",
    "\u2014"
  )
  list(lss_run(
    descriptor,
    theme,
    "chrome",
    size = size,
    color = theme$color_muted,
    italic = TRUE
  ))
}

#' The runs of the cell of one language in a row
#'
#' Each kind of row has its own content: the author's text of a
#' description, a welcome or an end text, the name of a group, the
#' condition or the randomization sentence of a group, a label of a value
#' or of an option, an attribute, a default, a chrome note, or the stacked
#' lines of a question (`lss_dense_question_runs()`). Every run is at the
#' body size.
#'
#' @param lg The language of the column.
#' @param role The language of the runs: `lg`, or `"chrome"` in a row that
#'   reads in the chrome language.
#' @return A list of runs.
#' @keywords internal
#' @noRd
lss_dense_lang_runs <- function(
  r,
  lg,
  theme,
  size,
  role,
  show_help,
  show_raw
) {
  marker <- function() {
    list(lss_run(
      theme$empty_marker,
      theme,
      role,
      size = size,
      color = theme$color_muted
    ))
  }
  switch(
    r$kind,
    description = ,
    welcome = ,
    endtext = ,
    group_description = lss_rich_runs(
      r$text_by_lang[[lg]],
      theme,
      size = size,
      role = role
    ),
    group = {
      name <- r$name_by_lang[[lg]]
      if (is.null(name) || is.na(name) || !nzchar(name)) {
        marker()
      } else {
        doc_runs(lss_run(
          name,
          theme,
          role,
          size = size,
          bold = TRUE,
          color = theme$color_primary
        ))
      }
    },
    group_filter = {
      ln <- lss_filter_lines(NA_character_, r$relevance, NULL, theme)[[1L]]
      ln$label <- theme$chrome$meta_filter
      lss_filter_runs(
        list(ln),
        theme,
        plain = list(size = size, color = theme$color_text),
        raw = list(
          size = theme$size_meta - 1L,
          color = theme$color_muted,
          italic = TRUE
        ),
        label = list(size = size, color = theme$color_muted),
        show_raw = show_raw,
        role = role
      )
    },
    group_random = lss_random_group_runs(r$text, theme, size = size),
    scale_header = list(),
    value = ,
    mc_option = {
      if (!nzchar(lss_html_to_text(r$labels[[lg]]))) {
        marker()
      } else {
        lss_rich_runs(
          r$labels[[lg]],
          theme,
          size = size,
          role = role,
          empty = NULL
        )
      }
    },
    attr = {
      text <- r$texts[[lg]]
      runs <- if (!is.null(r$lines)) {
        lss_attr_rule_runs(
          r$lines,
          theme,
          label = list(size = size, color = theme$color_muted, italic = TRUE),
          code = list(size = theme$size_meta - 1L, color = theme$color_text),
          plain = list(size = size, color = theme$color_text),
          role = role
        )
      } else if (!isTRUE(r$raw)) {
        lss_rich_runs(
          text,
          theme,
          size = size,
          color = theme$color_muted,
          italic = TRUE,
          role = role,
          empty = NULL
        )
      } else if (isTRUE(nzchar(text))) {
        doc_runs(lss_run(
          text,
          theme,
          role,
          size = size,
          color = theme$color_text,
          font = "code"
        ))
      }
      if (length(runs) == 0L) marker() else runs
    },
    default = {
      text <- r$texts[[lg]]
      if (is.null(text) || is.na(text) || !nzchar(lss_trim(text))) {
        marker()
      } else {
        lss_plain_runs(
          text,
          theme,
          size = size,
          color = theme$color_text,
          role = role
        )
      }
    },
    mc_exclusive = ,
    order_note = doc_runs(lss_run(
      r$text,
      theme,
      role,
      size = size,
      color = theme$color_muted,
      italic = TRUE
    )),
    lss_dense_question_runs(r, lg, theme, show_help, size)
  )
}

#' The runs of the cell of one language in a question row
#'
#' The stem (or the prompt of "Other:"), the subquestion in italic with its
#' facet in parentheses, the help muted and in italic between the quotation
#' marks of the language, then the hidden and the encrypted notes, each on
#' its own line. A part missing in this language while another language has
#' it shows the muted empty marker; a cell with nothing at all shows it too.
#'
#' @return A list of runs.
#' @keywords internal
#' @noRd
lss_dense_question_runs <- function(row, lg, theme, show_help, size) {
  muted <- theme$color_muted
  lit <- function(text, color = theme$color_text, italic = FALSE) {
    list(lss_run(
      text,
      theme,
      lg,
      size = size,
      color = color,
      italic = if (italic) TRUE
    ))
  }
  rich <- function(html, color = theme$color_text, italic = FALSE) {
    lss_rich_runs(
      html,
      theme,
      size = size,
      color = color,
      italic = italic,
      role = lg,
      empty = NULL
    )
  }
  present <- function(text) {
    !is.null(text) && !is.na(text) && nzchar(lss_trim(text))
  }
  runs <- list()
  add_line <- function(rs) {
    if (length(rs) == 0L) {
      return()
    }
    if (length(runs) > 0L) {
      runs[[length(runs) + 1L]] <<- doc_break()
    }
    runs <<- c(runs, rs)
  }
  add_part <- function(text, rs, all_langs, marker) {
    if (present(text)) {
      add_line(rs)
    } else if (lss_any_present(all_langs)) {
      add_line(marker)
    }
  }
  flat <- function(x) {
    lapply(x, \(v) if (is.null(v)) NULL else lss_html_to_text(v))
  }

  if (identical(row$kind, "other")) {
    add_line(rich(lss_other_prompt(row$other_q, lg, theme$chrome)))
  } else {
    add_part(
      lss_html_to_text(row$parent_text[[lg]]),
      rich(row$parent_text[[lg]]),
      flat(row$parent_text),
      lit(theme$empty_marker, muted)
    )
  }

  if (identical(row$kind, "subq")) {
    subq_line <- function(l) {
      s <- lss_html_to_text(row$subq_text[[l]])
      f <- if (!is.null(row$scale_header)) {
        lss_html_to_text(row$scale_header[[l]])
      } else {
        ""
      }
      if (present(f)) {
        if (present(s)) paste0(s, " (", f, ")") else f
      } else {
        s
      }
    }
    sq_html <- row$subq_text[[lg]]
    f_html <- if (!is.null(row$scale_header)) row$scale_header[[lg]]
    sq_runs <- if (present(lss_html_to_text(f_html))) {
      if (present(lss_html_to_text(sq_html))) {
        c(
          rich(sq_html, italic = TRUE),
          lit(" (", italic = TRUE),
          rich(f_html, italic = TRUE),
          lit(")", italic = TRUE)
        )
      } else {
        rich(f_html, italic = TRUE)
      }
    } else {
      rich(sq_html, italic = TRUE)
    }
    add_part(
      subq_line(lg),
      sq_runs,
      lapply(names(row$subq_text), subq_line),
      lit(theme$empty_marker, muted, italic = TRUE)
    )
  }

  if (isTRUE(show_help) && !identical(row$kind, "other")) {
    quote <- lss_quote_marks(lss_lang_tag(theme, lg))
    add_part(
      lss_html_to_text(row$help[[lg]]),
      c(
        lit(quote[[1L]], muted, italic = TRUE),
        rich(row$help[[lg]], muted, italic = TRUE),
        lit(quote[[2L]], muted, italic = TRUE)
      ),
      flat(row$help),
      lit(theme$empty_marker, muted, italic = TRUE)
    )
  }

  if (length(runs) == 0L) {
    runs <- lit(theme$empty_marker, muted)
  }
  if (isTRUE(row$hidden)) {
    add_line(lit(theme$chrome$item_hidden, muted, italic = TRUE))
  }
  if (isTRUE(row$encrypted)) {
    add_line(lit(theme$chrome$item_encrypted, muted, italic = TRUE))
  }
  doc_runs_of(runs)
}

#' The padding and the rules of each body row
#'
#' The table pads its cells 2 pt above and below, 3 pt at the sides. A
#' group row: 6 pt above and below, 4 pt at the sides, and a 1 pt line in
#' the primary color above it. The condition, the randomization sentence
#' and the description of a group: 4 pt above, 6 pt below, 4 pt at the
#' sides. The description, the welcome and the end text: 8 pt above and
#' below, 4 pt at the sides, between two 1 pt lines in the accent color.
#' The first body row draws no line of its own above it: the header closes
#' the table there. Between a text row and a group row the accent line
#' stays and the group row draws no line of its own.
#'
#' @return A list, one entry per row: the fields to set on its `doc_row()`.
#' @keywords internal
#' @noRd
lss_dense_row_looks <- function(rows, theme) {
  kinds <- vapply(rows, \(r) as.character(r$kind), character(1L))
  texts <- c("description", "welcome", "endtext")
  accent <- doc_rule(1, theme$color_accent)
  lapply(seq_along(kinds), function(i) {
    kind <- kinds[[i]]
    look <- list()
    if (kind == "group") {
      look$padding <- c(6, 4, 6, 4)
      if (i > 1L && !kinds[[i - 1L]] %in% texts) {
        look$rule_above <- doc_rule(1, theme$color_primary)
      }
    } else if (
      kind %in% c("group_description", "group_filter", "group_random")
    ) {
      look$padding <- c(4, 4, 6, 4)
    } else if (kind %in% texts) {
      look$padding <- c(8, 4, 8, 4)
      if (i > 1L) {
        look$rule_above <- accent
      }
      look$rule_below <- accent
    }
    look
  })
}
