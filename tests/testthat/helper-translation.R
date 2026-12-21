# Fixtures of the translation file tests.

tr_demo_path <- function() {
  system.file("extdata", "demo_survey.lss", package = "lssdoc")
}

tr_bytes <- function(path) readBin(path, "raw", file.size(path))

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
# translation, `NA` leaves the target as it is.
tr_fill_xliff <- function(path, fun, out = path) {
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
    xml2::xml_text(tgt) <- value
    xml2::xml_set_attr(tgt, "state", "translated")
  }
  xml2::write_xml(doc, out)
  invisible(out)
}

# Fill the column "translation" of an Excel file the same way.
tr_fill_xlsx <- function(path, fun, out = path) {
  df <- openxlsx2::wb_to_df(
    path,
    sheet = "Translation",
    convert = FALSE,
    detect_dates = FALSE
  )
  src <- df[[3]]
  src[is.na(src)] <- ""
  values <- mapply(fun, src, df$key, USE.NAMES = FALSE)
  values[is.na(values)] <- ""
  wb <- openxlsx2::wb_load(path)
  wb$add_data(
    sheet = "Translation",
    x = values,
    start_col = 5,
    start_row = 2,
    col_names = FALSE
  )
  wb$save(out, overwrite = TRUE)
  invisible(out)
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
