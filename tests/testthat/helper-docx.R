# Read the Word files the tests write, with xml2 alone.

# One part of a .docx (a zip archive) as an xml2 document. The part is
# unzipped into a temporary folder, removed before returning.
read_docx_part <- function(path, part = "word/document.xml") {
  dir <- tempfile("docx_part_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  if (!part %in% utils::unzip(path, list = TRUE)[["Name"]]) {
    stop("The file ", path, " has no part ", part, ".", call. = FALSE)
  }
  utils::unzip(path, files = part, exdir = dir)
  xml2::read_xml(file.path(dir, part))
}

# The paragraphs of the body of a .docx, one row each, as
# officer::docx_summary(officer::read_docx(path)) gives them, with the
# columns doc_index, content_type, style_name, text, table_index, row_id,
# cell_id, is_header and col_span. officer's rules, reproduced:
# - doc_index numbers every w:p of word/document.xml in document order.
# - A paragraph has a row only if one of its runs holds something other
#   than run properties: an empty paragraph has none.
# - The paragraphs outside tables come first, then those in table cells,
#   each set in document order.
# - text joins the run contents: w:t as written, w:br and w:cr "\n",
#   w:tab "\t", w:noBreakHyphen "-", w:softHyphen "", w:sym its w:char,
#   w:instrText its code, anything else "".
# - style_name is the w:name, in word/styles.xml, of the paragraph's
#   w:pStyle; NA when the paragraph names no style.
# - table_index, row_id and the cell count every w:tbl, w:tr and w:tc of
#   the document, not of the table. Within a row, cell_id numbers the
#   cells from 1 and adds, for each paragraph of the row, the span of the
#   paragraph before it minus one (so a cell spanning two columns pushes
#   the next one to 3).
# - is_header: the row has w:tblHeader or w:cnfStyle firstRow="1".
# - col_span: w:gridSpan of the cell, 1 without it (officer gives it as a
#   string, here an integer).
read_docx_summary <- function(path) {
  doc <- read_docx_part(path)
  styles <- tryCatch(
    read_docx_part(path, "word/styles.xml"),
    error = function(e) NULL
  )

  # Number the nodes in the parsed copy, as officer does.
  pars <- xml2::xml_find_all(doc, "//w:p")
  xml2::xml_attr(pars, "lssdoc_p") <- seq_along(pars)
  tbls <- xml2::xml_find_all(doc, "//w:tbl")
  xml2::xml_attr(tbls, "lssdoc_tbl") <- seq_along(tbls)
  trs <- xml2::xml_find_all(doc, "//w:tr")
  xml2::xml_attr(trs, "lssdoc_tr") <- seq_along(trs)
  tcs <- xml2::xml_find_all(doc, "//w:tc")
  xml2::xml_attr(tcs, "lssdoc_tc") <- seq_along(tcs)

  # The run contents and the paragraph each belongs to.
  content <- xml2::xml_find_all(doc, "//w:r/*[not(self::w:rPr)]")
  kind <- xml2::xml_name(content)
  text <- rep("", length(content))
  is_t <- kind %in% c("t", "instrText")
  text[is_t] <- xml2::xml_text(content[is_t])
  text[kind %in% c("br", "cr")] <- "\n"
  text[kind %in% "tab"] <- "\t"
  text[kind %in% "noBreakHyphen"] <- "-"
  is_sym <- kind %in% "sym"
  text[is_sym] <- xml2::xml_attr(content[is_sym], "char")
  text[is.na(text)] <- ""
  owner <- xml2::xml_find_first(
    content,
    "parent::w:r/parent::w:p|parent::w:r/parent::*/parent::w:p"
  )
  index <- as.integer(xml2::xml_attr(owner, "lssdoc_p"))
  keep <- !is.na(index)
  text <- vapply(
    split(text[keep], index[keep]),
    paste,
    character(1),
    collapse = ""
  )
  shown <- as.integer(names(text))

  # Paragraph styles, resolved to their names.
  style_id <- xml2::xml_attr(
    xml2::xml_find_first(pars, "w:pPr/w:pStyle"),
    "val"
  )
  style_name <- rep(NA_character_, length(pars))
  if (!is.null(styles)) {
    defs <- xml2::xml_find_all(styles, "/w:styles/w:style[@w:type='paragraph']")
    ids <- xml2::xml_attr(defs, "styleId")
    names_ <- xml2::xml_attr(xml2::xml_find_first(defs, "w:name"), "val")
    style_name <- names_[match(style_id, ids)]
  }

  # Paragraphs of table cells, with their cell, row and table.
  cell_pars <- xml2::xml_find_all(doc, "//w:tbl/w:tr/w:tc/w:p")
  tc <- xml2::xml_find_first(cell_pars, "parent::w:tc")
  tr <- xml2::xml_find_first(tc, "parent::w:tr")
  cells <- data.frame(
    doc_index = as.integer(xml2::xml_attr(cell_pars, "lssdoc_p")),
    table_index = as.integer(xml2::xml_attr(
      xml2::xml_find_first(tr, "parent::w:tbl"),
      "lssdoc_tbl"
    )),
    row_id = as.integer(xml2::xml_attr(tr, "lssdoc_tr")),
    tc = as.integer(xml2::xml_attr(tc, "lssdoc_tc")),
    col_span = as.integer(xml2::xml_attr(
      xml2::xml_find_first(tc, "w:tcPr/w:gridSpan"),
      "val"
    )),
    is_header = !is.na(xml2::xml_find_first(tr, "w:trPr/w:tblHeader")) |
      !is.na(xml2::xml_find_first(tr, "w:trPr/w:cnfStyle[@w:firstRow='1']"))
  )
  cells$col_span[is.na(cells$col_span)] <- 1L
  cells <- cells[
    order(cells$table_index, cells$row_id, cells$tc, cells$doc_index),
    ,
    drop = FALSE
  ]
  cells$cell_id <- integer(nrow(cells))
  for (rows in split(seq_len(nrow(cells)), cells$row_id)) {
    tc_r <- cells$tc[rows]
    rank <- cumsum(c(TRUE, tc_r[-1L] != tc_r[-length(tc_r)]))
    span <- cells$col_span[rows]
    extra <- cumsum(c(0L, span[-length(span)] - 1L))
    cells$cell_id[rows] <- as.integer(rank + extra)
  }

  at <- match(shown, cells$doc_index)
  in_table <- !is.na(at)
  out <- data.frame(
    doc_index = shown,
    content_type = ifelse(in_table, "table cell", "paragraph"),
    style_name = style_name[shown],
    text = unname(text),
    table_index = cells$table_index[at],
    row_id = cells$row_id[at],
    cell_id = cells$cell_id[at],
    is_header = cells$is_header[at],
    col_span = cells$col_span[at],
    stringsAsFactors = FALSE
  )
  out <- out[order(in_table, out$doc_index), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# A .docx holding `blocks`, written by the package's own writer: the file a
# test reads to check what a builder returns, as in
# read_docx_summary(blocks_docx(blocks)). An empty paragraph on each side
# keeps a table from opening or closing the document; neither has a row in
# the summary. docx_write() checks the document: a link (doc_ref()) needs
# its target among the blocks.
blocks_docx <- function(blocks, page_format = "A4-portrait") {
  path <- tempfile(fileext = ".docx")
  docx_write(
    doc_document(
      c(list(doc_par(list())), blocks, list(doc_par(list()))),
      page = lss_doc_page(page_format),
      defaults = list(font_body = "Calibri", font_code = "Consolas", size = 10),
      meta = list(title = "Test", lang = "en-US")
    ),
    path
  )
  path
}
