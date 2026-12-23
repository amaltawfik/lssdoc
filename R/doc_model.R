# The document model
#
# A document is a tree of plain lists. Every node has `kind` as its first
# field, and an optional field is absent rather than `NULL`. Lengths and
# font sizes are in points, colors are "#RRGGBB", languages are BCP 47
# tags. The renderers build the tree with the `doc_*()` constructors; the
# writers (`docx_write()`, `typst_write()`) run `doc_check()` first and then
# trust the tree. The contract is in dev/native-writers/DESIGN.md.
#
# A field is always read with `[[`, never with `$`, which also matches the
# start of a name: `doc$header` would return `header_first` in a document
# that has no `header`.
#
# A large document holds tens of thousands of nodes, so the constructors
# called once for each of them do as little as they can: no regular
# expression, no generic function.

#' Build a node
#'
#' @param always The fields the node always has, `kind` first.
#' @param ... The fields it may have. One that is `NULL`, or of length
#'   zero, is left out.
#' @keywords internal
#' @noRd
doc_node <- function(always, ...) {
  optional <- list(...)
  c(always, optional[lengths(optional) > 0L])
}

#' Inches to points
#' @keywords internal
#' @noRd
doc_in <- function(x) {
  x * 72
}

# What no string of a document may hold: the characters XML forbids (the
# control characters and two code points), and with them the line break and
# the tab, which XML allows. In a paragraph these two are nodes; elsewhere
# they become spaces. The two code points are written as characters so that
# the pattern is UTF-8: "\\x{FFFE}" does not compile when the text searched
# is plain ASCII.
doc_forbidden <- paste0("[\\x01-\\x1F", "\uFFFE", "\uFFFF", "]")

# The languages written right to left, by their primary subtag, and the
# scripts written that way. A script named in a tag decides alone:
# "az-Arab" is written right to left, "ku-Latn" is not.
doc_rtl_languages <- c(
  "ar",
  "arc",
  "ckb",
  "dv",
  "fa",
  "he",
  "iw",
  "ks",
  "lrc",
  "mzn",
  "nqo",
  "pnb",
  "prs",
  "ps",
  "sd",
  "syr",
  "ug",
  "ur",
  "yi"
)
doc_rtl_scripts <- c(
  "adlm",
  "arab",
  "aran",
  "hebr",
  "mand",
  "nkoo",
  "rohg",
  "samr",
  "syrc",
  "thaa"
)

#' Whether a language is written right to left
#'
#' @param tag A BCP 47 language tag.
#' @keywords internal
#' @noRd
doc_rtl <- function(tag) {
  subtags <- strsplit(tolower(tag), "-", fixed = TRUE)[[1L]]
  script <- subtags[-1L]
  script <- script[nchar(script) == 4L & !grepl("[0-9]", script)]
  if (length(script) > 0L) {
    script[[1L]] %in% doc_rtl_scripts
  } else {
    subtags[[1L]] %in% doc_rtl_languages
  }
}

#' Text for a place that takes no line break: a title, an alternative text
#'
#' Line breaks and tabs become one space, and the characters XML forbids
#' are dropped.
#' @keywords internal
#' @noRd
doc_clean <- function(x) {
  x <- gsub("[\t\r\n]+", " ", enc2utf8(x), perl = TRUE)
  gsub(doc_forbidden, "", x, perl = TRUE)
}

# ---- inline nodes ---------------------------------------------------------

#' A run of text
#'
#' The formatting arguments are tri-state: `NULL` inherits from the style
#' of the paragraph and from the defaults of the document, `TRUE` and
#' `FALSE` set the property.
#'
#' @param text One string. A line break in it becomes a `break` node, and
#'   a character XML forbids is dropped, when the run enters a paragraph
#'   (`doc_runs()`).
#' @param font `"body"` or `"code"`.
#' @param vert `"super"` or `"sub"`.
#' @param lang A BCP 47 tag: the language of the text, for proofing tools
#'   and screen readers.
#' @param noproof `TRUE` takes the run out of spelling and grammar checks.
#' @keywords internal
#' @noRd
doc_text <- function(
  text,
  bold = NULL,
  italic = NULL,
  underline = NULL,
  color = NULL,
  size = NULL,
  font = NULL,
  vert = NULL,
  lang = NULL,
  noproof = NULL
) {
  doc_node(
    list(
      kind = "text",
      text = if (is.character(text)) enc2utf8(text) else text
    ),
    bold = bold,
    italic = italic,
    underline = underline,
    color = color,
    size = size,
    font = font,
    vert = vert,
    lang = lang,
    noproof = noproof
  )
}

#' A line break inside a paragraph
#' @keywords internal
#' @noRd
doc_break <- function() {
  list(kind = "break")
}

#' A tab: the text that follows starts at the next stop of the paragraph
#' @keywords internal
#' @noRd
doc_tab <- function() {
  list(kind = "tab")
}

#' A value the reader application computes
#'
#' @param type `"page"` (the number of the page), `"pages"` (the number of
#'   pages), `"pageref"` (the page of the anchor `target`) or `"running"`
#'   (the text of the nearest paragraph of the style `style`, for a running
#'   header).
#' @keywords internal
#' @noRd
doc_field <- function(
  type,
  target = NULL,
  style = NULL,
  bold = NULL,
  italic = NULL,
  color = NULL,
  size = NULL,
  font = NULL,
  lang = NULL,
  noproof = NULL
) {
  doc_node(
    list(kind = "field", type = type),
    target = target,
    style = style,
    bold = bold,
    italic = italic,
    color = color,
    size = size,
    font = font,
    lang = lang,
    noproof = noproof
  )
}

#' A link to a web address
#' @keywords internal
#' @noRd
doc_link <- function(url, runs) {
  list(
    kind = "link",
    url = if (is.character(url)) enc2utf8(url) else url,
    runs = doc_runs(runs)
  )
}

#' A link to an anchor of the document
#' @keywords internal
#' @noRd
doc_ref <- function(target, runs) {
  list(kind = "ref", target = target, runs = doc_runs(runs))
}

#' An image set in the line
#'
#' @param path A PNG or JPEG file.
#' @param alt The text read in place of the image. `""` marks an image
#'   that carries no information.
#' @keywords internal
#' @noRd
doc_image <- function(path, width, height, alt = "") {
  list(
    kind = "image",
    path = path,
    width = width,
    height = height,
    alt = if (is.character(alt)) enc2utf8(alt) else alt
  )
}

#' The format of an image file, read from its first bytes
#' @return `"png"`, `"jpeg"`, or `NA` for anything else and for a file that
#'   does not exist.
#' @keywords internal
#' @noRd
doc_image_type <- function(path) {
  if (!file.exists(path) || dir.exists(path)) {
    return(NA_character_)
  }
  head <- readBin(path, "raw", 8L)
  if (
    identical(head, as.raw(c(0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)))
  ) {
    "png"
  } else if (
    length(head) >= 3L && identical(head[1:3], as.raw(c(0xFF, 0xD8, 0xFF)))
  ) {
    "jpeg"
  } else {
    NA_character_
  }
}

#' The runs of a paragraph, as one flat list of nodes
#'
#' Takes nodes, strings (plain text runs), `NULL` (skipped) and lists of
#' these, nested or not, so that a builder can write
#' `list(a, if (cond) b, more_runs)`. Text runs are normalized on the way:
#' a line break cuts the run in two around a `break` node, a tab becomes a
#' space, the characters XML forbids are dropped and an empty run is left
#' out.
#'
#' @keywords internal
#' @noRd
doc_runs <- function(...) {
  doc_runs_of(list(...))
}

doc_runs_of <- function(x) {
  out <- vector("list", length(x))
  n <- 0L
  for (el in x) {
    if (is.character(el)) {
      for (text in enc2utf8(el)) {
        if (!doc_text_plain(text)) {
          for (piece in doc_text_pieces(list(kind = "text", text = text))) {
            n <- n + 1L
            out[[n]] <- piece
          }
        } else if (nzchar(text)) {
          n <- n + 1L
          out[[n]] <- list(kind = "text", text = text)
        }
      }
    } else if (is.list(el)) {
      kind <- el[["kind"]]
      if (!is.character(kind)) {
        for (piece in doc_runs_of(el)) {
          n <- n + 1L
          out[[n]] <- piece
        }
      } else if (!identical(kind, "text")) {
        n <- n + 1L
        out[[n]] <- el
      } else if (!doc_text_plain(el[["text"]])) {
        for (piece in doc_text_pieces(el)) {
          n <- n + 1L
          out[[n]] <- piece
        }
      } else if (nzchar(el[["text"]])) {
        n <- n + 1L
        out[[n]] <- el
      }
    } else if (!is.null(el)) {
      lssdoc_abort(
        "A run must be a node, a string or a list of them, not {.obj_type_friendly {el}}.",
        class = "lssdoc_bad_document"
      )
    }
  }
  if (n < length(out)) out[seq_len(n)] else out
}

#' Whether a text can enter a paragraph as it is
#'
#' The text is tested as bytes. This runs once for every run of a document,
#' and in R a regular expression costs about a hundred times more than a
#' comparison of bytes. In UTF-8 a byte below 0x80 is always a character of
#' its own, so the control characters are found without decoding the text.
#' @keywords internal
#' @noRd
doc_text_plain <- function(text) {
  if (!(is.character(text) && length(text) == 1L && !is.na(text))) {
    return(FALSE)
  }
  bytes <- charToRaw(text)
  !any(bytes < as.raw(0x20)) &&
    !(any(bytes == as.raw(0xEF)) && length(doc_bytes_nonchar(bytes)) > 0L)
}

#' Normalize a text run that cannot enter a paragraph as it is
#' @return The list of nodes that replaces it.
#' @keywords internal
#' @noRd
doc_text_pieces <- function(x) {
  text <- x[["text"]]
  if (
    !(is.character(text) && length(text) == 1L && !is.na(text)) ||
      !validUTF8(text <- enc2utf8(text))
  ) {
    return(list(x)) # left for doc_check() to report
  }
  bytes <- charToRaw(text)

  # A line break is CR LF, LF or CR: all three become LF.
  cr <- bytes == as.raw(0x0D)
  if (any(cr)) {
    before_lf <- cr & c(bytes[-1L] == as.raw(0x0A), FALSE)
    bytes[cr & !before_lf] <- as.raw(0x0A)
    bytes <- bytes[!before_lf]
  }
  bytes[bytes == as.raw(0x09)] <- as.raw(0x20)
  drop <- bytes < as.raw(0x20) & bytes != as.raw(0x0A)
  drop[doc_bytes_nonchar(bytes)] <- TRUE
  bytes <- bytes[!drop]

  lf <- which(bytes == as.raw(0x0A))
  from <- c(1L, lf + 1L)
  to <- c(lf - 1L, length(bytes))
  out <- vector("list", 2L * length(from))
  n <- 0L
  for (i in seq_along(from)) {
    if (to[i] >= from[i]) {
      piece <- rawToChar(bytes[from[i]:to[i]])
      Encoding(piece) <- "UTF-8"
      x[["text"]] <- piece
      n <- n + 1L
      out[[n]] <- x
    }
    if (i < length(from)) {
      n <- n + 1L
      out[[n]] <- list(kind = "break")
    }
  }
  out[seq_len(n)]
}

#' Where bytes of UTF-8 hold U+FFFE or U+FFFF: EF BF BE and EF BF BF
#' @return The positions of the three bytes of each.
#' @keywords internal
#' @noRd
doc_bytes_nonchar <- function(bytes) {
  lead <- which(bytes == as.raw(0xEF))
  lead <- lead[
    bytes[lead + 1L] == as.raw(0xBF) & bytes[lead + 2L] >= as.raw(0xBE)
  ]
  c(lead, lead + 1L, lead + 2L)
}

# ---- block nodes ----------------------------------------------------------

#' A paragraph
#'
#' @param runs What `doc_runs()` takes.
#' @param style The id of a style of the document.
#' @param level 1 to 9: the paragraph is a heading of that level.
#' @param align `"left"`, `"center"`, `"right"` or `"justify"`.
#' @param indent,hanging Left indent of the paragraph, and how far its
#'   first line starts before it.
#' @param keep_next Stay on the page of the next block.
#' @param keep_lines Do not break across pages.
#' @param rule_below A line under the paragraph (`doc_rule()`).
#' @param tabs A list of `doc_tabstop()`.
#' @param id An anchor, target of `doc_ref()` and of page references.
#' @param dir `"rtl"` for a paragraph written right to left.
#' @param size The size of the text of an empty paragraph: its one line is
#'   as tall as a line of that size, where it would have the default size
#'   of the document. A paragraph that holds text takes its heights from
#'   its runs.
#' @keywords internal
#' @noRd
doc_par <- function(
  runs = NULL,
  style = NULL,
  level = NULL,
  align = NULL,
  space_before = NULL,
  space_after = NULL,
  indent = NULL,
  hanging = NULL,
  keep_next = NULL,
  keep_lines = NULL,
  hyphenate = NULL,
  rule_below = NULL,
  tabs = NULL,
  id = NULL,
  dir = NULL,
  size = NULL
) {
  doc_node(
    list(kind = "par", runs = doc_runs_of(list(runs))),
    style = style,
    level = level,
    align = align,
    space_before = space_before,
    space_after = space_after,
    indent = indent,
    hanging = hanging,
    keep_next = keep_next,
    keep_lines = keep_lines,
    hyphenate = hyphenate,
    rule_below = rule_below,
    tabs = unname(tabs),
    id = id,
    dir = dir,
    size = size
  )
}

#' A line: its width and its color
#' @keywords internal
#' @noRd
doc_rule <- function(width, color) {
  list(width = width, color = color)
}

#' A tab stop
#'
#' @param pos Points from the left margin, or `"end"` for the right edge
#'   of the text. A right-aligned stop is always at `"end"`.
#' @param align `"left"` or `"right"`.
#' @param leader `"none"` or `"dot"`.
#' @keywords internal
#' @noRd
doc_tabstop <- function(pos, align = "left", leader = "none") {
  list(pos = pos, align = align, leader = leader)
}

#' Blocks as one flat list: nodes, strings (plain paragraphs), `NULL`
#' (skipped) and lists of these
#' @keywords internal
#' @noRd
doc_blocks <- function(...) {
  doc_blocks_of(list(...))
}

doc_blocks_of <- function(x) {
  out <- vector("list", length(x))
  n <- 0L
  for (el in x) {
    if (is.character(el)) {
      for (text in el) {
        n <- n + 1L
        out[[n]] <- list(kind = "par", runs = doc_runs_of(list(text)))
      }
    } else if (is.list(el)) {
      if (is.character(el[["kind"]])) {
        n <- n + 1L
        out[[n]] <- el
      } else {
        for (block in doc_blocks_of(el)) {
          n <- n + 1L
          out[[n]] <- block
        }
      }
    } else if (!is.null(el)) {
      lssdoc_abort(
        "A block must be a node, a string or a list of them, not {.obj_type_friendly {el}}.",
        class = "lssdoc_bad_document"
      )
    }
  }
  if (n < length(out)) out[seq_len(n)] else out
}

#' A table
#'
#' @param widths The width of each column of the grid.
#' @param rows A list of `doc_row()`.
#' @param header_rows How many of the first rows repeat on each page. `0`
#'   is the same as none.
#' @param align `"left"` or `"center"`: where the table sits in the page.
#' @param grid The line drawn on every cell edge (`doc_rule()`); none when
#'   absent.
#' @param vlines `FALSE` leaves the horizontal lines only.
#' @param padding Inside each cell: top, right, bottom, left.
#' @keywords internal
#' @noRd
doc_table <- function(
  widths,
  rows,
  header_rows = NULL,
  align = NULL,
  grid = NULL,
  vlines = NULL,
  padding = NULL
) {
  if (isTRUE(header_rows == 0)) {
    header_rows <- NULL
  }
  doc_node(
    list(
      kind = "table",
      widths = widths,
      rows = unname(rows[lengths(rows) > 0L])
    ),
    header_rows = header_rows,
    align = align,
    grid = grid,
    vlines = vlines,
    padding = padding
  )
}

#' A table row
#'
#' @param cells A list of `doc_cell()`; a string stands for a plain cell.
#' @param keep_next Stay on the page of the next row or, for the last row,
#'   of the block that follows the table.
#' @param keep_together Do not break across pages.
#' @param rule_above,rule_below What replaces the grid line on that edge of
#'   the row: a line (`doc_rule()`), or `FALSE` for none. Between two rows
#'   the line the lower one states above it comes first.
#' @param padding Inside the cells of the row, when it differs from the
#'   padding of the table.
#' @keywords internal
#' @noRd
doc_row <- function(
  cells,
  keep_next = NULL,
  keep_together = NULL,
  rule_above = NULL,
  rule_below = NULL,
  padding = NULL
) {
  cells <- as.list(cells)
  cells <- unname(cells[lengths(cells) > 0L])
  for (i in seq_along(cells)) {
    if (is.character(cells[[i]])) {
      cells[[i]] <- doc_cell(cells[[i]])
    }
  }
  doc_node(
    list(kind = "row", cells = cells),
    keep_next = keep_next,
    keep_together = keep_together,
    rule_above = rule_above,
    rule_below = rule_below,
    padding = padding
  )
}

#' The line on each horizontal edge of a table
#'
#' Between two rows the line is the one the lower row states above it, else
#' the one the upper row states below it. Both writers read the edges here,
#' so that they draw the same lines.
#'
#' @param rows The rows of a table.
#' @return A list with one entry more than there are rows, from the top of
#'   the table to its bottom: a rule, `FALSE` for no line, or `NULL` for
#'   the grid of the table.
#' @keywords internal
#' @noRd
doc_table_edges <- function(rows) {
  n <- length(rows)
  edges <- vector("list", n + 1L)
  for (i in seq_len(n)) {
    below <- rows[[i]][["rule_below"]]
    if (!is.null(below)) {
      edges[[i + 1L]] <- below
    }
  }
  for (i in seq_len(n)) {
    above <- rows[[i]][["rule_above"]]
    if (!is.null(above)) {
      edges[[i]] <- above
    }
  }
  edges
}

#' A table cell
#'
#' @param blocks Paragraphs, as `doc_blocks()` takes them. A cell always
#'   holds a paragraph: an empty one is added to an empty cell.
#' @param colspan Number of grid columns the cell covers.
#' @param valign `"top"`, `"center"` or `"bottom"`.
#' @keywords internal
#' @noRd
doc_cell <- function(
  blocks = NULL,
  colspan = NULL,
  fill = NULL,
  valign = NULL,
  id = NULL
) {
  blocks <- doc_blocks_of(list(blocks))
  if (length(blocks) == 0L) {
    blocks <- list(list(kind = "par", runs = list()))
  }
  doc_node(
    list(kind = "cell", blocks = blocks),
    colspan = colspan,
    fill = fill,
    valign = valign,
    id = id
  )
}

#' A vertical gap of an exact height
#'
#' @param keep_next Stay on the page of the next block.
#' @param space_before Points of space before the gap, as before a
#'   paragraph: the larger of it and the space after the paragraph before
#'   wins, and it is dropped at the top of a page. Left out of the node when
#'   it is 0.
#' @keywords internal
#' @noRd
doc_space <- function(height, keep_next = NULL, space_before = 0) {
  doc_node(
    list(kind = "space", height = height),
    keep_next = keep_next,
    space_before = if (!identical(space_before, 0)) space_before
  )
}

#' A page break
#' @keywords internal
#' @noRd
doc_page_break <- function() {
  list(kind = "page_break")
}

# ---- document -------------------------------------------------------------

#' A named paragraph style
#'
#' @param id The identifier paragraphs use. Letters and digits.
#' @param name The name a word processor shows.
#' @param based_on The id of the style this one inherits from.
#' @param level 1 to 9: paragraphs of the style are headings of that level.
#' @param par,run Paragraph and run properties, named as the arguments of
#'   `doc_par()` and `doc_text()`.
#' @keywords internal
#' @noRd
doc_style <- function(
  id,
  name = id,
  based_on = NULL,
  level = NULL,
  par = NULL,
  run = NULL
) {
  doc_node(
    list(kind = "style", id = id, name = name),
    based_on = based_on,
    level = level,
    par = par,
    run = run
  )
}

#' The page: its size, its margins and where header and footer sit
#'
#' @param margin Top, right, bottom, left.
#' @param header,footer Distance of the header and of the footer from the
#'   edge of the page: half an inch unless given.
#' @keywords internal
#' @noRd
doc_page <- function(width, height, margin, header = 36, footer = 36) {
  list(
    kind = "page",
    width = width,
    height = height,
    margin = margin,
    header = header,
    footer = footer
  )
}

#' The strings of a record, as UTF-8
#'
#' A font name or a title typed by a user may come in the encoding of the
#' session. The names of a named vector (the custom properties) are
#' converted with it.
#' @keywords internal
#' @noRd
doc_utf8 <- function(x) {
  if (!is.list(x)) {
    return(x) # left for doc_check() to report
  }
  for (i in seq_along(x)) {
    value <- x[[i]]
    if (is.character(value)) {
      keys <- names(value)
      value <- enc2utf8(value)
      if (!is.null(keys)) {
        names(value) <- enc2utf8(keys)
      }
      x[[i]] <- value
    }
  }
  x
}

#' A document
#'
#' @param blocks The body, as `doc_blocks()` takes it.
#' @param page A `doc_page()`.
#' @param defaults `font_body`, `font_code`, `size`, and optionally
#'   `color`: what a run has when nothing else says.
#' @param meta `title` and `lang` (the language of the document, a BCP 47
#'   tag), and optionally `subject`, `author` and `custom`, a named
#'   character vector of custom properties. The file states nothing else:
#'   no date, no user name.
#' @param styles A list of `doc_style()`.
#' @param header,footer Paragraphs of the running header and footer.
#' @param header_first,footer_first When given, even empty, the first page
#'   has its own header or footer.
#' @param settings `hyphenate` and `update_fields`, both `TRUE` or `FALSE`.
#' @keywords internal
#' @noRd
doc_document <- function(
  blocks,
  page,
  defaults,
  meta,
  styles = NULL,
  header = NULL,
  footer = NULL,
  header_first = NULL,
  footer_first = NULL,
  settings = NULL
) {
  doc <- list(
    kind = "document",
    blocks = doc_blocks_of(list(blocks)),
    page = page,
    defaults = doc_utf8(defaults),
    meta = doc_utf8(meta)
  )
  if (length(styles) > 0L) {
    doc[["styles"]] <- unname(styles)
  }
  # An empty header is kept: on the first page it says "no header here".
  parts <- list(
    header = header,
    footer = footer,
    header_first = header_first,
    footer_first = footer_first
  )
  for (part in names(parts)) {
    if (!is.null(parts[[part]])) {
      doc[[part]] <- doc_blocks_of(list(parts[[part]]))
    }
  }
  if (length(settings) > 0L) {
    doc[["settings"]] <- settings
  }
  doc
}
