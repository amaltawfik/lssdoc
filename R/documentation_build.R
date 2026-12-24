# Builder of the full documentation (render_documentation()): the cover,
# the table of contents, the audit, the consent, the questionnaire in the
# cards or the table layout, then the quotas, the assessments and the
# variable index. The document is built in the model (R/doc_model.R) from
# the builders of R/cards_build.R, R/dense_build.R and R/sections_build.R,
# and docx_write() or typst_write() writes it.

#' Render the documentation to a Word or a PDF file (internal)
#'
#' The user-facing arguments are documented on [render_documentation()],
#' which resolves the input. The two formats are written from the same
#' document.
#'
#' @param format `"docx"` or `"pdf"`.
#' @keywords internal
#' @noRd
.render_documentation_file <- function(
  lss,
  output,
  format = "docx",
  languages = NULL,
  template = c("cards", "table"),
  show_audit = TRUE,
  show_help = TRUE,
  show_attrs = c("prefix", "suffix", "validation", "equation", "time_limit"),
  page_format = c("auto", "A4-portrait", "A4-landscape", "A3"),
  show_toc = TRUE,
  show_index = TRUE,
  show_quotas = TRUE,
  show_header_title = TRUE,
  show_source = TRUE,
  show_item_heading = FALSE,
  show_language_header = NULL,
  show_raw_filter = FALSE,
  show_groups = TRUE,
  show_group_description = TRUE,
  show_welcome = TRUE,
  show_endtext = TRUE,
  show_description = TRUE,
  show_consent = TRUE,
  show_privacy_settings = FALSE,
  show_admin_settings = FALSE,
  title = NULL,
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
  variable_names = c("brackets", "underscore", "expression"),
  base_size = 10L,
  toc_page_numbers = FALSE,
  show_assessments = TRUE,
  pdf_standard = NULL,
  call = rlang::caller_env()
) {
  if (!inherits(lss, "lss")) {
    lssdoc_abort(
      "{.arg lss} must be an {.cls lss} object from {.fn read_lss}.",
      class = "lssdoc_bad_lss"
    )
  }
  if (!is.character(output) || length(output) != 1L || is.na(output)) {
    lssdoc_abort(
      "{.arg output} must be a single file path.",
      class = "lssdoc_bad_output"
    )
  }
  template <- rlang::arg_match(template, error_call = call)
  page_format <- rlang::arg_match(page_format, error_call = call)
  variable_names <- rlang::arg_match(variable_names, error_call = call)
  base_size <- lss_validate_base_size(base_size)
  lss_validate_pdf_standard(pdf_standard)
  if (
    !is.null(show_language_header) &&
      (!is.logical(show_language_header) ||
        length(show_language_header) != 1L ||
        is.na(show_language_header))
  ) {
    lssdoc_abort(
      paste(
        "{.arg show_language_header} must be {.code NULL}, {.code TRUE}",
        "or {.code FALSE}."
      ),
      class = "lssdoc_bad_flag"
    )
  }
  if (
    !is.logical(toc_page_numbers) ||
      length(toc_page_numbers) != 1L ||
      is.na(toc_page_numbers)
  ) {
    lssdoc_abort(
      "{.arg toc_page_numbers} must be {.code TRUE} or {.code FALSE}.",
      class = "lssdoc_bad_flag"
    )
  }
  page_format <- lss_documentation_page_format(page_format, template)
  lss_validate_logo(logo)
  # The logo stays between the margins of the page the document is set on.
  lss_validate_logo_size(logo_width, logo_height, lss_doc_page(page_format))
  lss_validate_font(font, "font")
  lss_validate_font(font_code, "font_code")
  colors <- lss_validate_colors(colors)
  authors <- lss_normalize_authors(authors)
  description <- lss_normalize_description(description)

  ctx <- lss_documentation_context(
    lss,
    languages = languages,
    page_format = page_format,
    base_size = base_size,
    font = font,
    font_code = font_code,
    colors = colors,
    chrome_lang = chrome_lang,
    proofing_lang = proofing_lang,
    variable_names = variable_names,
    show_language_header = show_language_header,
    show_attrs = show_attrs,
    show_raw_filter = show_raw_filter,
    show_item_heading = show_item_heading
  )
  n_groups <- length(ctx$model$groups)

  # One bar for the whole render: the audit, the front matter, one tick per
  # group and the writing of the file. cli turns it into plain messages in
  # a session that is not interactive.
  total <- n_groups + 3L
  bar <- environment()
  cli::cli_progress_bar(
    name = "Rendering questionnaire",
    total = total,
    clear = TRUE
  )
  cli::cli_progress_update(
    set = 0L,
    status = if (isTRUE(show_audit)) "Running audit" else "Skipping audit"
  )
  audit <- if (isTRUE(show_audit)) audit_lss(lss) else NULL
  cli::cli_progress_update(set = 1L, status = "Cover, TOC and welcome")

  doc <- lss_documentation_document(
    lss,
    ctx$model,
    ctx$theme,
    ctx$state,
    audit = audit,
    template = template,
    page_format = page_format,
    show_help = show_help,
    show_attrs = show_attrs,
    show_toc = show_toc,
    show_index = show_index,
    show_quotas = show_quotas,
    show_header_title = show_header_title,
    show_source = show_source,
    show_groups = show_groups,
    show_group_description = show_group_description,
    show_welcome = show_welcome,
    show_endtext = show_endtext,
    show_description = show_description,
    show_consent = show_consent,
    show_privacy_settings = show_privacy_settings,
    show_admin_settings = show_admin_settings,
    show_assessments = show_assessments,
    title = title,
    logo = logo,
    logo_width = logo_width,
    logo_height = logo_height,
    authors = authors,
    description = description,
    toc_page_numbers = toc_page_numbers,
    progress = function(i) {
      # The bar belongs to the frame of this function.
      cli::cli_progress_update(
        set = 2L + i - 1L,
        status = sprintf("Group %d/%d", i, n_groups),
        .envir = bar
      )
    }
  )

  cli::cli_progress_update(
    set = 2L + n_groups,
    status = sprintf("Writing %s", basename(output))
  )
  if (identical(format, "pdf")) {
    typst_write(doc, output, standard = pdf_standard, call = call)
  } else {
    docx_write(doc, output, call = call)
  }
  cli::cli_progress_update(set = total)
  cli::cli_progress_done()

  abs_path <- tryCatch(
    normalizePath(output, winslash = "/", mustWork = TRUE),
    error = function(e) output
  )
  size_kb <- round(file.size(output) / 1024)
  cli::cli_alert_success(
    "Saved {.file {abs_path}} ({size_kb} KB, {n_groups} group{?s})"
  )
  invisible(output)
}

#' The page format the documentation is set on
#'
#' `"auto"` follows the template, never the number of languages: the dense
#' table layout needs A4 landscape to stay readable, the cards stack well
#' in A4 portrait. Any other value is kept as given.
#'
#' @return `"A4-portrait"`, `"A4-landscape"` or `"A3"`.
#' @keywords internal
#' @noRd
lss_documentation_page_format <- function(page_format, template) {
  if (!identical(page_format, "auto")) {
    return(page_format)
  }
  if (identical(template, "table")) "A4-landscape" else "A4-portrait"
}

#' The model, the theme and the render state of the documentation
#'
#' The theme of `base_size`, with the width of the text of `page_format`,
#' the fonts and colors asked for, the naming of the variables, the chrome
#' strings, the language tag of each language of the document and the two
#' widths every card shares. The state of `lss_render_state()` carries the
#' switches the builders read.
#'
#' @param page_format A resolved page format (no `"auto"`).
#' @return A list: `model`, `langs`, `theme` and `state` (an environment,
#'   to which the groups add their index entries).
#' @keywords internal
#' @noRd
lss_documentation_context <- function(
  lss,
  languages = NULL,
  page_format = "A4-portrait",
  base_size = 10L,
  font = NULL,
  font_code = NULL,
  colors = NULL,
  chrome_lang = NULL,
  proofing_lang = NULL,
  variable_names = "brackets",
  show_language_header = NULL,
  show_attrs = character(0),
  show_raw_filter = FALSE,
  show_item_heading = FALSE
) {
  model <- lss_model(lss, languages = languages)
  langs <- model$languages
  theme <- lss_render_theme(base_size)
  # Every full-width table lays out to the width of the text of the page.
  theme$content_width_in <- lss_content_width_in(page_format)
  theme$variable_names <- variable_names
  # NULL leaves the row of language names to the number of languages
  # (lss_show_language_header()).
  theme$show_language_header <- show_language_header
  if (!is.null(font)) {
    theme$font_body <- font
  }
  if (!is.null(font_code)) {
    theme$font_code <- font_code
  }
  if (!is.null(colors)) {
    theme <- utils::modifyList(theme, colors)
  }
  chrome_lang <- lss_resolve_chrome_lang(chrome_lang, langs)
  theme$chrome <- lss_chrome_strings(chrome_lang)
  theme$chrome_lang <- chrome_lang
  # The first tag is the language of the document; a run in another
  # language declares its own (lss_proofing_tag()).
  theme$lang_tags <- stats::setNames(
    lss_proofing_tags(proofing_lang, langs),
    langs
  )
  # German labels declared Swiss German take the Swiss spelling.
  theme$chrome <- lss_chrome_regional(
    theme$chrome,
    chrome_lang,
    lss_chrome_tag(theme)
  )
  state <- lss_render_state(model)
  # Cards: every meta band shares one width of the No cell, 0.35 in at
  # least, wide enough for the widest label (2 pt of padding each side).
  theme$meta_no_width_in <- max(
    0.35,
    lss_no_width(
      lss_cards_widest_label(model, state$numbers),
      theme$size_question,
      4
    )
  )
  # Cards: every item table shares one width of the Label column.
  theme$card_label_width_in <- lss_cards_label_width(
    model,
    theme,
    langs,
    show_attrs
  )
  state$show_raw_filter <- isTRUE(show_raw_filter)
  state$show_item_heading <- isTRUE(show_item_heading)
  state$show_attrs <- show_attrs
  list(model = model, langs = langs, theme = theme, state = state)
}

#' The documentation, in the model
#'
#' The blocks in this order: the cover and a page break;
#' the table of contents and a page break, when it is shown and the survey
#' has two groups or more; the audit, which then needs no break of its own;
#' the consent; the heading of the questionnaire and the notes on the
#' survey; the questionnaire in the cards or the table layout; the quotas,
#' the assessments and the variable index. One page format for the whole
#' document, the titles at the top right of every page when
#' `show_header_title`, the page counter at the foot.
#'
#' @param model,theme,state As `lss_documentation_context()` returns them.
#'   The groups add their entries to the index of `state`.
#' @param audit The result of `audit_lss()`, or `NULL`.
#' @param page_format A resolved page format (no `"auto"`).
#' @param title The `title` argument of `render_documentation()`.
#' @param authors,description As `lss_normalize_authors()` and
#'   `lss_normalize_description()` return them.
#' @param progress `NULL`, or a function called with the rank of each
#'   group before it is built.
#' @return A `doc_document()`.
#' @keywords internal
#' @noRd
lss_documentation_document <- function(
  lss,
  model,
  theme,
  state,
  audit = NULL,
  template = "cards",
  page_format = "A4-portrait",
  show_help = TRUE,
  show_attrs = character(0),
  show_toc = TRUE,
  show_index = TRUE,
  show_quotas = TRUE,
  show_header_title = TRUE,
  show_source = TRUE,
  show_groups = TRUE,
  show_group_description = TRUE,
  show_welcome = TRUE,
  show_endtext = TRUE,
  show_description = TRUE,
  show_consent = TRUE,
  show_privacy_settings = FALSE,
  show_admin_settings = FALSE,
  show_assessments = TRUE,
  title = NULL,
  logo = NULL,
  logo_width = 1.5,
  logo_height = 0.75,
  authors = NULL,
  description = NULL,
  toc_page_numbers = FALSE,
  progress = NULL
) {
  langs <- model$languages
  groups <- model$groups
  titles <- lss_resolve_titles(title, lss, langs)

  blocks <- lss_cover_blocks(
    lss,
    model,
    theme,
    logo = logo,
    logo_width = logo_width,
    logo_height = logo_height,
    show_source = isTRUE(show_source),
    show_privacy_settings = isTRUE(show_privacy_settings),
    show_admin_settings = isTRUE(show_admin_settings),
    titles = titles,
    authors = authors,
    description = description
  )
  blocks <- c(blocks, list(doc_page_break()))
  add <- function(x) blocks <<- c(blocks, x)

  # The sections the table of contents lists, decided before the sections
  # are built so that each entry finds its heading.
  has_audit <- !is.null(audit) && nrow(audit$findings) > 0
  toc_sections <- list(
    audit = has_audit,
    consent = isTRUE(show_consent) && lss_consent_present(lss, langs),
    quotas = isTRUE(show_quotas) &&
      !is.null(lss$quotas) &&
      nrow(lss$quotas) > 0,
    assessments = isTRUE(show_assessments) && lss_assessments_present(model),
    index = isTRUE(show_index) &&
      any(vapply(groups, function(g) length(g$questions) > 0L, logical(1)))
  )
  toc <- isTRUE(show_toc) && length(groups) >= 2L
  if (toc) {
    # The page break after the table of contents also opens the audit: a
    # second one would leave an empty page.
    add(lss_toc_blocks(
      model,
      theme,
      sections = toc_sections,
      numbers = state$numbers,
      show_groups = show_groups,
      page_numbers = toc_page_numbers
    ))
    add(list(doc_page_break()))
  }
  if (has_audit) {
    add(lss_audit_section_blocks(audit, theme))
  }
  if (isTRUE(show_consent)) {
    add(lss_consent_blocks(lss, langs, theme))
  }
  add(list(lss_section_heading(
    theme,
    theme$chrome$questionnaire_title,
    lss_section_bookmark("questionnaire")
  )))
  add(lss_survey_notes_blocks(lss_survey_notes(lss, model, theme), theme))

  tick <- function(i) {
    if (is.function(progress)) progress(i)
  }
  if (identical(template, "table")) {
    # Every text, group and question is a row of one table.
    rows <- list()
    text_row <- function(field, kind) {
      row <- lss_table_text_row(lss, langs, field, kind)
      if (!is.null(row)) list(row)
    }
    if (isTRUE(show_description)) {
      rows <- c(rows, text_row("surveyls_description", "description"))
    }
    if (isTRUE(show_welcome)) {
      rows <- c(rows, text_row("surveyls_welcometext", "welcome"))
    }
    for (i in seq_along(groups)) {
      tick(i)
      rows <- c(
        rows,
        lss_table_template_rows_for_group(
          groups[[i]],
          langs,
          theme,
          show_help = show_help,
          show_groups = show_groups,
          show_group_description = show_group_description,
          state = state
        )
      )
    }
    if (isTRUE(show_endtext)) {
      rows <- c(rows, text_row("surveyls_endtext", "endtext"))
    }
    add(lss_dense_blocks(rows, langs, theme, show_help, state))
  } else {
    if (isTRUE(show_description)) {
      add(lss_description_blocks(lss, langs, theme))
    }
    if (isTRUE(show_welcome)) {
      add(lss_welcome_blocks(lss, langs, theme))
    }
    for (i in seq_along(groups)) {
      tick(i)
      add(lss_group_blocks(
        groups[[i]],
        langs,
        theme,
        show_help = show_help,
        show_attrs = show_attrs,
        show_groups = show_groups,
        show_group_description = show_group_description,
        state = state
      ))
    }
    if (isTRUE(show_endtext)) {
      add(lss_endtext_blocks(lss, langs, theme))
    }
  }
  # The reference material follows the end text.
  if (isTRUE(show_quotas)) {
    add(lss_quotas_blocks(lss, langs, theme))
  }
  if (isTRUE(show_assessments)) {
    add(lss_assessments_blocks(lss, model, langs, theme))
  }
  if (isTRUE(show_index) && length(state$index_entries) > 0L) {
    add(lss_index_blocks(state$index_entries, theme))
  }

  doc_title <- titles[[1L]]
  if (is.null(doc_title) || is.na(doc_title) || !nzchar(doc_title)) {
    doc_title <- theme$chrome$cover_subtitle_review
  }
  doc_document(
    blocks,
    page = lss_doc_page(page_format),
    defaults = list(
      font_body = theme$font_body,
      font_code = theme$font_code,
      size = theme$size_question,
      color = theme$color_text
    ),
    meta = list(
      title = doc_clean(doc_title),
      subject = theme$chrome$cover_subtitle_review,
      lang = theme$lang_tags[[1L]]
    ),
    header = if (isTRUE(show_header_title)) {
      lss_doc_header(theme, unname(titles), langs)
    },
    footer = lss_page_counter(theme),
    # Word fills in the page of an entry of the table of contents only when
    # it updates the fields: ask it to offer that on opening. The page
    # counter needs no update, and Typst computes everything.
    settings = if (toc && isTRUE(toc_page_numbers)) {
      list(update_fields = TRUE)
    }
  )
}
