# The Typst writer
#
# typst_write() writes a document of the model (R/doc_model.R) as a PDF
# file. The document reaches Typst as data: typst_data() turns it into a
# tree of plain values, typst_json() writes the tree as JSON, and a fixed
# template (inst/typst/lssdoc.typ) lays it out. No text of a document is
# ever read as Typst markup.
#
# The template only draws. What the model leaves open is decided here.
#
# - A style is merged into the paragraphs that name it, and a property
#   that equals the default of the document is left out.
# - Between two paragraphs Word keeps the larger of the space after the
#   first and the space before the second, and so does Typst between two
#   blocks: each block takes its two spaces as they are.
# - The runs of a paragraph are cut at its tabs into segments, each with
#   the stop it runs to. The leader of a stop is drawn like the run that
#   follows the tab, as in the Word file.
# - A language tag gives Typst a language and a region.
# - An image is copied next to the data under a name of ours: Typst reads
#   no file outside its folder.
# - A measure is rounded as the Word writer rounds it. Word counts in
#   twentieths of a point, Typst takes any length: given the same numbers,
#   the two lay out the same page, and a line that fits one by a hair
#   fits the other.

# The standards a PDF can declare, as Typst names them, with their labels.
typst_pdf_standards <- c("ua-1" = "PDF/UA-1")

#' Validate the `pdf_standard` argument: NULL or a standard Typst declares
#' @keywords internal
#' @noRd
lss_validate_pdf_standard <- function(
  pdf_standard,
  call = rlang::caller_env()
) {
  if (is.null(pdf_standard)) {
    return(invisible())
  }
  if (
    !is.character(pdf_standard) ||
      length(pdf_standard) != 1L ||
      is.na(pdf_standard) ||
      !pdf_standard %in% names(typst_pdf_standards)
  ) {
    lssdoc_abort(
      "{.arg pdf_standard} must be {.code NULL} or {.val ua-1}.",
      class = "lssdoc_bad_pdf_standard",
      call = call
    )
  }
  invisible()
}

#' Write a document of the model as a PDF file
#'
#' @param doc A `doc_document()`.
#' @param path Output path.
#' @param standard `NULL`, or a name of `typst_pdf_standards`: the standard
#'   the PDF declares.
#' @return `path`, invisibly.
#' @keywords internal
#' @noRd
typst_write <- function(
  doc,
  path,
  standard = NULL,
  call = rlang::caller_env()
) {
  doc_check(doc)
  tr_check_writable(path, call = call)
  typst <- typst_find(call = call)
  dir <- tempfile("lssdoc-typst-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  data <- typst_data(doc, dir, fonts = typst_fonts(typst))
  typst_warn_fonts(data[["fonts"]])
  json <- typst_json(data)
  writeBin(charToRaw(enc2utf8(json)), file.path(dir, "data.json"))
  file.copy(typst_template(), file.path(dir, "lssdoc.typ"))
  pdf <- typst_compile(typst, dir, standard = standard, call = call)
  tr_save(
    path,
    function(path) {
      if (!file.copy(pdf, path, overwrite = TRUE)) {
        stop("The file could not be copied.", call. = FALSE)
      }
    },
    call = call
  )
}

#' The template that lays out a document
#' @keywords internal
#' @noRd
typst_template <- function() {
  system.file("typst", "lssdoc.typ", package = "lssdoc", mustWork = TRUE)
}

#' Run Typst on the folder that holds the template and the data
#'
#' When a standard is asked and Typst fails, Typst runs once more without
#' it: a PDF then means that the document breaks a rule of the standard.
#'
#' @param dir The folder: `lssdoc.typ`, `data.json` and the images.
#' @param standard `NULL`, or a name of `typst_pdf_standards`.
#' @return The path of the PDF.
#' @keywords internal
#' @noRd
typst_compile <- function(
  typst,
  dir,
  standard = NULL,
  call = rlang::caller_env()
) {
  pdf <- file.path(dir, "lssdoc.pdf")
  run <- function(standard) {
    typst_run(
      typst,
      c(
        "compile",
        "--root",
        shQuote(dir),
        "--diagnostic-format",
        "short",
        if (!is.null(standard)) c("--pdf-standard", standard),
        shQuote(file.path(dir, "lssdoc.typ")),
        shQuote(pdf)
      )
    )
  }
  res <- run(standard)
  status <- res[["status"]]
  if (status == 0L && file.exists(pdf)) {
    return(pdf)
  }
  said <- typst_said(res[["output"]])
  # The lines of Typst reach cli as text: a brace in them is no field.
  shown <- utils::head(said, 5L)
  shown <- stats::setNames(esc(shown), rep("x", length(shown)))
  if (!is.null(standard)) {
    unlink(pdf)
    again <- run(NULL)
    if (again[["status"]] == 0L && file.exists(pdf)) {
      unlink(pdf)
      label <- typst_pdf_standards[[standard]]
      lssdoc_abort(
        c(
          "The document does not meet {label}: the PDF is not written.",
          shown,
          "i" = "Leave {.arg pdf_standard} out to write the PDF without that claim."
        ),
        class = "lssdoc_pdf_standard",
        diagnostics = said,
        call = call,
        .envir = environment()
      )
    }
  }
  lssdoc_abort(
    c(
      "Typst could not lay out the document (exit status {status}).",
      shown,
      "i" = "This is a bug in lssdoc: please report it with the lines above."
    ),
    class = "lssdoc_typst_failed",
    diagnostics = said,
    call = call,
    .envir = environment()
  )
}

#' The lines Typst printed, without the folder of the render
#'
#' The folder is a temporary one and its path names the user of the
#' machine: it has no place in a message that a bug report quotes.
#'
#' @param output The lines, as `typst_run()` returns them.
#' @return The lines that are not empty.
#' @keywords internal
#' @noRd
typst_said <- function(output) {
  said <- output[nzchar(output)]
  sub("^.*[/\\\\](?=lssdoc\\.typ:)", "", said, perl = TRUE)
}

# ---- the document as data ---------------------------------------------------

#' The tree of plain values the template reads
#'
#' Named lists are objects, unnamed lists are arrays, and every other
#' value is a single string, number or flag: what `typst_json()` writes.
#'
#' @param doc A `doc_document()` that passes `doc_check()`.
#' @param dir The folder the images are copied to.
#' @param fonts The font families Typst can use, in lower case, or `NULL`
#'   when they are not known.
#' @keywords internal
#' @noRd
typst_data <- function(doc, dir, fonts = NULL) {
  st <- typst_state(doc, dir)
  page <- doc[["page"]]
  margin <- page[["margin"]]
  meta <- doc[["meta"]]
  defaults <- doc[["defaults"]]

  # With a first page of its own, the header or the footer that is not
  # given stays what it is on the other pages. They are read before the
  # body: they name the styles whose paragraphs a running field repeats.
  first <- !is.null(doc[["header_first"]]) || !is.null(doc[["footer_first"]])
  flows <- list(
    header = doc[["header"]],
    footer = doc[["footer"]],
    header_first = if (first) doc[["header_first"]] %||% doc[["header"]],
    footer_first = if (first) doc[["footer_first"]] %||% doc[["footer"]]
  )
  flows <- lapply(flows[!vapply(flows, is.null, NA)], typst_flow, st = st)

  c(
    list(
      meta = c(
        list(title = meta[["title"]]),
        if (!is.null(meta[["author"]])) list(author = meta[["author"]]),
        if (!is.null(meta[["subject"]])) list(subject = meta[["subject"]]),
        typst_lang(st$tag, st)
      ),
      page = list(
        width = typst_pt(page[["width"]]),
        height = typst_pt(page[["height"]]),
        top = typst_pt(margin[[1L]]),
        right = typst_pt(margin[[2L]]),
        bottom = typst_pt(margin[[3L]]),
        left = typst_pt(margin[[4L]]),
        header = typst_pt(page[["header"]]),
        footer = typst_pt(page[["footer"]])
      ),
      fonts = list(
        body = typst_font(defaults[["font_body"]], fonts),
        code = typst_font(defaults[["font_code"]], fonts, kind = "mono")
      ),
      size = st$size,
      color = st$color,
      hyphenate = st$hyphenate,
      first_page = first
    ),
    flows,
    list(blocks = typst_flow(doc[["blocks"]], st))
  )
}

#' What the conversion keeps at hand
#' @keywords internal
#' @noRd
typst_state <- function(doc, dir) {
  defaults <- doc[["defaults"]]
  st <- new.env(parent = emptyenv())
  st$dir <- dir
  st$size <- typst_size(defaults[["size"]])
  # Without a color of its own the text is black, as Word draws it.
  st$color <- toupper(defaults[["color"]] %||% "#000000")
  st$tag <- doc[["meta"]][["lang"]]
  st$langs <- list()
  st$styles <- typst_styles(doc[["styles"]])
  st$hyphenate <- isTRUE(doc[["settings"]][["hyphenate"]])
  # The styles a running field repeats, and the images copied so far.
  st$running <- character()
  st$images <- character()
  st
}

#' The styles, each with what it takes from the style it is based on
#'
#' @return A list named by id: `par`, `run` and `level`.
#' @keywords internal
#' @noRd
typst_styles <- function(styles) {
  ids <- vapply(styles, \(s) s[["id"]], character(1))
  resolve <- function(i) {
    style <- styles[[i]]
    own <- list(
      par = style[["par"]] %||% list(),
      run = style[["run"]] %||% list(),
      level = style[["level"]]
    )
    based <- style[["based_on"]]
    if (is.null(based)) {
      return(own)
    }
    parent <- resolve(match(based, ids))
    list(
      par = typst_merge(parent[["par"]], own[["par"]]),
      run = typst_merge(parent[["run"]], own[["run"]]),
      level = own[["level"]] %||% parent[["level"]]
    )
  }
  out <- lapply(seq_along(styles), resolve)
  names(out) <- ids
  out
}

#' The fields of `base` with those of `own` over them
#' @keywords internal
#' @noRd
typst_merge <- function(base, own) {
  base[names(own)] <- own
  base
}

# The families with the same metrics as a family of Microsoft, in the order
# they are tried when it is not installed: a text set in one of them breaks
# its lines at the same places.
typst_font_kin <- list(
  calibri = "Carlito",
  cambria = "Caladea",
  arial = c("Liberation Sans", "Arimo"),
  "times new roman" = c("Liberation Serif", "Tinos"),
  "courier new" = c("Liberation Mono", "Cousine")
)

# Where Word puts the baseline in a line of single spacing: the share of
# the font size above it and below it. Typst knows the ascender and the
# descender of a font but not the gap Word adds, so the two are given.
# Measured in the PDF Word makes (dev/native-writers/DESIGN.md).
typst_font_lines <- list(
  calibri = c(top = 0.952, bottom = 0.269),
  carlito = c(top = 0.952, bottom = 0.269),
  consolas = c(top = 0.920, bottom = 0.251)
)

# The families that stand in for a family when neither it nor a family
# with its metrics is installed, by the kind of the family and in the order
# they are tried. Each list ends with a family Typst carries.
typst_font_stand_ins <- list(
  sans = c(
    "Arial",
    "Liberation Sans",
    "Arimo",
    "Helvetica Neue",
    "Helvetica",
    "DejaVu Sans",
    "Noto Sans",
    "Libertinus Serif"
  ),
  serif = c("Times New Roman", "Liberation Serif", "Tinos", "Libertinus Serif"),
  mono = "DejaVu Sans Mono"
)

# Families with serifs whose name does not say so.
typst_font_serifs <- c(
  "baskerville",
  "book antiqua",
  "caladea",
  "cambria",
  "charter",
  "constantia",
  "eb garamond",
  "garamond",
  "georgia",
  "new computer modern",
  "palatino",
  "palatino linotype",
  "times",
  "times new roman",
  "tinos"
)

#' The kind of a font family
#'
#' Read from the name of the family, or from the list of the families with
#' serifs whose name does not say so. A family that is not known is taken
#' for a sans-serif one, as the default font of the documents is.
#'
#' @return `"sans"`, `"serif"` or `"mono"`.
#' @keywords internal
#' @noRd
typst_font_kind <- function(family) {
  name <- tolower(family)
  if (grepl("mono|courier|consol|code", name)) {
    return("mono")
  }
  serif <- name %in% typst_font_serifs
  if (serif || (grepl("serif", name) && !grepl("sans", name))) {
    return("serif")
  }
  "sans"
}

#' A font of the document: its families and the height of its lines
#'
#' The family the theme asks for, or else the first installed family with
#' the same metrics. When none of them is installed, the installed
#' families of the same kind stand in, and `missing` says so.
#'
#' @param family The family the theme asks for.
#' @param fonts The font families Typst can use, in lower case, or `NULL`
#'   when they are not known: Typst then tries them all.
#' @param kind The kind of the family, which chooses the families that
#'   stand in for it.
#' @return A list: `family`, the families to try in order; `top` and
#'   `bottom`, the height of a line above and below the baseline, as shares
#'   of the font size; and `missing`, the families that were looked for,
#'   when none is installed.
#' @keywords internal
#' @noRd
typst_font <- function(family, fonts = NULL, kind = typst_font_kind(family)) {
  wanted <- c(family, typst_font_kin[[tolower(family)]])
  last <- typst_font_stand_ins[[kind]]
  missing <- NULL
  if (is.null(fonts)) {
    use <- unique(c(wanted, last))
  } else {
    use <- wanted[tolower(wanted) %in% fonts]
    if (length(use) == 0L) {
      missing <- wanted
      use <- c(family, last[tolower(last) %in% fonts])
    } else {
      use <- use[[1L]]
    }
  }
  # The lines of a font that stands in for a missing one are not known.
  known <- if (is.null(missing)) typst_font_lines[[tolower(use[[1L]])]]
  lines <- known %||% c(top = 0.93, bottom = 0.27)
  c(
    list(
      family = as.list(use),
      top = lines[["top"]],
      bottom = lines[["bottom"]]
    ),
    if (!is.null(missing)) list(missing = as.list(missing))
  )
}

#' Warn about the fonts of the document that are not installed
#'
#' The warning carries the family that is missing (`font`) and the one the
#' PDF is set in (`used`), `NA` when Typst is left to choose.
#'
#' @param fonts The fonts of `typst_data()`.
#' @keywords internal
#' @noRd
typst_warn_fonts <- function(fonts) {
  for (font in fonts) {
    wanted <- unlist(font[["missing"]])
    if (length(wanted) == 0L) {
      next
    }
    # Ask again at the next render: the font may be installed by then.
    typst_cache$fonts <- NULL
    family <- wanted[[1L]]
    kin <- wanted[-1L]
    used <- unlist(font[["family"]])[-1L]
    used <- if (length(used) > 0L) used[[1L]] else NA_character_
    lssdoc_warn(
      c(
        if (is.na(used)) {
          "The font {.val {family}} is not installed: the PDF is set in another font."
        } else {
          "The font {.val {family}} is not installed: the PDF is set in {.val {used}}."
        },
        if (length(kin) > 0L) {
          c(
            "i" = "A font with the same metrics would do as well, but none is installed: {.val {kin}}."
          )
        },
        "i" = "The lines and the pages of the PDF may differ from those of the Word document.",
        "i" = "Install the font, or choose one that is installed."
      ),
      class = "lssdoc_missing_font",
      font = family,
      used = used,
      call = environment()
    )
  }
  invisible()
}

#' The language and the region Typst takes for a language tag
#'
#' The first subtag is the language. A subtag of two letters after it is
#' the region.
#'
#' @return A list: `lang`, and `region` when the tag has one.
#' @keywords internal
#' @noRd
typst_lang <- function(tag, st) {
  known <- st$langs[[tag]]
  if (!is.null(known)) {
    return(known)
  }
  subtags <- strsplit(tag, "-", fixed = TRUE)[[1L]]
  rest <- subtags[-1L]
  region <- rest[nchar(rest) == 2L & !grepl("[0-9]", rest)]
  out <- c(
    list(lang = tolower(subtags[[1L]])),
    if (length(region) > 0L) list(region = toupper(region[[1L]]))
  )
  st$langs[[tag]] <- out
  out
}

# ---- blocks -----------------------------------------------------------------

#' The blocks of a flow: the body, a header or a footer
#'
#' @return A list of blocks as the template reads them.
#' @keywords internal
#' @noRd
typst_flow <- function(blocks, st) {
  out <- vector("list", length(blocks))
  for (i in seq_along(blocks)) {
    block <- blocks[[i]]
    switch(
      block[["kind"]],
      par = {
        out[[i]] <- typst_par(block, st)
      },
      space = {
        above <- typst_pt(block[["space_before"]] %||% 0)
        out[[i]] <- c(
          list(kind = "space", height = max(0.05, typst_pt(block[["height"]]))),
          if (above > 0) list(above = above),
          if (isTRUE(block[["keep_next"]])) list(sticky = TRUE)
        )
      },
      page_break = {
        out[[i]] <- list(kind = "page_break")
      },
      table = {
        out[[i]] <- typst_table(block, st)
      }
    )
  }
  out
}

#' A table
#'
#' `cols` are the widths of the columns and `pad` the padding of the cells:
#' top, right, bottom, left. A row says what differs from the table: its
#' own `pad`, the line on an edge that is not the grid (`top`, `bottom`: a
#' rule, or `FALSE` for none), `whole` when it must not break. `chain` is
#' the number of rows, the row itself among them, that must share its page.
#' The table is `sticky` when its last row is kept with what follows.
#' @keywords internal
#' @noRd
typst_table <- function(table, st) {
  rows <- table[["rows"]]
  n <- length(rows)
  header <- table[["header_rows"]] %||% 0L
  edges <- doc_table_edges(rows)
  keep <- vapply(rows, \(row) isTRUE(row[["keep_next"]]), logical(1))
  chain <- typst_chains(keep, header)
  out <- vector("list", n)
  for (i in seq_len(n)) {
    row <- rows[[i]]
    pad <- row[["padding"]]
    out[[i]] <- c(
      list(cells = lapply(row[["cells"]], typst_cell, st = st)),
      if (!is.null(pad)) list(pad = as.list(typst_pt(pad))),
      typst_edge("top", edges[[i]]),
      typst_edge("bottom", edges[[i + 1L]]),
      if (isTRUE(row[["keep_together"]])) list(whole = TRUE),
      if (chain[[i]] > 1L) list(chain = chain[[i]])
    )
  }
  c(
    list(
      kind = "table",
      cols = as.list(typst_pt(table[["widths"]])),
      pad = as.list(typst_pt(table[["padding"]] %||% c(0, 0, 0, 0)))
    ),
    if (header > 0L) list(header = header),
    if (!is.null(table[["grid"]])) list(grid = typst_rule(table[["grid"]])),
    if (isFALSE(table[["vlines"]])) list(vlines = FALSE),
    if (identical(table[["align"]], "center")) list(align = "center"),
    if (keep[[n]]) list(sticky = TRUE),
    list(rows = out)
  )
}

typst_cell <- function(cell, st) {
  span <- cell[["colspan"]] %||% 1L
  valign <- cell[["valign"]] %||% "top"
  c(
    list(blocks = typst_flow(cell[["blocks"]], st)),
    if (span > 1L) list(span = span),
    if (!is.null(cell[["fill"]])) list(fill = cell[["fill"]]),
    if (valign != "top") list(valign = valign),
    if (!is.null(cell[["id"]])) list(id = cell[["id"]])
  )
}

#' A rule, its width on the eighth of a point as the Word file holds it
#' @keywords internal
#' @noRd
typst_rule <- function(rule) {
  list(width = round(8 * rule[["width"]]) / 8, color = rule[["color"]])
}

#' The line on an edge of a row, under the name `side`
#'
#' @param edge A rule, `FALSE` for no line, or `NULL` for the grid, which
#'   the row does not state.
#' @keywords internal
#' @noRd
typst_edge <- function(side, edge) {
  if (is.null(edge)) {
    return(NULL)
  }
  out <- list(if (isFALSE(edge)) FALSE else typst_rule(edge))
  names(out) <- side
  out
}

#' The rows that must share a page
#'
#' A row kept with the next starts a chain that runs to the first row that
#' is not, that row included. The header rows and the others make chains
#' apart.
#'
#' @param keep Whether each row is kept with the next.
#' @param header The number of header rows.
#' @return For each row, the length of the chain it starts, or 0.
#' @keywords internal
#' @noRd
typst_chains <- function(keep, header) {
  n <- length(keep)
  out <- integer(n)
  i <- 1L
  while (i <= n) {
    last <- if (i <= header) header else n
    j <- i
    while (j < last && keep[[j]]) {
      j <- j + 1L
    }
    if (j > i) {
      out[[i]] <- j - i + 1L
    }
    i <- j + 1L
  }
  out
}

#' A paragraph
#' @keywords internal
#' @noRd
typst_par <- function(par, st) {
  id <- par[["style"]]
  style <- if (!is.null(id)) st$styles[[id]]
  props <- if (is.null(style)) par else typst_merge(style[["par"]], par)
  base <- style[["run"]]

  # The runs, cut at each tab.
  runs <- par[["runs"]]
  segs <- list()
  seg <- list()
  tabs <- integer()
  for (i in seq_along(runs)) {
    run <- runs[[i]]
    if (run[["kind"]] == "tab") {
      segs[[length(segs) + 1L]] <- seg
      seg <- list()
      tabs <- c(tabs, i)
    } else if (run[["kind"]] == "break") {
      seg[[length(seg) + 1L]] <- typst_break(runs, i, base, st)
    } else {
      seg[[length(seg) + 1L]] <- typst_inline(run, base, st)
    }
  }
  segs[[length(segs) + 1L]] <- seg

  indent <- typst_pt(props[["indent"]] %||% 0)
  hanging <- typst_pt(props[["hanging"]] %||% 0)
  start <- indent - hanging
  above <- typst_pt(props[["space_before"]] %||% 0)
  below <- typst_pt(props[["space_after"]] %||% 0)
  align <- props[["align"]]
  hyphenate <- props[["hyphenate"]] %||% st$hyphenate
  level <- par[["level"]] %||% style[["level"]]
  rule <- props[["rule_below"]]

  c(
    list(kind = "par", segs = segs),
    if (length(tabs) > 0L) {
      list(stops = typst_stops(props, runs, tabs, start, base, st))
    },
    if (above > 0) list(above = above),
    if (below > 0) list(below = below),
    if (!is.null(align) && align != "left") list(align = align),
    if (start > 0) list(start = start),
    if (hanging > 0) list(hang = hanging),
    if (isTRUE(props[["keep_next"]])) list(sticky = TRUE),
    if (isTRUE(props[["keep_lines"]])) list(whole = TRUE),
    if (hyphenate != st$hyphenate) list(hyphenate = hyphenate),
    if (!is.null(rule)) {
      list(
        rule = list(
          width = round(8 * rule[["width"]]) / 8,
          color = rule[["color"]]
        )
      )
    },
    if (!is.null(par[["id"]])) list(id = par[["id"]]),
    if (!is.null(level)) list(level = level),
    if (!is.null(id) && id %in% st$running) {
      list(mark = id, mark_text = typst_plain(runs))
    },
    if (identical(par[["dir"]], "rtl")) list(rtl = TRUE),
    if (length(runs) == 0L && !is.null(par[["size"]])) {
      list(size = par[["size"]])
    },
    if (length(runs) > 0L && runs[[length(runs)]][["kind"]] == "break") {
      list(tail = typst_tail(runs, base, st))
    }
  )
}

#' The look of the line after a trailing line break
#'
#' In Word the mark of a paragraph that ends with a line break sits on a
#' line of its own, as tall as the mark. The mark takes its size and its
#' font from the last run that has a look (`docx_inline()`), or else from
#' the style. Typst draws nothing after that break: the template draws the
#' line, a zero-width space at the size and in the font given here.
#'
#' @param base The run properties of the style of the paragraph, or `NULL`.
#' @return A list: `size`, and `font` when it is the code font.
#' @keywords internal
#' @noRd
typst_tail <- function(runs, base, st) {
  typst_line_look(typst_last_run(runs), base, st)
}

#' A line break, with the look of its line when it stands alone on it
#'
#' In Word a line that holds only a line break is as tall as the break,
#' which takes its size and its font from the run before it, or from the
#' run after it when none comes before (`docx_inline()`). Typst gives such
#' a line the height of the default text: the template draws a zero-width
#' space before the break, at the size and in the font given here.
#'
#' @param at The position of the break among `runs`.
#' @return The data of the break, with `line` when the break starts the
#'   paragraph or follows another break.
#' @keywords internal
#' @noRd
typst_break <- function(runs, at, base, st) {
  if (at > 1L && runs[[at - 1L]][["kind"]] != "break") {
    return(list(kind = "break"))
  }
  near <- typst_last_run(runs[seq_len(at - 1L)]) %||% typst_next_run(runs, at)
  list(kind = "break", line = typst_line_look(near, base, st))
}

#' The size and the font of a line that holds no text
#' @param run The run the line takes them from, or `NULL` for the style.
#' @return A list: `size`, and `font` when it is the code font.
#' @keywords internal
#' @noRd
typst_line_look <- function(run, base, st) {
  look <- typst_look(run %||% list(), base, st)
  c(
    list(size = look[["size"]] %||% st$size),
    if (!is.null(look[["font"]])) list(font = "code")
  )
}

#' The last run that has a look of its own, as `docx_inline()` finds it
#' @return A run of text or a field, or `NULL`.
#' @keywords internal
#' @noRd
typst_last_run <- function(runs) {
  for (run in rev(runs)) {
    kind <- run[["kind"]]
    if (kind == "text" || kind == "field") {
      return(run)
    }
    if (kind == "link" || kind == "ref") {
      inner <- typst_last_run(run[["runs"]])
      if (!is.null(inner)) {
        return(inner)
      }
    }
  }
  NULL
}

#' The stop each tab of a paragraph runs to
#'
#' The stops of a paragraph are its hanging indent, when it has one, then
#' those it names. A tab runs to the next of them.
#'
#' @param tabs The positions of the tabs among `runs`.
#' @param start Where the first line starts, from the left margin.
#' @return A list with one entry for each tab: `width`, the room from the
#'   start of the segment to a left stop, or `end` for the stop at the
#'   right edge. A stop with a leader has `dots` and the look of the run
#'   after the tab.
#' @keywords internal
#' @noRd
typst_stops <- function(props, runs, tabs, start, base, st) {
  stops <- c(
    if ((props[["hanging"]] %||% 0) > 0) {
      list(list(pos = typst_pt(props[["indent"]])))
    },
    props[["tabs"]]
  )
  out <- vector("list", length(tabs))
  from <- start
  for (i in seq_along(tabs)) {
    stop <- stops[[i]]
    pos <- stop[["pos"]]
    if (identical(pos, "end")) {
      out[[i]] <- c(
        list(end = TRUE),
        if (identical(stop[["leader"]], "dot")) {
          c(
            list(dots = TRUE),
            typst_look(typst_next_run(runs, tabs[[i]]), base, st)
          )
        }
      )
    } else {
      pos <- typst_pt(pos)
      out[[i]] <- list(width = pos - from)
      from <- pos
    }
  }
  out
}

#' The first run after a tab that has a look of its own
#' @return A run of text or a field, or `NULL`.
#' @keywords internal
#' @noRd
typst_next_run <- function(runs, at) {
  for (run in runs[seq_along(runs) > at]) {
    kind <- run[["kind"]]
    if (kind == "text" || kind == "field") {
      return(run)
    }
    if (kind == "link" || kind == "ref") {
      inner <- typst_next_run(run[["runs"]], 0L)
      if (!is.null(inner)) {
        return(inner)
      }
    }
  }
  NULL
}

#' The text of runs, as a running header repeats it
#' @keywords internal
#' @noRd
typst_plain <- function(runs) {
  paste(
    vapply(
      runs,
      function(run) {
        switch(
          run[["kind"]],
          text = run[["text"]],
          tab = ,
          `break` = " ",
          link = ,
          ref = typst_plain(run[["runs"]]),
          ""
        )
      },
      character(1)
    ),
    collapse = ""
  )
}

# ---- runs -------------------------------------------------------------------

#' A run
#'
#' @param base The run properties of the style of the paragraph, or `NULL`.
#' @keywords internal
#' @noRd
typst_inline <- function(run, base, st) {
  switch(
    run[["kind"]],
    text = c(
      list(kind = "text", text = run[["text"]]),
      typst_look(run, base, st)
    ),
    `break` = list(kind = "break"),
    field = {
      type <- run[["type"]]
      if (type == "running") {
        st$running <- union(st$running, run[["style"]])
      }
      c(
        list(kind = "field", type = type),
        if (!is.null(run[["target"]])) list(target = run[["target"]]),
        if (!is.null(run[["style"]])) list(style = run[["style"]]),
        typst_look(run, base, st)
      )
    },
    link = list(
      kind = "link",
      url = run[["url"]],
      runs = lapply(run[["runs"]], typst_inline, base = base, st = st)
    ),
    ref = list(
      kind = "ref",
      target = run[["target"]],
      runs = lapply(run[["runs"]], typst_inline, base = base, st = st)
    ),
    image = typst_image(run, st)
  )
}

#' The look of a run: what differs from the default text of the document
#'
#' @param run A run of text or a field, or `NULL`.
#' @return A list of the fields the template reads: `bold`, `italic`,
#'   `underline`, `color`, `size`, `font`, `vert`, `lang`, `region`.
#' @keywords internal
#' @noRd
typst_look <- function(run, base, st) {
  if (is.null(run)) {
    return(list())
  }
  bold <- run[["bold"]] %||% base[["bold"]]
  italic <- run[["italic"]] %||% base[["italic"]]
  underline <- run[["underline"]] %||% base[["underline"]]
  color <- run[["color"]] %||% base[["color"]]
  size <- run[["size"]] %||% base[["size"]]
  if (!is.null(size)) {
    size <- typst_size(size)
  }
  font <- run[["font"]] %||% base[["font"]]
  lang <- run[["lang"]]
  c(
    if (isTRUE(bold)) list(bold = TRUE),
    if (isTRUE(italic)) list(italic = TRUE),
    if (isTRUE(underline)) list(underline = TRUE),
    if (!is.null(color) && toupper(color) != st$color) list(color = color),
    if (!is.null(size) && size != st$size) list(size = size),
    if (identical(font, "code")) list(font = "code"),
    if (!is.null(run[["vert"]])) list(vert = run[["vert"]]),
    if (!is.null(lang) && lang != st$tag) typst_lang(lang, st)
  )
}

#' An image, copied into the folder Typst reads
#' @keywords internal
#' @noRd
typst_image <- function(image, st) {
  path <- image[["path"]]
  name <- st$images[path]
  if (is.na(name)) {
    name <- sprintf(
      "image-%d.%s",
      length(st$images) + 1L,
      if (doc_image_type(path) == "png") "png" else "jpg"
    )
    file.copy(path, file.path(st$dir, name))
    st$images[[path]] <- name
  }
  list(
    kind = "image",
    path = unname(name),
    width = image[["width"]],
    height = image[["height"]],
    alt = image[["alt"]]
  )
}

# ---- measures ---------------------------------------------------------------

#' A measure as the Word file holds it: on the twentieth of a point
#' @keywords internal
#' @noRd
typst_pt <- function(x) {
  docx_twips(x) / 20
}

#' A font size as the Word file holds it: on the half point
#' @keywords internal
#' @noRd
typst_size <- function(x) {
  round(2 * x) / 2
}

# ---- JSON -------------------------------------------------------------------

#' Write a tree of plain values as JSON
#'
#' A named list is an object, an unnamed list an array, and anything else
#' a single string, number or flag. Text is written as it is, in UTF-8:
#' only the quote and the backslash are escaped, since a document holds no
#' control character.
#'
#' @return One string.
#' @keywords internal
#' @noRd
typst_json <- function(x) {
  if (is.list(x)) {
    if (length(x) == 0L) {
      return("[]")
    }
    items <- vapply(x, typst_json, character(1), USE.NAMES = FALSE)
    keys <- names(x)
    if (is.null(keys)) {
      paste0("[", paste0(items, collapse = ","), "]")
    } else {
      paste0("{", paste0("\"", keys, "\":", items, collapse = ","), "}")
    }
  } else if (is.character(x)) {
    if (grepl("\\", x, fixed = TRUE)) {
      x <- gsub("\\", "\\\\", x, fixed = TRUE)
    }
    if (grepl("\"", x, fixed = TRUE)) {
      x <- gsub("\"", "\\\"", x, fixed = TRUE)
    }
    paste0("\"", x, "\"")
  } else if (is.logical(x)) {
    if (x) "true" else "false"
  } else {
    # Four decimals, without the zeros at the end. sprintf() writes a
    # point whatever the decimal mark of the session (`OutDec`), which
    # as.character() follows.
    sub("\\.?0+$", "", sprintf("%.4f", x))
  }
}
