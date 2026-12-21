# The translation file on disk: write and read the two formats (Excel and
# XLIFF 1.2) to and from one model, a table and its metadata.
#
# Table written: kind, context, source, current, translation, comment, key,
# hash. Table read: key, source, translation, comment, hash (`NA` when the
# format does not carry it). Metadata: format, format_version, sid, title,
# from, to, date, lssdoc_version.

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

#' Instructions to the translator, one per line of the sheet "Read me"
#' @keywords internal
#' @noRd
TR_README <- c(
  "How to fill in this file",
  "Write each translation in the column \"translation\", next to its source text.",
  "The column \"current\" shows the translation the survey already has. It is empty where a text has none yet.",
  "A translation left empty changes nothing: the survey keeps the text of the column \"current\", or the source text when that column is empty.",
  "Keep the expressions in braces, such as {TOKEN:FIRSTNAME}, and the HTML tags, such as <strong>, exactly as they are in the source text.",
  "Use the column \"comment\" for remarks and questions.",
  "The other columns are locked. Do not add, delete or reorder lines.",
  "Save the file in the .xlsx format."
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

#' Abort when openxlsx2 is missing
#' @keywords internal
#' @noRd
tr_need_openxlsx2 <- function(call = rlang::caller_env()) {
  if (!requireNamespace("openxlsx2", quietly = TRUE)) {
    lssdoc_abort(
      # nocov start
      c(
        "A {.file .xlsx} translation file requires the {.pkg openxlsx2} package.",
        "i" = "Install it with {.run install.packages(\"openxlsx2\")}, or use the {.file .xlf} format."
      ),
      class = "lssdoc_missing_suggest",
      call = call,
      .envir = environment()
    ) # nocov end
  }
}

#' Normalize line endings to `\n`
#' @keywords internal
#' @noRd
tr_eol <- function(x) gsub("\r\n?", "\n", x)

#' Hash of a source text: SHA-256 of its UTF-8 bytes, 16 characters
#' @keywords internal
#' @noRd
tr_hash <- function(x) {
  substr(cli::hash_sha256(enc2utf8(tr_eol(x))), 1L, 16L)
}

#' Write the translation file
#'
#' @param table Data frame with the columns `kind`, `context`, `source`,
#'   `current`, `translation`, `comment`, `key`, `hash`.
#' @param meta Named list of metadata.
#' @param path Output path.
#' @param format `"xlsx"` or `"xliff"`.
#' @param original File name of the `.lss`, for XLIFF.
#' @keywords internal
#' @noRd
tr_write_file <- function(
  table,
  meta,
  path,
  format,
  original,
  call = rlang::caller_env()
) {
  if (format == "xlsx") {
    tr_write_xlsx(table, meta, path, call = call)
  } else {
    tr_write_xliff(table, meta, path, original)
  }
  invisible(path)
}

#' Read a translation file into the common model
#'
#' @return A list: `table` (key, source, translation, comment, hash) and
#'   `meta`.
#' @keywords internal
#' @noRd
tr_read_file <- function(path, call = rlang::caller_env()) {
  format <- tr_file_format(path, arg = "translation", call = call)
  if (!file.exists(path)) {
    lssdoc_abort(
      "Cannot find a file at {.path {path}}.",
      class = "lssdoc_file_not_found",
      call = call,
      .envir = environment()
    )
  }
  out <- if (format == "xlsx") {
    tr_read_xlsx(path, call = call)
  } else {
    tr_read_xliff(path, call = call)
  }
  tab <- out$table
  for (cc in c("key", "source", "translation", "comment")) {
    v <- as.character(tab[[cc]])
    v[is.na(v)] <- ""
    tab[[cc]] <- tr_eol(v)
  }
  tab$key <- trimws(tab$key)
  tab$translation[!nzchar(trimws(tab$translation))] <- ""
  out$table <- tab
  tr_check_meta(out$meta, path, call = call)
  out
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
    if (is.null(code) || is.na(code) || !nzchar(code)) {
      tr_abort_not_translation(
        path,
        "The language {.field {f}} is missing.",
        call = call
      )
    }
    if (!tr_is_language_code(code)) {
      tr_abort_not_translation(
        path,
        "The language {.field {f}} is {.val {code}}, which is not a language code.",
        call = call
      )
    }
  }
  invisible(meta)
}

#' Abort: not an lssdoc translation file
#'
#' `why` is interpolated in the environment of the caller, which also holds
#' `path`.
#' @keywords internal
#' @noRd
tr_abort_not_translation <- function(
  path,
  why,
  call = rlang::caller_env(),
  env = parent.frame()
) {
  lssdoc_abort(
    c("{.path {path}} is not an lssdoc translation file.", "x" = why),
    class = "lssdoc_bad_translation_file",
    call = call,
    .envir = env
  )
}

# ---- Excel -------------------------------------------------------------------

#' Write the Excel translation file
#' @keywords internal
#' @noRd
tr_write_xlsx <- function(table, meta, path, call = rlang::caller_env()) {
  tr_need_openxlsx2(call = call)
  text_cols <- c("source", "current")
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
  from <- meta$from
  to <- meta$to
  sheet <- data.frame(
    kind = table$kind,
    context = table$context,
    source = table$source,
    current = table$current,
    translation = table$translation,
    comment = table$comment,
    key = table$key,
    hash = table$hash,
    stringsAsFactors = FALSE
  )
  # an empty text is a blank cell, not an empty string
  sheet[] <- lapply(sheet, function(v) {
    v <- as.character(v)
    v[!is.na(v) & !nzchar(v)] <- NA_character_
    v
  })
  names(sheet) <- c(
    "kind",
    "context",
    paste0("source (", from, ")"),
    paste0("current (", to, ")"),
    paste0("translation (", to, ")"),
    "comment",
    "key",
    "hash"
  )
  n <- nrow(sheet)
  last <- n + 1L

  wb <- openxlsx2::wb_workbook(creator = "lssdoc")
  wb$add_worksheet("Translation")
  wb$add_data(sheet = "Translation", x = sheet, na.strings = NULL)
  style <- function(dims, locked) {
    wb$add_cell_style(
      sheet = "Translation",
      dims = dims,
      wrap_text = TRUE,
      vertical = "top",
      locked = locked,
      apply_alignment = TRUE,
      apply_protection = TRUE
    )
  }
  style(paste0("A1:H", last), locked = TRUE)
  wb$add_font(sheet = "Translation", dims = "A1:H1", bold = TRUE)
  if (n) {
    style(paste0("E2:F", last), locked = FALSE)
    # Text format (built-in format 49): without it Excel turns a typed
    # "1-2" into a date.
    wb$add_numfmt(
      sheet = "Translation",
      dims = paste0("E2:F", last),
      numfmt = 49
    )
  }
  wb$set_col_widths(
    sheet = "Translation",
    cols = 1:8,
    widths = c(14, 24, 60, 50, 60, 30, 30, 18),
    hidden = c(rep(FALSE, 7), TRUE)
  )
  wb$freeze_pane(sheet = "Translation", first_row = TRUE)
  wb$add_filter(sheet = "Translation", rows = 1, cols = 1:8)
  wb$protect_worksheet(
    sheet = "Translation",
    protect = TRUE,
    properties = c(
      autoFilter = FALSE,
      formatColumns = FALSE,
      formatRows = FALSE
    )
  )

  wb$add_worksheet("Read me")
  wb$add_data(sheet = "Read me", x = TR_README, col_names = FALSE)
  wb$add_cell_style(
    sheet = "Read me",
    dims = paste0("A1:A", length(TR_README)),
    wrap_text = TRUE,
    vertical = "top"
  )
  wb$add_font(sheet = "Read me", dims = "A1", bold = TRUE)
  wb$set_col_widths(sheet = "Read me", cols = 1, widths = 100)

  info <- data.frame(
    name = names(meta),
    value = vapply(
      meta,
      function(v) {
        if (is.null(v) || is.na(v)) "" else as.character(v)
      },
      character(1)
    ),
    stringsAsFactors = FALSE
  )
  wb$add_worksheet("Info")
  wb$add_data(sheet = "Info", x = info, na.strings = "")
  wb$set_col_widths(sheet = "Info", cols = 1:2, widths = c(18, 60))
  wb$set_active_sheet("Translation")
  wb$save(path, overwrite = TRUE)
  invisible(path)
}

#' Read the Excel translation file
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
  sheets <- openxlsx2::wb_get_sheet_names(wb)
  for (s in c("Translation", "Info")) {
    if (!s %in% sheets) {
      tr_abort_not_translation(
        path,
        "The sheet {.val {s}} is missing.",
        call = call
      )
    }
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
    df[] <- lapply(df, as.character)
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
  meta <- as.list(stats::setNames(info$value, info$name))
  if (is.null(meta$format)) {
    tr_abort_not_translation(
      path,
      "The sheet {.val Info} gives no format.",
      call = call
    )
  }

  tab <- read_sheet("Translation")
  if (is.null(tab)) {
    tab <- data.frame()
  }
  base <- sub("[[:space:]]*\\(.*\\)[[:space:]]*$", "", trimws(names(tab)))
  col <- function(name, required = FALSE) {
    j <- which(base == name)
    if (!length(j)) {
      if (required) {
        tr_abort_not_translation(
          path,
          "The sheet {.val Translation} has no column {.val {name}}.",
          call = call
        )
      }
      return(rep(NA_character_, nrow(tab)))
    }
    tab[[j[1]]]
  }
  table <- data.frame(
    key = col("key", TRUE),
    source = col("source"),
    translation = col("translation", TRUE),
    comment = col("comment"),
    hash = col("hash"),
    stringsAsFactors = FALSE
  )
  empty <- (is.na(table$key) | !nzchar(trimws(table$key))) &
    (is.na(table$translation) | !nzchar(trimws(table$translation)))
  table <- table[!empty, , drop = FALSE]
  row.names(table) <- NULL
  list(table = table, meta = meta)
}

# ---- XLIFF 1.2 ---------------------------------------------------------------

#' Write the XLIFF 1.2 translation file
#' @keywords internal
#' @noRd
tr_write_xliff <- function(table, meta, path, original) {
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
    "lssdoc:format-version" = as.character(meta$format_version)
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
  for (i in seq_len(nrow(table))) {
    # The key is the id of the unit and its name: a tool that keeps only one
    # of the two attributes still gives the key back.
    tu <- xml2::xml_add_child(
      body,
      "trans-unit",
      id = table$key[i],
      resname = table$key[i],
      "xml:space" = "preserve"
    )
    src <- xml2::xml_add_child(tu, "source")
    xml2::xml_text(src) <- table$source[i]
    cur <- table$current[i]
    if (!is.na(cur) && nzchar(trimws(cur))) {
      tgt <- xml2::xml_add_child(tu, "target", state = "translated")
      xml2::xml_text(tgt) <- cur
    } else {
      xml2::xml_add_child(tu, "target", state = "needs-translation")
    }
    note <- xml2::xml_add_child(tu, "note", from = "lssdoc")
    xml2::xml_text(note) <- paste0(table$kind[i], ": ", table$context[i])
  }
  xml2::write_xml(root, path, options = "format")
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
  meta <- list(
    format = lattr("format"),
    format_version = lattr("format-version"),
    sid = lattr("sid"),
    title = lattr("title"),
    from = xml2::xml_attr(file, "source-language"),
    to = xml2::xml_attr(file, "target-language"),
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
  table <- data.frame(
    key = vapply(
      units,
      function(u) {
        k <- xml2::xml_attr(u, "resname")
        if (is.na(k) || !nzchar(trimws(k))) {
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
    stringsAsFactors = FALSE
  )
  list(table = table, meta = meta)
}
