# Blocks shared by the documents built in the model (R/doc_model.R): the
# heading of a section, the page, its running header and its page counter,
# the tables of the documentation drawn on a grid (one column per language)
# and the rule that keeps their short rows on one page.

#' The height of an empty line in the documents of lssdoc 0.4, in points
#'
#' Their gaps were paragraphs holding one space, whose mark officer left at
#' Cambria 12 pt: Word gave each a line of 14.1 pt, whatever the size of the
#' space. The gaps of the documentation keep that height.
#' @keywords internal
#' @noRd
lss_blank_line <- 14.1

#' A heading of the first level: a section of the document
#'
#' The look of the group headings: the body font in bold and in the primary
#' color above a thin line, kept with what follows. Level 1 lists it in the
#' navigation pane of Word and in the bookmarks of the PDF.
#'
#' @param id The anchor of the heading, for the table of contents.
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_section_heading <- function(theme, text, id = NULL) {
  doc_par(
    doc_text(
      text,
      bold = TRUE,
      color = theme$color_primary,
      size = theme$size_heading1,
      lang = lss_proofing_tag(theme, "chrome")
    ),
    level = 1L,
    space_before = 18,
    space_after = 6,
    keep_next = TRUE,
    rule_below = doc_rule(1, theme$color_primary),
    id = id
  )
}

#' The page counter of the footer: "2/5" at the right of the page
#'
#' In the size and the color of the running texts, as in every document of
#' a survey.
#'
#' @return A `doc_par()`, for the `footer` of `doc_document()`.
#' @keywords internal
#' @noRd
lss_page_counter <- function(theme) {
  look <- list(color = theme$color_muted, size = theme$size_meta)
  doc_par(
    list(
      do.call(doc_field, c(list("page"), look)),
      do.call(doc_text, c(list("/"), look)),
      do.call(doc_field, c(list("pages"), look))
    ),
    align = "right"
  )
}

#' The page of a document of a survey
#'
#' A4 portrait, A4 landscape or A3 (always landscape), with the margins of
#' every document: 1 in at the top and the bottom, 0.98 in on the sides,
#' the header and the footer 0.4 in from the edge. A leftover `"auto"`
#' means portrait, as in `lss_content_width_in()`.
#'
#' @param page_format `"A4-portrait"`, `"A4-landscape"` or `"A3"`.
#' @return A `doc_page()`.
#' @keywords internal
#' @noRd
lss_doc_page <- function(page_format = "A4-portrait") {
  size <- switch(
    if (identical(page_format, "auto")) "A4-portrait" else page_format,
    "A4-portrait" = c(8.27, 11.69),
    "A4-landscape" = c(11.69, 8.27),
    "A3" = c(16.53, 11.69)
  )
  side <- doc_in(lss_margin_side_in)
  doc_page(
    width = doc_in(size[[1L]]),
    height = doc_in(size[[2L]]),
    margin = c(doc_in(1), side, doc_in(1), side),
    header = doc_in(0.4),
    footer = doc_in(0.4)
  )
}

#' The running header of the documentation: the title in each language
#'
#' One paragraph for each title that is not blank, at the right of the
#' page, muted, in the size of the running texts, cut at 80 characters
#' (`lss_truncate_title()`). The title of `langs[[k]]` declares that
#' language.
#'
#' @param titles The titles, one for each language of `langs`, in that
#'   order. Empty when the header shows no title.
#' @return A list of `doc_par()`, or `NULL` when no title is left.
#' @keywords internal
#' @noRd
lss_doc_header <- function(theme, titles, langs) {
  pars <- list()
  for (k in seq_along(titles)) {
    t <- titles[[k]]
    if (is.null(t) || is.na(t) || !nzchar(lss_trim(t))) {
      next
    }
    pars[[length(pars) + 1L]] <- doc_par(
      lss_run(
        lss_truncate_title(t),
        theme,
        if (k <= length(langs)) langs[[k]],
        color = theme$color_muted,
        size = theme$size_meta
      ),
      align = "right"
    )
  }
  if (length(pars) == 0L) NULL else pars
}

#' A table of the documentation drawn on its grid
#'
#' The lines and the padding of the tables of the documentation: a thin
#' line in the color of the grid on every edge and, unless `padding` says
#' otherwise, 2 pt of padding above and below the text and 4 pt on the
#' sides. A row of headers carries no line above it.
#'
#' @param widths,rows,header_rows,padding,vlines As `doc_table()` takes
#'   them.
#' @param top_rule Whether the top edge of the table carries the line of
#'   the grid. By default it does when the table has no row of headers.
#'   The first row keeps a `rule_above` it states itself.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_grid_table <- function(
  widths,
  rows,
  theme,
  header_rows = NULL,
  top_rule = is.null(header_rows) || header_rows == 0,
  padding = c(2, 4, 2, 4),
  vlines = NULL
) {
  if (!isTRUE(top_rule) && length(rows) > 0L) {
    if (is.null(rows[[1L]][["rule_above"]])) {
      rows[[1L]][["rule_above"]] <- FALSE
    }
  }
  doc_table(
    widths,
    rows,
    header_rows = header_rows,
    grid = doc_rule(0.5, theme$color_grid),
    vlines = vlines,
    padding = padding
  )
}

#' The row of language names that opens a table
#'
#' One cell for each language, its name (`lss_language_label()`) in bold
#' and in the primary color, centered on the band, in that language. With
#' `label`, a first cell holds it at the left, in the chrome language: the
#' heading of the column of labels of an item table.
#'
#' @param size The size of the names.
#' @return A `doc_row()`.
#' @keywords internal
#' @noRd
lss_lang_header_row <- function(
  theme,
  langs,
  size = theme$size_lang_header,
  label = NULL
) {
  cell <- function(text, role, align) {
    doc_cell(
      doc_par(
        lss_run(
          text,
          theme,
          role,
          bold = TRUE,
          color = theme$color_primary,
          size = size
        ),
        align = align
      ),
      fill = theme$color_band,
      valign = "center"
    )
  }
  names <- lss_language_label(langs)
  cells <- lapply(seq_along(langs), function(k) {
    cell(names[[k]], langs[[k]], "center")
  })
  if (!is.null(label)) {
    cells <- c(list(cell(label, "chrome", "left")), cells)
  }
  doc_row(cells)
}

#' A table with one column per language and no column of labels
#'
#' The tables of the group names, of the description of a group, of the
#' consent box, notice and error, of the description, the welcome and the
#' end texts. The columns share the width of the text. With `header`, the
#' row of language names opens the table and repeats on each page; without
#' it, the first row opens the table. The body is aligned at the top.
#'
#' @param cells The content, row by row: a list of rows, each a list of one
#'   entry per language, in the order of `langs`. An entry is a list of
#'   runs (the paragraph of the cell), or a `doc_par()`.
#' @param header Whether the row of language names is shown; the consent
#'   block and the survey texts pass `lss_show_language_header(theme,
#'   langs)`, the tables of a group show none.
#' @param keep_next Keep every row with the next one, and the table with
#'   the block that follows it.
#' @param top_rule Whether a table without its row of names carries a line
#'   on its top edge.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_lang_table <- function(
  cells,
  langs,
  theme,
  header = FALSE,
  keep_next = FALSE,
  top_rule = TRUE
) {
  n <- length(langs)
  rows <- lapply(cells, function(row) {
    doc_row(
      lapply(seq_len(n), function(k) {
        content <- row[[k]]
        par <- if (identical(content[["kind"]], "par")) {
          content
        } else {
          doc_par(content)
        }
        doc_cell(par, valign = "top")
      }),
      keep_next = if (keep_next) TRUE
    )
  })
  if (header) {
    head <- lss_lang_header_row(theme, langs)
    if (keep_next) {
      head[["keep_next"]] <- TRUE
    }
    rows <- c(list(head), rows)
  }
  lss_grid_table(
    rep(doc_in(theme$content_width_in) / n, n),
    rows,
    theme,
    header_rows = if (header) 1L,
    top_rule = !header && top_rule
  )
}

#' Keep the short rows of a table on one page
#'
#' A row that cannot break and is taller than a page loses, in Word, the
#' text that does not fit, so only the rows estimated at `max_lines` lines
#' or fewer get `keep_together`. The estimate is generous: each paragraph
#' of a cell, cut at its line breaks, takes at least one line, and as many
#' as its characters need at 0.6 em each in the largest size of its runs.
#' A cell is as wide as the columns it spans, less its left and right
#' padding, and at least 18 pt. The tallest cell gives the lines of the
#' row. A row that states `keep_together` already keeps its value.
#'
#' @param rows `doc_row()` nodes.
#' @param widths The widths of the columns of the table.
#' @param padding The padding of the table (top, right, bottom, left); a
#'   row with a padding of its own uses that one.
#' @param size The size of a run that states none: the default of the
#'   document.
#' @return The rows.
#' @keywords internal
#' @noRd
lss_keep_short_rows <- function(
  rows,
  widths,
  padding = c(0, 0, 0, 0),
  size = 11,
  max_lines = 10L
) {
  for (i in seq_along(rows)) {
    row <- rows[[i]]
    if (!is.null(row[["keep_together"]])) {
      next
    }
    if (lss_row_lines_model(row, widths, padding, size) <= max_lines) {
      rows[[i]][["keep_together"]] <- TRUE
    }
  }
  rows
}

#' The estimated lines of the tallest cell of a row of the model
#'
#' The estimate of `lss_keep_short_rows()`: each paragraph of a cell, cut
#' at its line breaks, takes at least one line, and as many as its
#' characters need at 0.6 em each in the largest size of its runs, on the
#' width of the columns the cell spans less the side padding of the row (at
#' least 18 pt). The tallest cell gives the lines of the row.
#' @return A whole number.
#' @keywords internal
#' @noRd
lss_row_lines_model <- function(row, widths, padding, size) {
  pad <- row[["padding"]] %||% padding
  col <- 1L
  lines <- 0
  for (cell in row[["cells"]]) {
    span <- cell[["colspan"]] %||% 1L
    cols <- seq.int(col, length.out = span)
    col <- col + span
    width <- sum(widths[cols[cols <= length(widths)]]) - pad[[2L]] - pad[[4L]]
    width <- max(width, 18)
    n <- 0
    for (block in cell[["blocks"]]) {
      parts <- ""
      big <- NULL
      for (run in lss_flat_runs(block[["runs"]])) {
        kind <- run[["kind"]]
        if (identical(kind, "break")) {
          parts <- c(parts, "")
          next
        }
        big <- max(big, run[["size"]] %||% size)
        if (identical(kind, "text")) {
          last <- length(parts)
          parts[[last]] <- paste0(parts[[last]], run[["text"]])
        }
      }
      n <- n +
        sum(pmax(1, ceiling(nchar(parts) * 0.6 * (big %||% size) / width)))
    }
    lines <- max(lines, n)
  }
  lines
}

#' The runs of a paragraph, with the runs of each link in its place
#' @keywords internal
#' @noRd
lss_flat_runs <- function(runs) {
  out <- list()
  for (run in runs) {
    if (!is.null(run[["runs"]])) {
      out <- c(out, run[["runs"]])
    } else {
      out[[length(out) + 1L]] <- run
    }
  }
  out
}
