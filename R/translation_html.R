# HTML in a translation file. A text of LimeSurvey is HTML: `<br />` breaks
# a line and `<p>...</p>` holds a paragraph. The Excel file shows the two as
# what the respondent sees, a line break in the cell and a blank line between
# paragraphs, and the reader puts the tags back. The XLIFF file writes every
# tag as an inline code, which a translation tool shows as a protected tag.
#
# A text is shown without its tags only when they can be put back exactly:
# `tr_plain_form()` gives no form for the other texts, which stay as they
# are stored.

#' A paragraph tag or a line break tag, opening or closing
#' @keywords internal
#' @noRd
TR_HTML_BLOCK <- "(?i)</?(p|br)\\b"

#' The line break written for a text whose source has none
#' @keywords internal
#' @noRd
TR_HTML_BR <- "<br />"

#' How the paragraphs and the line breaks of a text are written
#'
#' The form of a text is what the plain text of a cell lacks: the opening
#' tag of the first paragraph (`open`), the closing tag of the last one
#' (`close`), what stands between two paragraphs (`sep`), each with the
#' white space around it, the line break tag (`br`) and what follows a run
#' of line breaks (`run`, a new line or nothing). `br` may end with a new
#' line, where one follows each tag. A part the text does not have is `""`.
#' Without `sep`, a blank line of the plain text is two line breaks.
#'
#' @param x One text, with plain line endings.
#' @return A list `open`, `close`, `sep`, `br`, `run`, or `NULL` when the
#'   text has none of these tags or cannot be rebuilt exactly from its plain
#'   form: paragraphs or line breaks written in different ways, a paragraph
#'   inside another element, a new line that no tag asks for.
#' @keywords internal
#' @noRd
tr_plain_form <- function(x) {
  if (is.na(x) || !grepl(TR_HTML_BLOCK, x, perl = TRUE)) {
    return(NULL)
  }
  open <- close <- sep <- ""
  body <- x
  whole <- regmatches(
    x,
    regexec(
      "(?is)^(\\s*<p(?:\\s[^<>]*)?>\\s*)(.*?)(\\s*</p>\\s*)$",
      x,
      perl = TRUE
    )
  )[[1]]
  if (length(whole)) {
    open <- whole[2]
    body <- whole[3]
    close <- whole[4]
    seps <- unique(tr_matches("(?i)\\s*</p>\\s*<p(?:\\s[^<>]*)?>\\s*", body))
    if (length(seps) > 1L) {
      return(NULL)
    }
    if (length(seps)) {
      sep <- seps
    }
  }
  tag <- unique(tr_matches("(?i)<br\\s*/?>", body))
  if (length(tag) > 1L) {
    return(NULL)
  }
  # a new line may follow each line break tag, or each run of them
  ways <- if (length(tag)) {
    list(c(tag, ""), c(paste0(tag, "\n"), ""), c(tag, "\n"))
  } else {
    list(c("", ""))
  }
  for (way in ways) {
    form <- list(
      open = open,
      close = close,
      sep = sep,
      br = way[1],
      run = way[2]
    )
    shown <- tr_plain_show(x, form)
    if (!is.null(shown) && identical(tr_plain_restore(shown, form), x)) {
      return(form)
    }
  }
  NULL
}

#' Every match of a pattern in one text
#' @keywords internal
#' @noRd
tr_matches <- function(pattern, x) {
  regmatches(x, gregexpr(pattern, x, perl = TRUE))[[1]]
}

#' The line break of a form
#' @keywords internal
#' @noRd
tr_plain_br <- function(form) {
  if (nzchar(form$br)) form$br else TR_HTML_BR
}

#' New lines for the line breaks of a text, and the reverse
#'
#' A run of `n` line break tags, with what follows a run, is `n` new lines.
#' @keywords internal
#' @noRd
tr_plain_lines <- function(x, form) {
  br <- tr_plain_br(form)
  if (!nzchar(form$run)) {
    return(gsub(br, "\n", x, fixed = TRUE))
  }
  m <- gregexpr(
    paste0("(?:\\Q", br, "\\E)+\\Q", form$run, "\\E"),
    x,
    perl = TRUE
  )
  regmatches(x, m) <- lapply(regmatches(x, m), function(hit) {
    strrep("\n", (nchar(hit) - nchar(form$run)) %/% nchar(br))
  })
  x
}

#' @rdname tr_plain_lines
#' @keywords internal
#' @noRd
tr_plain_breaks <- function(x, form) {
  br <- tr_plain_br(form)
  if (!nzchar(form$run)) {
    return(gsub("\n", br, x, fixed = TRUE))
  }
  m <- gregexpr("\n+", x)
  regmatches(x, m) <- lapply(regmatches(x, m), function(hit) {
    paste0(strrep(br, nchar(hit)), form$run)
  })
  x
}

#' The plain text of a cell: a text without its paragraphs and line breaks
#'
#' @param x One text as stored.
#' @param form A form of `tr_plain_form()`.
#' @return The text with a new line for each line break and a blank line
#'   between two paragraphs, or `NULL` when the text is not written in this
#'   form: other tags around it, a paragraph or a line break tag left, or
#'   nothing to show.
#' @keywords internal
#' @noRd
tr_plain_show <- function(x, form) {
  body <- x
  if (nzchar(form$open)) {
    n <- nchar(x)
    n_open <- nchar(form$open)
    n_close <- nchar(form$close)
    fits <- n >= n_open + n_close &&
      startsWith(x, form$open) &&
      endsWith(x, form$close)
    if (!fits) {
      return(NULL)
    }
    body <- substr(x, n_open + 1L, n - n_close)
  }
  blocks <- body
  if (nzchar(form$sep)) {
    # the separator added at the end keeps a last empty block
    blocks <- strsplit(paste0(body, form$sep), form$sep, fixed = TRUE)[[1]]
  }
  out <- paste(tr_plain_lines(blocks, form), collapse = "\n\n")
  if (grepl(TR_HTML_BLOCK, out, perl = TRUE) || !nzchar(lss_trim(out))) {
    return(NULL)
  }
  out
}

#' The text to store for the plain text of a cell
#'
#' The reverse of `tr_plain_show()`. Where the form has paragraphs, blank
#' lines separate them, however many, and those at the two ends are left
#' out.
#' @keywords internal
#' @noRd
tr_plain_restore <- function(x, form) {
  blocks <- x
  if (nzchar(form$sep)) {
    blocks <- strsplit(paste0(x, "\n\n"), "\n{2,}", perl = TRUE)[[1]]
    blocks <- blocks[nzchar(blocks)]
    if (!length(blocks)) {
      blocks <- ""
    }
  }
  body <- paste(tr_plain_breaks(blocks, form), collapse = form$sep)
  paste0(form$open, body, form$close)
}

#' The text to store for a cell the translator may have written
#'
#' An empty cell stays empty. A cell written with paragraph or line break
#' tags is taken as it is: the translator wrote the text as it is stored.
#' @keywords internal
#' @noRd
tr_plain_read <- function(x, form) {
  if (!nzchar(x) || grepl(TR_HTML_BLOCK, x, perl = TRUE)) {
    return(x)
  }
  tr_plain_restore(x, form)
}

#' The parts of a form
#' @keywords internal
#' @noRd
TR_FORM_PARTS <- c("open", "close", "sep", "br", "run")

#' A form as one string, for a cell of the Excel file, and the reverse
#'
#' Each part is written as its length, a colon, the part and a semicolon:
#' the string says where each part ends, whatever it holds, and it starts
#' and ends with characters a spreadsheet keeps.
#'
#' @return `tr_form_encode()` gives one string. `tr_form_decode()` gives the
#'   form, or `NULL` for a string that is not one `tr_plain_form()` can
#'   give: a hidden cell that was changed is not trusted.
#' @keywords internal
#' @noRd
tr_form_encode <- function(form) {
  parts <- unlist(form[TR_FORM_PARTS], use.names = FALSE)
  paste0(nchar(parts), ":", parts, ";", collapse = "")
}

#' @rdname tr_form_encode
#' @keywords internal
#' @noRd
tr_form_decode <- function(x) {
  if (is.na(x) || !nzchar(x)) {
    return(NULL)
  }
  parts <- character(0)
  rest <- x
  for (i in seq_along(TR_FORM_PARTS)) {
    n <- suppressWarnings(as.integer(sub("^([0-9]+):.*$", "\\1", rest)))
    head <- nchar(sub("^([0-9]+:).*$", "\\1", rest))
    if (
      !grepl("^[0-9]+:", rest) ||
        is.na(n) ||
        substr(rest, head + n + 1L, head + n + 1L) != ";"
    ) {
      return(NULL)
    }
    parts <- c(parts, substr(rest, head + 1L, head + n))
    rest <- substr(rest, head + n + 2L, nchar(rest))
  }
  if (nzchar(rest)) {
    return(NULL)
  }
  form <- as.list(stats::setNames(parts, TR_FORM_PARTS))
  if (tr_form_valid(form)) form else NULL
}

#' Is a form one that `tr_plain_form()` can give?
#' @keywords internal
#' @noRd
tr_form_valid <- function(form) {
  has <- function(part) nzchar(form[[part]])
  fits <- function(part, pattern) {
    !has(part) || grepl(pattern, form[[part]], perl = TRUE)
  }
  p <- "<p(?:\\s[^<>]*)?>"
  fits("open", paste0("(?is)^\\s*", p, "\\s*$")) &&
    fits("close", "(?i)^\\s*</p>\\s*$") &&
    fits("sep", paste0("(?is)^\\s*</p>\\s*", p, "\\s*$")) &&
    fits("br", "(?i)^<br\\s*/?>\\n?\\z") &&
    form$run %in% c("", "\n") &&
    has("open") == has("close") &&
    (has("open") || !has("sep")) &&
    (has("br") || !has("run")) &&
    (has("open") || has("br"))
}

#' The plain form of the lines of a translation file
#'
#' A line is shown in plain text when its source text has a form and its
#' translation, if it has one, is written in the same form. The two cells of
#' a line are then read back with one rule.
#'
#' @param source,translation The texts of the lines, as stored.
#' @return A data frame: the two texts to show (`source`, `translation`)
#'   and `form`, the form of the line as one string, `""` on a line shown as
#'   it is stored.
#' @keywords internal
#' @noRd
tr_plain_table <- function(source, translation) {
  out <- data.frame(
    source = source,
    translation = translation,
    form = rep("", length(source)),
    stringsAsFactors = FALSE
  )
  for (i in which(grepl(TR_HTML_BLOCK, source, perl = TRUE))) {
    form <- tr_plain_form(source[i])
    if (is.null(form)) {
      next
    }
    shown <- ""
    if (nzchar(translation[i])) {
      shown <- tr_plain_show(translation[i], form)
      same <- !is.null(shown) &&
        identical(tr_plain_restore(shown, form), translation[i])
      if (!same) {
        next
      }
    }
    out$source[i] <- tr_plain_show(source[i], form)
    out$translation[i] <- shown
    out$form[i] <- tr_form_encode(form)
  }
  out
}

# ---- Inline codes of an XLIFF file -------------------------------------------

#' The HTML elements that have no closing tag
#' @keywords internal
#' @noRd
TR_HTML_VOID <- c(
  "area",
  "base",
  "br",
  "col",
  "embed",
  "hr",
  "img",
  "input",
  "link",
  "meta",
  "param",
  "source",
  "track",
  "wbr"
)

#' The pieces of a text: its tags and what stands between them
#'
#' Each tag becomes an inline code of XLIFF 1.2 that holds the tag itself:
#' `bpt` and `ept` for an opening tag and its closing tag, `ph` for a tag
#' that stands alone (a line break, an image, a comment), `it` for an
#' opening or a closing tag whose partner is not in the text. The codes are
#' numbered in the order of the text, and a closing tag takes the number of
#' its opening tag. The text read back is the pieces put end to end.
#'
#' @param x One text.
#' @return A data frame with one row per piece: `kind` (`"text"`, `"bpt"`,
#'   `"ept"`, `"ph"` or `"it"`), `text`, `id`, `name` (the element, lower
#'   case) and `pos` (`"open"` or `"close"` for `it`).
#' @keywords internal
#' @noRd
tr_inline <- function(x) {
  m <- gregexpr("(?s)<(?:/?[A-Za-z][^<>]*|!--.*?--)>", x, perl = TRUE)
  tags <- regmatches(x, m)[[1]]
  n <- length(tags)
  if (!n) {
    return(data.frame(
      kind = "text",
      text = x,
      id = NA_integer_,
      name = NA_character_,
      pos = NA_character_,
      stringsAsFactors = FALSE
    ))
  }
  between <- regmatches(x, m, invert = TRUE)[[1]]
  name <- tolower(sub("^</?([A-Za-z][A-Za-z0-9]*).*$", "\\1", tags))
  comment <- startsWith(tags, "<!--")
  name[comment] <- NA_character_
  closing <- startsWith(tags, "</")
  alone <- comment | endsWith(tags, "/>") | (name %in% TR_HTML_VOID & !closing)
  kind <- ifelse(alone, "ph", "it")
  pos <- ifelse(alone, NA_character_, ifelse(closing, "close", "open"))
  id <- seq_len(n)
  # an opening tag waits for its closing tag; one that closes nothing open
  # stays alone
  open <- integer(0)
  for (i in which(!alone)) {
    if (!closing[i]) {
      open <- c(open, i)
    } else if (length(open) && name[open[length(open)]] == name[i]) {
      j <- open[length(open)]
      open <- open[-length(open)]
      kind[j] <- "bpt"
      kind[i] <- "ept"
      pos[c(i, j)] <- NA_character_
      id[i] <- id[j]
    }
  }
  id <- match(id, unique(id))
  pieces <- data.frame(
    kind = c(rbind(rep("text", n), kind), "text"),
    text = c(rbind(between[seq_len(n)], tags), between[n + 1L]),
    id = c(rbind(rep(NA_integer_, n), id), NA_integer_),
    name = c(rbind(rep(NA_character_, n), name), NA_character_),
    pos = c(rbind(rep(NA_character_, n), pos), NA_character_),
    stringsAsFactors = FALSE
  )
  pieces[pieces$kind != "text" | nzchar(pieces$text), , drop = FALSE]
}

#' The type of an inline code, as XLIFF 1.2 names it
#'
#' The standard names where there is one, `x-html-` and the element
#' otherwise. XLIFF has one list of names for the codes that stand alone and
#' another for the others.
#' @keywords internal
#' @noRd
tr_inline_ctype <- function(name, kind) {
  alone <- c(br = "lb", img = "image")
  paired <- c(
    b = "bold",
    strong = "bold",
    i = "italic",
    em = "italic",
    u = "underlined",
    a = "link"
  )
  out <- ifelse(kind == "ph", unname(alone[name]), unname(paired[name]))
  other <- is.na(out) & !is.na(name)
  out[other] <- paste0("x-html-", name[other])
  out
}

#' Write a text into a node of an XLIFF file, its tags as inline codes
#'
#' @param node The `source` or `target` element.
#' @param x One text.
#' @param text_node A function that gives a text node for a string.
#' @keywords internal
#' @noRd
tr_inline_write <- function(node, x, text_node) {
  if (!grepl("<", x, fixed = TRUE)) {
    xml2::xml_text(node) <- x
    return(invisible(node))
  }
  pieces <- tr_inline(x)
  ctype <- tr_inline_ctype(pieces$name, pieces$kind)
  # an element that holds elements only is indented when the file is
  # written, and the indentation would be read back as text: an empty text
  # node makes its content mixed, which is written as it is
  if (!any(pieces$kind == "text")) {
    xml2::xml_add_child(node, text_node(""))
  }
  for (i in seq_len(nrow(pieces))) {
    kind <- pieces$kind[i]
    if (kind == "text") {
      xml2::xml_add_child(node, text_node(pieces$text[i]))
      next
    }
    attrs <- list(id = as.character(pieces$id[i]))
    if (kind == "it") {
      attrs$pos <- pieces$pos[i]
    }
    # the closing code takes the type of its opening code
    if (kind != "ept" && !is.na(ctype[i])) {
      attrs$ctype <- ctype[i]
    }
    do.call(
      xml2::xml_add_child,
      c(list(node, kind, pieces$text[i]), attrs)
    )
  }
  invisible(node)
}

#' A function that gives text nodes to add to an XML document
#'
#' xml2 adds an element by its name and has no call for a text that stands
#' between two elements: the text node of a small document is copied.
#' @keywords internal
#' @noRd
tr_text_node_maker <- function() {
  holder <- xml2::read_xml("<r>x</r>")
  node <- xml2::xml_contents(holder)[[1]]
  function(text) {
    xml2::xml_text(node) <- text
    node
  }
}
