# The translation file on disk: write and read the two formats (Excel and
# XLIFF 1.2) to and from one model, a table and its metadata.
#
# Table written: type, label (the type in words), code, block, source,
# translation (the text the translation cell starts with), comment, key,
# hash (of the source) and basis, the hash of the earlier source text a
# translation carried over from a previous file was made for (empty when it
# is the source the file shows). Table read: key, source, translation,
# comment, hash, initial, the hash of the text the translation cell started
# with (`NA` when the file does not carry them), confirmed, whether the file
# gives the text as a translation, and basis (`NA` once the translator has
# revised the line). Metadata: format, format_version, sid, title, from, to,
# date, lssdoc_version.
#
# The texts of the model are the texts as the survey stores them. What a
# file shows in their place (plain text in Excel, inline codes in XLIFF) is
# the business of its writer and of its reader: see translation_html.R.

#' Name and version of the translation file format
#' @keywords internal
#' @noRd
TR_FORMAT <- "lssdoc-translation"
TR_FORMAT_VERSION <- 1L

#' Namespace of the lssdoc attributes in an XLIFF file
#' @keywords internal
#' @noRd
TR_XLIFF_NS <- "urn:oasis:names:tc:xliff:document:1.2"
TR_LSSDOC_NS <- "urn:lssdoc:translation"

#' The states of an XLIFF target that holds a translation
#'
#' The other states (`new`, `needs-translation`, `needs-l10n`,
#' `needs-adaptation`) and a target without a state are work to do.
#' @keywords internal
#' @noRd
TR_XLIFF_DONE <- c(
  "translated",
  "final",
  "signed-off",
  "needs-review-translation",
  "needs-review-adaptation",
  "needs-review-l10n"
)

#' Font and colors of the Excel translation file
#'
#' Calibri comes with every Office since 2007, and LibreOffice replaces it
#' by a font of the same widths. The default font of openxlsx2 comes with
#' Office from 2023 on only: elsewhere Excel lays the lines out with another
#' font and gives some rows a line too many.
#' @keywords internal
#' @noRd
TR_XLSX_FONT <- "Calibri"
TR_XLSX_COLORS <- c(
  text = "FF000000",
  # the columns Type and Code
  label = "FF595959",
  # the line above each row, and above the first row of a block
  row_line = "FFD9D9D9",
  block_line = "FF808080",
  header = "FFD9D9D9",
  group = "FFE7E6E6",
  # a translation cell still empty, one filled in or changed, and one that
  # holds a translation made for an earlier source text
  todo = "FFFFF2CC",
  changed = "FFE2EFDA",
  review = "FFFCE4D6"
)

#' The largest text an Excel cell holds
#' @keywords internal
#' @noRd
TR_XLSX_MAX_CHARS <- 32767L

#' The format of a translation file, from its extension
#' @return `"xlsx"` or `"xliff"`.
#' @keywords internal
#' @noRd
tr_file_format <- function(path, arg = "output", call = rlang::caller_env()) {
  if (
    !is.character(path) || length(path) != 1L || is.na(path) || !nzchar(path)
  ) {
    lssdoc_abort(
      "{.arg {arg}} must be a single file path.",
      class = "lssdoc_bad_path",
      call = call,
      .envir = environment()
    )
  }
  ext <- tolower(tools::file_ext(path))
  if (ext == "xlsx") {
    return("xlsx")
  }
  if (ext %in% c("xlf", "xliff")) {
    return("xliff")
  }
  lssdoc_abort(
    c(
      "{.arg {arg}} must end in {.file .xlsx}, {.file .xlf} or {.file .xliff}.",
      "x" = "Got {.path {path}}."
    ),
    class = "lssdoc_bad_output_ext",
    call = call,
    .envir = environment()
  )
}

#' The oldest openxlsx2 the Excel file is tested with
#'
#' The argument `na` of its writing functions dates from 1.23.
#' @keywords internal
#' @noRd
TR_OPENXLSX2_MIN <- "1.23.1"

#' Abort when openxlsx2 is missing or too old
#' @keywords internal
#' @noRd
tr_need_openxlsx2 <- function(
  min = TR_OPENXLSX2_MIN,
  call = rlang::caller_env()
) {
  ok <- requireNamespace("openxlsx2", quietly = TRUE) &&
    package_version(getNamespaceVersion("openxlsx2")) >= min
  if (!ok) {
    lssdoc_abort(
      c(
        "A {.file .xlsx} translation file requires the {.pkg openxlsx2} package, version {min} or later.",
        "i" = "Install or update it with {.run install.packages(\"openxlsx2\")}, or use the {.file .xlf} format."
      ),
      class = "lssdoc_missing_suggest",
      call = call,
      .envir = environment()
    )
  }
  invisible(TRUE)
}

#' Refuse an output path that cannot receive a file
#'
#' Checked before any work is done. A path that is a folder is refused
#' because openxlsx2 would write a file of another name inside it.
#' @keywords internal
#' @noRd
tr_check_writable <- function(path, call = rlang::caller_env()) {
  why <- if (dir.exists(path)) {
    "{.path {path}} is a folder."
  } else if (!dir.exists(dirname(path))) {
    "The folder {.path {dirname(path)}} does not exist."
  }
  if (!is.null(why)) {
    lssdoc_abort(
      c("Cannot write {.path {path}}.", "x" = why),
      class = "lssdoc_cannot_write",
      call = call,
      .envir = environment()
    )
  }
  invisible(path)
}

#' Write a file, with one error when it cannot be written
#'
#' Each writer reports a file it cannot replace in its own words, and R adds
#' a warning. The usual cause is a file left open in Excel, which Windows
#' keeps locked. The warnings of a write that succeeds are passed on.
#'
#' @param path Output path.
#' @param write Function of the path that writes the file.
#' @keywords internal
#' @noRd
tr_save <- function(path, write, call = rlang::caller_env()) {
  tr_check_writable(path, call = call)
  warned <- list()
  res <- withCallingHandlers(
    tryCatch(
      {
        write(path)
        NULL
      },
      error = function(e) e
    ),
    warning = function(w) {
      warned[[length(warned) + 1L]] <<- w
      invokeRestart("muffleWarning")
    }
  )
  if (inherits(res, "error")) {
    lssdoc_abort(
      c(
        "Cannot write {.path {path}}.",
        "i" = "Close the file if it is open in another program, then run the call again."
      ),
      class = "lssdoc_cannot_write",
      parent = res,
      call = call,
      .envir = environment()
    )
  }
  for (w in warned) {
    warning(w)
  }
  invisible(path)
}

#' Hash of a source text: SHA-256 of its UTF-8 bytes, 16 characters
#' @keywords internal
#' @noRd
tr_hash <- function(x) {
  substr(cli::hash_sha256(enc2utf8(lss_eol(x))), 1L, 16L)
}

#' Write the translation file
#'
#' @param table Data frame with the columns `type`, `label`, `code`,
#'   `block`, `source`, `translation`, `comment`, `key`, `hash` and, for a
#'   file written from a previous one, `basis`.
#' @param meta Named list of metadata.
#' @param path Output path.
#' @param format `"xlsx"` or `"xliff"`.
#' @param original File name of the `.lss`, for XLIFF.
#' @param chrome The strings of `lss_chrome_strings()`, for the headers and
#'   the instructions of the Excel file.
#' @keywords internal
#' @noRd
tr_write_file <- function(
  table,
  meta,
  path,
  format,
  original,
  chrome = lss_chrome_strings("en"),
  call = rlang::caller_env()
) {
  if (format == "xlsx") {
    unit <- list(table = table, meta = meta)
    tr_write_xlsx(list(unit), chrome, path, call = call)
  } else {
    tr_write_xliff(table, meta, path, original, call = call)
  }
  invisible(path)
}

#' Read a translation file into the common model
#'
#' @param to,from Language codes to use in place of those of the file, or
#'   `NULL`.
#' @return A list: `table` (key, source, translation, comment, hash,
#'   initial, confirmed, basis) and `meta`. `confirmed` says whether the file
#'   gives the text of a line as a translation: always in an Excel file, by
#'   the state of the target in an XLIFF file.
#' @keywords internal
#' @noRd
tr_read_file <- function(
  path,
  to = NULL,
  from = NULL,
  call = rlang::caller_env()
) {
  tr_read_units(path, to = to, from = from, call = call)[[1]]
}

#' Read the languages of a translation file
#'
#' An XLIFF file holds one language. An Excel file holds one, or several
#' with a sheet each. `to` and `from` replace the codes of a file of one
#' language.
#' @param arg Name of the argument that gave the path, for the errors.
#' @return A list with one element per language, each a list of `table` and
#'   `meta` as `tr_read_file()` gives them. A language whose sheet was taken
#'   out of an Excel file of several has no table and `missing = TRUE`.
#' @keywords internal
#' @noRd
tr_read_units <- function(
  path,
  to = NULL,
  from = NULL,
  arg = "translation",
  call = rlang::caller_env()
) {
  format <- tr_file_format(path, arg = arg, call = call)
  if (!file.exists(path)) {
    lssdoc_abort(
      "Cannot find a file at {.path {path}}.",
      class = "lssdoc_file_not_found",
      call = call,
      .envir = environment()
    )
  }
  units <- if (format == "xlsx") {
    tr_read_xlsx(path, call = call)
  } else {
    list(tr_read_xliff(path, call = call))
  }
  n_units <- length(units)
  if (n_units > 1L && !(is.null(to) && is.null(from))) {
    lssdoc_abort(
      c(
        "{.arg to} and {.arg from} replace the codes of a file of one language.",
        "x" = "{.path {path}} holds {n_units} languages."
      ),
      class = "lssdoc_bad_language",
      call = call,
      .envir = environment()
    )
  }
  lapply(units, function(out) {
    # the sheet of a language was taken out of the file
    if (is.null(out$table)) {
      out$missing <- TRUE
      return(out)
    }
    tab <- out$table
    for (cc in c("key", "source", "comment")) {
      v <- as.character(tab[[cc]])
      v[is.na(v)] <- ""
      tab[[cc]] <- lss_eol(v)
    }
    tab$key <- lss_trim(tab$key)
    tab$translation <- tr_cell_text(tab$translation)
    tab$confirmed <- !is.na(tab$confirmed) & tab$confirmed
    basis <- lss_trim(as.character(tab$basis %||% rep(NA, nrow(tab))))
    basis[!is.na(basis) & !nzchar(basis)] <- NA_character_
    tab$basis <- basis
    # a line with neither a key nor a translation says nothing
    tab <- tab[nzchar(tab$key) | nzchar(tab$translation), , drop = FALSE]
    row.names(tab) <- NULL
    out$table <- tab
    if (!is.null(from)) {
      out$meta$from <- from
    }
    if (!is.null(to)) {
      out$meta$to <- to
    }
    tr_check_meta(out$meta, path, call = call)
    out
  })
}

#' The text of a translation cell as it is compared and written
#'
#' Plain line breaks, and no text at all for a cell that holds white space
#' only.
#' @keywords internal
#' @noRd
tr_cell_text <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  x <- lss_eol(x)
  x[!nzchar(lss_trim(x))] <- ""
  x
}

#' Refuse metadata that is not that of a readable lssdoc translation file
#' @keywords internal
#' @noRd
tr_check_meta <- function(meta, path, call = rlang::caller_env()) {
  fmt <- meta$format
  if (!is.null(fmt) && !is.na(fmt) && !identical(fmt, TR_FORMAT)) {
    tr_abort_not_translation(path, "The format is {.val {fmt}}.", call = call)
  }
  ver <- meta$format_version
  if (!is.null(ver) && !is.na(ver)) {
    v <- suppressWarnings(as.integer(ver))
    if (is.na(v)) {
      tr_abort_not_translation(
        path,
        "The format version {.val {ver}} is not a number.",
        call = call
      )
    }
    if (v > TR_FORMAT_VERSION) {
      lssdoc_abort(
        c(
          "{.path {path}} was written by a newer version of lssdoc.",
          "x" = "Its format version is {v}; this version of lssdoc reads up to {TR_FORMAT_VERSION}.",
          "i" = "Update lssdoc."
        ),
        class = "lssdoc_translation_version",
        call = call,
        .envir = environment()
      )
    }
  }
  for (f in c("from", "to")) {
    code <- meta[[f]]
    # the caller of the two functions that read a file can give the code
    hint <- "Give the language with the argument {.arg {f}}."
    if (is.null(code) || is.na(code) || !nzchar(code)) {
      tr_abort_not_translation(
        path,
        "The language {.field {f}} is missing.",
        call = call,
        hint = hint
      )
    }
    if (!tr_is_language_code(code)) {
      tr_abort_not_translation(
        path,
        "The language {.field {f}} is {.val {code}}, which is not a language code.",
        call = call,
        hint = hint
      )
    }
  }
  invisible(meta)
}

#' Abort: not an lssdoc translation file
#'
#' `why` and `hint` are interpolated in the environment of the caller, which
#' also holds `path`.
#' @keywords internal
#' @noRd
tr_abort_not_translation <- function(
  path,
  why,
  call = rlang::caller_env(),
  env = parent.frame(),
  hint = NULL
) {
  lssdoc_abort(
    c(
      "{.path {path}} is not an lssdoc translation file.",
      "x" = why,
      "i" = hint
    ),
    class = "lssdoc_bad_translation_file",
    call = call,
    .envir = env
  )
}

# ---- Excel -------------------------------------------------------------------

#' Write the Excel translation file
#'
#' One sheet of translations per language, then the instructions and the
#' sheet "Info". A sheet of translations shows five columns (type, code,
#' source, translation, comment) and hides five: `key`, `hash`, `initial`,
#' the text each translation cell starts with, `form`, which says how the
#' paragraphs and the line breaks of a line shown in plain text are written
#' (`tr_plain_table()`), and `basis`, the hash of the earlier source text of
#' a translation to check. The sheet "Info" names the sheets and the
#' columns the reader looks for, whatever the language of the headers: the
#' rows common to the languages, then for each language its code (`to`), its
#' sheet and the header of its translation column.
#' @param units A list with one element per language, each a list of `table`
#'   and `meta` as `tr_write_file()` takes them.
#' @keywords internal
#' @noRd
tr_write_xlsx <- function(units, chrome, path, call = rlang::caller_env()) {
  tr_need_openxlsx2(call = call)
  for (u in units) {
    tr_xlsx_check_length(u$table, call = call)
  }
  several <- length(units) > 1L
  readme <- chrome$tr_sheet_readme
  color <- function(name) openxlsx2::wb_color(hex = TR_XLSX_COLORS[[name]])
  wb <- openxlsx2::wb_workbook(creator = "lssdoc")
  wb$set_base_font(font_size = 11, font_name = TR_XLSX_FONT)
  # The states of a translation cell are styles of the workbook, which every
  # sheet of translations uses.
  for (state in c("todo", "changed", "review")) {
    wb$add_style(
      openxlsx2::create_dxfs_style(bg_fill = color(state)),
      paste0("lssdoc_", state)
    )
  }
  layouts <- lapply(units, function(u) {
    tr_xlsx_translation_sheet(wb, u$table, u$meta, chrome, several)
  })
  # lines to check, carried over from a previous file
  review <- any(vapply(
    units,
    function(u) any(tr_has_basis(u$table$basis)),
    logical(1)
  ))

  # The instructions, then the legend of the colors
  steps <- unlist(chrome[paste0("tr_readme_", 1:8)], use.names = FALSE)
  if (review) {
    steps <- append(steps, chrome$tr_readme_review, after = 2L)
  }
  legend_lines <- c(
    chrome$tr_legend_todo,
    chrome$tr_legend_changed,
    if (review) chrome$tr_legend_review
  )
  lines <- c(
    chrome$tr_readme_title,
    if (several) chrome$tr_readme_sheets,
    steps,
    NA_character_,
    chrome$tr_legend_title,
    legend_lines
  )
  legend <- length(lines) - length(legend_lines)
  wb$add_worksheet(readme, grid_lines = FALSE)
  wb$add_data(
    sheet = readme,
    x = lines,
    start_col = 2,
    col_names = FALSE,
    na = NULL
  )
  wb$add_cell_style(
    sheet = readme,
    dims = paste0("B1:B", length(lines)),
    wrap_text = TRUE,
    vertical = "top"
  )
  for (r in c(1L, legend)) {
    wb$add_font(
      sheet = readme,
      dims = paste0("B", r),
      name = TR_XLSX_FONT,
      size = 11,
      bold = TRUE
    )
  }
  fills <- c("todo", "changed", if (review) "review")
  for (k in seq_along(fills)) {
    wb$add_fill(
      sheet = readme,
      dims = paste0("A", legend + k),
      color = color(fills[k])
    )
  }
  wb$set_col_widths(sheet = readme, cols = 1:2, widths = c(4, 100))
  wb$page_setup(sheet = readme, fit_to_width = TRUE, fit_to_height = FALSE)

  flat <- function(v) if (is.null(v) || is.na(v)) "" else as.character(v)
  common <- units[[1]]$meta
  common <- common[names(common) != "to"]
  name <- c(names(common), "column_source", "column_comment")
  value <- c(
    vapply(common, flat, character(1)),
    layouts[[1]][["column_source"]],
    layouts[[1]][["column_comment"]]
  )
  for (k in seq_along(units)) {
    name <- c(name, "to", "sheet", "column_translation")
    value <- c(
      value,
      flat(units[[k]]$meta$to),
      layouts[[k]][["sheet"]],
      layouts[[k]][["column_translation"]]
    )
  }
  info <- data.frame(
    name = name,
    value = tr_xlsx_escape(unname(value)),
    stringsAsFactors = FALSE
  )
  wb$add_worksheet("Info")
  wb$add_data(sheet = "Info", x = info, na = "")
  wb$set_col_widths(sheet = "Info", cols = 1:2, widths = c(22, 60))
  wb$set_active_sheet(layouts[[1]][["sheet"]])
  tr_save(path, function(p) wb$save(p, overwrite = TRUE), call = call)
  invisible(path)
}

#' Refuse a text that is too long for an Excel cell
#' @keywords internal
#' @noRd
tr_xlsx_check_length <- function(table, call = rlang::caller_env()) {
  text_cols <- c("source", "translation")
  too_long <- unlist(lapply(text_cols, function(cc) {
    which(
      nchar(table[[cc]], type = "chars", allowNA = TRUE) > TR_XLSX_MAX_CHARS
    )
  }))
  if (length(too_long)) {
    keys <- unique(table$key[too_long])
    lssdoc_abort(
      c(
        "A text is too long for an Excel cell ({TR_XLSX_MAX_CHARS} characters at most).",
        "x" = "Text{?s} too long: {.val {keys}}.",
        "i" = "Write the translation file in the {.file .xlf} format instead."
      ),
      class = "lssdoc_translation_too_long",
      call = call,
      .envir = environment()
    )
  }
  invisible(TRUE)
}

#' The name of a sheet of translations
#'
#' The label of the translation column in a file of one language, followed
#' by the code of the language in a file of several. Excel allows 31
#' characters.
#' @keywords internal
#' @noRd
tr_xlsx_sheet_name <- function(chrome, to, several) {
  if (!several) {
    return(chrome$tr_translation)
  }
  name <- sprintf("%s (%s)", chrome$tr_translation, to)
  if (nchar(name) > 31L) substr(to, 1L, 31L) else name
}

#' Add the sheet of the translations of one language
#' @return The name of the sheet and the headers of its source, translation
#'   and comment columns, for the sheet "Info".
#' @keywords internal
#' @noRd
tr_xlsx_translation_sheet <- function(wb, table, meta, chrome, several) {
  main <- tr_xlsx_sheet_name(chrome, meta$to, several)
  headers <- c(
    chrome$meta_type,
    chrome$form_code,
    sprintf("%s (%s)", chrome$tr_source, meta$from),
    sprintf("%s (%s)", chrome$tr_translation, meta$to),
    chrome$item_comment,
    "key",
    "hash",
    "initial",
    "form",
    "basis"
  )
  # a line break and a paragraph are shown as what they are, where the
  # reader can put the tags back
  shown <- tr_plain_table(table$source, table$translation)
  sheet <- data.frame(
    type = table$label,
    code = table$code,
    source = shown$source,
    translation = shown$translation,
    comment = table$comment,
    key = table$key,
    hash = table$hash,
    initial = shown$translation,
    form = shown$form,
    basis = table$basis %||% rep("", nrow(table)),
    stringsAsFactors = FALSE
  )
  # an empty text is a blank cell, not an empty string
  sheet[] <- lapply(sheet, function(v) {
    v <- tr_xlsx_escape(as.character(v))
    v[!is.na(v) & !nzchar(v)] <- NA_character_
    v
  })
  names(sheet) <- headers
  n <- nrow(sheet)
  last <- n + 1L
  color <- function(name) openxlsx2::wb_color(hex = TR_XLSX_COLORS[[name]])

  wb$add_worksheet(main, grid_lines = FALSE)
  wb$add_data(sheet = main, x = sheet, na = NULL)

  # One style per kind of cell: it is built on the first cell of the kind,
  # then given to the others, so that the time does not grow with the
  # number of questions.
  cells <- function(cols, rows) as.vector(outer(cols, rows, paste0))
  style <- function(
    dims,
    locked,
    font = "text",
    bold = FALSE,
    fill = NULL,
    line = NULL,
    weight = "thin",
    as_text = FALSE
  ) {
    if (!length(dims)) {
      return(invisible())
    }
    first <- dims[1]
    wb$add_cell_style(
      sheet = main,
      dims = first,
      wrap_text = TRUE,
      vertical = "top",
      locked = locked,
      apply_alignment = TRUE,
      apply_protection = TRUE
    )
    wb$add_font(
      sheet = main,
      dims = first,
      name = TR_XLSX_FONT,
      size = 11,
      bold = if (bold) TRUE else "",
      color = color(font)
    )
    if (!is.null(fill)) {
      wb$add_fill(sheet = main, dims = first, color = color(fill))
    }
    if (!is.null(line)) {
      wb$add_border(
        sheet = main,
        dims = first,
        top_border = weight,
        top_color = color(line),
        bottom_border = NULL,
        left_border = NULL,
        right_border = NULL
      )
    }
    if (as_text) {
      # Text format (built-in format 49): without it Excel turns a typed
      # "1-2" into a date.
      wb$add_numfmt(sheet = main, dims = first, numfmt = 49)
    }
    if (length(dims) > 1L) {
      wb$set_cell_style(
        sheet = main,
        dims = dims[-1],
        style = wb$get_cell_style(sheet = main, dims = first)
      )
    }
    invisible()
  }
  style(cells(LETTERS[1:5], 1L), locked = TRUE, bold = TRUE, fill = "header")
  if (n) {
    # A line starts each block (a question with its help and its answers, a
    # group, an e-mail), thicker above a group. A band marks the rows of a
    # group, and the type of a question is in bold.
    starts <- c(TRUE, table$block[-1] != table$block[-n])
    group <- table$type %in% c("group_name", "group_description")
    question <- table$type == "question"
    variant <- paste(starts, group, question)
    for (v in unique(variant)) {
      i <- which(variant == v)
      rows <- i + 1L
      g <- group[i[1]]
      line <- if (starts[i[1]]) "block_line" else "row_line"
      weight <- if (g && starts[i[1]]) "medium" else "thin"
      band <- if (g) "group"
      style(
        cells(c("A", "B"), rows),
        locked = TRUE,
        font = if (g) "text" else "label",
        bold = g || question[i[1]],
        fill = band,
        line = line,
        weight = weight
      )
      style(
        cells("C", rows),
        locked = TRUE,
        bold = g,
        fill = band,
        line = line,
        weight = weight
      )
      style(
        cells(c("D", "E"), rows),
        locked = FALSE,
        line = line,
        weight = weight,
        as_text = TRUE
      )
    }
    # The state of a translation cell: still empty, or not the text it
    # started with, which the hidden column H keeps. A cell that still holds
    # a translation made for an earlier source text (hidden column J) is to
    # check, until the translator changes it or writes OK in its comment.
    wb$add_conditional_formatting(
      sheet = main,
      dims = paste0("D2:D", last),
      rule = "LEN(TRIM($D2))=0",
      style = "lssdoc_todo"
    )
    wb$add_conditional_formatting(
      sheet = main,
      dims = paste0("D2:D", last),
      rule = "AND(LEN(TRIM($D2))>0,NOT(EXACT($D2,$H2)))",
      style = "lssdoc_changed"
    )
    if (any(tr_has_basis(table$basis))) {
      wb$add_conditional_formatting(
        sheet = main,
        dims = paste0("D2:D", last),
        rule = paste0(
          "AND(LEN(TRIM($J2))>0,LEN(TRIM($D2))>0,EXACT($D2,$H2),",
          "UPPER(TRIM($E2))<>\"OK\")"
        ),
        style = "lssdoc_review"
      )
    }
  }
  fit <- function(x, min, max) {
    w <- nchar(x[!is.na(x)], type = "width", allowNA = TRUE)
    w <- suppressWarnings(max(w, na.rm = TRUE))
    if (!is.finite(w)) {
      return(min)
    }
    min(max(w + 3, min), max)
  }
  wb$set_col_widths(
    sheet = main,
    cols = 1:10,
    widths = c(
      fit(c(headers[1], table$label), 12, 28),
      fit(c(headers[2], table$code), 9, 24),
      60,
      60,
      28,
      30,
      18,
      60,
      30,
      18
    ),
    hidden = c(rep(FALSE, 5), rep(TRUE, 5))
  )
  wb$freeze_pane(sheet = main, first_row = TRUE)
  wb$add_filter(sheet = main, rows = 1, cols = 1:5)
  wb$page_setup(
    sheet = main,
    orientation = "landscape",
    fit_to_width = TRUE,
    fit_to_height = FALSE,
    print_title_rows = 1
  )
  wb$protect_worksheet(
    sheet = main,
    protect = TRUE,
    properties = c(
      autoFilter = FALSE,
      formatColumns = FALSE,
      formatRows = FALSE
    )
  )
  c(
    sheet = main,
    column_source = headers[3],
    column_translation = headers[4],
    column_comment = headers[5]
  )
}

#' The escapes of a text in an Excel file
#'
#' Excel writes a character as `_xHHHH_`, its code in hexadecimal, where a
#' cell cannot hold the character itself: `_x000D_` is a carriage return.
#' A text that reads like such an escape has its underscore written as
#' `_x005F_`. openxlsx2 leaves both to its caller. A text is escaped when
#' it is written, so that Excel shows it as it is, and what Excel wrote is
#' read back from left to right, as Excel reads it: the underscore and the
#' white space characters. Another escape stays as it is written.
#' @keywords internal
#' @noRd
tr_xlsx_escape <- function(x) {
  gsub("_(?=x[0-9A-Fa-f]{4}_)", "_x005F_", x, perl = TRUE)
}

#' @rdname tr_xlsx_escape
#' @keywords internal
#' @noRd
tr_xlsx_unescape <- function(x) {
  hit <- !is.na(x) & grepl("_x", x, fixed = TRUE)
  if (!any(hit)) {
    return(x)
  }
  y <- x[hit]
  known <- c("005F" = "_", "000D" = "\r", "000A" = "\n", "0009" = "\t")
  m <- gregexpr("_x[0-9A-Fa-f]{4}_", y, perl = TRUE)
  regmatches(y, m) <- lapply(regmatches(y, m), function(found) {
    out <- unname(known[toupper(substr(found, 3L, 6L))])
    out[is.na(out)] <- found[is.na(out)]
    out
  })
  x[hit] <- y
  x
}

#' Read the Excel translation file
#'
#' The sheet of the translations and its columns are found by the names the
#' sheet "Info" gives. Without them, the sheet is the first one and a column
#' is found by its header in one of the languages of lssdoc. The place of a
#' column does not matter.
#' @keywords internal
#' @noRd
tr_read_xlsx <- function(path, call = rlang::caller_env()) {
  tr_need_openxlsx2(call = call)
  wb <- tryCatch(openxlsx2::wb_load(path), error = function(e) NULL)
  if (is.null(wb)) {
    tr_abort_not_translation(
      path,
      "The file cannot be read as an Excel workbook.",
      call = call
    )
  }
  sheets <- unname(openxlsx2::wb_get_sheet_names(wb))
  if (!"Info" %in% sheets) {
    tr_abort_not_translation(
      path,
      "The sheet {.val Info} is missing.",
      call = call
    )
  }
  read_sheet <- function(s) {
    df <- tryCatch(
      openxlsx2::wb_to_df(
        wb,
        sheet = s,
        col_names = TRUE,
        convert = FALSE,
        detect_dates = FALSE
      ),
      error = function(e) NULL
    )
    if (is.null(df)) {
      return(NULL)
    }
    df <- as.data.frame(df, stringsAsFactors = FALSE)
    df[] <- lapply(df, function(v) tr_xlsx_unescape(as.character(v)))
    df
  }
  info <- read_sheet("Info")
  if (is.null(info) || !all(c("name", "value") %in% names(info))) {
    tr_abort_not_translation(
      path,
      "The sheet {.val Info} has no columns {.val name} and {.val value}.",
      call = call
    )
  }
  # One language: every row of the sheet "Info" is about it. Several: the
  # rows before the first `to` are common to the languages, and each `to`
  # opens the rows of a language.
  as_meta <- function(rows) as.list(stats::setNames(rows$value, rows$name))
  starts <- which(info$name == "to")
  metas <- if (length(starts) < 2L) {
    list(as_meta(info))
  } else {
    common <- info[seq_len(starts[1] - 1L), , drop = FALSE]
    ends <- c(starts[-1] - 1L, nrow(info))
    lapply(seq_along(starts), function(i) {
      as_meta(rbind(common, info[starts[i]:ends[i], , drop = FALSE]))
    })
  }
  if (is.null(metas[[1]]$format)) {
    tr_abort_not_translation(
      path,
      "The sheet {.val Info} gives no format.",
      call = call
    )
  }
  several <- length(metas) > 1L
  named <- unlist(lapply(metas, function(m) m$sheet))
  # a sheet that was renamed: the one that has the translation column of the
  # language
  with_header <- function(header) {
    if (is.null(header)) {
      return(NULL)
    }
    for (s in setdiff(sheets, c("Info", named))) {
      df <- read_sheet(s)
      if (!is.null(df) && header %in% lss_trim(names(df))) {
        return(s)
      }
    }
    NULL
  }
  read_unit <- function(meta) {
    given <- function(name) {
      v <- meta[[name]]
      if (is.null(v) || is.na(v) || !nzchar(lss_trim(v))) NULL else lss_trim(v)
    }
    main <- given("sheet")
    if (is.null(main) || !main %in% sheets) {
      main <- if (several) {
        with_header(given("column_translation"))
      } else {
        setdiff(sheets, "Info")[1]
      }
    }
    if (is.null(main) || is.na(main)) {
      # a language whose sheet was taken out of a file of several: the
      # check says so
      if (several) {
        return(list(table = NULL, meta = meta))
      }
      tr_abort_not_translation(
        path,
        "The sheet of the translations is missing.",
        call = call
      )
    }
    tab <- read_sheet(main)
    if (is.null(tab)) {
      tab <- data.frame()
    }
    headers <- lss_trim(names(tab))
    # a header without its language: "Translation (de)" is "translation"
    bare <- function(x) {
      tolower(lss_trim(sub("[[:space:]]*\\([^()]*\\)[[:space:]]*$", "", x)))
    }
    labels <- function(key) {
      vapply(
        c("en", "fr", "de", "es", "it"),
        function(l) lss_chrome_strings(l)[[key]],
        character(1)
      )
    }
    col <- function(name, key = NULL, required = FALSE) {
      j <- integer(0)
      header <- given(paste0("column_", name))
      if (!is.null(header)) {
        j <- which(headers == header)
      }
      if (!length(j)) {
        known <- c(name, if (!is.null(key)) labels(key))
        j <- which(bare(headers) %in% bare(known))
      }
      if (!length(j)) {
        if (required) {
          tr_abort_not_translation(
            path,
            "The sheet {.val {main}} has no column {.val {name}}.",
            call = call
          )
        }
        return(NULL)
      }
      if (length(j) > 1L) {
        # a copy of a column: the reader cannot tell which one was filled in
        n_same <- length(j)
        same <- headers[j[1]]
        tr_abort_not_translation(
          path,
          "The sheet {.val {main}} has {n_same} columns {.val {same}}: keep one.",
          call = call
        )
      }
      tab[[j]]
    }
    blank <- rep(NA_character_, nrow(tab))
    key <- col("key", required = TRUE)
    initial <- col("initial")
    source <- col("source", "tr_source") %||% blank
    translation <- col("translation", "tr_translation", required = TRUE)
    # the lines shown in plain text: their tags are put back, in the three
    # cells that hold a text
    form <- col("form") %||% blank
    for (i in which(!is.na(form) & nzchar(form))) {
      f <- tr_form_decode(lss_eol(form[i]))
      if (is.null(f)) {
        next
      }
      source[i] <- tr_plain_read(tr_cell_text(source[i]), f)
      translation[i] <- tr_plain_read(tr_cell_text(translation[i]), f)
      if (!is.null(initial)) {
        initial[i] <- tr_plain_read(tr_cell_text(initial[i]), f)
      }
    }
    comment <- col("comment", "item_comment") %||% blank
    # a translation to check that the translator confirmed by writing OK in
    # its comment: the line is revised, and the comment has served
    basis <- col("basis") %||% blank
    ok <- tr_has_basis(basis) &
      toupper(lss_trim(ifelse(is.na(comment), "", comment))) == "OK"
    basis[ok] <- NA_character_
    comment[ok] <- NA_character_
    table <- data.frame(
      key = key,
      source = source,
      translation = translation,
      comment = comment,
      hash = col("hash") %||% blank,
      initial = if (is.null(initial)) blank else tr_hash(tr_cell_text(initial)),
      # a text in a cell was put there by the translator, or by lssdoc
      confirmed = rep(TRUE, nrow(tab)),
      basis = basis,
      stringsAsFactors = FALSE
    )
    list(table = table, meta = meta)
  }
  units <- lapply(metas, read_unit)
  if (all(vapply(units, function(u) is.null(u$table), logical(1)))) {
    tr_abort_not_translation(
      path,
      "The sheets of the translations are missing.",
      call = call
    )
  }
  units
}

# ---- XLIFF 1.2 ---------------------------------------------------------------

#' Write the XLIFF 1.2 translation file
#' @keywords internal
#' @noRd
tr_write_xliff <- function(
  table,
  meta,
  path,
  original,
  call = rlang::caller_env()
) {
  root <- xml2::xml_new_root(
    "xliff",
    version = "1.2",
    xmlns = TR_XLIFF_NS,
    "xmlns:lssdoc" = TR_LSSDOC_NS
  )
  attrs <- list(
    original = original,
    "source-language" = meta$from,
    "target-language" = meta$to,
    datatype = "html",
    date = meta$date,
    "tool-id" = "lssdoc",
    "lssdoc:format" = TR_FORMAT,
    "lssdoc:format-version" = as.character(meta$format_version),
    # the codes as LimeSurvey writes them: a translation tool may rewrite
    # those of the two standard attributes ("it" as "it-IT")
    "lssdoc:from" = meta$from,
    "lssdoc:to" = meta$to
  )
  if (!is.null(meta$sid) && !is.na(meta$sid)) {
    attrs[["lssdoc:sid"]] <- meta$sid
  }
  if (!is.null(meta$title) && !is.na(meta$title)) {
    attrs[["lssdoc:title"]] <- meta$title
  }
  file <- do.call(xml2::xml_add_child, c(list(root, "file"), attrs))
  header <- xml2::xml_add_child(file, "header")
  xml2::xml_add_child(
    header,
    "tool",
    "tool-id" = "lssdoc",
    "tool-name" = "lssdoc",
    "tool-version" = meta$lssdoc_version
  )
  body <- xml2::xml_add_child(file, "body")
  initial <- tr_hash(table$translation)
  basis <- table$basis %||% rep("", nrow(table))
  review <- tr_has_basis(basis)
  comment <- table$comment %||% rep("", nrow(table))
  text_node <- tr_text_node_maker()
  for (i in seq_len(nrow(table))) {
    # The key is the id of the unit and its name: a tool that keeps only one
    # of the two attributes still gives the key back. `lssdoc:initial` is
    # the hash of the target as written, to tell a target the translator
    # changed from one left as it was. `lssdoc:basis` is the hash of the
    # earlier source text of a translation to check.
    attrs <- list(
      id = table$key[i],
      resname = table$key[i],
      "xml:space" = "preserve",
      "lssdoc:initial" = initial[i]
    )
    if (review[i]) {
      attrs[["lssdoc:basis"]] <- basis[i]
    }
    tu <- do.call(xml2::xml_add_child, c(list(body, "trans-unit"), attrs))
    # the tags of a text are inline codes, which a translation tool shows
    # as protected tags
    src <- xml2::xml_add_child(tu, "source")
    tr_inline_write(src, table$source[i], text_node)
    shown <- table$translation[i]
    if (nzchar(shown)) {
      # a translation made for an earlier source text is to review
      state <- if (review[i]) "needs-review-translation" else "translated"
      tgt <- xml2::xml_add_child(tu, "target", state = state)
      tr_inline_write(tgt, shown, text_node)
    } else {
      xml2::xml_add_child(tu, "target", state = "needs-translation")
    }
    # what the text is: "Answer option [Q01 / 2]"
    note <- xml2::xml_add_child(tu, "note", from = "lssdoc")
    xml2::xml_text(note) <- paste0(
      table$label[i],
      if (nzchar(table$code[i])) paste0(" [", table$code[i], "]")
    )
    # the comment of the translator, carried over from a previous file
    if (!is.na(comment[i]) && nzchar(comment[i])) {
      remark <- xml2::xml_add_child(tu, "note")
      xml2::xml_text(remark) <- comment[i]
    }
  }
  tr_save(
    path,
    function(p) xml2::write_xml(root, p, options = "format"),
    call = call
  )
  invisible(path)
}

#' Read the XLIFF 1.2 translation file
#' @keywords internal
#' @noRd
tr_read_xliff <- function(path, call = rlang::caller_env()) {
  doc <- tryCatch(xml2::read_xml(path, options = "NONET"), error = function(e) {
    NULL
  })
  if (is.null(doc)) {
    tr_abort_not_translation(path, "The file is not valid XML.", call = call)
  }
  root <- xml2::xml_root(doc)
  if (!identical(xml2::xml_name(root), "xliff")) {
    tr_abort_not_translation(
      path,
      "The root element is not {.field xliff}.",
      call = call
    )
  }
  ver <- xml2::xml_attr(root, "version")
  if (!is.na(ver) && !startsWith(ver, "1.")) {
    tr_abort_not_translation(
      path,
      "XLIFF version {.val {ver}} is not supported; lssdoc reads XLIFF 1.2.",
      call = call
    )
  }
  file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
  if (inherits(file, "xml_missing")) {
    tr_abort_not_translation(
      path,
      "The element {.field file} is missing.",
      call = call
    )
  }
  lattr <- function(name) {
    xml2::xml_attr(file, paste0("lssdoc:", name), ns = c(lssdoc = TR_LSSDOC_NS))
  }
  tool <- xml2::xml_find_first(file, ".//*[local-name()='tool']")
  # the code lssdoc wrote, else the one of the standard attribute
  language <- function(name, standard) {
    code <- lattr(name)
    if (is.na(code) || !nzchar(lss_trim(code))) {
      code <- xml2::xml_attr(file, standard)
    }
    lss_trim(code)
  }
  meta <- list(
    format = lattr("format"),
    format_version = lattr("format-version"),
    sid = lattr("sid"),
    title = lattr("title"),
    from = language("from", "source-language"),
    to = language("to", "target-language"),
    date = xml2::xml_attr(file, "date"),
    lssdoc_version = if (inherits(tool, "xml_missing")) {
      NA_character_
    } else {
      xml2::xml_attr(tool, "tool-version")
    }
  )
  units <- xml2::xml_find_all(file, ".//*[local-name()='trans-unit']")
  text_of <- function(u, name) {
    n <- xml2::xml_find_first(u, paste0("./*[local-name()='", name, "']"))
    if (inherits(n, "xml_missing")) "" else xml2::xml_text(n)
  }
  comment_of <- function(u) {
    notes <- xml2::xml_find_all(u, "./*[local-name()='note']")
    from <- xml2::xml_attr(notes, "from")
    mine <- !is.na(from) & from == "lssdoc"
    paste(xml2::xml_text(notes[!mine]), collapse = "\n")
  }
  # does the file give the target as a translation? By its state, or by
  # the approval of its unit
  state <- vapply(
    units,
    function(u) {
      n <- xml2::xml_find_first(u, "./*[local-name()='target']")
      if (inherits(n, "xml_missing")) {
        NA_character_
      } else {
        xml2::xml_attr(n, "state")
      }
    },
    character(1)
  )
  approved <- as.character(xml2::xml_attr(units, "approved"))
  # a translation to check stays so until its state says it is done
  basis <- as.character(xml2::xml_attr(
    units,
    "lssdoc:basis",
    ns = c(lssdoc = TR_LSSDOC_NS)
  ))
  revised <- state %in%
    c("translated", "final", "signed-off") |
    approved %in% "yes"
  basis[revised] <- NA_character_
  table <- data.frame(
    key = vapply(
      units,
      function(u) {
        k <- xml2::xml_attr(u, "resname")
        if (is.na(k) || !nzchar(lss_trim(k))) {
          k <- xml2::xml_attr(u, "id")
        }
        if (is.na(k)) "" else k
      },
      character(1)
    ),
    source = vapply(units, text_of, character(1), name = "source"),
    translation = vapply(units, text_of, character(1), name = "target"),
    comment = vapply(units, comment_of, character(1)),
    hash = rep(NA_character_, length(units)),
    initial = as.character(xml2::xml_attr(
      units,
      "lssdoc:initial",
      ns = c(lssdoc = TR_LSSDOC_NS)
    )),
    confirmed = state %in% TR_XLIFF_DONE | approved %in% "yes",
    basis = basis,
    stringsAsFactors = FALSE
  )
  list(table = table, meta = meta)
}

#' Does a line hold a translation to check?
#'
#' The hash of an earlier source text is there: the translation was carried
#' over from a previous file and made for that text.
#' @keywords internal
#' @noRd
tr_has_basis <- function(basis) {
  if (is.null(basis)) {
    return(logical(0))
  }
  !is.na(basis) & nzchar(lss_trim(basis))
}
