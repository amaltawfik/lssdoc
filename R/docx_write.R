# The Word writer
#
# docx_write() writes a document of the model (R/doc_model.R) as a .docx
# file. Each part of the file is XML built as one string, the children of
# every element in the order of the schema (ECMA-376, Transitional), and
# docx_zip() packs the parts. The same document gives the same file: no
# date, no random identifier.
#
# What Word needs and the model leaves open is decided here.
#
# - For Word the end of a paragraph, a tab and a line break are characters
#   with a font, a size and a color. In a line that holds text they change
#   no height, but an empty line is as tall as the break that makes it,
#   and the leader of a tab is drawn like the tab (measured in Word and in
#   LibreOffice, see DESIGN.md). Each of them borrows the font, the size
#   and the color of a neighboring run: the paragraph mark and the line
#   break from the run before, the tab from the run after, whose leader is
#   then drawn like the text it leads to.
# - A page break is carried by the block that follows it
#   (w:pageBreakBefore). A paragraph holding the break would open an empty
#   page whenever the page before it is full.
# - A run declares its language for the three kinds of characters Word
#   tells apart (w:val, w:eastAsia, w:bidi): the text is in that language
#   whatever its script.
# - In a paragraph written right to left Word reads w:jc and w:ind from the
#   side where the text starts. The model aligns left and right as seen on
#   the page, so the two are swapped there.
#
# Speed follows dev/native-writers/DESIGN.md: no regular expression and no
# generic function for each node, and the pieces of an element are pasted
# in one call.

docx_head <- "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"

docx_xmlns <- c(
  w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main",
  r = "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
  wp = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing",
  a = "http://schemas.openxmlformats.org/drawingml/2006/main",
  pic = "http://schemas.openxmlformats.org/drawingml/2006/picture"
)

docx_types <- c(
  document = "application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml",
  styles = "application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml",
  settings = "application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml",
  header = "application/vnd.openxmlformats-officedocument.wordprocessingml.header+xml",
  footer = "application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml",
  core = "application/vnd.openxmlformats-package.core-properties+xml",
  app = "application/vnd.openxmlformats-officedocument.extended-properties+xml",
  custom = "application/vnd.openxmlformats-officedocument.custom-properties+xml"
)

#' Write a document as a .docx file
#'
#' @param doc A `doc_document()`. It is checked first (`doc_check()`).
#' @param path The file to write.
#' @return `path`, invisibly.
#' @keywords internal
#' @noRd
docx_write <- function(doc, path, call = rlang::caller_env()) {
  doc_check(doc)
  parts <- docx_parts(doc)
  tr_save(path, \(path) docx_zip(path, parts), call = call)
}

#' The parts of the .docx file of a document
#'
#' @param doc A `doc_document()` that passes `doc_check()`.
#' @return A named list, as `docx_zip()` takes it: the name of each part
#'   and its content.
#' @keywords internal
#' @noRd
docx_parts <- function(doc) {
  st <- docx_state(doc)
  meta <- doc[["meta"]]
  parts <- list()
  types <- c("word/document.xml" = "document")

  main <- docx_rels()
  docx_rel(main, "styles", "styles.xml")
  docx_rel(main, "settings", "settings.xml")
  parts[["word/styles.xml"]] <- docx_styles(doc, st)
  parts[["word/settings.xml"]] <- docx_settings(doc[["settings"]])
  types[c("word/styles.xml", "word/settings.xml")] <- c("styles", "settings")

  # Headers and footers. With a first page of its own, the one that is not
  # given stays what it is on the other pages.
  first <- !is.null(doc[["header_first"]]) || !is.null(doc[["footer_first"]])
  slots <- list(
    list("header", "default", doc[["header"]]),
    list(
      "header",
      "first",
      if (first) doc[["header_first"]] %||% doc[["header"]]
    ),
    list("footer", "default", doc[["footer"]]),
    list(
      "footer",
      "first",
      if (first) doc[["footer_first"]] %||% doc[["footer"]]
    )
  )
  refs <- character()
  count <- c(header = 0L, footer = 0L)
  for (slot in slots) {
    pars <- slot[[3L]]
    if (is.null(pars)) {
      next
    }
    what <- slot[[1L]]
    count[[what]] <- count[[what]] + 1L
    file <- paste0(what, count[[what]], ".xml")
    tag <- if (what == "header") "hdr" else "ftr"
    st$rels <- docx_rels()
    parts[[paste0("word/", file)]] <- paste0(
      c(
        docx_root(tag),
        # A part holds at least one paragraph.
        if (length(pars) > 0L) docx_blocks(pars, st, st$end) else "<w:p/>",
        "</w:",
        tag,
        ">"
      ),
      collapse = ""
    )
    types[[paste0("word/", file)]] <- what
    if (length(st$rels$xml) > 0L) {
      parts[[paste0("word/_rels/", file, ".rels")]] <- docx_rels_xml(st$rels)
    }
    refs <- c(
      refs,
      paste0(
        "<w:",
        what,
        "Reference w:type=\"",
        slot[[2L]],
        "\" r:id=\"",
        docx_rel(main, what, file),
        "\"/>"
      )
    )
  }

  st$rels <- main
  blocks <- doc[["blocks"]]
  body <- docx_blocks(blocks, st, st$end)
  n <- length(blocks)
  if (n > 0L && identical(blocks[[n]][["kind"]], "table")) {
    # Word wants a paragraph after a table that ends the document and adds
    # a line of the default size when there is none. It gets the smallest
    # paragraph there is.
    body <- c(body, docx_space(list(height = 1), st))
  }
  document <- paste0(
    c(
      docx_root("document"),
      "<w:body>",
      body,
      docx_section(doc[["page"]], refs, first),
      "</w:body></w:document>"
    ),
    collapse = ""
  )

  top <- docx_rels()
  docx_rel(top, "officeDocument", "word/document.xml")
  docx_rel(top, "core-properties", "docProps/core.xml")
  docx_rel(top, "extended-properties", "docProps/app.xml")
  properties <- list(
    "docProps/core.xml" = docx_core(meta),
    "docProps/app.xml" = docx_app()
  )
  if (!is.null(meta[["custom"]])) {
    docx_rel(top, "custom-properties", "docProps/custom.xml")
    properties[["docProps/custom.xml"]] <- docx_custom(meta[["custom"]])
  }
  types[names(properties)] <- sub(
    "^docProps/(.*)\\.xml$",
    "\\1",
    names(properties)
  )

  media <- st$media_bytes
  if (length(media) > 0L) {
    names(media) <- paste0("word/", st$media_names)
  }
  c(
    list(
      "[Content_Types].xml" = docx_content_types(types, st$media_names),
      "_rels/.rels" = docx_rels_xml(top)
    ),
    properties,
    list(
      "word/document.xml" = document,
      "word/_rels/document.xml.rels" = docx_rels_xml(main)
    ),
    parts,
    media
  )
}

#' What the writer keeps from one node to the next
#'
#' An environment: the counters of the anchors and of the images, the
#' images of the file, the relationships of the part being written, and
#' what is worked out once for the whole document.
#' @keywords internal
#' @noRd
docx_state <- function(doc) {
  page <- doc[["page"]]
  margin <- page[["margin"]]
  defaults <- doc[["defaults"]]
  styles <- doc[["styles"]]
  st <- new.env(parent = emptyenv())
  # Where a tab stop at "end" sits: the width of the text, in twips. Each
  # measure is rounded before the subtraction, as Word reads them, so that
  # the stop is on the edge of the text and not a twip away from it.
  st$end <- docx_twips(page[["width"]]) -
    docx_twips(margin[[2L]]) -
    docx_twips(margin[[4L]])
  st$fonts <- c(
    body = docx_fonts(defaults[["font_body"]]),
    code = docx_fonts(defaults[["font_code"]])
  )
  st$rtl <- doc_rtl(doc[["meta"]][["lang"]])
  st$langs <- list()
  st$style_names <- vapply(styles, \(s) s[["name"]], character(1))
  names(st$style_names) <- vapply(styles, \(s) s[["id"]], character(1))
  st$style_aligns <- docx_style_aligns(styles)
  st$bookmarks <- 0L
  st$drawings <- 0L
  st$media_keys <- character()
  st$media_names <- character()
  st$media_bytes <- list()
  st$break_before <- FALSE
  st$rels <- NULL
  st
}

# ---- blocks -----------------------------------------------------------------

#' The XML of blocks, one string for each
#'
#' @param end Where a tab stop at `"end"` sits, in twips.
#' @keywords internal
#' @noRd
docx_blocks <- function(blocks, st, end) {
  out <- character(length(blocks))
  for (i in seq_along(blocks)) {
    block <- blocks[[i]]
    out[i] <- switch(
      block[["kind"]],
      par = docx_par(block, st, end),
      space = docx_space(block, st),
      page_break = {
        st$break_before <- TRUE
        ""
      },
      table = docx_table(block, st)
    )
  }
  out
}

docx_par <- function(par, st, end) {
  inline <- docx_inline(par[["runs"]], st)
  # An empty paragraph has no run to borrow from: its mark takes the size
  # the paragraph states, which sets the height of its line.
  mark <- if (length(par[["runs"]]) == 0L && !is.null(par[["size"]])) {
    docx_borrowed(list(kind = "text", text = "", size = par[["size"]]), st)
  } else {
    docx_borrowed(inline$last, st)
  }
  props <- if (length(par) > 2L || nzchar(mark) || st$break_before) {
    docx_ppr(par, st, end, mark)
  }
  id <- par[["id"]]
  if (is.null(id)) {
    return(paste0(c("<w:p>", props, inline$xml, "</w:p>"), collapse = ""))
  }
  n <- st$bookmarks <- st$bookmarks + 1L
  paste0(
    c(
      "<w:p>",
      props,
      "<w:bookmarkStart w:id=\"",
      n,
      "\" w:name=\"",
      id,
      "\"/>",
      inline$xml,
      "<w:bookmarkEnd w:id=\"",
      n,
      "\"/></w:p>"
    ),
    collapse = ""
  )
}

#' The properties of a paragraph, or of a paragraph style
#'
#' @param x A paragraph, or the `par` of a style.
#' @param mark The run properties of the paragraph mark.
#' @param level The outline level, which a style holds outside its `par`.
#' @return `w:pPr`, or `NULL` when there is nothing to say.
#' @keywords internal
#' @noRd
docx_ppr <- function(x, st, end, mark = "", level = x[["level"]]) {
  style <- x[["style"]]
  keep_next <- x[["keep_next"]]
  keep_lines <- x[["keep_lines"]]
  rule <- x[["rule_below"]]
  tabs <- x[["tabs"]]
  hyphenate <- x[["hyphenate"]]
  rtl <- !is.null(x[["dir"]])
  before <- x[["space_before"]]
  after <- x[["space_after"]]
  indent <- x[["indent"]]
  hanging <- x[["hanging"]]
  align <- x[["align"]]
  if (rtl && is.null(align) && !is.null(style)) {
    # Word would read the alignment of the style from the side where the
    # text starts: the paragraph states what the reader is to see.
    align <- switch(st$style_aligns[[style]], left = "left", right = "right")
  }
  break_before <- st$break_before
  if (break_before) {
    st$break_before <- FALSE
  }
  inner <- c(
    if (!is.null(style)) c("<w:pStyle w:val=\"", style, "\"/>"),
    if (!is.null(keep_next)) {
      if (keep_next) "<w:keepNext/>" else "<w:keepNext w:val=\"0\"/>"
    },
    if (!is.null(keep_lines)) {
      if (keep_lines) "<w:keepLines/>" else "<w:keepLines w:val=\"0\"/>"
    },
    if (break_before) "<w:pageBreakBefore/>",
    if (!is.null(rule)) {
      c(
        "<w:pBdr><w:bottom w:val=\"single\" w:sz=\"",
        as.integer(round(8 * rule[["width"]])),
        "\" w:space=\"0\" w:color=\"",
        substr(rule[["color"]], 2L, 7L),
        "\"/></w:pBdr>"
      )
    },
    if (!is.null(tabs)) docx_tabs(tabs, end),
    if (!is.null(hyphenate)) {
      if (hyphenate) {
        "<w:suppressAutoHyphens w:val=\"0\"/>"
      } else {
        "<w:suppressAutoHyphens/>"
      }
    },
    if (rtl) "<w:bidi/>",
    if (!is.null(before) || !is.null(after)) {
      c(
        "<w:spacing",
        if (!is.null(before)) c(" w:before=\"", docx_twips(before), "\""),
        if (!is.null(after)) c(" w:after=\"", docx_twips(after), "\""),
        "/>"
      )
    },
    if (!is.null(indent) || !is.null(hanging)) {
      c(
        "<w:ind",
        if (!is.null(indent)) c(" w:left=\"", docx_twips(indent), "\""),
        if (!is.null(hanging)) c(" w:hanging=\"", docx_twips(hanging), "\""),
        "/>"
      )
    },
    if (!is.null(align)) {
      c(
        "<w:jc w:val=\"",
        switch(
          align,
          left = if (rtl) "right" else "left",
          right = if (rtl) "left" else "right",
          center = "center",
          justify = "both"
        ),
        "\"/>"
      )
    },
    if (!is.null(level)) c("<w:outlineLvl w:val=\"", level - 1L, "\"/>"),
    if (nzchar(mark)) mark
  )
  if (length(inner) > 0L) {
    paste0(c("<w:pPr>", inner, "</w:pPr>"), collapse = "")
  }
}

#' The alignment each style gives: its own, or that of the style it is
#' based on
#'
#' @return A character vector named by the ids of the styles, `""` for a
#'   style that says nothing of the alignment.
#' @keywords internal
#' @noRd
docx_style_aligns <- function(styles) {
  ids <- vapply(styles, \(s) s[["id"]], character(1))
  resolve <- function(i) {
    style <- styles[[i]]
    align <- style[["par"]][["align"]]
    if (!is.null(align)) {
      align
    } else if (is.null(style[["based_on"]])) {
      ""
    } else {
      resolve(match(style[["based_on"]], ids))
    }
  }
  aligns <- vapply(seq_along(styles), resolve, character(1))
  names(aligns) <- ids
  aligns
}

docx_tabs <- function(tabs, end) {
  stops <- vapply(
    tabs,
    function(stop) {
      pos <- stop[["pos"]]
      paste0(
        "<w:tab w:val=\"",
        stop[["align"]],
        if (stop[["leader"]] == "dot") "\" w:leader=\"dot",
        "\" w:pos=\"",
        if (is.character(pos)) end else docx_twips(pos),
        "\"/>"
      )
    },
    character(1)
  )
  c("<w:tabs>", stops, "</w:tabs>")
}

# ---- tables -----------------------------------------------------------------

#' The XML of a table
#'
#' The layout is fixed: each column is as wide as the model says. A cell
#' holds its paragraphs, and a tab stop at `"end"` sits at the edge of its
#' text. A row kept with the next has every paragraph kept with the next,
#' which is how Word reads it.
#'
#' Word counts the lines of a table in its measures (see "Tables" in
#' dev/native-writers/DESIGN.md): a row is taller by the line above it, and
#' a table that starts at the margin has the outer edge of its left line
#' there.
#'
#' The cells on both sides of an edge state a line that is not the grid of
#' the table (`doc_table_edges()`), so that Word has no conflict to settle
#' between them.
#' @keywords internal
#' @noRd
docx_table <- function(table, st) {
  widths <- docx_twips(table[["widths"]])
  rows <- table[["rows"]]
  n <- length(rows)
  grid <- table[["grid"]]
  padding <- docx_twips(table[["padding"]] %||% c(0, 0, 0, 0))
  header_rows <- table[["header_rows"]] %||% 0L
  edges <- doc_table_edges(rows)
  # Word starts the text of a cell after its vertical line when the padding
  # is thinner than half of the line.
  side <- if (!is.null(grid) && !isFALSE(table[["vlines"]])) {
    docx_twips(grid[["width"]] / 2)
  } else {
    0L
  }
  out <- character(n)
  for (i in seq_len(n)) {
    row <- rows[[i]]
    cells <- row[["cells"]]
    keep_next <- isTRUE(row[["keep_next"]])
    own <- row[["padding"]]
    pad <- if (is.null(own)) padding else docx_twips(own)
    borders <- docx_cell_borders(edges[[i]], edges[[i + 1L]], grid)
    margins <- if (!is.null(own)) docx_cell_margins("w:tcMar", pad)
    from <- 0L
    cells_xml <- character(length(cells))
    for (j in seq_along(cells)) {
      cell <- cells[[j]]
      span <- as.integer(cell[["colspan"]] %||% 1L)
      width <- sum(widths[from + seq_len(span)])
      from <- from + span
      id <- cell[["id"]]
      if (!is.null(id)) {
        mark <- st$bookmarks <- st$bookmarks + 1L
      }
      blocks <- cell[["blocks"]]
      if (keep_next) {
        for (k in seq_along(blocks)) {
          if (is.null(blocks[[k]][["keep_next"]])) {
            blocks[[k]][["keep_next"]] <- TRUE
          }
        }
      }
      room <- width - max(pad[[2L]], side) - max(pad[[4L]], side)
      pars <- docx_blocks(blocks, st, room)
      if (!is.null(id)) {
        # The anchor of a cell is around its first paragraph.
        pars[1L] <- paste0(
          "<w:bookmarkStart w:id=\"",
          mark,
          "\" w:name=\"",
          id,
          "\"/>",
          pars[1L],
          "<w:bookmarkEnd w:id=\"",
          mark,
          "\"/>"
        )
      }
      fill <- cell[["fill"]]
      valign <- cell[["valign"]]
      cells_xml[j] <- paste0(
        c(
          "<w:tc><w:tcPr><w:tcW w:w=\"",
          width,
          "\" w:type=\"dxa\"/>",
          if (span > 1L) c("<w:gridSpan w:val=\"", span, "\"/>"),
          borders,
          if (!is.null(fill)) {
            c(
              "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"",
              substr(fill, 2L, 7L),
              "\"/>"
            )
          },
          margins,
          if (!is.null(valign) && valign != "top") {
            c("<w:vAlign w:val=\"", valign, "\"/>")
          },
          "</w:tcPr>",
          pars,
          "</w:tc>"
        ),
        collapse = ""
      )
    }
    props <- c(
      if (isTRUE(row[["keep_together"]])) "<w:cantSplit/>",
      if (i <= header_rows) "<w:tblHeader/>"
    )
    out[i] <- paste0(
      c(
        "<w:tr>",
        if (length(props) > 0L) c("<w:trPr>", props, "</w:trPr>"),
        cells_xml,
        "</w:tr>"
      ),
      collapse = ""
    )
  }
  sides <- if (isFALSE(table[["vlines"]])) {
    c("top", "bottom", "insideH")
  } else {
    c("top", "left", "bottom", "right", "insideH", "insideV")
  }
  paste0(
    c(
      "<w:tbl><w:tblPr><w:tblW w:w=\"",
      sum(widths),
      "\" w:type=\"dxa\"/>",
      if (identical(table[["align"]], "center")) "<w:jc w:val=\"center\"/>",
      if (!is.null(grid)) {
        c(
          "<w:tblBorders>",
          vapply(sides, docx_border, character(1), rule = grid),
          "</w:tblBorders>"
        )
      },
      "<w:tblLayout w:type=\"fixed\"/>",
      docx_cell_margins("w:tblCellMar", padding),
      "</w:tblPr><w:tblGrid>",
      paste0("<w:gridCol w:w=\"", widths, "\"/>"),
      "</w:tblGrid>",
      out,
      "</w:tbl>"
    ),
    collapse = ""
  )
}

#' One edge of a table or of a cell: a line, or none when `rule` is `FALSE`
#' @keywords internal
#' @noRd
docx_border <- function(side, rule) {
  if (isFALSE(rule)) {
    return(paste0("<w:", side, " w:val=\"nil\"/>"))
  }
  paste0(
    "<w:",
    side,
    " w:val=\"single\" w:sz=\"",
    as.integer(round(8 * rule[["width"]])),
    "\" w:space=\"0\" w:color=\"",
    substr(rule[["color"]], 2L, 7L),
    "\"/>"
  )
}

#' The edges a cell states: its top and its bottom when they are not the
#' grid of the table
#'
#' @param top,bottom A rule, `FALSE` for no line, or `NULL` for the grid.
#' @keywords internal
#' @noRd
docx_cell_borders <- function(top, bottom, grid) {
  one <- function(side, edge) {
    if (!is.null(edge) && !(isFALSE(edge) && is.null(grid))) {
      docx_border(side, edge)
    }
  }
  inner <- c(one("top", top), one("bottom", bottom))
  if (length(inner) > 0L) c("<w:tcBorders>", inner, "</w:tcBorders>")
}

#' The padding of the cells of a table (`w:tblCellMar`) or of a row
#' (`w:tcMar`)
#'
#' @param pad Top, right, bottom, left, in twips.
#' @keywords internal
#' @noRd
docx_cell_margins <- function(tag, pad) {
  c(
    "<",
    tag,
    "><w:top w:w=\"",
    pad[[1L]],
    "\" w:type=\"dxa\"/><w:left w:w=\"",
    pad[[4L]],
    "\" w:type=\"dxa\"/><w:bottom w:w=\"",
    pad[[3L]],
    "\" w:type=\"dxa\"/><w:right w:w=\"",
    pad[[2L]],
    "\" w:type=\"dxa\"/></",
    tag,
    ">"
  )
}

#' A gap: an empty paragraph whose one line has an exact height, after the
#' space before the gap
#' @keywords internal
#' @noRd
docx_space <- function(block, st) {
  break_before <- st$break_before
  if (break_before) {
    st$break_before <- FALSE
  }
  paste0(
    "<w:p><w:pPr>",
    if (isTRUE(block[["keep_next"]])) "<w:keepNext/>",
    if (break_before) "<w:pageBreakBefore/>",
    "<w:spacing w:before=\"",
    docx_twips(block[["space_before"]] %||% 0),
    "\" w:after=\"0\" w:line=\"",
    max(1L, docx_twips(block[["height"]])),
    "\" w:lineRule=\"exact\"/>",
    "<w:rPr><w:sz w:val=\"2\"/><w:szCs w:val=\"2\"/></w:rPr></w:pPr></w:p>"
  )
}

# ---- runs -------------------------------------------------------------------

#' The XML of the runs of a paragraph, or of a link
#'
#' @return A list: `xml`, one string for each run, and `first` and `last`,
#'   the first and the last node that has run properties (a run of text or
#'   a field, also inside a link), or `NULL`.
#' @keywords internal
#' @noRd
docx_inline <- function(runs, st) {
  n <- length(runs)
  xml <- character(n)
  # What a tab or a line break may borrow from each node: the node itself
  # for text and for a field, the ends of its runs for a link.
  lead <- vector("list", n)
  trail <- vector("list", n)
  spacers <- NULL
  for (i in seq_len(n)) {
    run <- runs[[i]]
    switch(
      run[["kind"]],
      text = {
        lead[[i]] <- trail[[i]] <- run
        xml[i] <- paste0(
          "<w:r>",
          if (length(run) > 2L) docx_rpr(run, st),
          "<w:t xml:space=\"preserve\">",
          docx_esc(run[["text"]]),
          "</w:t></w:r>"
        )
      },
      tab = ,
      `break` = {
        spacers <- c(spacers, i)
      },
      field = {
        lead[[i]] <- trail[[i]] <- run
        xml[i] <- docx_field(run, st)
      },
      link = ,
      ref = {
        inner <- docx_inline(run[["runs"]], st)
        lead[i] <- list(inner$first)
        trail[i] <- list(inner$last)
        xml[i] <- paste0(
          c(
            if (is.null(run[["url"]])) {
              c("<w:hyperlink w:anchor=\"", run[["target"]], "\">")
            } else {
              c(
                "<w:hyperlink r:id=\"",
                docx_rel(st$rels, "hyperlink", run[["url"]], external = TRUE),
                "\">"
              )
            },
            inner$xml,
            "</w:hyperlink>"
          ),
          collapse = ""
        )
      },
      image = {
        xml[i] <- docx_image(run, st)
      }
    )
  }
  set <- which(lengths(lead) > 0L)
  for (i in spacers) {
    tab <- runs[[i]][["kind"]] == "tab"
    before <- set[set < i]
    after <- set[set > i]
    near <- if (length(after) > 0L && (tab || length(before) == 0L)) {
      lead[[after[[1L]]]]
    } else if (length(before) > 0L) {
      trail[[before[[length(before)]]]]
    }
    xml[i] <- paste0(
      "<w:r>",
      docx_borrowed(near, st),
      if (tab) "<w:tab/>" else "<w:br/>",
      "</w:r>"
    )
  }
  list(
    xml = xml,
    first = if (length(set) > 0L) lead[[set[[1L]]]],
    last = if (length(set) > 0L) trail[[set[[length(set)]]]]
  )
}

#' The properties of a run of text or of a field
#'
#' @return `w:rPr`, or `NULL` when the node sets none.
#' @keywords internal
#' @noRd
docx_rpr <- function(run, st) {
  font <- run[["font"]]
  bold <- run[["bold"]]
  italic <- run[["italic"]]
  noproof <- run[["noproof"]]
  color <- run[["color"]]
  size <- run[["size"]]
  underline <- run[["underline"]]
  vert <- run[["vert"]]
  lang <- run[["lang"]]
  if (!is.null(size)) {
    size <- as.integer(round(2 * size))
  }
  inner <- c(
    if (!is.null(font)) st$fonts[[font]],
    if (!is.null(bold)) {
      if (bold) "<w:b/><w:bCs/>" else "<w:b w:val=\"0\"/><w:bCs w:val=\"0\"/>"
    },
    if (!is.null(italic)) {
      if (italic) "<w:i/><w:iCs/>" else "<w:i w:val=\"0\"/><w:iCs w:val=\"0\"/>"
    },
    if (!is.null(noproof)) {
      if (noproof) "<w:noProof/>" else "<w:noProof w:val=\"0\"/>"
    },
    if (!is.null(color)) c("<w:color w:val=\"", substr(color, 2L, 7L), "\"/>"),
    if (!is.null(size)) {
      c("<w:sz w:val=\"", size, "\"/><w:szCs w:val=\"", size, "\"/>")
    },
    if (!is.null(underline)) {
      if (underline) "<w:u w:val=\"single\"/>" else "<w:u w:val=\"none\"/>"
    },
    if (!is.null(vert)) {
      if (vert == "super") {
        "<w:vertAlign w:val=\"superscript\"/>"
      } else {
        "<w:vertAlign w:val=\"subscript\"/>"
      }
    },
    if (!is.null(lang)) st$langs[[lang]] %||% docx_lang(lang, st)
  )
  if (length(inner) > 0L) {
    paste0(c("<w:rPr>", inner, "</w:rPr>"), collapse = "")
  }
}

#' What the paragraph mark, a tab or a line break borrows from a run
#'
#' Its font, its size and its color: what sets the height of an empty
#' line and the look of a leader. Not its underline, which Word would draw
#' along a tab.
#' @param run A run of text or a field, or `NULL`.
#' @return `w:rPr`, or `""`.
#' @keywords internal
#' @noRd
docx_borrowed <- function(run, st) {
  if (length(run) <= 2L) {
    return("")
  }
  font <- run[["font"]]
  color <- run[["color"]]
  size <- run[["size"]]
  if (is.null(font) && is.null(color) && is.null(size)) {
    return("")
  }
  if (!is.null(size)) {
    size <- as.integer(round(2 * size))
  }
  paste0(
    c(
      "<w:rPr>",
      if (!is.null(font)) st$fonts[[font]],
      if (!is.null(color)) {
        c("<w:color w:val=\"", substr(color, 2L, 7L), "\"/>")
      },
      if (!is.null(size)) {
        c("<w:sz w:val=\"", size, "\"/><w:szCs w:val=\"", size, "\"/>")
      },
      "</w:rPr>"
    ),
    collapse = ""
  )
}

#' The language of a run, and its direction when it is not the one of the
#' document
#'
#' Worked out once for each tag and kept in `st$langs`.
#' @keywords internal
#' @noRd
docx_lang <- function(tag, st) {
  rtl <- doc_rtl(tag)
  xml <- paste0(
    if (rtl != st$rtl) {
      if (rtl) "<w:rtl/>" else "<w:rtl w:val=\"0\"/>"
    },
    "<w:lang w:val=\"",
    tag,
    "\" w:eastAsia=\"",
    tag,
    "\" w:bidi=\"",
    tag,
    "\"/>"
  )
  st$langs[[tag]] <- xml
  xml
}

docx_fonts <- function(name) {
  name <- docx_attr(name)
  paste0(
    "<w:rFonts w:ascii=\"",
    name,
    "\" w:hAnsi=\"",
    name,
    "\" w:eastAsia=\"",
    name,
    "\" w:cs=\"",
    name,
    "\"/>"
  )
}

#' A field: a value Word computes
#'
#' Three runs and no stored result, so that a reader never shows a stale
#' number. The page of an anchor is marked for Word to compute it when the
#' file opens; the others are computed as Word lays out the page.
#' @keywords internal
#' @noRd
docx_field <- function(run, st) {
  type <- run[["type"]]
  code <- switch(
    type,
    page = "PAGE",
    pages = "NUMPAGES",
    pageref = paste0("PAGEREF ", run[["target"]], " \\h"),
    running = paste0("STYLEREF \"", st$style_names[[run[["style"]]]], "\"")
  )
  props <- docx_rpr(run, st)
  paste0(
    "<w:r>",
    props,
    "<w:fldChar w:fldCharType=\"begin\"",
    if (type == "pageref") " w:dirty=\"true\"",
    "/></w:r><w:r>",
    props,
    "<w:instrText xml:space=\"preserve\">",
    code,
    "</w:instrText></w:r><w:r>",
    props,
    "<w:fldChar w:fldCharType=\"end\"/></w:r>"
  )
}

#' An image in the line
#'
#' An empty alternative text marks the image as decorative, the way Word
#' does since 2019: a screen reader skips it.
#' @keywords internal
#' @noRd
docx_image <- function(run, st) {
  id <- docx_rel(st$rels, "image", docx_media(run[["path"]], st))
  n <- st$drawings <- st$drawings + 1L
  width <- as.integer(round(12700 * run[["width"]]))
  height <- as.integer(round(12700 * run[["height"]]))
  alt <- run[["alt"]]
  paste0(
    "<w:r><w:drawing>",
    "<wp:inline distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\">",
    "<wp:extent cx=\"",
    width,
    "\" cy=\"",
    height,
    "\"/><wp:docPr id=\"",
    n,
    "\" name=\"Picture ",
    n,
    if (nzchar(alt)) {
      paste0("\" descr=\"", docx_attr(alt), "\"/>")
    } else {
      paste0(
        "\"><a:extLst><a:ext uri=\"{C183D7F6-B498-43B3-948B-1728B52AA6E4}\">",
        "<adec:decorative xmlns:adec=\"",
        "http://schemas.microsoft.com/office/drawing/2017/decorative",
        "\" val=\"1\"/></a:ext></a:extLst></wp:docPr>"
      )
    },
    "<wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect=\"1\"/>",
    "</wp:cNvGraphicFramePr><a:graphic><a:graphicData uri=\"",
    docx_xmlns[["pic"]],
    "\"><pic:pic><pic:nvPicPr><pic:cNvPr id=\"",
    n,
    "\" name=\"Picture ",
    n,
    "\"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed=\"",
    id,
    "\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr>",
    "<a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"",
    width,
    "\" cy=\"",
    height,
    "\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom>",
    "</pic:spPr></pic:pic></a:graphicData></a:graphic>",
    "</wp:inline></w:drawing></w:r>"
  )
}

#' The name of an image file inside the .docx, read once for each file
#' @keywords internal
#' @noRd
docx_media <- function(path, st) {
  key <- normalizePath(path, winslash = "/", mustWork = FALSE)
  at <- match(key, st$media_keys)
  if (is.na(at)) {
    at <- length(st$media_keys) + 1L
    st$media_keys[at] <- key
    st$media_names[at] <- paste0("media/image", at, ".", doc_image_type(path))
    st$media_bytes[[at]] <- readBin(path, "raw", file.size(path))
  }
  st$media_names[[at]]
}

# ---- parts ------------------------------------------------------------------

#' The opening of a part of the text: the document, a header or a footer
#' @keywords internal
#' @noRd
docx_root <- function(tag) {
  paste0(
    docx_head,
    "<w:",
    tag,
    paste0(
      " xmlns:",
      names(docx_xmlns),
      "=\"",
      docx_xmlns,
      "\"",
      collapse = ""
    ),
    ">"
  )
}

docx_section <- function(page, refs, first) {
  margin <- docx_twips(page[["margin"]])
  paste0(
    c(
      "<w:sectPr>",
      refs,
      "<w:pgSz w:w=\"",
      docx_twips(page[["width"]]),
      "\" w:h=\"",
      docx_twips(page[["height"]]),
      if (page[["width"]] > page[["height"]]) "\" w:orient=\"landscape",
      "\"/><w:pgMar w:top=\"",
      margin[[1L]],
      "\" w:right=\"",
      margin[[2L]],
      "\" w:bottom=\"",
      margin[[3L]],
      "\" w:left=\"",
      margin[[4L]],
      "\" w:header=\"",
      docx_twips(page[["header"]]),
      "\" w:footer=\"",
      docx_twips(page[["footer"]]),
      "\" w:gutter=\"0\"/>",
      if (first) "<w:titlePg/>",
      "</w:sectPr>"
    ),
    collapse = ""
  )
}

#' The styles: the defaults of the document, Normal, and the named styles
#'
#' Normal holds nothing: a paragraph that names no style reads the
#' defaults. A named style is based on Normal unless it names another, so
#' that a user who restyles Normal restyles the whole text.
#' @keywords internal
#' @noRd
docx_styles <- function(doc, st) {
  defaults <- doc[["defaults"]]
  lang <- doc[["meta"]][["lang"]]
  size <- as.integer(round(2 * defaults[["size"]]))
  named <- vapply(
    doc[["styles"]],
    function(style) {
      paste0(
        c(
          "<w:style w:type=\"paragraph\" w:customStyle=\"1\" w:styleId=\"",
          style[["id"]],
          "\"><w:name w:val=\"",
          style[["name"]],
          "\"/><w:basedOn w:val=\"",
          style[["based_on"]] %||% "Normal",
          "\"/>",
          # After a heading, a user who presses Enter writes plain text.
          if (!is.null(style[["level"]])) "<w:next w:val=\"Normal\"/>",
          "<w:qFormat/>",
          docx_ppr(
            style[["par"]] %||% list(),
            st,
            st$end,
            level = style[["level"]]
          ),
          if (!is.null(style[["run"]])) docx_rpr(style[["run"]], st),
          "</w:style>"
        ),
        collapse = ""
      )
    },
    character(1)
  )
  paste0(
    c(
      docx_head,
      "<w:styles xmlns:w=\"",
      docx_xmlns[["w"]],
      "\"><w:docDefaults><w:rPrDefault><w:rPr>",
      st$fonts[["body"]],
      if (!is.null(defaults[["color"]])) {
        c("<w:color w:val=\"", substr(defaults[["color"]], 2L, 7L), "\"/>")
      },
      "<w:sz w:val=\"",
      size,
      "\"/><w:szCs w:val=\"",
      size,
      "\"/>",
      if (st$rtl) "<w:rtl/>",
      "<w:lang w:val=\"",
      lang,
      "\" w:eastAsia=\"",
      lang,
      "\" w:bidi=\"",
      lang,
      "\"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr>",
      "<w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\"",
      " w:lineRule=\"auto\"/></w:pPr></w:pPrDefault></w:docDefaults>",
      "<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\">",
      "<w:name w:val=\"Normal\"/><w:qFormat/></w:style>",
      named,
      "</w:styles>"
    ),
    collapse = ""
  )
}

#' The settings
#'
#' Without the compatibility mode Word opens the file as a Word 2007
#' document.
#' @keywords internal
#' @noRd
docx_settings <- function(settings) {
  paste0(
    docx_head,
    "<w:settings xmlns:w=\"",
    docx_xmlns[["w"]],
    "\">",
    if (isTRUE(settings[["hyphenate"]])) "<w:autoHyphenation/>",
    if (isTRUE(settings[["update_fields"]])) "<w:updateFields w:val=\"true\"/>",
    "<w:compat><w:compatSetting w:name=\"compatibilityMode\"",
    " w:uri=\"http://schemas.microsoft.com/office/word\" w:val=\"15\"/>",
    "</w:compat></w:settings>"
  )
}

#' The properties of the file: what the caller gave, and nothing else
#' @keywords internal
#' @noRd
docx_core <- function(meta) {
  paste0(
    docx_head,
    "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/",
    "package/2006/metadata/core-properties\"",
    " xmlns:dc=\"http://purl.org/dc/elements/1.1/\">",
    "<dc:title>",
    docx_attr(meta[["title"]]),
    "</dc:title>",
    if (!is.null(meta[["subject"]])) {
      paste0("<dc:subject>", docx_attr(meta[["subject"]]), "</dc:subject>")
    },
    if (!is.null(meta[["author"]])) {
      paste0("<dc:creator>", docx_attr(meta[["author"]]), "</dc:creator>")
    },
    "<dc:language>",
    meta[["lang"]],
    "</dc:language></cp:coreProperties>"
  )
}

docx_app <- function() {
  paste0(
    docx_head,
    "<Properties xmlns=\"http://schemas.openxmlformats.org/officeDocument/",
    "2006/extended-properties\"><Application>lssdoc ",
    utils::packageVersion("lssdoc"),
    "</Application></Properties>"
  )
}

docx_custom <- function(custom) {
  paste0(
    c(
      docx_head,
      "<Properties xmlns=\"http://schemas.openxmlformats.org/officeDocument/",
      "2006/custom-properties\" xmlns:vt=\"http://schemas.openxmlformats.org/",
      "officeDocument/2006/docPropsVTypes\">",
      paste0(
        "<property fmtid=\"{D5CDD505-2E9C-101B-9397-08002B2CF9AE}\" pid=\"",
        seq_along(custom) + 1L,
        "\" name=\"",
        docx_attr(names(custom)),
        "\"><vt:lpwstr>",
        docx_attr(custom),
        "</vt:lpwstr></property>"
      ),
      "</Properties>"
    ),
    collapse = ""
  )
}

#' The content type of each part
#'
#' @param types What each XML part is (a name of `docx_types`), named by
#'   the part.
#' @param media The image files of the document.
#' @keywords internal
#' @noRd
docx_content_types <- function(types, media) {
  images <- unique(sub("^.*\\.", "", media))
  paste0(
    c(
      docx_head,
      "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/",
      "content-types\"><Default Extension=\"rels\" ContentType=\"",
      "application/vnd.openxmlformats-package.relationships+xml\"/>",
      "<Default Extension=\"xml\" ContentType=\"application/xml\"/>",
      # paste0() would make one string of an empty vector.
      if (length(images) > 0L) {
        paste0(
          "<Default Extension=\"",
          images,
          "\" ContentType=\"image/",
          images,
          "\"/>"
        )
      },
      paste0(
        "<Override PartName=\"/",
        names(types),
        "\" ContentType=\"",
        docx_types[types],
        "\"/>"
      ),
      "</Types>"
    ),
    collapse = ""
  )
}

# ---- relationships ----------------------------------------------------------

#' The relationships of a part, empty
#' @keywords internal
#' @noRd
docx_rels <- function() {
  rels <- new.env(parent = emptyenv())
  rels$keys <- character()
  rels$xml <- character()
  rels
}

#' The id of a relationship of a part, added when it is new
#'
#' @param rels What `docx_rels()` returned for the part.
#' @param type The last word of the type of the relationship.
#' @param target A part, by its path from the part, or a web address.
#' @keywords internal
#' @noRd
docx_rel <- function(rels, type, target, external = FALSE) {
  key <- paste(type, target)
  at <- match(key, rels$keys)
  if (is.na(at)) {
    at <- length(rels$keys) + 1L
    rels$keys[at] <- key
    rels$xml[at] <- paste0(
      "<Relationship Id=\"rId",
      at,
      "\" Type=\"http://schemas.openxmlformats.org/",
      if (type == "core-properties") {
        "package/2006/relationships/metadata/"
      } else {
        "officeDocument/2006/relationships/"
      },
      type,
      "\" Target=\"",
      docx_attr(target),
      if (external) "\" TargetMode=\"External",
      "\"/>"
    )
  }
  paste0("rId", at)
}

docx_rels_xml <- function(rels) {
  paste0(
    c(
      docx_head,
      "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/",
      "relationships\">",
      rels$xml,
      "</Relationships>"
    ),
    collapse = ""
  )
}

# ---- values -----------------------------------------------------------------

#' Points to twips, the twentieth of a point Word counts in
#'
#' An integer: pasted, it never takes the scientific notation a number
#' such as 100000 would.
#' @keywords internal
#' @noRd
docx_twips <- function(x) {
  as.integer(round(20 * x))
}

#' Text for the content of an element
#'
#' One string, tested as bytes first: this runs for every run of text, and
#' most hold none of the three characters.
#' @keywords internal
#' @noRd
docx_esc <- function(x) {
  bytes <- charToRaw(x)
  if (
    any(
      bytes == as.raw(0x26) | bytes == as.raw(0x3C) | bytes == as.raw(0x3E)
    )
  ) {
    x <- gsub("&", "&amp;", x, fixed = TRUE)
    x <- gsub("<", "&lt;", x, fixed = TRUE)
    x <- gsub(">", "&gt;", x, fixed = TRUE)
  }
  x
}

#' Text for the value of an attribute, and for any text outside a run
#' @keywords internal
#' @noRd
docx_attr <- function(x) {
  x <- gsub("&", "&amp;", enc2utf8(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}
