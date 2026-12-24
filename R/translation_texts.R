# The engine of the translation file: list the texts of a survey with their
# keys for a pair of languages, and write a target language into the XML
# document of the `.lss` file.
#
# The engine works on the XML document read by `tr_read_doc()` (white space
# and carriage returns kept), never on the `lss` object: a section it does
# not touch is written back byte for byte, whatever it holds. See SPEC.md,
# section "0.5.0 -- Faire traduire un questionnaire hors de LimeSurvey".

#' The localized sections of a `.lss` file
#'
#' For each section: the field that holds the language, the fields that
#' identify the row across languages (`entity`), and the field holding an
#' identifier proper to the row of one language (`id`), which a cloned row
#' receives anew. A section whose name ends in `_l10ns` and that is not
#' listed here is treated generically (see `tr_section_spec()`).
#' @keywords internal
#' @noRd
TR_LOCALIZED <- list(
  surveys_languagesettings = list(
    lang = "surveyls_language",
    entity = "surveyls_survey_id",
    id = NULL
  ),
  group_l10ns = list(lang = "language", entity = "gid", id = "id"),
  question_l10ns = list(lang = "language", entity = "qid", id = "id"),
  answer_l10ns = list(lang = "language", entity = "aid", id = "id"),
  question_attributes = list(
    lang = "language",
    entity = c("qid", "attribute"),
    id = "qaid"
  ),
  quota_languagesettings = list(
    lang = "quotals_language",
    entity = "quotals_quota_id",
    id = "quotals_id"
  ),
  assessments = list(lang = "language", entity = "id", id = NULL),
  defaultvalue_l10ns = list(lang = "language", entity = "dvid", id = "id"),
  defaultvalues = list(
    lang = "language",
    entity = c("qid", "scale_id", "sqid", "specialtype"),
    id = NULL
  )
)

#' Survey texts read first, and those read after the questions
#' @keywords internal
#' @noRd
TR_SURVEY_HEAD <- c(
  "surveyls_title",
  "surveyls_description",
  "surveyls_welcometext",
  "surveyls_policy_notice",
  "surveyls_policy_notice_label",
  "surveyls_policy_error"
)
TR_SURVEY_TAIL <- c("surveyls_endtext", "surveyls_urldescription")

#' Read a `.lss` file as an XML document that writes back byte for byte
#'
#' An XML parser reads `\r\n` as `\n`, and most surveys edited in LimeSurvey
#' hold `\r\n` inside their texts. To write the file back as it was, every
#' carriage return inside the root element is replaced before parsing by a
#' private-use character the file does not hold (the mark), which
#' `tr_serialize()` turns back into a carriage return. What precedes and
#' follows the root element (byte order mark, XML declaration, final line
#' break) is set apart and written back untouched.
#'
#' The mark is kept only when it is proven to give the file back byte for
#' byte. Otherwise the document is parsed plainly and `\r\n` comes out as
#' `\n`, which no XML reader, LimeSurvey included, tells apart.
#'
#' @return The XML document, with the attribute `tr_io`: `NULL` when the
#'   root element was not located, else a list of `mark` (the character
#'   standing for a carriage return, or `NULL`), `head` and `tail` (the bytes
#'   before and after the root element).
#' @keywords internal
#' @noRd
tr_read_doc <- function(path, call = rlang::caller_env()) {
  raw <- readBin(path, "raw", file.size(path))
  utf16 <- length(raw) >= 2L &&
    ((raw[1L] == 0xff && raw[2L] == 0xfe) ||
      (raw[1L] == 0xfe && raw[2L] == 0xff))
  if (utf16) {
    lssdoc_abort(
      c(
        "{.path {path}} is encoded in UTF-16.",
        "i" = "Export the survey again from LimeSurvey, or save the file as UTF-8."
      ),
      class = "lssdoc_unsupported_encoding",
      call = call,
      .envir = environment()
    )
  }
  parse <- function(x) {
    tryCatch(xml2::read_xml(x, options = "NONET"), error = function(e) e)
  }
  io <- NULL
  txt <- tryCatch(rawToChar(raw), error = function(e) NULL)
  span <- if (is.null(txt)) NULL else tr_root_span(txt)
  if (!is.null(span)) {
    body <- raw[span[1L]:span[2L]]
    io <- list(
      mark = NULL,
      head = raw[seq_len(span[1L] - 1L)],
      tail = raw[seq_len(length(raw) - span[2L]) + span[2L]]
    )
    if (any(body == as.raw(0x0d)) && tr_declares_utf8(io$head)) {
      mark <- tr_free_mark(txt)
      if (!is.null(mark)) {
        marked <- gsub(
          "\r",
          mark,
          rawToChar(body),
          fixed = TRUE,
          useBytes = TRUE
        )
        doc <- parse(c(io$head, charToRaw(marked), io$tail))
        if (!inherits(doc, "error")) {
          attr(doc, "tr_io") <- list(
            mark = mark,
            head = io$head,
            tail = io$tail
          )
          if (identical(tr_serialize(doc), raw)) {
            return(doc)
          }
        }
      }
    }
  }
  doc <- parse(raw)
  if (inherits(doc, "error")) {
    why <- conditionMessage(doc)
    lssdoc_abort(
      c("{.path {path}} cannot be read as XML.", "x" = "{why}"),
      class = "lssdoc_invalid_xml",
      call = call,
      .envir = environment()
    )
  }
  attr(doc, "tr_io") <- io
  doc
}

#' The bytes of the document, as they go to the file
#'
#' The reverse of `tr_read_doc()`: carriage returns are restored, and the
#' bytes read before and after the root element are put back.
#' @keywords internal
#' @noRd
tr_serialize <- function(doc) {
  tmp <- tempfile(fileext = ".xml")
  on.exit(unlink(tmp), add = TRUE)
  xml2::write_xml(doc, tmp, options = character())
  out <- readBin(tmp, "raw", file.size(tmp))
  io <- attr(doc, "tr_io")
  if (is.null(io)) {
    return(out)
  }
  if (!is.null(io$mark)) {
    out <- charToRaw(gsub(
      io$mark,
      "\r",
      rawToChar(out),
      fixed = TRUE,
      useBytes = TRUE
    ))
  }
  span <- tr_root_span(rawToChar(out))
  if (is.null(span)) {
    return(out)
  }
  c(io$head, out[span[1L]:span[2L]], io$tail)
}

#' Write the document to a `.lss` file
#' @keywords internal
#' @noRd
tr_write_doc <- function(doc, path, call = rlang::caller_env()) {
  tr_save(path, function(p) writeBin(tr_serialize(doc), p), call = call)
  invisible(path)
}

#' Byte positions of the root element in the text of a `.lss` file
#' @return `c(start, end)`, or `NULL` when no `<document>` element is found.
#' @keywords internal
#' @noRd
tr_root_span <- function(txt) {
  start <- regexpr("<document[[:space:]>/]", txt, useBytes = TRUE)
  ends <- gregexpr(
    "</[[:space:]]*document[[:space:]]*>",
    txt,
    useBytes = TRUE
  )[[1L]]
  if (start[1L] < 0L || ends[1L] < 0L) {
    return(NULL)
  }
  last <- length(ends)
  end <- ends[last] + attr(ends, "match.length")[last] - 1L
  if (end <= start[1L]) {
    return(NULL)
  }
  c(as.integer(start[1L]), as.integer(end))
}

#' Does the XML declaration leave the file in UTF-8?
#' @keywords internal
#' @noRd
tr_declares_utf8 <- function(head) {
  h <- rawToChar(head)
  m <- regmatches(
    h,
    regexpr(
      "encoding[[:space:]]*=[[:space:]]*[\"'][^\"']*[\"']",
      h,
      useBytes = TRUE
    )
  )
  !length(m) || grepl("utf-?8", m, ignore.case = TRUE, useBytes = TRUE)
}

#' A private-use character the text does not hold
#' @keywords internal
#' @noRd
tr_free_mark <- function(txt) {
  for (cp in 0xe000 + 0:63) {
    mark <- enc2utf8(intToUtf8(cp))
    if (!grepl(mark, txt, fixed = TRUE, useBytes = TRUE)) {
      return(mark)
    }
  }
  NULL
}

#' Turn the marks of a text read from the document back into carriage returns
#' @keywords internal
#' @noRd
tr_unmark <- function(x, doc) {
  mark <- attr(doc, "tr_io")$mark
  if (is.null(mark)) x else gsub(mark, "\r", x, fixed = TRUE)
}

#' Read one section of the document, keeping its row nodes
#'
#' @return `NULL` when the section is absent or declares no field, else a
#'   list: `name`, `node`, `fields`, `rows` (the row nodes) and `df` (a data
#'   frame of the values, all character, `NA` for a field absent from a row).
#' @keywords internal
#' @noRd
tr_section <- function(doc, name) {
  node <- xml2::xml_find_first(
    doc,
    paste0("/document/", name),
    ns = character()
  )
  if (inherits(node, "xml_missing")) {
    return(NULL)
  }
  fields <- xml2::xml_text(
    xml2::xml_find_all(node, "./fields/fieldname", ns = character())
  )
  if (!length(fields)) {
    return(NULL)
  }
  rows <- xml2::xml_find_all(node, "./rows/row", ns = character())
  vals <- matrix(
    NA_character_,
    length(rows),
    length(fields),
    dimnames = list(NULL, fields)
  )
  for (i in seq_along(rows)) {
    ch <- xml2::xml_children(rows[[i]])
    nm <- xml2::xml_name(ch)
    keep <- nm %in% fields
    if (any(keep)) vals[i, nm[keep]] <- xml2::xml_text(ch[keep])
  }
  vals[] <- tr_unmark(vals, doc)
  df <- as.data.frame(vals, stringsAsFactors = FALSE, check.names = FALSE)
  list(name = name, node = node, fields = fields, rows = rows, df = df)
}

#' The localization spec of a section, or `NULL` when it is not localized
#' @keywords internal
#' @noRd
tr_section_spec <- function(sec) {
  spec <- TR_LOCALIZED[[sec$name]]
  if (is.null(spec) && grepl("_l10ns$", sec$name)) {
    entity <- setdiff(grep("id$", sec$fields, value = TRUE), "id")
    if (!length(entity) || !"language" %in% sec$fields) {
      return(NULL)
    }
    spec <- list(
      lang = "language",
      entity = entity,
      id = if ("id" %in% sec$fields) "id" else NULL
    )
  }
  if (is.null(spec) || !spec$lang %in% sec$fields) {
    return(NULL)
  }
  spec$entity <- intersect(spec$entity, sec$fields)
  if (!length(spec$entity)) {
    return(NULL)
  }
  if (!is.null(spec$id) && !spec$id %in% sec$fields) {
    spec$id <- NULL
  }
  spec
}

#' The identity of each row of a localized section, across languages
#' @keywords internal
#' @noRd
tr_entity <- function(sec, spec) {
  cols <- lapply(spec$entity, function(f) {
    v <- sec$df[[f]]
    v[is.na(v)] <- ""
    v
  })
  do.call(paste, c(cols, sep = "\r"))
}

#' Survey-level facts of the document
#'
#' @return A list: `languages` (the codes of `<languages>`), `base` (the
#'   base language), `additional`, `sid`.
#' @keywords internal
#' @noRd
tr_doc_info <- function(doc) {
  languages <- lss_trim(tr_unmark(
    xml2::xml_text(
      xml2::xml_find_all(doc, "/document/languages/language", ns = character())
    ),
    doc
  ))
  surveys <- tr_section(doc, "surveys")
  first <- function(f) {
    if (is.null(surveys) || !f %in% surveys$fields || !nrow(surveys$df)) {
      return(NA_character_)
    }
    surveys$df[[f]][1]
  }
  base <- first("language")
  if (is.na(base) && length(languages)) {
    base <- languages[1]
  }
  add <- first("additional_languages")
  add <- if (is.na(add)) {
    character(0)
  } else {
    strsplit(lss_trim(add), "[[:space:]]+")[[1]]
  }
  list(
    languages = languages,
    base = base,
    additional = add[nzchar(add)],
    sid = first("sid")
  )
}

#' Numeric order of character ids, `NA` last
#' @keywords internal
#' @noRd
tr_num <- function(x) suppressWarnings(as.numeric(x))

#' Add a suffix `#2`, `#3`... to the second and later copies of a key
#' @keywords internal
#' @noRd
tr_dedupe_keys <- function(keys) {
  if (!length(keys)) {
    return(keys)
  }
  n <- stats::ave(seq_along(keys), keys, FUN = seq_along)
  ifelse(n > 1L, paste0(keys, "#", n), keys)
}

#' The texts of a survey for a pair of languages
#'
#' One row per translatable text whose source (in `from`) is not empty once
#' trimmed, in the order a reader meets them: survey header, then group by
#' group each question with its help, attributes, subquestions and answers,
#' then the end of the survey, the quotas, the assessments and the e-mails.
#'
#' @param doc The XML document from `tr_read_doc()`.
#' @param from,to Language codes.
#' @return A list: `texts`, a data frame with the columns `key`, `type`
#'   (what the text is, an identifier that `tr_type_labels()` puts into
#'   words), `code` (the code of the question, with that of the subquestion
#'   or of the answer; the rank of a group or of an assessment rule; the
#'   name of a quota), `block` (the texts of one question, of one group or
#'   of one e-mail share a block), `source`, `current` (the text in `to`,
#'   `NA` when the row of `to` is missing), `section`, `row` (index of the
#'   source row in its section) and `field`; and `sections`, the parsed
#'   localized sections, each with its `spec`, `from_rows` and `to_rows`
#'   (for each row, the index of the row of `to` with the same identity, or
#'   `NA`).
#' @keywords internal
#' @noRd
tr_texts <- function(doc, from, to) {
  sections <- list()
  for (nm in xml2::xml_name(xml2::xml_children(xml2::xml_root(doc)))) {
    if (nm %in% names(sections)) {
      next
    }
    if (!nm %in% names(TR_LOCALIZED) && !grepl("_l10ns$", nm)) {
      next
    }
    sec <- tr_section(doc, nm)
    if (is.null(sec)) {
      next
    }
    spec <- tr_section_spec(sec)
    if (is.null(spec)) {
      next
    }
    lang <- sec$df[[spec$lang]]
    ent <- tr_entity(sec, spec)
    is_to <- which(lang %in% to)
    to_first <- is_to[!duplicated(ent[is_to])]
    sec$spec <- spec
    sec$entity <- ent
    sec$from_rows <- which(lang %in% from)
    sec$to_rows <- to_first[match(ent, ent[to_first])]
    sections[[nm]] <- sec
  }

  acc <- new.env(parent = emptyenv())
  acc$rows <- list()
  add <- function(type, code, block, key, section, row, field) {
    sec <- sections[[section]]
    if (is.null(sec) || is.na(row) || !field %in% sec$fields) {
      return(invisible())
    }
    source <- sec$df[[field]][row]
    to_row <- sec$to_rows[row]
    current <- if (is.na(to_row)) NA_character_ else sec$df[[field]][to_row]
    acc$rows[[length(acc$rows) + 1L]] <- list(
      key = key,
      type = type,
      code = code,
      block = block,
      source = source,
      current = current,
      section = section,
      row = row,
      field = field
    )
    invisible()
  }
  # source rows of a section whose entity column equals `value`
  from_rows_by <- function(section, field, value) {
    sec <- sections[[section]]
    if (is.null(sec) || !field %in% sec$fields) {
      return(integer(0))
    }
    r <- sec$from_rows
    r[sec$df[[field]][r] %in% value]
  }

  sls <- from_rows_by("surveys_languagesettings", "surveyls_language", from)
  short <- function(f) sub("^surveyls_", "", f)
  # `block` gives the block of a field: one for the texts read before the
  # questions, one for those read after, one for each e-mail
  survey_fields <- function(fields, block) {
    for (r in sls) {
      for (f in fields) {
        add(
          short(f),
          "",
          block(short(f)),
          paste0("survey:", short(f)),
          "surveys_languagesettings",
          r,
          f
        )
      }
    }
  }
  survey_fields(TR_SURVEY_HEAD, function(f) "head")

  groups <- tr_section(doc, "groups")
  qsec <- list(tr_section(doc, "questions"), tr_section(doc, "subquestions"))
  qcols <- c("qid", "parent_qid", "gid", "title", "question_order", "scale_id")
  qdf <- do.call(
    rbind,
    lapply(qsec, function(s) {
      if (is.null(s)) {
        return(NULL)
      }
      out <- lapply(qcols, function(f) {
        if (f %in% s$fields) s$df[[f]] else rep(NA_character_, nrow(s$df))
      })
      names(out) <- qcols
      as.data.frame(out, stringsAsFactors = FALSE)
    })
  )
  if (is.null(qdf)) {
    qdf <- as.data.frame(
      stats::setNames(
        rep(list(character(0)), length(qcols)),
        qcols
      ),
      stringsAsFactors = FALSE
    )
  }
  qdf <- qdf[!duplicated(qdf$qid), , drop = FALSE]
  is_parent <- is.na(qdf$parent_qid) | qdf$parent_qid %in% c("", "0")
  parents <- qdf[is_parent, , drop = FALSE]
  subs <- qdf[!is_parent, , drop = FALSE]
  code_of <- stats::setNames(qdf$title, qdf$qid)
  answers <- tr_section(doc, "answers")

  # `key_code` names the question in the key, `code` in the file
  attribute_texts <- function(qid, key_code, code, block) {
    sec <- sections[["question_attributes"]]
    if (is.null(sec)) {
      return(invisible())
    }
    for (r in from_rows_by("question_attributes", "qid", qid)) {
      at <- sec$df$attribute[r]
      add(
        paste0("attribute:", at),
        code,
        block,
        paste0("attribute:", key_code, ":", at),
        "question_attributes",
        r,
        "value"
      )
    }
  }

  question_texts <- function(q) {
    code <- q$title
    block <- paste0("question:", q$qid)
    l10n <- from_rows_by("question_l10ns", "qid", q$qid)
    for (r in l10n) {
      add(
        "question",
        code,
        block,
        paste0("question:", code, ":text"),
        "question_l10ns",
        r,
        "question"
      )
      add(
        "help",
        code,
        block,
        paste0("question:", code, ":help"),
        "question_l10ns",
        r,
        "help"
      )
    }
    attribute_texts(q$qid, code, code, block)
    sq <- subs[subs$parent_qid %in% q$qid, , drop = FALSE]
    sq <- sq[
      order(tr_num(sq$scale_id), tr_num(sq$question_order), tr_num(sq$qid)),
      ,
      drop = FALSE
    ]
    for (i in seq_len(nrow(sq))) {
      scale <- if (is.na(sq$scale_id[i])) "0" else sq$scale_id[i]
      sub_code <- paste0(code, " / ", sq$title[i])
      for (r in from_rows_by("question_l10ns", "qid", sq$qid[i])) {
        add(
          # the subquestions of the second scale are the columns of an array
          if (scale == "0") "subquestion" else "subquestion_column",
          sub_code,
          block,
          paste0("subquestion:", code, ":", scale, ":", sq$title[i]),
          "question_l10ns",
          r,
          "question"
        )
      }
      attribute_texts(
        sq$qid[i],
        paste0(code, ":", sq$title[i]),
        sub_code,
        block
      )
    }
    if (!is.null(answers) && all(c("aid", "qid", "code") %in% answers$fields)) {
      a <- answers$df[answers$df$qid %in% q$qid, , drop = FALSE]
      sc <- if ("scale_id" %in% names(a)) a$scale_id else rep("0", nrow(a))
      so <- if ("sortorder" %in% names(a)) a$sortorder else rep(NA, nrow(a))
      ord <- order(tr_num(sc), tr_num(so), tr_num(a$aid))
      sc[is.na(sc)] <- "0"
      # a question with two scales names the scale of each answer
      two_scales <- length(unique(sc)) > 1L
      for (i in ord) {
        scale <- sc[i]
        for (r in from_rows_by("answer_l10ns", "aid", a$aid[i])) {
          add(
            if (two_scales) paste0("answer_scale:", scale) else "answer",
            paste0(code, " / ", a$code[i]),
            block,
            paste0("answer:", code, ":", scale, ":", a$code[i]),
            "answer_l10ns",
            r,
            "answer"
          )
        }
      }
    }
  }

  gids <- character(0)
  if (!is.null(groups) && "gid" %in% groups$fields) {
    g <- groups$df
    go <- if ("group_order" %in% names(g)) g$group_order else rep(NA, nrow(g))
    g <- g[order(tr_num(go), tr_num(g$gid)), , drop = FALSE]
    gids <- unique(g$gid)
  }
  for (n in seq_along(gids)) {
    for (r in from_rows_by("group_l10ns", "gid", gids[n])) {
      add(
        "group_name",
        as.character(n),
        paste0("group:", n),
        paste0("group:", n, ":name"),
        "group_l10ns",
        r,
        "group_name"
      )
      add(
        "group_description",
        as.character(n),
        paste0("group:", n),
        paste0("group:", n, ":description"),
        "group_l10ns",
        r,
        "description"
      )
    }
    qs <- parents[parents$gid %in% gids[n], , drop = FALSE]
    qs <- qs[order(tr_num(qs$question_order), tr_num(qs$qid)), , drop = FALSE]
    for (i in seq_len(nrow(qs))) {
      question_texts(qs[i, , drop = FALSE])
    }
  }
  orphans <- parents[!parents$gid %in% gids, , drop = FALSE]
  orphans <- orphans[order(tr_num(orphans$qid)), , drop = FALSE]
  for (i in seq_len(nrow(orphans))) {
    question_texts(orphans[i, , drop = FALSE])
  }

  survey_fields(TR_SURVEY_TAIL, function(f) "tail")

  quota <- tr_section(doc, "quota")
  if (!is.null(quota) && all(c("id", "name") %in% quota$fields)) {
    qq <- quota$df[order(tr_num(quota$df$id)), , drop = FALSE]
    for (i in seq_len(nrow(qq))) {
      nm <- qq$name[i]
      for (r in from_rows_by(
        "quota_languagesettings",
        "quotals_quota_id",
        qq$id[i]
      )) {
        add(
          "quota_message",
          nm,
          paste0("quota:", qq$id[i]),
          paste0("quota:", nm, ":message"),
          "quota_languagesettings",
          r,
          "quotals_message"
        )
        add(
          "quota_urldescription",
          nm,
          paste0("quota:", qq$id[i]),
          paste0("quota:", nm, ":urldescription"),
          "quota_languagesettings",
          r,
          "quotals_urldescrip"
        )
      }
    }
  }

  asec <- sections[["assessments"]]
  if (!is.null(asec)) {
    ids <- unique(asec$df$id)
    ids <- ids[order(tr_num(ids))]
    for (n in seq_along(ids)) {
      for (r in from_rows_by("assessments", "id", ids[n])) {
        add(
          "assessment_name",
          as.character(n),
          paste0("assessment:", n),
          paste0("assessment:", n, ":name"),
          "assessments",
          r,
          "name"
        )
        add(
          "assessment_message",
          as.character(n),
          paste0("assessment:", n),
          paste0("assessment:", n, ":message"),
          "assessments",
          r,
          "message"
        )
      }
    }
  }

  ssec <- sections[["surveys_languagesettings"]]
  if (!is.null(ssec)) {
    # the subject of an e-mail and its text make one block
    survey_fields(
      grep("^(surveyls_email_|email_admin_)", ssec$fields, value = TRUE),
      function(f) paste0("email:", sub("_subj$", "", f))
    )
  }

  cols <- c(
    "key",
    "type",
    "code",
    "block",
    "source",
    "current",
    "section",
    "row",
    "field"
  )
  texts <- if (length(acc$rows)) {
    as.data.frame(
      stats::setNames(
        lapply(cols, function(cc) {
          v <- lapply(acc$rows, `[[`, cc)
          if (cc == "row") as.integer(unlist(v)) else as.character(unlist(v))
        }),
        cols
      ),
      stringsAsFactors = FALSE
    )
  } else {
    data.frame(
      key = character(0),
      type = character(0),
      code = character(0),
      block = character(0),
      source = character(0),
      current = character(0),
      section = character(0),
      row = integer(0),
      field = character(0),
      stringsAsFactors = FALSE
    )
  }
  # Keys are numbered before the empty texts are dropped, so that a key does
  # not depend on which texts are filled in. Line endings are those of an
  # XML reader: `\n`.
  texts$key <- tr_dedupe_keys(texts$key)
  texts$source <- lss_eol(texts$source)
  texts$current <- lss_eol(texts$current)
  keep <- !is.na(texts$source) & nzchar(lss_trim(texts$source))
  texts <- texts[keep, , drop = FALSE]
  row.names(texts) <- NULL
  list(texts = texts, sections = sections)
}

#' Replace the value of a field of a row by a CDATA node
#' @keywords internal
#' @noRd
tr_set_field <- function(row, field, value) {
  node <- xml2::xml_find_first(row, paste0("./", field), ns = character())
  if (inherits(node, "xml_missing")) {
    node <- xml2::xml_add_child(row, field)
  }
  xml2::xml_remove(xml2::xml_contents(node))
  if (nzchar(value)) {
    xml2::xml_add_child(node, xml2::xml_cdata(value))
  }
  invisible(node)
}

#' Clone a row right after itself, with the same indentation
#' @return The new row node.
#' @keywords internal
#' @noRd
tr_clone_after <- function(node, doc) {
  ws <- xml2::xml_find_first(
    node,
    "preceding-sibling::node()[1]",
    ns = character()
  )
  clone <- xml2::xml_add_sibling(node, node, .where = "after")
  if (
    !inherits(ws, "xml_missing") &&
      xml2::xml_type(ws) == "text" &&
      !nzchar(lss_trim(tr_unmark(xml2::xml_text(ws), doc)))
  ) {
    xml2::xml_add_sibling(node, ws, .where = "after")
  }
  clone
}

#' Write the language `to` into the document
#'
#' Adds `to` to `<languages>` and to `additional_languages` when it is new,
#' creates every missing row of `to` by cloning the row of `from` (fresh
#' row identifiers, the rest copied), then writes each translation that
#' differs from the current text. Modifies `doc` in place.
#'
#' @param doc The XML document.
#' @param tx The result of `tr_texts(doc, from, to)`.
#' @param values A named character vector: translation by key. Only the
#'   texts to write.
#' @return The number of fields written, invisibly.
#' @keywords internal
#' @noRd
tr_write_language <- function(doc, tx, from, to, values) {
  info <- tr_doc_info(doc)
  if (!to %in% info$languages) {
    langs <- xml2::xml_find_first(doc, "/document/languages", ns = character())
    last <- xml2::xml_find_all(langs, "./language", ns = character())
    if (length(last)) {
      new <- tr_clone_after(last[[length(last)]], doc)
      xml2::xml_text(new) <- to
    } else {
      xml2::xml_add_child(langs, "language", to)
    }
  }
  if (!identical(to, info$base) && !to %in% info$additional) {
    surveys <- tr_section(doc, "surveys")
    if (!is.null(surveys) && length(surveys$rows)) {
      tr_set_field(
        surveys$rows[[1]],
        "additional_languages",
        paste(c(info$additional, to), collapse = " ")
      )
    }
  }

  to_nodes <- list()
  for (nm in names(tx$sections)) {
    sec <- tx$sections[[nm]]
    nodes <- vector("list", nrow(sec$df))
    next_id <- NULL
    if (!is.null(sec$spec$id)) {
      ids <- tr_num(sec$df[[sec$spec$id]])
      next_id <- if (any(!is.na(ids))) max(ids, na.rm = TRUE) + 1 else 1
    }
    for (r in sec$from_rows) {
      tr_row <- sec$to_rows[r]
      if (!is.na(tr_row)) {
        nodes[[r]] <- sec$rows[[tr_row]]
        next
      }
      clone <- tr_clone_after(sec$rows[[r]], doc)
      tr_set_field(clone, sec$spec$lang, to)
      if (!is.null(next_id)) {
        tr_set_field(clone, sec$spec$id, sprintf("%.0f", next_id))
        next_id <- next_id + 1
      }
      nodes[[r]] <- clone
    }
    to_nodes[[nm]] <- nodes
  }

  t <- tx$texts
  hit <- match(names(values), t$key)
  written <- 0L
  for (i in which(!is.na(hit))) {
    j <- hit[i]
    value <- values[[i]]
    current <- if (is.na(t$current[j])) t$source[j] else t$current[j]
    if (identical(value, current)) {
      next
    }
    tr_set_field(to_nodes[[t$section[j]]][[t$row[j]]], t$field[j], value)
    written <- written + 1L
  }
  invisible(written)
}
