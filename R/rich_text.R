# The runs of one paragraph of the documentation, built from the texts of a
# survey: the HTML of the author, plain strings, the lines of a condition,
# the rules of an attribute. Each function returns a flat list of `text`
# and `break` nodes (R/doc_model.R), ready for `doc_par()`. The look of the
# runs comes from the caller; the language of each run comes from
# `lss_proofing_tag()`.

#' One run of text, with its language for the spelling checker
#'
#' A run in the code font, or in a column of codes (`role = "code"`), is
#' left out of proofing and declares no language. The exception: when the
#' code font is the body font, only the columns of codes are left out.
#'
#' @param role A language code of the document, `"chrome"`, another code
#'   (`"en"`), `"code"`, or `NULL` for the language of the document.
#' @param ... Run properties, as `doc_text()` takes them.
#' @return A `doc_text()` node.
#' @keywords internal
#' @noRd
lss_run <- function(text, theme, role = NULL, ...) {
  run <- doc_text(text, ...)
  code <- identical(role, "code") ||
    (identical(run[["font"]], "code") &&
      !identical(theme$font_code, theme$font_body))
  if (code) {
    run[["noproof"]] <- TRUE
  } else {
    tag <- lss_proofing_tag(theme, role)
    if (!is.null(tag)) {
      run[["lang"]] <- tag
    }
  }
  run
}

#' A run in a look given as a list of run properties
#' @keywords internal
#' @noRd
lss_run_look <- function(text, theme, role, look) {
  do.call(lss_run, c(list(text, theme, role), look))
}

#' The runs of an HTML text of the author
#'
#' The blocks of `lss_html_to_blocks()` one under the other in a single
#' paragraph: a line break between two blocks, an item of a list opened by
#' its bullet or its number ("2. "), indented by two spaces for each level
#' below the first. The empty blocks at the start and at the end of the
#' text (`lss_block_empty()`), which the white space around its block
#' elements gives, are left out: they would draw an empty line there. Those
#' between two blocks stay, as the blank line between two paragraphs. The
#' bold, underline, superscript and subscript of the author are kept. An
#' italic of the author is set upright in an italic base, so that it stays
#' visible. The bullets and numbers take the base, upright. When nothing
#' prints, the muted `empty` marker stands in its place, so that a cell
#' never looks blank by accident.
#'
#' @param html One HTML fragment; `NULL`, `NA` and blank print nothing.
#' @param size,color,bold,italic The base of every run.
#' @param role The language of the text (`lss_run()`).
#' @param empty What prints when the text prints nothing: by default the
#'   empty marker of the theme, `NULL` for nothing at all (a cell that must
#'   stay blank).
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_rich_runs <- function(
  html,
  theme,
  size = theme$size_question,
  color = theme$color_text,
  bold = FALSE,
  italic = FALSE,
  role = NULL,
  empty = theme$empty_marker
) {
  blocks <- lss_html_to_blocks(html)
  filled <- !vapply(blocks, lss_block_empty, logical(1))
  blocks <- blocks[cumsum(filled) > 0L & rev(cumsum(rev(filled))) > 0L]
  runs <- list()
  add <- function(x) runs[[length(runs) + 1L]] <<- x
  for (bi in seq_along(blocks)) {
    b <- blocks[[bi]]
    if (bi > 1L) {
      add(doc_break())
    }
    if (identical(b$type, "list_item")) {
      indent <- strrep("  ", max(b$level - 1L, 0L))
      add(lss_run(
        paste0(indent, lss_list_marker(b)),
        theme,
        role,
        bold = if (bold) TRUE,
        color = color,
        size = size
      ))
    }
    for (r in b$runs) {
      if (isTRUE(r$linebreak)) {
        add(doc_break())
      } else if (nzchar(r$text)) {
        add(lss_run(
          r$text,
          theme,
          role,
          bold = if (isTRUE(r$bold) || bold) TRUE,
          italic = if (xor(isTRUE(r$italic), isTRUE(italic))) TRUE,
          underline = if (isTRUE(r$underline)) TRUE,
          color = color,
          size = size,
          vert = if (isTRUE(r$superscript)) {
            "super"
          } else if (isTRUE(r$subscript)) {
            "sub"
          }
        ))
      }
    }
  }
  if (length(runs) == 0L && !is.null(empty)) {
    runs <- list(lss_run(
      empty,
      theme,
      role,
      color = theme$color_muted,
      size = size
    ))
  }
  doc_runs_of(runs)
}

#' Whether a block of `lss_html_to_blocks()` prints nothing
#'
#' A paragraph none of whose runs is a line break or holds text. A no-break
#' space is text. An item of a list always prints its bullet or its number.
#' @keywords internal
#' @noRd
lss_block_empty <- function(block) {
  !identical(block$type, "list_item") &&
    !any(vapply(
      block$runs,
      \(r) isTRUE(r$linebreak) || nzchar(r$text),
      logical(1)
    ))
}

#' The run of a plain text, never read as HTML
#'
#' A line break in the text starts a new line. An empty text (`NULL`, `NA`,
#' `""`) prints the `empty` marker in the muted color, with the same bold
#' and italic.
#'
#' @inheritParams lss_rich_runs
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_plain_runs <- function(
  text,
  theme,
  size = theme$size_meta,
  color = theme$color_text,
  bold = FALSE,
  italic = FALSE,
  role = NULL,
  empty = theme$empty_marker
) {
  if (length(text) == 0L || is.na(text[[1L]]) || !nzchar(text[[1L]])) {
    if (is.null(empty)) {
      return(list())
    }
    text <- empty
    color <- theme$color_muted
  }
  doc_runs(lss_run(
    text[[1L]],
    theme,
    role,
    bold = if (bold) TRUE,
    italic = if (italic) TRUE,
    color = color,
    size = size
  ))
}

#' The runs of the lines of a condition, one under the other
#'
#' A labelled line is `sprintf(filter_level_fmt, label, plain)`: the label
#' and its separator in the `label` look, the readable expression in the
#' `plain` look. With `show_raw`, the raw expression of a line follows on a
#' line of its own, in the `raw` look and the code font, when it differs
#' from the readable form.
#'
#' @param lines Lines of `lss_filter_lines()`: `plain`, `raw` and an
#'   optional `label`.
#' @param plain,raw,label Looks: lists of run properties (`size`, `color`,
#'   `italic`, ...), as `doc_text()` takes them.
#' @param role The language of the readable text and of the labels: the
#'   chrome, whose words (AND, OR, is empty) it prints.
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_filter_runs <- function(
  lines,
  theme,
  plain,
  raw,
  label = plain,
  show_raw = FALSE,
  role = "chrome"
) {
  fmt <- theme$chrome$filter_level_fmt
  raw <- utils::modifyList(raw, list(font = "code"))
  runs <- list()
  add <- function(x) runs[[length(runs) + 1L]] <<- x
  for (k in seq_along(lines)) {
    ln <- lines[[k]]
    if (k > 1L) {
      add(doc_break())
    }
    if (!is.null(ln$label)) {
      add(lss_run_look(sprintf(fmt, ln$label, ""), theme, role, label))
    }
    add(lss_run_look(ln$plain, theme, role, plain))
    if (isTRUE(show_raw) && !identical(ln$plain, ln$raw)) {
      add(doc_break())
      add(lss_run_look(ln$raw, theme, role, raw))
    }
  }
  doc_runs_of(runs)
}

#' The runs of a rules row: one line for each rule of a family
#'
#' The label and its separator, `sprintf(filter_level_fmt, label, "")`, in
#' the `label` look; then the text as written, never read as HTML: an
#' expression in the `code` look and the code font, a value in the `plain`
#' look, the sentence of a keyword in the `label` look. A switch is its
#' label alone, without the separator.
#'
#' @param lines The `lines` of a rules row of `lss_attr_rows()`: `label`,
#'   `text` (absent for a switch) and `face` (`"code"`, `"chrome"` or
#'   another value for a plain value).
#' @param label,code,plain Looks, as in `lss_filter_runs()`.
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_attr_rule_runs <- function(
  lines,
  theme,
  label,
  code,
  plain,
  role = "chrome"
) {
  fmt <- theme$chrome$filter_level_fmt
  code <- utils::modifyList(code, list(font = "code"))
  runs <- list()
  add <- function(x) runs[[length(runs) + 1L]] <<- x
  for (k in seq_along(lines)) {
    ln <- lines[[k]]
    if (k > 1L) {
      add(doc_break())
    }
    if (is.null(ln$text)) {
      add(lss_run_look(ln$label, theme, role, label))
      next
    }
    add(lss_run_look(sprintf(fmt, ln$label, ""), theme, role, label))
    look <- switch(
      ln$face %||% "",
      code = code,
      chrome = label,
      plain
    )
    add(lss_run_look(ln$text, theme, role, look))
  }
  doc_runs_of(runs)
}

#' The runs of the sentence of a shared randomization group
#'
#' The sentence of `lss_random_group_note()` (or any note of the same
#' kind) as written, muted and in italic, in the chrome language.
#'
#' @param note The sentence.
#' @param size The cards print it at the size of the question, the table
#'   layout at the size of its body.
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_random_group_runs <- function(note, theme, size = theme$size_question) {
  doc_runs(lss_run(
    note,
    theme,
    "chrome",
    italic = TRUE,
    color = theme$color_muted,
    size = size
  ))
}

#' The runs of the conditions of the options of a question
#'
#' One line for each option (subquestion) that carries a condition of its
#' own, `sprintf(filter_level_fmt, <option code>, plain)`, muted and in
#' italic, with the raw expression under its line in the code font when
#' `show_raw` and it differs.
#'
#' @param subquestions The subquestions of the question (model).
#' @param size The size of the lines; `raw_size` that of the raw
#'   expressions, two points smaller unless given.
#' @return A list of run nodes, or `NULL` when no option has a condition.
#' @keywords internal
#' @noRd
lss_option_filter_runs <- function(
  subquestions,
  theme,
  show_raw = FALSE,
  size = theme$size_question,
  raw_size = size - 2L
) {
  cond <- Filter(function(s) lss_has_condition(s$relevance), subquestions)
  if (length(cond) == 0L) {
    return(NULL)
  }
  lines <- lapply(cond, function(s) {
    ln <- lss_filter_lines(NA_character_, NULL, s$relevance, theme)[[1L]]
    ln$label <- s$code
    ln
  })
  lss_filter_runs(
    lines,
    theme,
    plain = list(size = size, color = theme$color_muted, italic = TRUE),
    raw = list(size = raw_size, color = theme$color_muted, italic = TRUE),
    show_raw = show_raw
  )
}
