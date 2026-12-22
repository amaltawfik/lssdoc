# Fixtures of the translation file tests.

tr_demo_path <- function() {
  system.file("extdata", "demo_survey.lss", package = "lssdoc")
}

tr_bytes <- function(path) readBin(path, "raw", file.size(path))

# The Excel tests need the openxlsx2 the package asks for.
tr_skip_without_openxlsx2 <- function() {
  testthat::skip_if_not_installed("openxlsx2", TR_OPENXLSX2_MIN)
}

# The demo survey with what it lacks: two assessment rules in its four
# languages, and a translatable attribute (rank_title of the ranking
# question) filled in each language. Written once per session.
tr_rich_path <- function() {
  hit <- lss_fixture_cache[["tr_rich"]]
  if (!is.null(hit) && file.exists(hit)) {
    return(hit)
  }
  doc <- xml2::read_xml(tr_demo_path(), options = "NONET")
  rows <- xml2::xml_find_all(doc, "/document/question_attributes/rows/row")
  for (row in rows) {
    at <- xml2::xml_text(xml2::xml_child(row, "attribute"))
    lang <- xml2::xml_text(xml2::xml_child(row, "language"))
    if (identical(at, "rank_title") && nzchar(lang)) {
      v <- xml2::xml_child(row, "value")
      xml2::xml_remove(xml2::xml_contents(v))
      xml2::xml_add_child(v, xml2::xml_cdata(paste0("Ranking (", lang, ")")))
    }
  }
  langs <- c("en", "de", "es", "fr")
  rows_xml <- character(0)
  for (id in c("4", "9")) {
    for (l in langs) {
      rows_xml <- c(
        rows_xml,
        paste0(
          "<row><id>",
          id,
          "</id><sid>354814</sid><scope>T</scope>",
          "<gid>0</gid><name>Rule ",
          id,
          " ",
          l,
          "</name>",
          "<minimum>0</minimum><maximum>10</maximum>",
          "<message><![CDATA[<p>Score {TOTAL} (",
          l,
          ")</p>]]></message>",
          "<language>",
          l,
          "</language></row>"
        )
      )
    }
  }
  section <- xml2::read_xml(paste0(
    "<assessments><fields>",
    paste0(
      "<fieldname>",
      c(
        "id",
        "sid",
        "scope",
        "gid",
        "name",
        "minimum",
        "maximum",
        "message",
        "language"
      ),
      "</fieldname>",
      collapse = ""
    ),
    "</fields><rows>",
    paste(rows_xml, collapse = ""),
    "</rows></assessments>"
  ))
  anchor <- xml2::xml_find_first(doc, "/document/answer_l10ns")
  xml2::xml_add_sibling(anchor, section, .where = "after")
  path <- tempfile("tr_rich_", fileext = ".lss")
  xml2::write_xml(doc, path, options = character())
  lss_fixture_cache[["tr_rich"]] <- path
  path
}

# Fill the translations of an XLIFF file: `fun(source, key)` gives the
# translation, `NA` leaves the target as it is. `state` is the state the
# filled targets receive: `NULL` for none, as a tool that knows no state
# leaves them, `NA` to keep the one they have.
tr_fill_xliff <- function(path, fun, out = path, state = "translated") {
  doc <- xml2::read_xml(path, options = "NONET")
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  for (u in units) {
    key <- xml2::xml_attr(u, "resname")
    src <- xml2::xml_text(xml2::xml_find_first(u, "./*[local-name()='source']"))
    value <- fun(src, key)
    if (is.na(value)) {
      next
    }
    tgt <- xml2::xml_find_first(u, "./*[local-name()='target']")
    # the text replaces what the target holds, its inline codes included
    xml2::xml_remove(xml2::xml_contents(tgt))
    xml2::xml_text(tgt) <- value
    if (is.null(state) || !is.na(state)) {
      xml2::xml_set_attr(tgt, "state", state)
    }
  }
  xml2::write_xml(doc, out)
  invisible(out)
}

# Fill the translation column of an Excel file the same way. The sheet of
# the translations is the first one, or the one of the language `sheet` in
# a file of several, and its columns are type, code, source, translation,
# comment. `fun` is given the source text as the survey stores it, with its
# paragraph and line break tags: a cell written with these tags is read as
# it is.
tr_fill_xlsx <- function(path, fun, out = path, sheet = 1L) {
  df <- tr_xlsx_sheet(path, sheet)
  src <- tr_read_units(path)[[sheet]]$table$source
  stopifnot(length(src) == nrow(df))
  was <- df[[4]]
  was[is.na(was)] <- ""
  values <- mapply(fun, src, df$key, USE.NAMES = FALSE)
  values[is.na(values)] <- was[is.na(values)]
  wb <- openxlsx2::wb_load(path)
  wb$add_data(
    sheet = sheet,
    x = values,
    start_col = 4,
    start_row = 2,
    col_names = FALSE
  )
  wb$save(out, overwrite = TRUE)
  invisible(out)
}

# What the translator types in the translation cells and in the comment
# cells of an Excel file: `filled` holds the two columns.
tr_type_in_xlsx <- function(path, filled) {
  wb <- openxlsx2::wb_load(path)
  for (col in 4:5) {
    wb$add_data(
      sheet = 1,
      x = filled[[col - 3L]],
      start_col = col,
      start_row = 2,
      col_names = FALSE
    )
  }
  wb$save(path, overwrite = TRUE)
}

# The metadata of a translation file written from a table.
tr_meta_fixture <- function() {
  list(
    format = TR_FORMAT,
    format_version = TR_FORMAT_VERSION,
    sid = "123456",
    title = "Titre",
    from = "fr",
    to = "de",
    date = "2026-12-21T10:00:00Z",
    lssdoc_version = "0.5.0"
  )
}

# Apply a translation file without its messages.
tr_apply_quiet <- function(...) suppressMessages(apply_translation_file(...))

# The sheet of the translations of an Excel file, every cell as text.
tr_xlsx_sheet <- function(path, sheet = 1L) {
  openxlsx2::wb_to_df(
    path,
    sheet = sheet,
    convert = FALSE,
    detect_dates = FALSE
  )
}

# Remove the record of the text each target started with, as a translation
# tool that drops the attributes it does not know.
tr_drop_initial <- function(path, out = path) {
  doc <- xml2::read_xml(path, options = "NONET")
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  xml2::xml_set_attr(
    units,
    "lssdoc:initial",
    NULL,
    ns = c(lssdoc = TR_LSSDOC_NS)
  )
  xml2::write_xml(doc, out)
  invisible(out)
}

# A copy of a survey file with one field changed: `xpath` finds the row,
# `field` names the field.
tr_edited_copy <- function(path, xpath, field, value) {
  doc <- tr_read_doc(path)
  row <- xml2::xml_find_first(doc, xpath, ns = character())
  stopifnot(!inherits(row, "xml_missing"))
  tr_set_field(row, field, value)
  out <- tempfile(fileext = ".lss")
  tr_write_doc(doc, out)
  out
}

# A copy of a survey file without one of its languages.
tr_without_language <- function(path, lang) {
  doc <- tr_read_doc(path)
  drop <- function(xpath) {
    xml2::xml_remove(xml2::xml_find_all(doc, xpath, ns = character()))
  }
  drop(sprintf("/document/languages/language[.='%s']", lang))
  for (f in c("language", "surveyls_language", "quotals_language")) {
    drop(sprintf("/document/*/rows/row[%s='%s']", f, lang))
  }
  info <- tr_doc_info(doc)
  surveys <- tr_section(doc, "surveys")
  tr_set_field(
    surveys$rows[[1]],
    "additional_languages",
    paste(setdiff(info$additional, lang), collapse = " ")
  )
  out <- tempfile(fileext = ".lss")
  tr_write_doc(doc, out)
  out
}

# The translation of the end-to-end tests: the source prefixed, so that
# expressions and tags are kept.
tr_prefix <- function(source, key) paste0("[it] ", source)

# The demo survey with carriage returns: "crlf" ends every line in \r\n,
# "mixed" holds \r\n inside some texts only (the usual state of a survey
# edited in LimeSurvey), "bom" starts with a UTF-8 byte order mark.
tr_cr_path <- function(kind) {
  name <- paste0("tr_cr_", kind)
  hit <- lss_fixture_cache[[name]]
  if (!is.null(hit) && file.exists(hit)) {
    return(hit)
  }
  raw <- tr_bytes(tr_demo_path())
  txt <- rawToChar(raw)
  sub_bytes <- function(old, new, x) {
    gsub(old, new, x, fixed = TRUE, useBytes = TRUE)
  }
  out <- switch(
    kind,
    crlf = charToRaw(sub_bytes("\n", "\r\n", txt)),
    mixed = charToRaw(sub_bytes(
      "]]></surveyls_email_invite>",
      "\r\nBye\r\n]]></surveyls_email_invite>",
      sub_bytes("]]></question>", "\r\n]]></question>", txt)
    )),
    bom = c(as.raw(c(0xef, 0xbb, 0xbf)), raw)
  )
  path <- tempfile(fileext = ".lss")
  writeBin(out, path)
  lss_fixture_cache[[name]] <- path
  path
}

# The lines of a file, split on \n only, so that a \r stays on its line.
tr_byte_lines <- function(path) {
  strsplit(rawToChar(tr_bytes(path)), "\n", fixed = TRUE, useBytes = TRUE)[[1]]
}

# Are the lines of `a` all in `b`, in the same order?
tr_lines_kept <- function(a, b) {
  j <- 1L
  nb <- length(b)
  for (line in a) {
    while (j <= nb && !identical(b[j], line)) {
      j <- j + 1L
    }
    if (j > nb) {
      return(FALSE)
    }
    j <- j + 1L
  }
  TRUE
}

# A survey of two questions that share the code Q1, in one language.
tr_tiny_doc <- function(help1, help2) {
  sec <- function(name, rows) {
    fields <- names(rows[[1]])
    one <- function(r) {
      paste0(
        "<row>",
        paste0("<", fields, ">", unlist(r), "</", fields, ">", collapse = ""),
        "</row>"
      )
    }
    paste0(
      "<",
      name,
      "><fields>",
      paste0("<fieldname>", fields, "</fieldname>", collapse = ""),
      "</fields><rows>",
      paste0(vapply(rows, one, character(1)), collapse = ""),
      "</rows></",
      name,
      ">"
    )
  }
  question <- function(qid, order) {
    list(
      qid = qid,
      parent_qid = "0",
      gid = "1",
      title = "Q1",
      question_order = order,
      scale_id = "0"
    )
  }
  l10n <- function(qid, text, help) {
    list(id = qid, qid = qid, question = text, help = help, language = "en")
  }
  xml2::read_xml(paste0(
    "<document><languages><language>en</language></languages>",
    sec("groups", list(list(gid = "1", sid = "9", group_order = "0"))),
    sec("questions", list(question("1", "0"), question("2", "1"))),
    sec("question_l10ns", list(l10n("1", "A", help1), l10n("2", "B", help2))),
    sec(
      "surveys",
      list(list(sid = "9", language = "en", additional_languages = ""))
    ),
    "</document>"
  ))
}
