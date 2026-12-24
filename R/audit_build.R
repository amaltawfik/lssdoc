# Builder of the audit document (render_audit()): the cover, then the
# findings of audit_lss(), one table for each severity. The document is
# built in the model (R/doc_model.R), and docx_write() or typst_write()
# writes it.

#' Render the audit document to a Word or a PDF file (internal)
#'
#' The arguments are validated by [render_audit()]. The two formats are
#' written from the same document.
#'
#' @param format `"docx"` or `"pdf"`.
#' @keywords internal
#' @noRd
.render_audit_file <- function(
  lss,
  output,
  format = "docx",
  languages = NULL,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  font = NULL,
  font_code = NULL,
  colors = NULL,
  authors = NULL,
  description = NULL,
  chrome_lang = NULL,
  proofing_lang = NULL,
  pdf_standard = NULL,
  call = rlang::caller_env()
) {
  model <- lss_model(lss, languages = languages)
  theme <- lss_render_theme()
  if (!is.null(font)) {
    theme$font_body <- font
  }
  if (!is.null(font_code)) {
    theme$font_code <- font_code
  }
  if (!is.null(colors)) {
    theme <- utils::modifyList(theme, colors)
  }
  chrome_lang <- lss_resolve_chrome_lang(chrome_lang, model$languages)
  theme$chrome <- lss_chrome_strings(chrome_lang)
  theme$chrome_lang <- chrome_lang
  # The language tag of each language of the report, for the spelling
  # checker of Word: the first is the language of the document, and a run
  # in another language declares its own (lss_proofing_tag()).
  theme$lang_tags <- stats::setNames(
    lss_proofing_tags(proofing_lang, model$languages),
    model$languages
  )
  # German labels declared Swiss German take the Swiss spelling.
  theme$chrome <- lss_chrome_regional(
    theme$chrome,
    chrome_lang,
    lss_chrome_tag(theme)
  )
  audit <- audit_lss(lss)

  doc <- lss_audit_document(
    lss,
    model,
    theme,
    audit,
    logo = logo,
    logo_width = logo_width,
    logo_height = logo_height,
    authors = authors,
    description = description
  )
  if (identical(format, "pdf")) {
    typst_write(doc, output, standard = pdf_standard, call = call)
  } else {
    docx_write(doc, output, call = call)
  }

  abs_path <- tryCatch(
    normalizePath(output, winslash = "/", mustWork = TRUE),
    error = function(e) output
  )
  size_kb <- round(file.size(output) / 1024)
  cli::cli_alert_success(
    "Saved {.file {abs_path}} ({size_kb} KB, {audit$n_findings} finding{?s})"
  )
  invisible(output)
}

#' The audit document, in the model
#'
#' A4 portrait with the margins of the other documents, the page counter
#' at the foot of every page, the cover on a page of its own.
#'
#' @param audit The result of `audit_lss()`.
#' @return A `doc_document()`.
#' @keywords internal
#' @noRd
lss_audit_document <- function(
  lss,
  model,
  theme,
  audit,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  authors = NULL,
  description = NULL
) {
  cover <- lss_cover_blocks(
    lss,
    model,
    theme,
    subtitle = theme$chrome$cover_subtitle_audit,
    logo = logo,
    logo_width = logo_width,
    logo_height = logo_height,
    authors = authors,
    description = description
  )
  langs <- model$languages
  title <- lss_header_titles(lss_current_form(lss), langs)[[1L]]
  if (is.null(title) || is.na(title) || !nzchar(title)) {
    title <- theme$chrome$cover_subtitle_audit
  }
  doc_document(
    c(cover, list(doc_page_break()), lss_audit_blocks(audit, theme)),
    page = lss_q_page(),
    defaults = list(
      font_body = theme$font_body,
      font_code = theme$font_code,
      size = theme$size_question,
      color = theme$color_text
    ),
    meta = list(
      title = doc_clean(title),
      subject = theme$chrome$cover_subtitle_audit,
      lang = theme$lang_tags[[1L]]
    ),
    footer = lss_page_counter(theme)
  )
}

#' The findings: a summary line, then a table for each severity
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_audit_blocks <- function(audit, theme) {
  chrome <- theme$chrome
  tag <- lss_proofing_tag(theme, "chrome")
  blocks <- list(lss_section_heading(theme, chrome$audit_findings_title))
  if (audit$n_findings == 0) {
    blocks[[2L]] <- doc_par(doc_text(
      chrome$audit_no_anomalies,
      italic = TRUE,
      size = theme$size_question,
      lang = tag
    ))
    return(blocks)
  }
  blocks[[2L]] <- doc_par(doc_text(
    sprintf(
      chrome$audit_summary_fmt,
      audit$n_findings,
      audit$n_errors,
      audit$n_warnings,
      audit$n_notes
    ),
    size = theme$size_question,
    lang = tag
  ))

  severities <- list(
    error = list(
      title = chrome$audit_severity_error,
      color = theme$color_error
    ),
    warning = list(
      title = chrome$audit_severity_warning,
      color = theme$color_warning
    ),
    note = list(title = chrome$audit_severity_note, color = theme$color_note)
  )
  for (severity in names(severities)) {
    found <- audit$findings[audit$findings$severity == severity, , drop = FALSE]
    if (nrow(found) == 0L) {
      next
    }
    blocks <- c(
      blocks,
      list(
        doc_par(
          doc_text(
            sprintf("%s (%d)", severities[[severity]]$title, nrow(found)),
            bold = TRUE,
            color = severities[[severity]]$color,
            size = theme$size_heading2,
            lang = tag
          ),
          level = 2L,
          space_before = 16,
          space_after = 4,
          keep_next = TRUE
        ),
        lss_audit_table(found, theme)
      )
    )
  }
  blocks
}

#' The table of the findings of one severity
#'
#' Four columns as wide as the text of the page together: the check, the
#' place, the language and the message. The column of the checks holds the
#' longest identifier on one line in the default font. The header is
#' chrome and repeats on each page. `audit_lss()` writes its findings in
#' English; the check is an identifier and the language a code, which Word
#' does not check.
#'
#' @param found The rows of `audit$findings` to show.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_audit_table <- function(found, theme) {
  chrome <- theme$chrome
  size <- theme$size_answer
  columns <- c("check", "location", "language", "message")
  roles <- c("code", "en", "code", "en")
  head <- doc_row(
    lapply(columns, function(column) {
      doc_cell(
        doc_par(doc_text(
          chrome[[paste0("audit_col_", column)]],
          bold = TRUE,
          color = theme$color_primary,
          size = size,
          lang = lss_proofing_tag(theme, "chrome")
        )),
        fill = theme$color_band,
        valign = "center"
      )
    }),
    keep_together = TRUE,
    rule_above = FALSE
  )
  body <- lapply(seq_len(nrow(found)), function(i) {
    doc_row(
      lapply(seq_along(columns), function(j) {
        text <- found[[columns[[j]]]][[i]]
        code <- identical(roles[[j]], "code")
        doc_cell(doc_par(
          doc_text(
            if (is.na(text)) "" else text,
            size = size,
            lang = if (!code) lss_proofing_tag(theme, roles[[j]]),
            noproof = if (code) TRUE
          ),
          align = if (identical(columns[[j]], "language")) "center"
        ))
      }),
      keep_together = TRUE
    )
  })
  doc_table(
    doc_in(c(1.85, 1.30, 0.70, 2.45)),
    c(list(head), body),
    header_rows = 1L,
    grid = doc_rule(0.5, theme$color_grid),
    vlines = FALSE,
    padding = c(2, 2, 2, 2)
  )
}
