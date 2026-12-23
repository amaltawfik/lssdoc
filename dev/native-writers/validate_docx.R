# Validate the XML parts of .docx files against the ECMA-376 Transitional
# schemas (5th edition) and the OPC schemas.
#
# Command line, from the repository root:
#   Rscript dev/native-writers/validate_docx.R a.docx b.docx
# prints one line per file and exits with status 1 when any file fails.
#
# From R: source("dev/native-writers/validate_docx.R") only defines
# validate_docx(). Needs xml2 and base R. No network access: every schema
# import resolves to a file in dev/references/ooxml-xsd (see README.txt).

# Parsed schemas, kept for the whole R session (wml.xsd is slow to parse).
if (
  !exists(".validate_docx_cache", inherits = FALSE) ||
    !is.environment(.validate_docx_cache)
) {
  .validate_docx_cache <- new.env(parent = emptyenv())
}

# Folder of this script, found when it is run by Rscript or sourced.
.validate_docx_script_dir <- local({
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
.validate_docx_root <- function() {
  is_root <- function(d) {
    desc <- file.path(d, "DESCRIPTION")
    file.exists(desc) && any(grepl("^Package: lssdoc$", readLines(desc, 1L)))
  }
  starts <- c(.validate_docx_script_dir, getwd())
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

# Schema file for a part name, or NA when no schema covers it.
.validate_docx_schema_for <- function(part) {
  wml <- paste0(
    "^word/(document|styles|settings|fontTable|numbering|",
    "footnotes|endnotes|webSettings|header[0-9]*|footer[0-9]*)",
    "[.]xml$"
  )
  if (grepl(wml, part)) {
    return("wml.xsd")
  }
  if (part == "docProps/app.xml") {
    return("shared-documentPropertiesExtended.xsd")
  }
  if (part == "docProps/custom.xml") {
    return("shared-documentPropertiesCustom.xsd")
  }
  if (part == "docProps/core.xml") {
    return("opc-coreProperties.xsd")
  }
  if (part == "[Content_Types].xml") {
    return("opc-contentTypes.xsd")
  }
  if (grepl("[.]rels$", part)) {
    return("opc-relationships.xsd")
  }
  NA_character_
}

# The root element each WordprocessingML part must have. The schema accepts
# any of its global elements as a root, so this is checked here.
.validate_docx_root_for <- function(part) {
  name <- sub("[0-9]*[.]xml$", "", basename(part))
  roots <- c(
    document = "document",
    styles = "styles",
    settings = "settings",
    fontTable = "fonts",
    numbering = "numbering",
    footnotes = "footnotes",
    endnotes = "endnotes",
    webSettings = "webSettings",
    header = "hdr",
    footer = "ftr"
  )
  unname(roots[name])
}

# The order Word writes the children of w:rPr in (CT_RPr of the first
# edition of the standard). The Transitional schema of later editions makes
# them an unordered choice, so the order is checked here.
.validate_docx_rpr_order <- c(
  "rStyle",
  "rFonts",
  "b",
  "bCs",
  "i",
  "iCs",
  "caps",
  "smallCaps",
  "strike",
  "dstrike",
  "outline",
  "shadow",
  "emboss",
  "imprint",
  "noProof",
  "snapToGrid",
  "vanish",
  "webHidden",
  "color",
  "spacing",
  "w",
  "kern",
  "position",
  "sz",
  "szCs",
  "highlight",
  "u",
  "effect",
  "bdr",
  "shd",
  "fitText",
  "vertAlign",
  "rtl",
  "cs",
  "em",
  "lang",
  "eastAsianLayout",
  "specVanish",
  "oMath"
)

# Messages about the w:rPr elements whose children are out of that order.
.validate_docx_rpr <- function(doc) {
  ns <- c(w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main")
  out <- character()
  for (rpr in xml2::xml_find_all(doc, "//w:rPr", ns)) {
    kids <- xml2::xml_name(xml2::xml_children(rpr))
    rank <- match(kids, .validate_docx_rpr_order)
    rank <- rank[!is.na(rank)]
    if (is.unsorted(rank)) {
      out <- c(
        out,
        paste0(
          "w:rPr children out of the order Word writes: ",
          paste(kids, collapse = ", ")
        )
      )
    }
  }
  unique(out)
}

# Parse a schema once per session. Reading from the file keeps its URL, so
# relative schemaLocation imports resolve next to it.
.validate_docx_schema <- function(xsd_path) {
  key <- normalizePath(xsd_path, winslash = "/")
  if (is.null(.validate_docx_cache[[key]])) {
    .validate_docx_cache[[key]] <- xml2::read_xml(key)
  }
  .validate_docx_cache[[key]]
}

# Validate one or more .docx files. Returns a data frame with one row per
# error (file, part, message), zero rows when all is valid. The attribute
# "parts" lists every part seen: its schema, and whether it was checked or
# skipped (no schema covers it).
validate_docx <- function(path, xsd_dir = NULL) {
  if (is.null(xsd_dir)) {
    root <- .validate_docx_root()
    if (is.na(root)) {
      stop(
        "Cannot find the lssdoc package root from the script location ",
        "or the working directory; pass xsd_dir.",
        call. = FALSE
      )
    }
    xsd_dir <- file.path(root, "dev", "references", "ooxml-xsd")
  }
  if (!file.exists(file.path(xsd_dir, "wml.xsd"))) {
    stop(
      "Schema folder not found or incomplete: ",
      xsd_dir,
      " (expected wml.xsd there; see dev/references/ooxml-xsd/README.txt).",
      call. = FALSE
    )
  }

  errors <- list()
  parts <- list()
  add_error <- function(file, part, message) {
    errors[[length(errors) + 1L]] <<- data.frame(
      file = file,
      part = part,
      message = trimws(message),
      stringsAsFactors = FALSE
    )
  }

  for (p in path) {
    if (!file.exists(p)) {
      add_error(p, NA_character_, "file not found")
      next
    }
    listing <- tryCatch(utils::unzip(p, list = TRUE), error = function(e) e)
    if (inherits(listing, "error")) {
      add_error(
        p,
        NA_character_,
        paste("not a zip archive:", conditionMessage(listing))
      )
      next
    }
    names_in_zip <- listing$Name[!grepl("/$", listing$Name)]
    tmp <- tempfile("docx_")
    dir.create(tmp)
    utils::unzip(p, exdir = tmp)

    for (part in names_in_zip) {
      schema <- .validate_docx_schema_for(part)
      parts[[length(parts) + 1L]] <- data.frame(
        file = p,
        part = part,
        schema = schema,
        checked = !is.na(schema),
        stringsAsFactors = FALSE
      )
      if (is.na(schema)) {
        next
      }

      doc <- tryCatch(
        xml2::read_xml(file.path(tmp, part)),
        error = function(e) e
      )
      if (inherits(doc, "error")) {
        add_error(p, part, paste("not well-formed XML:", conditionMessage(doc)))
        next
      }
      xsd <- .validate_docx_schema(file.path(xsd_dir, schema))
      res <- xml2::xml_validate(doc, xsd)
      if (!isTRUE(res)) {
        msgs <- attr(res, "errors")
        if (length(msgs) == 0L) {
          msgs <- "invalid (no message from libxml2)"
        }
        for (m in msgs) {
          add_error(p, part, m)
        }
      }
      if (schema == "wml.xsd") {
        root <- .validate_docx_root_for(part)
        if (!is.na(root) && !identical(xml2::xml_name(doc), root)) {
          add_error(
            p,
            part,
            paste0(
              "root element is ",
              xml2::xml_name(doc),
              ", expected ",
              root
            )
          )
        }
        for (m in .validate_docx_rpr(doc)) {
          add_error(p, part, m)
        }
      }
    }
    unlink(tmp, recursive = TRUE)
  }

  empty <- data.frame(
    file = character(),
    part = character(),
    message = character(),
    stringsAsFactors = FALSE
  )
  out <- if (length(errors)) do.call(rbind, errors) else empty
  rownames(out) <- NULL
  part_df <- if (length(parts)) {
    do.call(rbind, parts)
  } else {
    data.frame(
      file = character(),
      part = character(),
      schema = character(),
      checked = logical(),
      stringsAsFactors = FALSE
    )
  }
  rownames(part_df) <- NULL
  attr(out, "parts") <- part_df
  out
}

# Command-line entry point, skipped when the file is sourced.
if (sys.nframe() == 0L) {
  files <- commandArgs(trailingOnly = TRUE)
  if (length(files) == 0L) {
    cat(
      "Usage: Rscript dev/native-writers/validate_docx.R a.docx [b.docx ...]\n"
    )
    quit(status = 2L)
  }
  any_fail <- FALSE
  for (f in files) {
    res <- validate_docx(f)
    n_checked <- sum(attr(res, "parts")$checked)
    if (nrow(res) == 0L) {
      cat(sprintf("OK  %s (%d parts)\n", f, n_checked))
    } else {
      any_fail <- TRUE
      cat(sprintf(
        "FAIL %s: %d error%s\n",
        f,
        nrow(res),
        if (nrow(res) == 1L) "" else "s"
      ))
      for (i in seq_len(nrow(res))) {
        cat(sprintf("  %s: %s\n", res$part[i], res$message[i]))
      }
    }
  }
  quit(status = if (any_fail) 1L else 0L)
}
