# The checker of the document model
#
# doc_check() walks a document and stops at the first breach of the
# contract (dev/native-writers/DESIGN.md), naming the node. The writers run
# it first and then trust the tree, so they hold no defensive code of their
# own. A breach is a bug in the renderer that built the tree, never
# something a user typed.
#
# A document can hold tens of thousands of nodes, and in R a regular
# expression or a pasted string costs far more than a comparison. So the
# strings are tested in one pass, the values that repeat (colors,
# languages) are tested once, and the walk builds no path: when it meets a
# breach, a second walk builds the paths to name it.

# What each kind of node, and each record without a kind, may hold: the
# field and the type of its value. "tree" marks a field the walk checks
# itself.
doc_fields <- list(
  document = c(
    blocks = "tree",
    page = "tree",
    defaults = "tree",
    meta = "tree",
    styles = "tree",
    header = "tree",
    footer = "tree",
    header_first = "tree",
    footer_first = "tree",
    settings = "tree"
  ),
  page = c(
    width = "size",
    height = "size",
    margin = "box",
    header = "length",
    footer = "length"
  ),
  defaults = c(
    font_body = "text",
    font_code = "text",
    size = "font_size",
    color = "color"
  ),
  meta = c(
    title = "text",
    subject = "string",
    author = "string",
    lang = "lang",
    custom = "custom"
  ),
  settings = c(hyphenate = "flag", update_fields = "flag"),
  style = c(
    id = "id",
    name = "style_name",
    based_on = "id",
    level = "level",
    par = "tree",
    run = "tree"
  ),
  style_par = c(
    align = "par_align",
    space_before = "length",
    space_after = "length",
    indent = "length",
    hanging = "length",
    keep_next = "flag",
    keep_lines = "flag",
    hyphenate = "flag",
    rule_below = "rule"
  ),
  style_run = c(
    bold = "flag",
    italic = "flag",
    underline = "flag",
    color = "color",
    size = "font_size",
    font = "font"
  ),
  par = c(
    runs = "tree",
    style = "id",
    level = "level",
    align = "par_align",
    space_before = "length",
    space_after = "length",
    indent = "length",
    hanging = "length",
    keep_next = "flag",
    keep_lines = "flag",
    hyphenate = "flag",
    rule_below = "rule",
    tabs = "tree",
    id = "id",
    dir = "dir",
    size = "font_size"
  ),
  tabstop = c(pos = "stop_pos", align = "stop_align", leader = "leader"),
  rule = c(width = "stroke", color = "color"),
  table = c(
    widths = "widths",
    rows = "tree",
    header_rows = "count",
    align = "table_align",
    grid = "rule",
    vlines = "flag",
    padding = "box"
  ),
  row = c(
    cells = "tree",
    keep_next = "flag",
    keep_together = "flag",
    rule_above = "edge",
    rule_below = "edge",
    padding = "box"
  ),
  cell = c(
    blocks = "tree",
    colspan = "count",
    fill = "color",
    valign = "valign",
    id = "id"
  ),
  space = c(height = "size", keep_next = "flag", space_before = "length"),
  page_break = character(),
  text = c(
    text = "text",
    bold = "flag",
    italic = "flag",
    underline = "flag",
    color = "color",
    size = "font_size",
    font = "font",
    vert = "vert",
    lang = "lang",
    noproof = "flag"
  ),
  `break` = character(),
  tab = character(),
  field = c(
    type = "field_type",
    target = "id",
    style = "id",
    bold = "flag",
    italic = "flag",
    color = "color",
    size = "font_size",
    font = "font",
    lang = "lang",
    noproof = "flag"
  ),
  link = c(url = "url", runs = "tree"),
  ref = c(target = "id", runs = "tree"),
  image = c(path = "text", width = "size", height = "size", alt = "string")
)

# The fields each of them must hold.
doc_required <- list(
  document = c("blocks", "page", "defaults", "meta"),
  page = c("width", "height", "margin", "header", "footer"),
  defaults = c("font_body", "font_code", "size"),
  meta = c("title", "lang"),
  style = c("id", "name"),
  par = "runs",
  tabstop = c("pos", "align", "leader"),
  rule = c("width", "color"),
  table = c("widths", "rows"),
  row = "cells",
  cell = "blocks",
  space = "height",
  text = "text",
  field = "type",
  link = c("url", "runs"),
  ref = c("target", "runs"),
  image = c("path", "width", "height", "alt")
)

# The values of the types that take one word of a set.
doc_choices <- list(
  font = c("body", "code"),
  vert = c("super", "sub"),
  par_align = c("left", "center", "right", "justify"),
  table_align = c("left", "center"),
  valign = c("top", "center", "bottom"),
  dir = "rtl",
  field_type = c("page", "pages", "pageref", "running"),
  stop_align = c("left", "right"),
  leader = c("none", "dot")
)

# The types that follow a pattern. Their values repeat from node to node,
# so each distinct value is matched once (doc_matches()).
doc_patterns <- c(
  color = "^#[0-9A-Fa-f]{6}$",
  lang = "^[A-Za-z]{2,3}(-[A-Za-z0-9]{1,8})*$",
  id = "^[A-Za-z][A-Za-z0-9_]{0,39}$",
  style_name = "^[A-Za-z][A-Za-z0-9 -]{0,59}$",
  url = "^(https?://|mailto:)[^[:space:]]+$"
)

# The bounds of a measure, in points. Word takes no page wider or taller
# than 22 inches, so nothing in a document is longer, and it counts in
# twentieths of a point: a smaller measure would be written as zero. Its
# font sizes go from 1 to 1638 points. Within these bounds no number
# overflows in the units of the file (twips, half-points, EMU).
doc_min_size <- 0.05
doc_max_length <- 1584
doc_min_font_size <- 1
doc_max_font_size <- 1638

# What a value of each type must be, for the message of a breach.
doc_must <- c(
  flag = "must be `TRUE` or `FALSE`",
  text = "must be one string that is not empty",
  string = "must be one string",
  size = "must be a number from 0.05 to 1584, in points",
  font_size = "must be a number from 1 to 1638, in points",
  length = "must be a number from 0 to 1584, in points",
  stroke = "must be a number from 0.25 to 12, in points",
  count = "must be a whole number, 1 or more",
  level = "must be a whole number from 1 to 9",
  box = "must be four numbers from 0 to 1584, in points: top, right, bottom, left",
  widths = "must be the width of each column: numbers from 0.05 to 1584, in points",
  stop_pos = "must be a number from 0.05 to 1584, in points, or \"end\"",
  custom = "must be a character vector with a name of its own for each value",
  color = "must be a color written `#RRGGBB`",
  lang = "must be a BCP 47 language tag such as `fr` or `de-CH`",
  id = "must start with a letter and hold at most 40 letters, digits and underscores",
  style_name = "must start with a letter and hold at most 60 letters, digits, spaces and hyphens",
  url = "must be an address that starts with `http://`, `https://` or `mailto:` and holds no space"
)

# The fields of the nodes that hold nothing but what the walk checks
# itself. Most nodes of a document are of these: they skip the test of
# their fields.
doc_bare <- list(
  par = c("kind", "runs"),
  cell = c("kind", "blocks"),
  row = c("kind", "cells"),
  `break` = "kind",
  tab = "kind",
  page_break = "kind"
)

doc_block_kinds <- c("par", "table", "space", "page_break")
doc_inline_kinds <- c("text", "break", "tab", "field", "link", "ref", "image")
# Inside a link: no tab (the stops belong to the paragraph), no image, no
# other link.
doc_linked_kinds <- c("text", "break", "field")
doc_plain_text <- c("kind", "text")

#' Check a document before it is written
#'
#' @param doc A `doc_document()`.
#' @return `doc`, invisibly. A breach raises `lssdoc_bad_document`, whose
#'   `path` field names the node.
#' @keywords internal
#' @noRd
doc_check <- function(doc) {
  doc_check_strings(doc)
  sound <- tryCatch(
    {
      doc_walk(doc, trace = FALSE)
      TRUE
    },
    lssdoc_doc_breach = function(cnd) FALSE
  )
  if (!sound) {
    doc_walk(doc, trace = TRUE)
    # Not reached: the walk finds the same breach with and without the trace.
    doc_fail("document", "fails a first check and passes a second") # nocov
  }
  invisible(doc)
}

#' Walk the document
#'
#' @param trace `FALSE` for the walk that only finds out whether there is a
#'   breach: every path is `NULL` and nothing is pasted. `TRUE` for the one
#'   that names it.
#' @keywords internal
#' @noRd
doc_walk <- function(doc, trace) {
  root <- function(name) if (trace) name

  st <- new.env(parent = emptyenv())
  st$ids <- new.env(parent = emptyenv()) # anchors, by lower-case name
  st$wanted <- new.env(parent = emptyenv()) # targets of the references
  st$seen <- lapply(doc_patterns, \(pattern) new.env(parent = emptyenv()))
  st$running <- FALSE # inside a header or a footer
  st$styles <- list()

  doc_check_node(doc, "document", root("document"), st)
  page <- doc[["page"]]
  doc_check_node(page, "page", root("page"), st)
  margin <- page[["margin"]]
  st$text_width <- page[["width"]] - margin[[2L]] - margin[[4L]]
  if (
    st$text_width <= 0 ||
      page[["height"]] - margin[[1L]] - margin[[3L]] <= 0
  ) {
    doc_fail(root("page$margin"), "leaves no room for the text")
  }
  doc_check_fields(doc[["defaults"]], "defaults", root("defaults"), st, FALSE)
  doc_check_fields(doc[["meta"]], "meta", root("meta"), st, FALSE)
  st$hyphenate <- FALSE
  if (!is.null(doc[["settings"]])) {
    doc_check_fields(doc[["settings"]], "settings", root("settings"), st, FALSE)
    st$hyphenate <- isTRUE(doc[["settings"]][["hyphenate"]])
  }
  st$styles <- doc_check_styles(doc[["styles"]], root("styles"), st)

  st$running <- TRUE
  for (part in c("header", "footer", "header_first", "footer_first")) {
    if (!is.null(doc[[part]])) {
      doc_check_pars(doc[[part]], root(part), st)
    }
  }
  st$running <- FALSE
  doc_check_blocks(doc[["blocks"]], root("blocks"), st)

  for (target in ls(st$wanted)) {
    anchor <- st$ids[[tolower(target)]]
    if (is.null(anchor) || !identical(anchor[[1L]], target)) {
      doc_fail(
        if (trace) st$wanted[[target]],
        sprintf("points to the anchor `%s`, which no node has", target)
      )
    }
  }
  invisible()
}

#' The path of an element, or `NULL` in a walk that builds none
#' @keywords internal
#' @noRd
doc_at <- function(path, ...) {
  if (!is.null(path)) paste0(path, ...)
}

#' Raise the error of a breach
#'
#' @param path Where the breach is, written as R would reach it from the
#'   document. `NULL` in the walk that builds no path: the breach is then
#'   signaled to doc_check(), which walks again to name it.
#' @param problem What is wrong, as the end of a sentence whose subject is
#'   the path.
#' @keywords internal
#' @noRd
doc_fail <- function(path, problem) {
  if (is.null(path)) {
    stop(structure(
      class = c("lssdoc_doc_breach", "condition"),
      list(message = "breach", call = NULL)
    ))
  }
  lssdoc_abort(
    c(
      "The document to write is not sound.",
      "x" = "{.code {path}} {problem}.",
      "i" = "This is a bug in lssdoc. Please report it at {.url https://github.com/amaltawfik/lssdoc/issues}."
    ),
    class = "lssdoc_bad_document",
    path = path,
    call = NULL,
    .envir = environment()
  )
}

#' No string of the document holds what a file cannot
#'
#' One pass over every string at once. The walk that names the culprit
#' runs only when there is one.
#' @keywords internal
#' @noRd
doc_check_strings <- function(doc) {
  strings <- unlist(doc, use.names = FALSE)
  if (is.character(strings) && doc_strings_sound(strings)) {
    return(invisible())
  }
  doc_find_string(doc, "")
  invisible()
}

doc_strings_sound <- function(x) {
  all(validUTF8(x)) && !any(grepl(doc_forbidden, x, perl = TRUE))
}

doc_find_string <- function(x, path) {
  fields <- names(x)
  for (i in seq_along(x)) {
    at <- if (is.null(fields)) {
      paste0(path, "[[", i, "]]")
    } else if (nzchar(path)) {
      paste0(path, "$", fields[i])
    } else {
      fields[i]
    }
    if (is.list(x[[i]])) {
      doc_find_string(x[[i]], at)
    } else if (is.character(x[[i]]) && !doc_strings_sound(x[[i]])) {
      doc_fail(
        at,
        if (all(validUTF8(x[[i]]))) {
          "holds a line break, a tab or another control character"
        } else {
          "must be valid UTF-8"
        }
      )
    }
  }
  invisible()
}

#' A list of nodes: a list without names
#' @keywords internal
#' @noRd
doc_is_list <- function(x) {
  is.list(x) && is.null(names(x))
}

#' `x` is a node of one of `kinds`, with sound fields
#' @return The kind.
#' @keywords internal
#' @noRd
doc_check_node <- function(x, kinds, path, st) {
  kind <- if (is.list(x) && identical(names(x)[1L], "kind")) x[[1L]]
  if (
    !(is.character(kind) &&
      length(kind) == 1L &&
      !is.na(kind) &&
      any(kind == kinds))
  ) {
    doc_fail(path, paste0("must be a node of kind ", doc_quoted(kinds)))
  }
  if (!identical(names(x), doc_bare[[kind]])) {
    doc_check_fields(x, kind, path, st, TRUE)
  }
  kind
}

#' The fields of `x` are those of `what`, with values of the right type
#' @param node `FALSE` for a record, which has no `kind`.
#' @keywords internal
#' @noRd
doc_check_fields <- function(x, what, path, st, node) {
  fields <- names(x)
  if (!is.list(x) || is.null(fields)) {
    doc_fail(path, "must be a list of named fields")
  }
  types <- doc_fields[[what]][fields]
  for (i in seq_along(fields)) {
    if (node && i == 1L) {
      next
    }
    type <- types[[i]]
    if (is.na(type)) {
      doc_fail(
        path,
        sprintf(
          "holds a field `%s`, which %s does not have",
          fields[i],
          if (node) paste0("a `", what, "` node") else "it"
        )
      )
    }
    if (type == "tree") {
      next
    }
    if (type == "edge" && isFALSE(x[[i]])) {
      # No line on that edge of the row.
      next
    }
    if (type == "rule" || type == "edge") {
      doc_check_fields(
        x[[i]],
        "rule",
        doc_at(path, "$", fields[i]),
        st,
        FALSE
      )
    } else if (!doc_value_sound(x[[i]], type, st)) {
      doc_fail(
        doc_at(path, "$", fields[i]),
        if (is.null(doc_choices[[type]])) {
          doc_must[[type]]
        } else {
          paste0("must be ", doc_quoted(doc_choices[[type]]))
        }
      )
    }
  }
  # A node of two fields cannot hold one twice: `kind` is not a field of
  # any kind, so the loop above has refused it. The default method is
  # called by name: finding it costs more than running it.
  if (length(fields) > 1L + node && anyDuplicated.default(fields)) {
    doc_fail(
      path,
      sprintf(
        "holds the field `%s` twice",
        fields[anyDuplicated.default(fields)]
      )
    )
  }
  required <- doc_required[[what]]
  if (anyNA(match(required, fields))) {
    doc_fail(
      path,
      sprintf(
        "lacks the field `%s`",
        setdiff(required, fields)[1L]
      )
    )
  }
  invisible()
}

#' Whether a value is of its type
#' @keywords internal
#' @noRd
doc_value_sound <- function(x, type, st) {
  switch(
    type,
    flag = is.logical(x) && length(x) == 1L && !is.na(x),
    text = is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x),
    string = is.character(x) && length(x) == 1L && !is.na(x),
    size = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= doc_min_size &&
      x <= doc_max_length,
    font_size = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= doc_min_font_size &&
      x <= doc_max_font_size,
    length = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= 0 &&
      x <= doc_max_length,
    stroke = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= 0.25 &&
      x <= 12,
    count = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= 1 &&
      x == trunc(x),
    level = is.numeric(x) &&
      length(x) == 1L &&
      is.finite(x) &&
      x >= 1 &&
      x <= 9 &&
      x == trunc(x),
    box = is.numeric(x) &&
      length(x) == 4L &&
      all(is.finite(x)) &&
      all(x >= 0) &&
      all(x <= doc_max_length),
    widths = is.numeric(x) &&
      length(x) >= 1L &&
      all(is.finite(x)) &&
      all(x >= doc_min_size) &&
      all(x <= doc_max_length),
    stop_pos = identical(x, "end") ||
      (is.numeric(x) &&
        length(x) == 1L &&
        is.finite(x) &&
        x >= doc_min_size &&
        x <= doc_max_length),
    custom = doc_is_custom(x),
    color = ,
    lang = ,
    id = ,
    style_name = ,
    url = doc_matches(x, type, st),
    is.character(x) &&
      length(x) == 1L &&
      !is.na(x) &&
      any(x == doc_choices[[type]])
  )
}

#' Whether a string follows the pattern of its type
#'
#' A value already matched is not matched again: a document has a few
#' colors and languages, each on thousands of nodes.
#' @keywords internal
#' @noRd
doc_matches <- function(x, type, st) {
  if (!(is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x))) {
    return(FALSE)
  }
  # R takes no name of more than 10,000 bytes in an environment: a long
  # value, a web address for instance, is matched each time.
  if (nchar(x, type = "bytes") > 1000L) {
    return(grepl(doc_patterns[[type]], x))
  }
  seen <- st$seen[[type]]
  if (!is.null(seen[[x]])) {
    return(TRUE)
  }
  if (!grepl(doc_patterns[[type]], x)) {
    return(FALSE)
  }
  seen[[x]] <- TRUE
  TRUE
}

doc_is_custom <- function(x) {
  keys <- names(x)
  is.character(x) &&
    length(x) >= 1L &&
    !anyNA(x) &&
    !is.null(keys) &&
    !anyNA(keys) &&
    all(nzchar(keys)) &&
    !anyDuplicated.default(tolower(keys)) &&
    doc_strings_sound(keys)
}

#' `"a", "b" or "c"`
#' @keywords internal
#' @noRd
doc_quoted <- function(x) {
  x <- paste0("\"", x, "\"")
  n <- length(x)
  if (n == 1L) {
    x
  } else {
    paste0(paste(x[-n], collapse = ", "), " or ", x[n])
  }
}

#' The styles: distinct, based on styles that exist, without a loop
#' @return For each style id, the paragraph properties it gives, those of
#'   the styles it is based on included.
#' @keywords internal
#' @noRd
doc_check_styles <- function(styles, path, st) {
  if (is.null(styles)) {
    return(list())
  }
  if (!doc_is_list(styles)) {
    doc_fail(path, "must be a list of styles, without names")
  }
  at <- if (is.null(path)) {
    vector("list", length(styles))
  } else {
    as.list(sprintf("%s[[%d]]", path, seq_along(styles)))
  }
  for (i in seq_along(styles)) {
    style <- styles[[i]]
    doc_check_node(style, "style", at[[i]], st)
    if (!is.null(style[["par"]])) {
      doc_check_fields(
        style[["par"]],
        "style_par",
        doc_at(at[[i]], "$par"),
        st,
        FALSE
      )
      doc_check_hyphenate(
        style[["par"]][["hyphenate"]],
        doc_at(at[[i]], "$par$hyphenate"),
        st
      )
    }
    if (!is.null(style[["run"]])) {
      doc_check_fields(
        style[["run"]],
        "style_run",
        doc_at(at[[i]], "$run"),
        st,
        FALSE
      )
    }
  }
  # Word compares the names of styles without regard to case, and
  # "Normal" is its style for a paragraph that names none: the defaults of
  # the document say what that paragraph looks like.
  ids <- vapply(styles, \(s) s[["id"]], character(1))
  shown <- vapply(styles, \(s) s[["name"]], character(1))
  for (field in c("id", "name")) {
    values <- tolower(if (field == "id") ids else shown)
    twice <- anyDuplicated.default(values)
    if (twice) {
      doc_fail(
        doc_at(at[[twice]], "$", field),
        sprintf("repeats the %s of another style", field)
      )
    }
    taken <- match("normal", values)
    if (!is.na(taken)) {
      doc_fail(
        doc_at(at[[taken]], "$", field),
        "must not be `Normal`, the style of a paragraph that names none"
      )
    }
  }
  bases <- lapply(styles, \(s) s[["based_on"]])
  for (i in seq_along(styles)) {
    if (!is.null(bases[[i]]) && !(bases[[i]] %in% ids)) {
      doc_fail(
        doc_at(at[[i]], "$based_on"),
        "names a style that does not exist"
      )
    }
  }

  resolve <- function(i, depth) {
    par <- styles[[i]][["par"]]
    if (is.null(par)) {
      par <- list()
    }
    if (is.null(bases[[i]])) {
      return(par)
    }
    if (depth > length(styles)) {
      doc_fail(doc_at(at[[i]], "$based_on"), "leads back to the style itself")
    }
    modifyList(resolve(match(bases[[i]], ids), depth + 1L), par)
  }
  known <- vector("list", length(styles))
  names(known) <- ids
  for (i in seq_along(styles)) {
    par <- resolve(i, 1L)
    doc_check_hanging(
      par[["indent"]],
      par[["hanging"]],
      doc_at(at[[i]], "$par$hanging")
    )
    known[[i]] <- par
  }
  known
}

#' A paragraph is hyphenated only where the document turns hyphenation on
#'
#' Word hyphenates a document or none of it, and a paragraph can only opt
#' out. Typst would hyphenate the one paragraph that asks for it: the two
#' files would differ.
#' @param hyphenate The field of a paragraph or of a style, or `NULL`.
#' @param path The path of that field.
#' @keywords internal
#' @noRd
doc_check_hyphenate <- function(hyphenate, path, st) {
  if (isTRUE(hyphenate) && !st$hyphenate) {
    doc_fail(
      path,
      "is `TRUE` in a document whose settings do not turn hyphenation on"
    )
  }
  invisible()
}

#' The first line of a paragraph does not start left of the margin
#' @param path The path of the hanging indent.
#' @keywords internal
#' @noRd
doc_check_hanging <- function(indent, hanging, path) {
  if (!is.null(hanging) && hanging > (if (is.null(indent)) 0 else indent)) {
    doc_fail(
      path,
      "is larger than the indent: the first line would start left of the margin"
    )
  }
  invisible()
}

#' The blocks of the body
#' @keywords internal
#' @noRd
doc_check_blocks <- function(blocks, path, st) {
  if (!doc_is_list(blocks)) {
    doc_fail(path, "must be a list of blocks, without names")
  }
  before <- ""
  for (i in seq_along(blocks)) {
    at <- doc_at(path, "[[", i, "]]")
    block <- blocks[[i]]
    kind <- doc_check_node(block, doc_block_kinds, at, st)
    if (kind == "par") {
      doc_check_par(block, at, st)
    } else if (kind == "table") {
      if (before == "table") {
        doc_fail(
          at,
          "follows another table with no block between them: Word would join the two"
        )
      }
      doc_check_table(block, at, st)
    } else if (kind == "page_break") {
      # Word carries the break on the block that follows, and an empty
      # page is not something the two writers would agree on.
      if (i == 1L || i == length(blocks) || before == "page_break") {
        doc_fail(at, "must sit between two blocks that are not page breaks")
      }
    }
    before <- kind
  }
  invisible()
}

#' A list of paragraphs: a header, a footer, the content of a cell
#' @keywords internal
#' @noRd
doc_check_pars <- function(pars, path, st, least = 0L) {
  if (!doc_is_list(pars) || length(pars) < least) {
    doc_fail(
      path,
      paste0(
        "must be a list of ",
        if (least > 0L) "at least one paragraph" else "paragraphs",
        ", without names"
      )
    )
  }
  for (i in seq_along(pars)) {
    at <- doc_at(path, "[[", i, "]]")
    doc_check_node(pars[[i]], "par", at, st)
    doc_check_par(pars[[i]], at, st)
  }
  invisible()
}

#' A paragraph whose fields are sound: its runs, its anchor, its style, its
#' tabs
#' @keywords internal
#' @noRd
doc_check_par <- function(par, at, st) {
  runs <- par[["runs"]]
  if (!doc_is_list(runs)) {
    doc_fail(doc_at(at, "$runs"), "must be a list of runs, without names")
  }
  n_tabs <- 0L
  for (i in seq_along(runs)) {
    run <- runs[[i]]
    # Most runs are plain text: they are tested here, without the calls
    # the general test makes.
    if (
      is.list(run) &&
        length(run) == 2L &&
        identical(names(run), doc_plain_text) &&
        identical(run[[1L]], "text") &&
        is.character(text <- run[[2L]]) &&
        length(text) == 1L &&
        !is.na(text) &&
        nzchar(text)
    ) {
      next
    }
    run_at <- doc_at(at, "$runs[[", i, "]]")
    kind <- doc_check_node(run, doc_inline_kinds, run_at, st)
    if (kind == "tab") {
      n_tabs <- n_tabs + 1L
    } else if (kind != "text" && kind != "break") {
      doc_check_inline(run, kind, run_at, st)
    }
  }

  id <- par[["id"]]
  if (!is.null(id)) {
    if (st$running) {
      doc_fail(
        doc_at(at, "$id"),
        "is an anchor in a header or a footer, which repeats on every page"
      )
    }
    doc_claim_id(id, at, st)
  }
  style <- par[["style"]]
  if (!is.null(style) && is.null(st$styles[[style]])) {
    doc_fail(doc_at(at, "$style"), "names a style that does not exist")
  }
  if (!st$hyphenate) {
    doc_check_hyphenate(par[["hyphenate"]], doc_at(at, "$hyphenate"), st)
  }
  if (
    n_tabs > 0L ||
      !is.null(par[["tabs"]]) ||
      !is.null(par[["hanging"]]) ||
      (!is.null(par[["indent"]]) && !is.null(style))
  ) {
    doc_check_tabs(par, n_tabs, at, st)
  }
  invisible()
}

#' The tabs of a paragraph have a stop each, and the stops are in order
#'
#' Word moves a tab to the next stop on the right, and the Typst writer
#' cuts the line at each tab: both give the same line only when the stops
#' go from left to right, the one at the end of the line last.
#' @keywords internal
#' @noRd
doc_check_tabs <- function(par, n_tabs, at, st) {
  inherited <- if (is.null(par[["style"]])) {
    list()
  } else {
    st$styles[[par[["style"]]]]
  }
  indent <- par[["indent"]]
  if (is.null(indent)) {
    indent <- inherited[["indent"]]
  }
  if (is.null(indent)) {
    indent <- 0
  }
  hanging <- par[["hanging"]]
  if (is.null(hanging)) {
    hanging <- inherited[["hanging"]]
  }
  doc_check_hanging(indent, hanging, doc_at(at, "$hanging"))

  tabs <- par[["tabs"]]
  if (!is.null(tabs)) {
    if (!doc_is_list(tabs) || length(tabs) == 0L) {
      doc_fail(
        doc_at(at, "$tabs"),
        "must be a list of at least one tab stop, without names"
      )
    }
    last <- indent
    for (i in seq_along(tabs)) {
      tab <- tabs[[i]]
      tab_at <- doc_at(at, "$tabs[[", i, "]]")
      doc_check_fields(tab, "tabstop", tab_at, st, FALSE)
      pos <- tab[["pos"]]
      if (identical(pos, "end")) {
        if (i < length(tabs)) {
          doc_fail(
            tab_at,
            "is at the end of the line and must be the last stop"
          )
        }
        if (tab[["align"]] != "right") {
          doc_fail(
            doc_at(tab_at, "$align"),
            "must be \"right\" for the stop at the end of the line"
          )
        }
      } else {
        if (tab[["align"]] != "left") {
          doc_fail(
            doc_at(tab_at, "$pos"),
            "must be \"end\" for a right-aligned stop"
          )
        }
        if (tab[["leader"]] != "none") {
          doc_fail(
            doc_at(tab_at, "$leader"),
            "must be \"none\": only the stop at the end of the line takes a leader"
          )
        }
        if (pos <= last) {
          doc_fail(
            doc_at(tab_at, "$pos"),
            "must lie right of the indent and of the stop before it"
          )
        }
        last <- pos
      }
    }
  }
  # A hanging indent is a stop of its own, where the text of the first
  # line starts.
  stops <- length(tabs) + (!is.null(hanging) && hanging > 0)
  if (n_tabs > stops) {
    doc_fail(
      at,
      sprintf(
        "has %d %s for %d tab %s",
        n_tabs,
        if (n_tabs == 1L) "tab" else "tabs",
        stops,
        if (stops == 1L) "stop" else "stops"
      )
    )
  }
  invisible()
}

#' A field, a link, a reference or an image
#' @keywords internal
#' @noRd
doc_check_inline <- function(run, kind, at, st) {
  if (kind == "field") {
    type <- run[["type"]]
    if (type == "pageref") {
      if (is.null(run[["target"]])) {
        doc_fail(at, "lacks the field `target`: the anchor whose page it gives")
      }
      doc_want(run[["target"]], at, st)
    } else if (!is.null(run[["target"]])) {
      doc_fail(
        doc_at(at, "$target"),
        "belongs to a field of type \"pageref\" only"
      )
    }
    if (type == "running") {
      if (is.null(run[["style"]])) {
        doc_fail(
          at,
          "lacks the field `style`: the style of the paragraphs it repeats"
        )
      }
      if (is.null(st$styles[[run[["style"]]]])) {
        doc_fail(doc_at(at, "$style"), "names a style that does not exist")
      }
      if (!st$running) {
        doc_fail(at, "is a running text outside a header or a footer")
      }
    } else if (!is.null(run[["style"]])) {
      doc_fail(
        doc_at(at, "$style"),
        "belongs to a field of type \"running\" only"
      )
    }
  } else if (kind == "image") {
    if (is.na(doc_image_type(run[["path"]]))) {
      doc_fail(
        doc_at(at, "$path"),
        "must name a PNG or a JPEG file that exists"
      )
    }
  } else {
    if (kind == "ref") {
      doc_want(run[["target"]], at, st)
    }
    runs <- run[["runs"]]
    if (!doc_is_list(runs) || length(runs) == 0L) {
      doc_fail(
        doc_at(at, "$runs"),
        "must be a list of at least one run, without names"
      )
    }
    for (i in seq_along(runs)) {
      inner_at <- doc_at(at, "$runs[[", i, "]]")
      inner <- doc_check_node(runs[[i]], doc_linked_kinds, inner_at, st)
      if (inner == "field") {
        doc_check_inline(runs[[i]], inner, inner_at, st)
      }
    }
  }
  invisible()
}

#' Record an anchor; two anchors cannot share a name
#'
#' Word compares the names of bookmarks without regard to case.
#' @keywords internal
#' @noRd
doc_claim_id <- function(id, at, st) {
  key <- tolower(id)
  taken <- st$ids[[key]]
  if (!is.null(taken)) {
    doc_fail(
      doc_at(at, "$id"),
      sprintf("repeats the anchor `%s` of `%s`", taken[[1L]], taken[[2L]])
    )
  }
  st$ids[[key]] <- list(id, at)
  invisible()
}

#' Record the target of a reference, to look for once the walk is over
#' @keywords internal
#' @noRd
doc_want <- function(target, at, st) {
  if (is.null(st$wanted[[target]])) {
    # A walk without paths still needs a value that is not `NULL`.
    st$wanted[[target]] <- if (is.null(at)) NA else at
  }
  invisible()
}

#' A table: its rows, its cells, the columns they cover
#' @keywords internal
#' @noRd
doc_check_table <- function(table, at, st) {
  widths <- table[["widths"]]
  if (sum(widths) > st$text_width + 0.5) {
    doc_fail(
      doc_at(at, "$widths"),
      sprintf(
        "add up to %s points, more than the %s points between the margins",
        format(round(sum(widths), 1)),
        format(round(st$text_width, 1))
      )
    )
  }
  rows <- table[["rows"]]
  if (!doc_is_list(rows) || length(rows) == 0L) {
    doc_fail(
      doc_at(at, "$rows"),
      "must be a list of at least one row, without names"
    )
  }
  header_rows <- table[["header_rows"]]
  if (!is.null(header_rows) && header_rows >= length(rows)) {
    doc_fail(
      doc_at(at, "$header_rows"),
      "must leave at least one row that is not a header"
    )
  }
  for (i in seq_along(rows)) {
    row <- rows[[i]]
    row_at <- doc_at(at, "$rows[[", i, "]]")
    doc_check_node(row, "row", row_at, st)
    cells <- row[["cells"]]
    if (!doc_is_list(cells) || length(cells) == 0L) {
      doc_fail(
        doc_at(row_at, "$cells"),
        "must be a list of at least one cell, without names"
      )
    }
    covered <- 0
    for (j in seq_along(cells)) {
      cell <- cells[[j]]
      cell_at <- doc_at(row_at, "$cells[[", j, "]]")
      doc_check_node(cell, "cell", cell_at, st)
      colspan <- cell[["colspan"]]
      covered <- covered + if (is.null(colspan)) 1 else colspan
      if (!is.null(cell[["id"]])) {
        doc_claim_id(cell[["id"]], cell_at, st)
      }
      doc_check_pars(cell[["blocks"]], doc_at(cell_at, "$blocks"), st, 1L)
    }
    if (covered != length(widths)) {
      doc_fail(
        row_at,
        sprintf(
          "has cells that cover %d of the %d columns of the table",
          covered,
          length(widths)
        )
      )
    }
  }
  invisible()
}
