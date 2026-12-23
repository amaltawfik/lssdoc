# The cover page, as blocks of the document model (R/doc_model.R): the
# logo, the title in every language, the subtitle, the authors, the
# description and the table of the survey's figures.
#
# lss_cover_fields() and lss_text_urls() do not depend on the engine: the
# cover of the documents still written with officer (R/render_cover.R)
# calls them too.

#' The rows of the table of the cover: a label and its value
#'
#' "Questions" counts the questions put to the respondent, so it equals the
#' last question number. The unnumbered elements follow it, each kind on
#' its own row when present: text displays and equations under their type
#' labels, then the hidden questions (a hidden display or equation counts
#' once, under its type).
#'
#' @param lss The survey in its current form (`lss_current_form()`).
#' @return A list of strings named by their labels, in the order of the
#'   rows.
#' @keywords internal
#' @noRd
lss_cover_fields <- function(
  lss,
  model,
  theme,
  show_source = TRUE,
  show_privacy_settings = FALSE,
  show_admin_settings = FALSE
) {
  ls_settings <- lss$survey_language_settings
  langs <- model$languages
  n_groups <- length(model$groups)
  numbers <- lss_item_numbers(model)
  n_q <- sum(numbers$status == "asked")
  n_unnumbered <- c(
    display = sum(numbers$status == "display"),
    equation = sum(numbers$status == "equation"),
    hidden = sum(numbers$status == "hidden")
  )
  n_subq <- if (is.null(lss$subquestions)) 0L else nrow(lss$subquestions)
  n_ans <- if (is.null(lss$answers)) 0L else nrow(lss$answers)
  sid <- if (!is.null(lss$surveys) && "sid" %in% names(lss$surveys)) {
    lss$surveys$sid[1]
  } else {
    NA_character_
  }
  last_mod <- if (
    !is.null(lss$surveys) && "lastmodified" %in% names(lss$surveys)
  ) {
    lss$surveys$lastmodified[1]
  } else {
    NA_character_
  }
  none <- theme$empty_marker

  chrome <- theme$chrome
  field_pairs <- list()
  if (isTRUE(show_source)) {
    field_pairs[[chrome$cover_source_file]] <- basename(lss$file)
    field_pairs[[chrome$cover_survey_id]] <- if (is.na(sid) || !nzchar(sid)) {
      none
    } else {
      sid
    }
  }
  # Each language by its name with its code, "Deutsch (de)". A code that
  # lss_language_label() does not name stays alone ("pt-BR").
  lang_names <- lss_language_label(langs)
  field_pairs[[chrome$cover_languages]] <- paste(
    ifelse(lang_names == langs, langs, sprintf("%s (%s)", lang_names, langs)),
    collapse = ", "
  )
  field_pairs[[chrome$cover_groups]] <- as.character(n_groups)
  field_pairs[[chrome$cover_questions]] <- as.character(n_q)
  unnumbered_labels <- c(
    display = chrome$type_display,
    equation = chrome$type_computed,
    hidden = chrome$cover_hidden_questions
  )
  for (kind in names(n_unnumbered)) {
    if (n_unnumbered[[kind]] > 0L) {
      field_pairs[[unnumbered_labels[[kind]]]] <- sprintf(
        chrome$cover_unnumbered_fmt,
        n_unnumbered[[kind]]
      )
    }
  }
  field_pairs[[chrome$cover_subquestions]] <- as.character(n_subq)
  field_pairs[[chrome$cover_answer_options]] <- as.character(n_ans)
  field_pairs[[chrome$cover_last_modified]] <- if (
    is.na(last_mod) || !nzchar(last_mod)
  ) {
    none
  } else {
    last_mod
  }
  field_pairs[[chrome$cover_generated]] <- format(Sys.time(), "%Y-%m-%d %H:%M")

  # Optional administrative settings (alias, end URL and its description),
  # from `surveyls_alias`, `surveyls_url` and `surveyls_urldescription` of
  # `survey_language_settings`. Each row is emitted only when the
  # underlying value is non-empty so the block stays compact for surveys
  # that do not configure them. The field `active` of `surveys` has no
  # row: LimeSurvey leaves it out of an export
  # (application/helpers/export_helper.php, `$excludeFromSurvey`).
  if (isTRUE(show_admin_settings)) {
    primary <- langs[1L]
    ls_primary <- if (!is.null(ls_settings) && nrow(ls_settings) > 0L) {
      ls_settings[ls_settings$surveyls_language == primary, , drop = FALSE]
    } else {
      NULL
    }
    pull_ls <- function(col) {
      if (is.null(ls_primary) || nrow(ls_primary) == 0L) {
        return("")
      }
      v <- ls_primary[[col]]
      if (is.null(v) || length(v) == 0L || is.na(v[1])) {
        return("")
      }
      v[1]
    }
    alias <- pull_ls("surveyls_alias")
    if (nzchar(lss_trim(alias))) {
      field_pairs[[chrome$cover_alias]] <- alias
    }
    end_url <- pull_ls("surveyls_url")
    if (nzchar(lss_trim(end_url))) {
      field_pairs[[chrome$cover_end_url]] <- end_url
    }
    end_url_desc <- pull_ls("surveyls_urldescription")
    if (nzchar(lss_trim(end_url_desc))) {
      field_pairs[[chrome$cover_end_url_description]] <- end_url_desc
    }
  }

  # Optional privacy / tracking settings (anonymized, save and resume,
  # datestamp, IP, referrer). LimeSurvey stores them on the `surveys`
  # table as Y, N or I (application/models/Survey.php). Each row uses the
  # localized yes/no token so the block reads in the chrome language. I
  # means that the survey inherits the setting of its survey group or of
  # the instance: the file does not say what applies, so no row.
  if (isTRUE(show_privacy_settings)) {
    pull_survey <- function(col) {
      if (is.null(lss$surveys) || !(col %in% names(lss$surveys))) {
        return("")
      }
      v <- lss$surveys[[col]][1L]
      if (is.null(v) || is.na(v)) "" else v
    }
    yn_row <- function(label, col) {
      raw <- pull_survey(col)
      if (!nzchar(lss_trim(raw))) {
        return()
      }
      if (identical(toupper(lss_trim(raw)), "I")) {
        return()
      }
      field_pairs[[label]] <<- lss_yes_no(raw, theme)
    }
    yn_row(chrome$cover_anonymized, "anonymized")
    yn_row(chrome$cover_save_partial, "allowsave")
    yn_row(chrome$cover_timestamp, "datestamp")
    yn_row(chrome$cover_ip_recorded, "ipaddr")
    yn_row(chrome$cover_referrer_recorded, "refurl")
  }
  field_pairs
}

#' Cut a text at its web addresses
#'
#' An address starts with `http://` or `https://` and runs to the next
#' space. The punctuation that ends a sentence or closes a bracket is not
#' part of it: in `(see https://example.org).` the link holds the address
#' alone.
#'
#' @return A list of pieces in the order of the text, each a list with
#'   `text` and, for an address, `url`.
#' @keywords internal
#' @noRd
lss_text_urls <- function(text) {
  if (!nzchar(text)) {
    return(list())
  }
  m <- gregexpr("https?://[^\\s]+", text, perl = TRUE)[[1L]]
  if (m[1L] == -1L) {
    return(list(list(text = text)))
  }
  starts <- as.integer(m)
  lens <- attr(m, "match.length")
  closing <- c(".", ",", ";", ":", ")", "]", "}", "!", "?")
  out <- list()
  cursor <- 1L
  for (k in seq_along(starts)) {
    s <- starts[k]
    e <- s + lens[k] - 1L
    if (s > cursor) {
      out[[length(out) + 1L]] <- list(text = substr(text, cursor, s - 1L))
    }
    url <- substr(text, s, e)
    trail <- ""
    while (
      nchar(url) > 0L && substr(url, nchar(url), nchar(url)) %in% closing
    ) {
      trail <- paste0(substr(url, nchar(url), nchar(url)), trail)
      url <- substr(url, 1L, nchar(url) - 1L)
    }
    out[[length(out) + 1L]] <- list(text = url, url = url)
    if (nzchar(trail)) {
      out[[length(out) + 1L]] <- list(text = trail)
    }
    cursor <- e + 1L
  }
  if (cursor <= nchar(text)) {
    out[[length(out) + 1L]] <- list(text = substr(text, cursor, nchar(text)))
  }
  out
}

#' The cover page
#'
#' @param lss The survey as read.
#' @param subtitle The line under the titles. `NULL` takes the subtitle of
#'   the documentation.
#' @param titles The title in each language, named by language code. `NULL`
#'   takes the titles of the survey.
#' @param authors,description As `lss_normalize_authors()` and
#'   `lss_normalize_description()` return them.
#' @return A list of blocks. The page break that ends the cover is left to
#'   the caller.
#' @keywords internal
#' @noRd
lss_cover_blocks <- function(
  lss,
  model,
  theme,
  subtitle = NULL,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  show_source = TRUE,
  show_privacy_settings = FALSE,
  show_admin_settings = FALSE,
  titles = NULL,
  authors = NULL,
  description = NULL
) {
  lss <- lss_current_form(lss)
  if (is.null(subtitle)) {
    subtitle <- theme$chrome$cover_subtitle_review
  }
  langs <- model$languages
  if (is.null(titles)) {
    titles <- stats::setNames(lss_header_titles(lss, langs), langs)
  }
  meta <- theme$size_cover_meta
  # The parts of the cover are a blank line apart: 14 pt, stated as a space
  # above each part. The subtitle adds the 2 pt that follow a title.
  gap <- 14

  blocks <- list()
  add <- function(...) {
    blocks <<- c(blocks, list(...))
  }
  if (!is.null(logo)) {
    add(doc_par(
      doc_image(logo, width = doc_in(logo_width), height = doc_in(logo_height)),
      align = "center",
      space_after = 6
    ))
  }
  for (lg in langs) {
    title <- titles[[lg]]
    if (is.null(title) || is.na(title) || !nzchar(title)) {
      title <- "(untitled survey)"
    }
    add(doc_par(
      doc_text(
        title,
        bold = TRUE,
        color = theme$color_primary,
        size = theme$size_cover_title,
        lang = lss_proofing_tag(theme, lg)
      ),
      align = "center",
      space_before = 6,
      space_after = 2
    ))
  }
  add(doc_par(
    doc_text(
      subtitle,
      italic = TRUE,
      color = theme$color_muted,
      size = theme$size_cover_subtitle,
      lang = lss_proofing_tag(theme, "chrome")
    ),
    align = "center",
    space_before = gap + 2
  ))
  blocks <- c(
    blocks,
    lss_cover_authors(authors, theme, gap),
    lss_cover_description(description, theme, gap)
  )

  fields <- lss_cover_fields(
    lss,
    model,
    theme,
    show_source = show_source,
    show_privacy_settings = show_privacy_settings,
    show_admin_settings = show_admin_settings
  )
  # The labels are chrome. The values are names, codes, counts and dates.
  rows <- lapply(seq_along(fields), function(i) {
    doc_row(
      list(
        doc_cell(doc_par(doc_text(
          names(fields)[[i]],
          bold = TRUE,
          color = theme$color_primary,
          size = meta,
          lang = lss_proofing_tag(theme, "chrome")
        ))),
        doc_cell(doc_par(doc_text(fields[[i]], size = meta)))
      ),
      keep_together = TRUE,
      rule_below = doc_rule(0.5, theme$color_band)
    )
  })
  add(
    doc_space(gap),
    doc_table(
      doc_in(c(1.4, 3.2)),
      rows,
      align = "center",
      padding = c(2, 5, 2, 5)
    )
  )
  blocks
}

#' The authors of the cover
#'
#' One centered line for each author: the name, then the affiliation after
#' a dash when there is one. An ORCID iD comes on a line of its own, in the
#' code font, as a link to `https://orcid.org/<id>`.
#'
#' @param gap The space above the first line.
#' @return A list of paragraphs, empty without authors.
#' @keywords internal
#' @noRd
lss_cover_authors <- function(authors, theme, gap) {
  meta <- theme$size_cover_meta
  out <- list()
  for (i in seq_along(authors)) {
    a <- authors[[i]]
    orcid <- lss_trim(a$orcid)
    out[[length(out) + 1L]] <- doc_par(
      list(
        doc_text(a$name, color = theme$color_text, size = meta + 1L),
        if (nzchar(lss_trim(a$affiliation))) {
          doc_text(
            paste0("  \u2014  ", a$affiliation),
            italic = TRUE,
            color = theme$color_muted,
            size = meta
          )
        }
      ),
      align = "center",
      space_before = if (i == 1L) gap + 6 else 2,
      space_after = if (nzchar(orcid)) 0 else 2
    )
    if (nzchar(orcid)) {
      out[[length(out) + 1L]] <- doc_par(
        list(
          doc_text(
            paste0(theme$chrome$orcid_label, " "),
            color = theme$color_muted,
            size = meta - 1L,
            font = "code",
            noproof = TRUE
          ),
          doc_link(
            paste0("https://orcid.org/", orcid),
            doc_text(
              orcid,
              underline = TRUE,
              color = theme$color_accent,
              size = meta - 1L,
              font = "code",
              noproof = TRUE
            )
          )
        ),
        align = "center",
        space_after = 2
      )
    }
  }
  out
}

#' The description of the cover
#'
#' Each line of the text is a centered line, and each web address in it a
#' link (`lss_text_urls()`).
#'
#' @param gap The space above the first line.
#' @return A list of paragraphs, empty without a description.
#' @keywords internal
#' @noRd
lss_cover_description <- function(description, theme, gap) {
  if (is.null(description) || !nzchar(lss_trim(description))) {
    return(list())
  }
  meta <- theme$size_cover_meta
  out <- list()
  for (line in strsplit(description, "\n", fixed = TRUE)[[1L]]) {
    pieces <- lss_text_urls(line)
    if (length(pieces) == 0L) {
      next
    }
    runs <- lapply(pieces, function(piece) {
      if (is.null(piece$url)) {
        doc_text(
          piece$text,
          italic = TRUE,
          color = theme$color_muted,
          size = meta
        )
      } else {
        doc_link(
          piece$url,
          doc_text(
            piece$text,
            italic = TRUE,
            color = theme$color_accent,
            size = meta
          )
        )
      }
    })
    out[[length(out) + 1L]] <- doc_par(
      runs,
      align = "center",
      space_before = if (length(out) == 0L) gap + 8 else 0,
      space_after = 2
    )
  }
  out
}
