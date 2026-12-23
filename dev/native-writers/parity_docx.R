# Say whether two .docx files state the same document, by reading their
# XML. No Word, no LibreOffice.
#
# Command line, from the repository root:
#   Rscript dev/native-writers/parity_docx.R old.docx new.docx
#     [--from TEXT] [--to TEXT] [--max N] [--ignore a,b,c]
# prints the differences grouped by kind (at most N examples per kind,
# default 5) and ends with "SAME" or "DIFFERENT: <n> differences in <k>
# kinds". Exit status 0 when the same, 1 when different, 2 on error.
#
# --from TEXT, --to TEXT: compare only the body items from the first
#   top-level paragraph whose text is TEXT (exact, after trimming) up to,
#   not including, the first later paragraph whose text is the --to text.
#   No-break spaces count as plain spaces. When several paragraphs match,
#   one with a bookmark wins, else one without an internal link (so a
#   heading wins over its entry in the table of contents), else the first.
#   Each bound is reported on stderr. Headers and footers are then not
#   compared.
# --ignore: drop kinds from the report. A token matches a whole kind
#   ("run.lang"), its property ("lang", "noproof") or its family ("run").
#
# From R: source("dev/native-writers/parity_docx.R") only defines
# parity_docx() and its helpers. Needs xml2 and base R.
#
# What is compared, after resolving each value through the document
# defaults, the table style, the paragraph style and the character style
# (so a stated value and an inherited one compare equal):
#   run       text, font, size, bold, italic, underline, strike, caps,
#             color, vertical alignment, language, noProof, link
#   paragraph alignment, spacing (before, after, line), indents (left,
#             right, first line: negative means hanging), keep with next,
#             keep lines, outline level, top and bottom border, tab stops,
#             numbering, bookmarks, page break; for an empty paragraph,
#             the size of its mark (it sets the height of the line)
#   table     column widths, alignment
#   row       repeating header, cannot split, height
#   cell      grid span, vertical merge, fill, vertical alignment, four
#             borders (after resolving cell edges against table borders
#             and the neighbor cell), effective padding
#   section   page size and orientation, margins, break type, title page
# Lengths are in points and compare with a tolerance of 0.5 pt.

ns_parity <- c(
  w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main",
  r = "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
  wp = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing",
  a = "http://schemas.openxmlformats.org/drawingml/2006/main",
  rel = "http://schemas.openxmlformats.org/package/2006/relationships"
)

PARITY_TOL <- 0.5

# Folder of this script, found when it is run by Rscript or sourced.
.parity_docx_script_dir <- local({
  dir <- NA_character_
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  if (length(file_arg) == 1L) {
    dir <- dirname(normalizePath(
      sub("^--file=", "", file_arg),
      winslash = "/",
      mustWork = FALSE
    ))
  }
  for (f in rev(sys.frames())) {
    if (exists("ofile", envir = f, inherits = FALSE)) {
      ofile <- get("ofile", envir = f, inherits = FALSE)
      if (is.character(ofile) && length(ofile) == 1L) {
        dir <- dirname(normalizePath(ofile, winslash = "/", mustWork = FALSE))
        break
      }
    }
  }
  dir
})

# Package root: from the script folder, else up from the working directory.
.parity_docx_root <- function() {
  is_root <- function(d) {
    desc <- file.path(d, "DESCRIPTION")
    file.exists(desc) && any(grepl("^Package: lssdoc$", readLines(desc, 1L)))
  }
  starts <- c(.parity_docx_script_dir, getwd())
  for (d in starts[!is.na(starts)]) {
    d <- normalizePath(d, winslash = "/", mustWork = FALSE)
    repeat {
      if (is_root(d)) {
        return(d)
      }
      up <- dirname(d)
      if (identical(up, d)) {
        break
      }
      d <- up
    }
  }
  NA_character_
}

# A path as given, else relative to the package root.
.pd_path <- function(p) {
  if (file.exists(p)) {
    return(p)
  }
  root <- .parity_docx_root()
  if (!is.na(root) && file.exists(file.path(root, p))) {
    return(file.path(root, p))
  }
  stop("file not found: ", p, call. = FALSE)
}

# ---- small XML helpers ------------------------------------------------

.pd_has <- function(x) !inherits(x, "xml_missing") && length(x) > 0L
.pd_first <- function(node, xpath) xml2::xml_find_first(node, xpath, ns_parity)
.pd_all <- function(node, xpath) xml2::xml_find_all(node, xpath, ns_parity)
.pd_attr <- function(node, name) {
  xml2::xml_attr(node, paste0("w:", name), ns = ns_parity)
}
.pd_kids <- function(node) {
  if (!.pd_has(node)) {
    return(list())
  }
  xml2::xml_children(node)
}

# On/off properties: no w:val means on.
.pd_on <- function(node) {
  v <- .pd_attr(node, "val")
  is.na(v) || !(tolower(v) %in% c("0", "false", "off", "none"))
}

# Twentieths of a point to points; NA stays NA.
.pd_tw <- function(x) suppressWarnings(as.numeric(x)) / 20

# A border element as "style width color", "none", or NA when absent.
# Widths (w:sz) are in eighths of a point.
.pd_border <- function(node) {
  if (!.pd_has(node)) {
    return(NA_character_)
  }
  v <- .pd_attr(node, "val")
  if (is.na(v) || v %in% c("none", "nil")) {
    return("none")
  }
  sz <- suppressWarnings(as.numeric(.pd_attr(node, "sz")))
  if (is.na(sz)) {
    sz <- 2
  }
  col <- toupper(.pd_attr(node, "color"))
  if (is.na(col)) {
    col <- "AUTO"
  }
  sprintf("%s %gpt %s", v, sz / 8, col)
}

.pd_bweight <- function(b) {
  if (is.na(b) || b == "none") {
    return(0)
  }
  as.numeric(sub("pt$", "", strsplit(b, " ", fixed = TRUE)[[1]][2]))
}

# Which of two facing borders shows: a missing one gives way, else the
# wider wins, else the first (upper or left) one.
.pd_bwin <- function(a, b) {
  if (is.na(a) || a == "none") {
    return(if (is.na(b)) "none" else b)
  }
  if (is.na(b) || b == "none") {
    return(a)
  }
  if (.pd_bweight(b) > .pd_bweight(a)) b else a
}

# ---- reading the package ----------------------------------------------

.pd_rels <- function(tmp, part) {
  f <- file.path(tmp, dirname(part), "_rels", paste0(basename(part), ".rels"))
  if (!file.exists(f)) {
    return(data.frame(
      id = character(),
      type = character(),
      target = character()
    ))
  }
  x <- xml2::read_xml(f)
  r <- xml2::xml_find_all(x, "rel:Relationship", ns_parity)
  target <- xml2::xml_attr(r, "Target")
  mode <- xml2::xml_attr(r, "TargetMode")
  internal <- is.na(mode) | mode != "External"
  base <- dirname(part)
  target[internal] <- ifelse(
    startsWith(target[internal], "/"),
    sub("^/", "", target[internal]),
    if (base == ".") target[internal] else file.path(base, target[internal])
  )
  data.frame(
    id = xml2::xml_attr(r, "Id"),
    type = sub(".*/", "", xml2::xml_attr(r, "Type")),
    target = target,
    internal = internal,
    stringsAsFactors = FALSE
  )
}

.pd_read_docx <- function(path) {
  tmp <- tempfile("parity_")
  dir.create(tmp)
  on.exit(unlink(tmp, recursive = TRUE))
  utils::unzip(path, exdir = tmp)
  read <- function(part) {
    f <- file.path(tmp, part)
    if (length(part) == 1L && !is.na(part) && file.exists(f)) {
      xml2::read_xml(f)
    } else {
      NULL
    }
  }
  top <- .pd_rels(tmp, "")
  main <- top$target[top$type == "officeDocument"][1]
  if (is.na(main)) {
    main <- "word/document.xml"
  }
  main <- sub("^\\./", "", main)
  rels <- .pd_rels(tmp, main)
  one <- function(type) rels$target[rels$type == type][1]
  hf <- rels[rels$type %in% c("header", "footer"), ]
  parts <- list()
  for (i in seq_len(nrow(hf))) {
    parts[[hf$id[i]]] <- read(hf$target[i])
  }
  list(
    doc = read(main),
    styles = read(one("styles")),
    theme = read(one("theme")),
    numbering = read(one("numbering")),
    rels = rels,
    parts = parts
  )
}

# ---- styles -----------------------------------------------------------

.pd_style_table <- function(x) {
  out <- list(
    styles = list(),
    default_par = NA_character_,
    default_tbl = NA_character_,
    dd_rpr = NULL,
    dd_ppr = NULL
  )
  if (is.null(x)) {
    return(out)
  }
  for (s in .pd_all(x, "w:style")) {
    id <- .pd_attr(s, "styleId")
    type <- .pd_attr(s, "type")
    get <- function(n) {
      v <- .pd_first(s, n)
      if (.pd_has(v)) v else NULL
    }
    out$styles[[id]] <- list(
      type = type,
      name = .pd_attr(.pd_first(s, "w:name"), "val"),
      based = .pd_attr(.pd_first(s, "w:basedOn"), "val"),
      ppr = get("w:pPr"),
      rpr = get("w:rPr"),
      tblpr = get("w:tblPr"),
      tcpr = get("w:tcPr")
    )
    if (identical(.pd_attr(s, "default"), "1")) {
      if (identical(type, "paragraph")) {
        out$default_par <- id
      }
      if (identical(type, "table")) out$default_tbl <- id
    }
  }
  rpr <- .pd_first(x, "w:docDefaults/w:rPrDefault/w:rPr")
  ppr <- .pd_first(x, "w:docDefaults/w:pPrDefault/w:pPr")
  if (.pd_has(rpr)) {
    out$dd_rpr <- rpr
  }
  if (.pd_has(ppr)) {
    out$dd_ppr <- ppr
  }
  out
}

# Style ids from the farthest ancestor down to id.
.pd_chain <- function(sty, id) {
  out <- character()
  while (!is.na(id) && !is.null(sty$styles[[id]]) && length(out) < 30L) {
    if (id %in% out) {
      break
    }
    out <- c(id, out)
    id <- sty$styles[[id]]$based
  }
  out
}

.pd_theme_fonts <- function(theme) {
  if (is.null(theme)) {
    return(c(major = NA_character_, minor = NA_character_))
  }
  f <- function(w) {
    xml2::xml_attr(
      xml2::xml_find_first(
        theme,
        paste0(".//a:", w, "Font/a:latin"),
        ns_parity
      ),
      "typeface"
    )
  }
  c(major = f("major"), minor = f("minor"))
}

.pd_numbering <- function(x) {
  if (is.null(x)) {
    return(list())
  }
  abs <- list()
  for (a in .pd_all(x, "w:abstractNum")) {
    lv <- list()
    for (l in .pd_all(a, "w:lvl")) {
      lv[[.pd_attr(l, "ilvl")]] <- sprintf(
        "%s \"%s\"",
        .pd_attr(.pd_first(l, "w:numFmt"), "val"),
        .pd_attr(.pd_first(l, "w:lvlText"), "val")
      )
    }
    abs[[.pd_attr(a, "abstractNumId")]] <- lv
  }
  out <- list()
  for (n in .pd_all(x, "w:num")) {
    a <- .pd_attr(.pd_first(n, "w:abstractNumId"), "val")
    if (!is.na(a) && !is.null(abs[[a]])) out[[.pd_attr(n, "numId")]] <- abs[[a]]
  }
  out
}

# ---- run and paragraph properties ------------------------------------

# Values with no style and no defaults: what Word uses.
.pd_rpr0 <- list(
  font = "Times New Roman",
  size = 10,
  bold = FALSE,
  italic = FALSE,
  underline = "none",
  strike = FALSE,
  caps = FALSE,
  color = "000000",
  vert = "baseline",
  lang = "(none)",
  noproof = FALSE,
  link = NA_character_
)

.pd_apply_rpr <- function(p, rpr, ctx) {
  for (k in .pd_kids(rpr)) {
    nm <- xml2::xml_name(k)
    if (nm == "rFonts") {
      # A theme font wins over a named one stated on the same element.
      th <- .pd_attr(k, "asciiTheme")
      f <- .pd_attr(k, "ascii")
      if (is.na(f)) {
        f <- .pd_attr(k, "hAnsi")
      }
      if (!is.na(th)) {
        tf <- ctx$theme[if (startsWith(th, "major")) "major" else "minor"]
        p$font <- if (is.na(tf)) paste0("theme:", th) else unname(tf)
      } else if (!is.na(f)) {
        p$font <- f
      }
    } else if (nm == "b") {
      p$bold <- .pd_on(k)
    } else if (nm == "i") {
      p$italic <- .pd_on(k)
    } else if (nm == "strike") {
      p$strike <- .pd_on(k)
    } else if (nm == "caps") {
      p$caps <- .pd_on(k)
    } else if (nm == "noProof") {
      p$noproof <- .pd_on(k)
    } else if (nm == "u") {
      v <- .pd_attr(k, "val")
      p$underline <- if (is.na(v)) "single" else v
    } else if (nm == "sz") {
      v <- suppressWarnings(as.numeric(.pd_attr(k, "val")))
      if (!is.na(v)) p$size <- v / 2
    } else if (nm == "color") {
      # "auto" is black on the white pages these documents use.
      v <- toupper(.pd_attr(k, "val"))
      if (!is.na(v)) p$color <- if (v == "AUTO") "000000" else v
    } else if (nm == "vertAlign") {
      v <- .pd_attr(k, "val")
      if (!is.na(v)) p$vert <- v
    } else if (nm == "lang") {
      v <- .pd_attr(k, "val")
      if (!is.na(v)) p$lang <- v
    }
  }
  p
}

.pd_ppr0 <- list(
  align = "left",
  before = 0,
  after = 0,
  line = "auto 1",
  left = 0,
  right = 0,
  first = 0,
  keep_next = FALSE,
  keep_lines = FALSE,
  page_break_before = FALSE,
  outline = 9L,
  border_top = "none",
  border_bottom = "none",
  tabs = character(),
  num_id = NA_character_,
  ilvl = "0"
)

.pd_apply_ppr <- function(p, ppr) {
  for (k in .pd_kids(ppr)) {
    nm <- xml2::xml_name(k)
    if (nm == "jc") {
      v <- .pd_attr(k, "val")
      p$align <- switch(
        v,
        start = "left",
        end = "right",
        distribute = "both",
        v
      )
    } else if (nm == "spacing") {
      b <- .pd_tw(.pd_attr(k, "before"))
      a <- .pd_tw(.pd_attr(k, "after"))
      l <- suppressWarnings(as.numeric(.pd_attr(k, "line")))
      rule <- .pd_attr(k, "lineRule")
      if (!is.na(b)) {
        p$before <- b
      }
      if (!is.na(a)) {
        p$after <- a
      }
      if (!is.na(l)) {
        # Auto line spacing is in 240ths of a line, the others in twips.
        p$line <- if (is.na(rule) || rule == "auto") {
          sprintf("auto %g", round(l / 240, 3))
        } else {
          sprintf("%s %gpt", rule, l / 20)
        }
      }
    } else if (nm == "ind") {
      l <- .pd_tw(.pd_attr(k, "left"))
      if (is.na(l)) {
        l <- .pd_tw(.pd_attr(k, "start"))
      }
      r <- .pd_tw(.pd_attr(k, "right"))
      if (is.na(r)) {
        r <- .pd_tw(.pd_attr(k, "end"))
      }
      fl <- .pd_tw(.pd_attr(k, "firstLine"))
      h <- .pd_tw(.pd_attr(k, "hanging"))
      if (!is.na(l)) {
        p$left <- l
      }
      if (!is.na(r)) {
        p$right <- r
      }
      if (!is.na(fl)) {
        p$first <- fl
      }
      if (!is.na(h)) p$first <- -h # hanging wins over firstLine
    } else if (nm == "keepNext") {
      p$keep_next <- .pd_on(k)
    } else if (nm == "keepLines") {
      p$keep_lines <- .pd_on(k)
    } else if (nm == "pageBreakBefore") {
      p$page_break_before <- .pd_on(k)
    } else if (nm == "outlineLvl") {
      p$outline <- as.integer(.pd_attr(k, "val"))
    } else if (nm == "pBdr") {
      for (e in c("top", "bottom")) {
        b <- .pd_border(.pd_first(k, paste0("w:", e)))
        if (!is.na(b)) p[[paste0("border_", e)]] <- b
      }
    } else if (nm == "tabs") {
      # Tabs add to those of the style; a "clear" tab removes one.
      for (t in .pd_all(k, "w:tab")) {
        pos <- .pd_attr(t, "pos")
        v <- .pd_attr(t, "val")
        if (identical(v, "clear")) {
          p$tabs <- p$tabs[names(p$tabs) != pos]
        } else {
          ld <- .pd_attr(t, "leader")
          p$tabs[pos] <- sprintf(
            "%s %gpt%s",
            v,
            round(.pd_tw(pos) * 2) / 2,
            if (is.na(ld) || ld == "none") "" else paste0(" ", ld)
          )
        }
      }
    } else if (nm == "numPr") {
      id <- .pd_attr(.pd_first(k, "w:numId"), "val")
      lv <- .pd_attr(.pd_first(k, "w:ilvl"), "val")
      if (!is.na(id)) {
        p$num_id <- id
      }
      if (!is.na(lv)) p$ilvl <- lv
    }
  }
  p
}

# Paragraph and run properties a paragraph starts from: document
# defaults, then the table style, then the paragraph style.
.pd_base <- function(ctx, tbl_style, par_style) {
  key <- paste(tbl_style, par_style, sep = "|")
  hit <- ctx$cache[[key]]
  if (!is.null(hit)) {
    return(hit)
  }
  sty <- ctx$sty
  pp <- .pd_ppr0
  rp <- .pd_rpr0
  if (!is.null(sty$dd_ppr)) {
    pp <- .pd_apply_ppr(pp, sty$dd_ppr)
  }
  if (!is.null(sty$dd_rpr)) {
    rp <- .pd_apply_rpr(rp, sty$dd_rpr, ctx)
  }
  for (id in c(.pd_chain(sty, tbl_style), .pd_chain(sty, par_style))) {
    s <- sty$styles[[id]]
    if (!is.null(s$ppr)) {
      pp <- .pd_apply_ppr(pp, s$ppr)
    }
    if (!is.null(s$rpr)) rp <- .pd_apply_rpr(rp, s$rpr, ctx)
  }
  out <- list(ppr = pp, rpr = rp)
  ctx$cache[[key]] <- out
  out
}

# ---- flattening ------------------------------------------------------

# Field instruction without its switches: "PAGEREF name \h" -> "PAGEREF name".
.pd_field_code <- function(instr) {
  x <- gsub("\\\\[*#@] +(\"[^\"]*\"|\\S+)", "", instr)
  x <- gsub("\\\\[A-Za-z]( +\"[^\"]*\")?", "", x)
  gsub("\\s+", " ", trimws(x))
}

.pd_add_seg <- function(st, text, props) {
  st$segs[[length(st$segs) + 1L]] <- list(text = text, p = props)
}

.pd_run <- function(r, ctx, st, base, link) {
  props <- base
  rpr <- .pd_first(r, "w:rPr")
  if (.pd_has(rpr)) {
    rs <- .pd_attr(.pd_first(rpr, "w:rStyle"), "val")
    if (!is.na(rs)) {
      for (id in .pd_chain(ctx$sty, rs)) {
        s <- ctx$sty$styles[[id]]
        if (!is.null(s$rpr)) props <- .pd_apply_rpr(props, s$rpr, ctx)
      }
    }
    props <- .pd_apply_rpr(props, rpr, ctx)
  }
  props$link <- link
  fs <- ctx$fld
  for (k in .pd_kids(r)) {
    nm <- xml2::xml_name(k)
    n_open <- length(fs$stack)
    if (nm == "rPr") {
      next
    } else if (nm == "fldChar") {
      # A complex field: begin, instruction, separate, cached result, end.
      # Only the instruction of the outermost field is kept.
      type <- .pd_attr(k, "fldCharType")
      if (identical(type, "begin")) {
        fs$stack[[n_open + 1L]] <- list(instr = "", done = FALSE, p = props)
      } else if (n_open > 0L) {
        top <- fs$stack[[n_open]]
        if (!top$done && n_open == 1L) {
          .pd_add_seg(st, sprintf("{%s}", .pd_field_code(top$instr)), top$p)
        }
        fs$stack[[n_open]]$done <- TRUE
        if (identical(type, "end")) fs$stack[[n_open]] <- NULL
      }
    } else if (nm == "instrText") {
      if (n_open > 0L) {
        fs$stack[[n_open]]$instr <- paste0(
          fs$stack[[n_open]]$instr,
          xml2::xml_text(k)
        )
      }
    } else if (n_open > 0L) {
      next # cached result of a field
    } else if (nm == "t") {
      .pd_add_seg(st, xml2::xml_text(k), props)
    } else if (nm == "tab" || nm == "ptab") {
      .pd_add_seg(st, "\t", props)
    } else if (nm == "br") {
      if (identical(.pd_attr(k, "type"), "page")) {
        st$page_break <- TRUE
      } else {
        .pd_add_seg(st, "\n", props)
      }
    } else if (nm == "cr") {
      .pd_add_seg(st, "\n", props)
    } else if (nm == "noBreakHyphen") {
      .pd_add_seg(st, "-", props)
    } else if (nm == "sym") {
      .pd_add_seg(st, intToUtf8(strtoi(.pd_attr(k, "char"), 16L)), props)
    } else if (nm == "drawing") {
      ext <- .pd_first(k, ".//wp:extent")
      w <- as.numeric(xml2::xml_attr(ext, "cx")) / 12700 # EMU per point
      h <- as.numeric(xml2::xml_attr(ext, "cy")) / 12700
      .pd_add_seg(st, sprintf("{IMAGE %gx%gpt}", round(w), round(h)), props)
    } else if (nm == "pict" || nm == "object") {
      .pd_add_seg(st, "{IMAGE}", props)
    } else if (nm %in% c("footnoteReference", "endnoteReference")) {
      .pd_add_seg(st, "{NOTE}", props)
    }
  }
}

.pd_walk <- function(node, ctx, st, base, link) {
  for (k in .pd_kids(node)) {
    nm <- xml2::xml_name(k)
    if (nm == "r") {
      .pd_run(k, ctx, st, base, link)
    } else if (nm == "hyperlink") {
      a <- .pd_attr(k, "anchor")
      l <- if (!is.na(a)) {
        paste0("#", a)
      } else {
        id <- xml2::xml_attr(k, "r:id", ns = ns_parity)
        ctx$rels$target[match(id, ctx$rels$id)]
      }
      .pd_walk(k, ctx, st, base, l)
    } else if (nm == "fldSimple") {
      r1 <- .pd_first(k, "w:r/w:rPr")
      p <- if (.pd_has(r1)) .pd_apply_rpr(base, r1, ctx) else base
      p$link <- link
      if (length(ctx$fld$stack) == 0L) {
        .pd_add_seg(
          st,
          sprintf("{%s}", .pd_field_code(.pd_attr(k, "instr"))),
          p
        )
      }
    } else if (
      nm %in% c("smartTag", "customXml", "ins", "moveTo", "dir", "bdo")
    ) {
      .pd_walk(k, ctx, st, base, link)
    } else if (nm == "sdt") {
      .pd_walk(.pd_first(k, "w:sdtContent"), ctx, st, base, link)
    } else if (nm == "bookmarkStart") {
      b <- .pd_attr(k, "name")
      if (!identical(b, "_GoBack")) st$bookmarks <- c(st$bookmarks, b)
    }
  }
}

# Adjacent runs with the same properties count as one; empty ones go.
.pd_merge <- function(segs) {
  out <- list()
  for (s in segs) {
    if (!nzchar(s$text)) {
      next
    }
    n <- length(out)
    if (n > 0L && identical(out[[n]]$p, s$p)) {
      out[[n]]$text <- paste0(out[[n]]$text, s$text)
    } else {
      out[[n + 1L]] <- s
    }
  }
  out
}

.pd_par <- function(p, ctx, tbl_style) {
  ppr <- .pd_first(p, "w:pPr")
  sid <- .pd_attr(.pd_first(ppr, "w:pStyle"), "val")
  if (is.na(sid) || is.null(ctx$sty$styles[[sid]])) {
    sid <- ctx$sty$default_par
  }
  base <- .pd_base(ctx, tbl_style, sid)
  pp <- base$ppr
  mark <- base$rpr
  if (.pd_has(ppr)) {
    pp <- .pd_apply_ppr(pp, ppr)
    mrpr <- .pd_first(ppr, "w:rPr")
    if (.pd_has(mrpr)) mark <- .pd_apply_rpr(mark, mrpr, ctx)
  }
  st <- new.env()
  st$segs <- list()
  st$bookmarks <- character()
  st$page_break <- FALSE
  .pd_walk(p, ctx, st, base$rpr, NA_character_)
  segs <- .pd_merge(st$segs)
  text <- paste(vapply(segs, `[[`, "", "text"), collapse = "")

  numbering <- "none"
  if (!is.na(pp$num_id) && pp$num_id != "0") {
    lv <- ctx$num[[pp$num_id]][[pp$ilvl]]
    numbering <- if (is.null(lv)) paste("numId", pp$num_id) else lv
  }
  props <- list(
    align = pp$align,
    space_before = pp$before,
    space_after = pp$after,
    line = pp$line,
    indent_left = pp$left,
    indent_right = pp$right,
    indent_first = pp$first,
    keep_next = pp$keep_next,
    keep_lines = pp$keep_lines,
    outline = if (pp$outline >= 9L) "body" else as.character(pp$outline),
    border_top = pp$border_top,
    border_bottom = pp$border_bottom,
    tabs = paste(pp$tabs[order(as.numeric(names(pp$tabs)))], collapse = "; "),
    numbering = numbering,
    bookmarks = paste(sort(st$bookmarks), collapse = ", "),
    page_break = pp$page_break_before || st$page_break
  )

  # Heading-like: an outline level, a heading style, or a short line all
  # in bold at 12 pt or more. Used only to say where a difference is.
  sname <- tolower(ctx$sty$styles[[sid]]$name %||% "")
  visible <- Filter(function(s) grepl("\\S", s$text), segs)
  heading <- nzchar(trimws(text)) &&
    (pp$outline < 9L ||
      grepl("^(heading|title|titre)", sname) ||
      (nchar(text) <= 150 &&
        length(visible) > 0 &&
        all(vapply(visible, function(s) s$p$bold, NA)) &&
        max(vapply(visible, function(s) s$p$size, 0)) >= 12))

  list(
    type = "p",
    text = text,
    segs = segs,
    props = props,
    mark_size = mark$size,
    heading = heading
  )
}

.pd_sect <- function(s, ctx) {
  pg <- .pd_first(s, "w:pgSz")
  mg <- .pd_first(s, "w:pgMar")
  refs <- list()
  for (r in .pd_all(s, "w:headerReference|w:footerReference")) {
    refs[[paste(
      sub("Reference$", "", xml2::xml_name(r)),
      .pd_attr(r, "type")
    )]] <- xml2::xml_attr(r, "r:id", ns = ns_parity)
  }
  ctx$secs$list[[length(ctx$secs$list) + 1L]] <- refs
  # How a section starts says nothing for the first one.
  type <- .pd_attr(.pd_first(s, "w:type"), "val")
  if (length(ctx$secs$list) == 1L) {
    type <- "(first section)"
  }
  list(
    type = "sect",
    text = "",
    heading = FALSE,
    props = list(
      page_width = .pd_tw(.pd_attr(pg, "w")),
      page_height = .pd_tw(.pd_attr(pg, "h")),
      orientation = .pd_attr(pg, "orient") %|na|% "portrait",
      margin_top = .pd_tw(.pd_attr(mg, "top")),
      margin_bottom = .pd_tw(.pd_attr(mg, "bottom")),
      margin_left = .pd_tw(.pd_attr(mg, "left")),
      margin_right = .pd_tw(.pd_attr(mg, "right")),
      margin_header = .pd_tw(.pd_attr(mg, "header")),
      margin_footer = .pd_tw(.pd_attr(mg, "footer")),
      break_type = type %|na|% "nextPage",
      title_page = .pd_has(.pd_first(s, "w:titlePg")) &&
        .pd_on(.pd_first(s, "w:titlePg"))
    )
  )
}

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0L || is.na(a)) b else a
`%|na|%` <- function(a, b) if (is.na(a)) b else a

# Add bookmark names to a paragraph item, keeping them sorted.
.pd_add_bookmarks <- function(it, names) {
  old <- it$props$bookmarks
  old <- if (nzchar(old)) {
    strsplit(old, ", ", fixed = TRUE)[[1]]
  } else {
    character()
  }
  it$props$bookmarks <- paste(sort(c(old, names)), collapse = ", ")
  it
}

# Items of a container (body, cell, header, footer) in order. A
# bookmarkStart that is a sibling of paragraphs goes to the next paragraph
# of the container, or to the previous one when none follows.
.pd_items <- function(node, ctx, tbl_style = NA_character_, body = FALSE) {
  out <- list()
  pending <- character()
  for (k in .pd_kids(node)) {
    nm <- xml2::xml_name(k)
    if (nm == "bookmarkStart") {
      b <- .pd_attr(k, "name")
      if (!is.na(b) && !identical(b, "_GoBack")) pending <- c(pending, b)
    } else if (nm == "p") {
      it <- .pd_par(k, ctx, tbl_style)
      if (length(pending)) {
        it <- .pd_add_bookmarks(it, pending)
        pending <- character()
      }
      out[[length(out) + 1L]] <- it
      s <- .pd_first(k, "w:pPr/w:sectPr")
      if (body && .pd_has(s)) out[[length(out) + 1L]] <- .pd_sect(s, ctx)
    } else if (nm == "tbl") {
      out[[length(out) + 1L]] <- .pd_table(k, ctx)
    } else if (nm == "sdt") {
      out <- c(
        out,
        .pd_items(.pd_first(k, "w:sdtContent"), ctx, tbl_style, body)
      )
    } else if (nm == "customXml") {
      out <- c(out, .pd_items(k, ctx, tbl_style, body))
    } else if (nm == "sectPr" && body) {
      out[[length(out) + 1L]] <- .pd_sect(k, ctx)
    }
  }
  if (length(pending)) {
    is_p <- vapply(out, function(it) identical(it$type, "p"), NA)
    if (any(is_p)) {
      last <- max(which(is_p))
      out[[last]] <- .pd_add_bookmarks(out[[last]], pending)
    }
  }
  out
}

# Table properties a table starts from: its style chain (or the default
# table style), then its own w:tblPr.
.pd_tblpr <- function(p, tblpr) {
  if (is.null(tblpr) || !.pd_has(tblpr)) {
    return(p)
  }
  jc <- .pd_attr(.pd_first(tblpr, "w:jc"), "val")
  if (!is.na(jc)) {
    p$align <- switch(jc, start = "left", end = "right", jc)
  }
  for (e in c("top", "left", "bottom", "right", "insideH", "insideV")) {
    alt <- c(left = "start", right = "end")[e]
    n <- .pd_first(tblpr, paste0("w:tblBorders/w:", e))
    if (!.pd_has(n) && !is.na(alt)) {
      n <- .pd_first(tblpr, paste0("w:tblBorders/w:", alt))
    }
    b <- .pd_border(n)
    if (!is.na(b)) p$borders[e] <- b
  }
  p$mar <- .pd_margins(p$mar, .pd_first(tblpr, "w:tblCellMar"))
  p
}

.pd_margins <- function(m, node) {
  if (!.pd_has(node)) {
    return(m)
  }
  for (e in c("top", "left", "bottom", "right")) {
    alt <- c(left = "start", right = "end")[e]
    n <- .pd_first(node, paste0("w:", e))
    if (!.pd_has(n) && !is.na(alt)) {
      n <- .pd_first(node, paste0("w:", alt))
    }
    if (.pd_has(n)) {
      type <- .pd_attr(n, "type")
      w <- .pd_tw(.pd_attr(n, "w"))
      if (identical(type, "nil")) {
        w <- 0
      }
      if (!is.na(w) && (is.na(type) || type %in% c("dxa", "nil"))) m[e] <- w
    }
  }
  m
}

.pd_row_nodes <- function(tbl) {
  .pd_all(tbl, "w:tr|w:sdt/w:sdtContent/w:tr|w:customXml/w:tr")
}
.pd_cell_nodes <- function(tr) {
  .pd_all(tr, "w:tc|w:sdt/w:sdtContent/w:tc|w:customXml/w:tc")
}

.pd_table <- function(tbl, ctx) {
  sty <- ctx$sty
  tblpr <- .pd_first(tbl, "w:tblPr")
  tsid <- .pd_attr(.pd_first(tblpr, "w:tblStyle"), "val")
  if (is.na(tsid) || is.null(sty$styles[[tsid]])) {
    tsid <- sty$default_tbl
  }
  tp <- list(
    align = "left",
    borders = c(
      top = NA,
      left = NA,
      bottom = NA,
      right = NA,
      insideH = NA,
      insideV = NA
    ),
    mar = c(top = 0, left = 0, bottom = 0, right = 0)
  )
  fill0 <- "none"
  for (id in .pd_chain(sty, tsid)) {
    tp <- .pd_tblpr(tp, sty$styles[[id]]$tblpr)
    tc <- sty$styles[[id]]$tcpr
    if (!is.null(tc)) fill0 <- .pd_fill(.pd_first(tc, "w:shd"), fill0)
  }
  tp <- .pd_tblpr(tp, tblpr)
  widths <- .pd_tw(.pd_attr(.pd_all(tbl, "w:tblGrid/w:gridCol"), "w"))

  rows <- list()
  for (tr in .pd_row_nodes(tbl)) {
    trpr <- .pd_first(tr, "w:trPr")
    h <- .pd_first(trpr, "w:trHeight")
    hrule <- .pd_attr(h, "hRule")
    hval <- .pd_tw(.pd_attr(h, "val"))
    height <- if (!.pd_has(h) || is.na(hval) || identical(hrule, "auto")) {
      "auto"
    } else {
      sprintf("%s %gpt", hrule %|na|% "atLeast", hval)
    }
    hd <- .pd_first(trpr, "w:tblHeader")
    cs <- .pd_first(trpr, "w:cantSplit")
    g <- suppressWarnings(as.integer(.pd_attr(
      .pd_first(trpr, "w:gridBefore"),
      "val"
    )))
    g <- if (is.na(g)) 0L else g
    cells <- list()
    for (tc in .pd_cell_nodes(tr)) {
      tcpr <- .pd_first(tc, "w:tcPr")
      span <- suppressWarnings(as.integer(.pd_attr(
        .pd_first(tcpr, "w:gridSpan"),
        "val"
      )))
      span <- if (is.na(span)) 1L else span
      vm <- .pd_first(tcpr, "w:vMerge")
      own <- vapply(
        c(top = "top", left = "left", bottom = "bottom", right = "right"),
        function(e) {
          alt <- c(left = "start", right = "end", top = NA, bottom = NA)[[e]]
          n <- .pd_first(tcpr, paste0("w:tcBorders/w:", e))
          if (!.pd_has(n) && !is.na(alt)) {
            n <- .pd_first(tcpr, paste0("w:tcBorders/w:", alt))
          }
          .pd_border(n)
        },
        ""
      )
      cells[[length(cells) + 1L]] <- list(
        g = g,
        span = span,
        own = own,
        mar = .pd_margins(tp$mar, .pd_first(tcpr, "w:tcMar")),
        items = .pd_items(tc, ctx, tsid),
        props = list(
          span = as.character(span),
          vmerge = if (!.pd_has(vm)) {
            "none"
          } else {
            (.pd_attr(vm, "val") %|na|% "continue")
          },
          fill = .pd_fill(.pd_first(tcpr, "w:shd"), fill0),
          valign = .pd_attr(.pd_first(tcpr, "w:vAlign"), "val") %|na|% "top"
        )
      )
      g <- g + span
    }
    rows[[length(rows) + 1L]] <- list(
      props = list(
        header = .pd_has(hd) && .pd_on(hd),
        cant_split = .pd_has(cs) && .pd_on(cs),
        height = height
      ),
      cells = cells
    )
  }

  # Each cell edge: the cell's own border, else the table's outer or
  # inside border. Then the facing edge of the neighbor cell competes.
  tb <- tp$borders
  nr <- length(rows)
  edge <- function(r, c, e) {
    cell <- rows[[r]]$cells[[c]]
    if (!is.na(cell$own[[e]])) {
      return(cell$own[[e]])
    }
    nc <- length(rows[[r]]$cells)
    v <- switch(
      e,
      top = if (r == 1L) tb[["top"]] else tb[["insideH"]],
      bottom = if (r == nr) tb[["bottom"]] else tb[["insideH"]],
      left = if (c == 1L) tb[["left"]] else tb[["insideV"]],
      right = if (c == nc) tb[["right"]] else tb[["insideV"]]
    )
    if (is.na(v)) "none" else v
  }
  at_grid <- function(r, g) {
    for (c in seq_along(rows[[r]]$cells)) {
      x <- rows[[r]]$cells[[c]]
      if (g >= x$g && g < x$g + x$span) return(c)
    }
    NA_integer_
  }
  for (r in seq_len(nr)) {
    nc <- length(rows[[r]]$cells)
    for (c in seq_len(nc)) {
      cell <- rows[[r]]$cells[[c]]
      b <- c(
        top = edge(r, c, "top"),
        left = edge(r, c, "left"),
        bottom = edge(r, c, "bottom"),
        right = edge(r, c, "right")
      )
      if (r > 1L) {
        o <- at_grid(r - 1L, cell$g)
        if (!is.na(o)) {
          b["top"] <- .pd_bwin(edge(r - 1L, o, "bottom"), b[["top"]])
        }
      }
      if (r < nr) {
        o <- at_grid(r + 1L, cell$g)
        if (!is.na(o)) {
          b["bottom"] <- .pd_bwin(b[["bottom"]], edge(r + 1L, o, "top"))
        }
      }
      if (c > 1L) {
        b["left"] <- .pd_bwin(edge(r, c - 1L, "right"), b[["left"]])
      }
      if (c < nc) {
        b["right"] <- .pd_bwin(b[["right"]], edge(r, c + 1L, "left"))
      }

      # Effective padding: cell margin plus the spacing and indents of the
      # paragraphs at its edges. What is folded here is not compared again
      # on the paragraph; indents left on it are relative to the first one.
      items <- cell$items
      n <- length(items)
      first <- if (n > 0L && items[[1]]$type == "p") items[[1]] else NULL
      last <- if (n > 0L && items[[n]]$type == "p") items[[n]] else NULL
      ref_l <- if (is.null(first)) 0 else first$props$indent_left
      ref_r <- if (is.null(first)) 0 else first$props$indent_right
      m <- cell$mar
      cell$props$border_top <- b[["top"]]
      cell$props$border_left <- b[["left"]]
      cell$props$border_bottom <- b[["bottom"]]
      cell$props$border_right <- b[["right"]]
      cell$props$pad_top <- m[["top"]] +
        (if (is.null(first)) 0 else first$props$space_before)
      cell$props$pad_bottom <- m[["bottom"]] +
        (if (is.null(last)) 0 else last$props$space_after)
      cell$props$pad_left <- m[["left"]] + ref_l
      cell$props$pad_right <- m[["right"]] + ref_r
      for (i in seq_len(n)) {
        if (items[[i]]$type != "p") {
          next
        }
        items[[i]]$props$indent_left <- items[[i]]$props$indent_left - ref_l
        items[[i]]$props$indent_right <- items[[i]]$props$indent_right - ref_r
        if (i == 1L) {
          items[[i]]$props$space_before <- NULL
        }
        if (i == n) items[[i]]$props$space_after <- NULL
      }
      cell$items <- items
      rows[[r]]$cells[[c]] <- cell
    }
  }
  # Borders were computed from the original rows, so the update above,
  # which only adds props, did not change what edge() reads.

  text <- paste(
    vapply(
      rows,
      function(rw) {
        paste(vapply(rw$cells, .pd_cell_text, ""), collapse = " | ")
      },
      ""
    ),
    collapse = " || "
  )
  list(
    type = "tbl",
    text = text,
    heading = FALSE,
    props = list(widths = widths, align = tp$align),
    rows = rows
  )
}

.pd_cell_text <- function(cell) {
  paste(vapply(cell$items, function(it) it$text, ""), collapse = " / ")
}

# Fill of a cell: no fill, "auto" and white are the same.
.pd_fill <- function(shd, inherited) {
  if (!.pd_has(shd)) {
    return(inherited)
  }
  v <- .pd_attr(shd, "val")
  f <- toupper(.pd_attr(shd, "fill"))
  if (identical(v, "nil") || is.na(f) || f %in% c("AUTO", "FFFFFF")) {
    return("none")
  }
  f
}


# Flatten a whole document: body, then each header and footer.
.pd_flatten <- function(path) {
  pk <- .pd_read_docx(path)
  if (is.null(pk$doc)) {
    stop("no main document part in ", path, call. = FALSE)
  }
  ctx <- list(
    sty = .pd_style_table(pk$styles),
    theme = .pd_theme_fonts(pk$theme),
    num = .pd_numbering(pk$numbering),
    rels = pk$rels,
    cache = new.env(),
    fld = new.env(),
    secs = new.env()
  )
  ctx$fld$stack <- list()
  ctx$secs$list <- list()
  items <- .pd_items(.pd_first(pk$doc, "w:body"), ctx, NA_character_, TRUE)

  # Headers and footers per section; a section without a reference keeps
  # the one of the section before.
  parts <- list()
  current <- list()
  for (s in seq_along(ctx$secs$list)) {
    refs <- ctx$secs$list[[s]]
    for (nm in names(refs)) {
      current[[nm]] <- refs[[nm]]
    }
    for (nm in sort(names(current))) {
      x <- pk$parts[[current[[nm]]]]
      if (is.null(x)) {
        next
      }
      ctx$fld$stack <- list()
      parts[[sprintf("%s (section %d)", nm, s)]] <- .pd_items(x, ctx)
    }
  }
  list(body = items, parts = parts)
}

# Text for matching --from and --to: no-break spaces become plain spaces.
.pd_norm_text <- function(x) trimws(gsub("[\u00a0\u202f]", " ", x))

# Whether a paragraph item holds an internal link: a w:hyperlink, or a REF
# or PAGEREF field.
.pd_has_link <- function(it) {
  any(vapply(it$segs, function(s) !is.na(s$p$link %||% NA_character_), NA)) ||
    grepl("\\{(PAGE)?REF ", it$text)
}

# Among the matching items, prefer one with a bookmark (headings and group
# banners carry one), else one without an internal link (not an entry of
# the table of contents), else the first.
.pd_pick <- function(items, hit) {
  bm <- vapply(items[hit], function(it) nzchar(it$props$bookmarks %||% ""), NA)
  if (any(bm)) {
    return(hit[bm][1])
  }
  nolink <- !vapply(items[hit], .pd_has_link, NA)
  if (any(nolink)) {
    return(hit[nolink][1])
  }
  hit[1]
}

# Keep the items from the paragraph whose text is `from` up to, not
# including, the next paragraph whose text is `to`. Says on stderr which
# item each bound resolved to.
.pd_slice <- function(items, from, to, label) {
  txt <- vapply(
    items,
    function(it) if (it$type == "p") .pd_norm_text(it$text) else NA_character_,
    ""
  )
  say <- function(bound, i) {
    message(sprintf(
      "%s in %s: item %d \"%s\"",
      bound,
      basename(label),
      i,
      substr(txt[i], 1L, 40L)
    ))
  }
  start <- 1L
  if (!is.null(from)) {
    hit <- which(txt == .pd_norm_text(from))
    if (length(hit) == 0L) {
      stop("--from text not found in ", label, ": ", from, call. = FALSE)
    }
    start <- .pd_pick(items, hit)
    say("--from", start)
  }
  end <- length(items)
  if (!is.null(to)) {
    hit <- which(txt == .pd_norm_text(to) & seq_along(txt) > start)
    if (length(hit) == 0L) {
      stop("--to text not found in ", label, ": ", to, call. = FALSE)
    }
    stop_at <- .pd_pick(items, hit)
    say("--to", stop_at)
    end <- stop_at - 1L
  }
  items[seq_len(end - start + 1L) + start - 1L]
}

# ---- alignment -------------------------------------------------------

# Longest common subsequence of two integer vectors, as index pairs.
# Above a size limit, a greedy match within a window is used instead.
.pd_lcs <- function(a, b) {
  n <- length(a)
  m <- length(b)
  if (n == 0L || m == 0L) {
    return(matrix(integer(), 0L, 2L))
  }
  pi <- integer()
  pj <- integer()
  if (as.numeric(n) * m > 1e6) {
    i <- 1L
    j <- 1L
    while (i <= n && j <= m) {
      if (a[i] == b[j]) {
        pi <- c(pi, i)
        pj <- c(pj, j)
        i <- i + 1L
        j <- j + 1L
        next
      }
      k <- match(a[i], b[j:min(m, j + 50L)])
      if (!is.na(k)) {
        j <- j + k - 1L
        next
      }
      k <- match(b[j], a[i:min(n, i + 50L)])
      if (!is.na(k)) {
        i <- i + k - 1L
        next
      }
      i <- i + 1L
      j <- j + 1L
    }
    return(cbind(pi, pj))
  }
  L <- matrix(0L, n + 1L, m + 1L)
  for (i in n:1L) {
    for (j in m:1L) {
      L[i, j] <- if (a[i] == b[j]) {
        L[i + 1L, j + 1L] + 1L
      } else {
        max(L[i + 1L, j], L[i, j + 1L])
      }
    }
  }
  i <- 1L
  j <- 1L
  while (i <= n && j <= m) {
    if (a[i] == b[j]) {
      pi <- c(pi, i)
      pj <- c(pj, j)
      i <- i + 1L
      j <- j + 1L
    } else if (L[i + 1L, j] >= L[i, j + 1L]) {
      i <- i + 1L
    } else {
      j <- j + 1L
    }
  }
  cbind(pi, pj)
}

# Align two key vectors. Returns a data frame of steps: "pair" (i, j),
# "old" (i only) or "new" (j only). Between two matched keys, items are
# paired in order when both sides have as many; else they are one-sided.
.pd_align <- function(ka, kb) {
  # Tables whose text changed still pair up: in a gap with as many tables
  # on each side, the gap is cut at each pair of tables.
  is_tbl_a <- startsWith(ka, "tbl|")
  is_tbl_b <- startsWith(kb, "tbl|")
  u <- unique(c(ka, kb))
  a <- match(ka, u)
  b <- match(kb, u)
  na <- length(a)
  nb <- length(b)
  pre <- 0L
  while (pre < na && pre < nb && a[pre + 1L] == b[pre + 1L]) {
    pre <- pre + 1L
  }
  suf <- 0L
  while (suf < na - pre && suf < nb - pre && a[na - suf] == b[nb - suf]) {
    suf <- suf + 1L
  }
  mi <- seq_len(na - suf - pre) + pre
  mj <- seq_len(nb - suf - pre) + pre
  mid <- .pd_lcs(a[mi], b[mj])
  mt_i <- c(seq_len(pre), mi[mid[, 1]], seq_len(suf) + na - suf)
  mt_j <- c(seq_len(pre), mj[mid[, 2]], seq_len(suf) + nb - suf)

  op <- character()
  oi <- integer()
  oj <- integer()
  gap <- function(gi, gj) {
    ti <- gi[is_tbl_a[gi]]
    tj <- gj[is_tbl_b[gj]]
    if (
      length(gi) != length(gj) && length(ti) > 0L && length(ti) == length(tj)
    ) {
      i0 <- -Inf
      j0 <- -Inf
      for (t in seq_along(ti)) {
        Recall(gi[gi > i0 & gi < ti[t]], gj[gj > j0 & gj < tj[t]])
        op <<- c(op, "pair")
        oi <<- c(oi, ti[t])
        oj <<- c(oj, tj[t])
        i0 <- ti[t]
        j0 <- tj[t]
      }
      Recall(gi[gi > i0], gj[gj > j0])
      return(invisible())
    }
    if (length(gi) == length(gj)) {
      op <<- c(op, rep("pair", length(gi)))
      oi <<- c(oi, gi)
      oj <<- c(oj, gj)
    } else {
      op <<- c(op, rep("old", length(gi)), rep("new", length(gj)))
      oi <<- c(oi, gi, rep(NA_integer_, length(gj)))
      oj <<- c(oj, rep(NA_integer_, length(gi)), gj)
    }
  }
  i <- 1L
  j <- 1L
  for (k in seq_along(mt_i)) {
    gap(seq_len(mt_i[k] - i) + i - 1L, seq_len(mt_j[k] - j) + j - 1L)
    op <- c(op, "pair")
    oi <- c(oi, mt_i[k])
    oj <- c(oj, mt_j[k])
    i <- mt_i[k] + 1L
    j <- mt_j[k] + 1L
  }
  gap(seq_len(na - i + 1L) + i - 1L, seq_len(nb - j + 1L) + j - 1L)
  data.frame(op = op, i = oi, j = oj, stringsAsFactors = FALSE)
}

# ---- comparison ------------------------------------------------------

.pd_same <- function(a, b) {
  if (is.null(a) || is.null(b)) {
    return(is.null(a) && is.null(b))
  }
  if (is.numeric(a) && is.numeric(b)) {
    if (length(a) != length(b)) {
      return(FALSE)
    }
    na <- is.na(a) | is.na(b)
    return(all(is.na(a) == is.na(b)) && all(abs(a[!na] - b[!na]) <= PARITY_TOL))
  }
  identical(a, b)
}

.pd_short <- function(x, n = 60L) {
  x <- gsub("\t", "\\\\t", gsub("\n", "\\\\n", x))
  if (nchar(x) > n) paste0(substr(x, 1L, n - 3L), "...") else x
}

.pd_fmt <- function(v) {
  if (is.null(v)) {
    return("(folded into the cell padding)")
  }
  if (is.logical(v)) {
    return(if (isTRUE(v)) "yes" else "no")
  }
  if (is.numeric(v)) {
    return(paste(format(round(v, 2), trim = TRUE), collapse = ", "))
  }
  if (length(v) == 0L || identical(v, "") || all(is.na(v))) {
    return("(none)")
  }
  .pd_short(paste(v, collapse = ", "), 80L)
}

.pd_add <- function(rec, kind, loc, old, new) {
  rec$rows[[length(rec$rows) + 1L]] <- list(
    kind = kind,
    where = loc$where,
    heading = loc$heading,
    snippet = loc$snippet,
    old = old,
    new = new
  )
}

.pd_cmp_props <- function(po, pn, family, loc, rec) {
  for (nm in union(names(po), names(pn))) {
    if (!.pd_same(po[[nm]], pn[[nm]])) {
      .pd_add(
        rec,
        paste0(family, ".", nm),
        loc,
        .pd_fmt(po[[nm]]),
        .pd_fmt(pn[[nm]])
      )
    }
  }
}

# Properties that do not show on spaces and tabs.
.pd_invisible <- c(
  "font",
  "bold",
  "italic",
  "strike",
  "caps",
  "color",
  "lang",
  "noproof",
  "vert"
)

# Runs of two paragraphs with the same text: cut the text where either
# side changes run, compare the properties on each piece, and join
# neighbor pieces that differ the same way.
.pd_cmp_runs <- function(x, y, loc, rec) {
  eo <- cumsum(nchar(vapply(x$segs, `[[`, "", "text")))
  en <- cumsum(nchar(vapply(y$segs, `[[`, "", "text")))
  cuts <- sort(unique(c(0L, eo, en)))
  open <- list()
  flush <- function(nm, cur) {
    l <- loc
    l$snippet <- .pd_short(cur$text)
    .pd_add(rec, paste0("run.", nm), l, cur$old, cur$new)
  }
  for (k in seq_len(length(cuts) - 1L)) {
    a <- cuts[k]
    b <- cuts[k + 1L]
    po <- x$segs[[which(eo >= b)[1]]]$p
    pn <- y$segs[[which(en >= b)[1]]]$p
    piece <- substr(x$text, a + 1L, b)
    blank <- !grepl("\\S", piece)
    for (nm in names(po)) {
      cur <- open[[nm]]
      if ((blank && nm %in% .pd_invisible) || .pd_same(po[[nm]], pn[[nm]])) {
        if (blank && !is.null(cur) && cur$end == a) {
          open[[nm]]$text <- paste0(cur$text, piece)
          open[[nm]]$end <- b
        }
        next
      }
      vo <- .pd_fmt(po[[nm]])
      vn <- .pd_fmt(pn[[nm]])
      if (!is.null(cur) && cur$end == a && cur$old == vo && cur$new == vn) {
        open[[nm]]$text <- paste0(cur$text, piece)
        open[[nm]]$end <- b
      } else {
        if (!is.null(cur)) {
          flush(nm, cur)
        }
        open[[nm]] <- list(old = vo, new = vn, text = piece, end = b)
      }
    }
  }
  for (nm in names(open)) {
    flush(nm, open[[nm]])
  }
}

.pd_describe <- function(it) {
  switch(
    it$type,
    p = paste0(
      if (nzchar(it$text)) .pd_short(it$text) else "(empty paragraph)",
      if (isTRUE(it$props$page_break)) " [page break]" else ""
    ),
    tbl = sprintf(
      "table, %d rows: %s",
      length(it$rows),
      .pd_short(it$text, 50L)
    ),
    sect = "section break"
  )
}

.pd_cmp_item <- function(x, y, loc, rec, head) {
  if (x$type != y$type) {
    .pd_add(rec, "structure", loc, .pd_describe(x), .pd_describe(y))
    return(invisible())
  }
  if (x$type == "sect") {
    .pd_cmp_props(x$props, y$props, "section", loc, rec)
  } else if (x$type == "p") {
    .pd_cmp_props(x$props, y$props, "par", loc, rec)
    if (!identical(x$text, y$text)) {
      .pd_add(rec, "text", loc, .pd_short(x$text, 80L), .pd_short(y$text, 80L))
    } else if (!nzchar(x$text)) {
      if (!.pd_same(x$mark_size, y$mark_size)) {
        .pd_add(
          rec,
          "par.empty_size",
          loc,
          .pd_fmt(x$mark_size),
          .pd_fmt(y$mark_size)
        )
      }
    } else {
      .pd_cmp_runs(x, y, loc, rec)
    }
  } else {
    .pd_cmp_props(x$props, y$props, "table", loc, rec)
    ka <- vapply(
      x$rows,
      function(r) paste(vapply(r$cells, .pd_cell_text, ""), collapse = " | "),
      ""
    )
    kb <- vapply(
      y$rows,
      function(r) paste(vapply(r$cells, .pd_cell_text, ""), collapse = " | "),
      ""
    )
    al <- .pd_align(ka, kb)
    for (s in seq_len(nrow(al))) {
      i <- al$i[s]
      j <- al$j[s]
      rl <- loc
      if (al$op[s] != "pair") {
        rl$where <- sprintf("%s, row %d", loc$where, if (is.na(i)) j else i)
        rl$snippet <- .pd_short(if (is.na(i)) kb[j] else ka[i])
        .pd_add(
          rec,
          paste("row only in", al$op[s]),
          rl,
          if (is.na(i)) "" else "row",
          if (is.na(j)) "" else "row"
        )
        next
      }
      rl$where <- sprintf("%s, row %d", loc$where, i)
      if (i != j) {
        rl$where <- sprintf("%s (new %d)", rl$where, j)
      }
      rx <- x$rows[[i]]
      ry <- y$rows[[j]]
      rl$snippet <- .pd_short(ka[i])
      .pd_cmp_props(rx$props, ry$props, "row", rl, rec)
      if (length(rx$cells) != length(ry$cells)) {
        .pd_add(
          rec,
          "structure",
          rl,
          sprintf("%d cells", length(rx$cells)),
          sprintf("%d cells", length(ry$cells))
        )
      }
      for (c in seq_len(min(length(rx$cells), length(ry$cells)))) {
        cl <- rl
        cl$where <- sprintf("%s, col %d", rl$where, c)
        cl$snippet <- .pd_short(.pd_cell_text(rx$cells[[c]]))
        .pd_cmp_props(rx$cells[[c]]$props, ry$cells[[c]]$props, "cell", cl, rec)
        inner <- new.env()
        inner$cur <- head$cur
        .pd_cmp_seq(
          rx$cells[[c]]$items,
          ry$cells[[c]]$items,
          cl$where,
          rec,
          inner
        )
      }
    }
  }
}

.pd_key <- function(it) paste0(it$type, "|", it$text)

# Compare two item sequences after aligning them on their texts.
.pd_cmp_seq <- function(a, b, where, rec, head) {
  al <- .pd_align(vapply(a, .pd_key, ""), vapply(b, .pd_key, ""))
  number <- !(length(a) == 1L && length(b) == 1L) || !nzchar(where)
  sep <- if (nzchar(where)) paste0(where, ", ") else ""
  for (s in seq_len(nrow(al))) {
    i <- al$i[s]
    j <- al$j[s]
    it <- if (is.na(i)) b[[j]] else a[[i]]
    w <- if (!number) {
      where
    } else if (is.na(i)) {
      sprintf("%sitem (new %d)", sep, j)
    } else if (is.na(j) || i == j) {
      sprintf("%sitem %d", sep, i)
    } else {
      sprintf("%sitem %d (new %d)", sep, i, j)
    }
    loc <- list(where = w, heading = head$cur, snippet = .pd_describe(it))
    if (al$op[s] == "pair") {
      .pd_cmp_item(a[[i]], b[[j]], loc, rec, head)
    } else {
      .pd_add(
        rec,
        paste("only in", al$op[s]),
        loc,
        if (is.na(i)) "" else .pd_describe(it),
        if (is.na(j)) "" else .pd_describe(it)
      )
    }
    if (isTRUE(it$heading)) head$cur <- .pd_short(it$text, 50L)
  }
}

# ---- entry point -----------------------------------------------------

# Compare two .docx files. Returns, invisibly, a data frame with one row
# per difference (kind, where, heading, snippet, old, new) and prints a
# report when `print` is TRUE.
parity_docx <- function(
  old,
  new,
  from = NULL,
  to = NULL,
  max = 5L,
  ignore = character(),
  print = TRUE
) {
  old <- .pd_path(old)
  new <- .pd_path(new)
  o <- .pd_flatten(old)
  n <- .pd_flatten(new)
  if (!is.null(from) || !is.null(to)) {
    o$body <- .pd_slice(o$body, from, to, old)
    n$body <- .pd_slice(n$body, from, to, new)
    o$parts <- list()
    n$parts <- list()
  }
  rec <- new.env()
  rec$rows <- list()
  head <- new.env()
  head$cur <- ""
  .pd_cmp_seq(o$body, n$body, "", rec, head)
  for (nm in union(names(o$parts), names(n$parts))) {
    po <- o$parts[[nm]]
    pn <- n$parts[[nm]]
    if (is.null(po) || is.null(pn)) {
      .pd_add(
        rec,
        "part",
        list(where = nm, heading = "", snippet = ""),
        if (is.null(po)) "absent" else "present",
        if (is.null(pn)) "absent" else "present"
      )
      next
    }
    h <- new.env()
    h$cur <- ""
    .pd_cmp_seq(po, pn, nm, rec, h)
  }

  cols <- c("kind", "where", "heading", "snippet", "old", "new")
  df <- if (length(rec$rows)) {
    do.call(rbind, lapply(rec$rows, as.data.frame, stringsAsFactors = FALSE))
  } else {
    as.data.frame(
      setNames(rep(list(character()), 6L), cols),
      stringsAsFactors = FALSE
    )
  }
  ignore <- tolower(trimws(ignore[nzchar(trimws(ignore))]))
  if (length(ignore) && nrow(df)) {
    k <- tolower(df$kind)
    drop <- k %in%
      ignore |
      sub("^[^.]*[.]", "", k) %in% ignore |
      sub("[.].*$", "", k) %in% ignore
    df <- df[!drop, , drop = FALSE]
  }
  rownames(df) <- NULL
  if (print) {
    .pd_report(df, old, new, o, n, max)
  }
  invisible(df)
}

.pd_report <- function(df, old, new, o, n, max) {
  cat(sprintf(
    "old: %s (%d body items, %d header/footer parts)\n",
    old,
    length(o$body),
    length(o$parts)
  ))
  cat(sprintf(
    "new: %s (%d body items, %d header/footer parts)\n",
    new,
    length(n$body),
    length(n$parts)
  ))
  cat(sprintf("Lengths in points, tolerance %g pt.\n", PARITY_TOL))
  if (nrow(df) == 0L) {
    cat("SAME\n")
    return(invisible())
  }
  counts <- table(df$kind)
  kinds <- names(counts)[order(-as.integer(counts), names(counts))]
  for (k in kinds) {
    sub <- df[df$kind == k, , drop = FALSE]
    cat(sprintf("\n%s: %d\n", k, nrow(sub)))
    for (r in seq_len(min(max, nrow(sub)))) {
      x <- sub[r, ]
      cat(sprintf(
        "  %s%s | \"%s\" | old: %s | new: %s\n",
        x$where,
        if (nzchar(x$heading)) sprintf(" (under \"%s\")", x$heading) else "",
        x$snippet,
        x$old,
        x$new
      ))
    }
    if (nrow(sub) > max) cat(sprintf("  ... %d more\n", nrow(sub) - max))
  }
  cat(sprintf(
    "\nDIFFERENT: %d differences in %d kinds\n",
    nrow(df),
    length(kinds)
  ))
}

# Command-line entry point, skipped when the file is sourced.
if (sys.nframe() == 0L) {
  usage <- paste0(
    "Usage: Rscript dev/native-writers/parity_docx.R old.docx new.docx ",
    "[--from TEXT] [--to TEXT] [--max N] [--ignore a,b,c]\n"
  )
  args <- commandArgs(trailingOnly = TRUE)
  files <- character()
  opt <- list(from = NULL, to = NULL, max = 5L, ignore = character())
  i <- 1L
  bad <- FALSE
  while (i <= length(args)) {
    a <- args[i]
    if (a %in% c("--from", "--to", "--max", "--ignore")) {
      if (i == length(args)) {
        bad <- TRUE
        break
      }
      v <- args[i + 1L]
      key <- sub("^--", "", a)
      opt[[key]] <- switch(
        key,
        max = as.integer(v),
        ignore = strsplit(v, ",", fixed = TRUE)[[1]],
        v
      )
      i <- i + 2L
    } else if (startsWith(a, "--")) {
      bad <- TRUE
      break
    } else {
      files <- c(files, a)
      i <- i + 1L
    }
  }
  if (bad || length(files) != 2L || is.na(opt$max)) {
    cat(usage)
    quit(status = 2L, save = "no")
  }
  status <- tryCatch(
    {
      df <- parity_docx(
        files[1],
        files[2],
        from = opt$from,
        to = opt$to,
        max = opt$max,
        ignore = opt$ignore
      )
      if (nrow(df) == 0L) 0L else 1L
    },
    error = function(e) {
      message("Error: ", conditionMessage(e))
      2L
    }
  )
  quit(status = status, save = "no")
}
