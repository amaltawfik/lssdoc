# Cover page rendering: title block, authors, description, metadata table.
#
# Extracted from R/render_lss_docx.R. Contains the visual top of the
# document -- title, subtitle, authors with ORCID hyperlinks,
# description with auto-detected URL links, and the metadata table
# (source file, survey id, languages, counts, last save). The four
# functions are: lss_render_cover (orchestration),
# lss_render_authors_block, lss_render_description_block, and the
# helper lss_split_text_urls which detects http(s) tokens in
# free-form text for clickable hyperlinks.

#' Cover page with the survey title in every language and a metadata table
#' @keywords internal
#' @noRd
lss_render_cover <- function(doc, lss, model, theme,
                             subtitle = NULL,
                             logo = NULL,
                             logo_width = 1.5,
                             logo_height = 0.75,
                             show_source = TRUE,
                             show_privacy_settings = FALSE,
                             show_admin_settings = FALSE,
                             titles = NULL,
                             authors = NULL,
                             description = NULL) {
  # The survey in the form of LimeSurvey 7.14.0: the items of a ranking
  # count as subquestions and a short text with the map option as a map
  # question, in every form of the file.
  lss <- lss_current_form(lss)
  if (is.null(subtitle)) subtitle <- theme$chrome$cover_subtitle_review
  langs <- model$languages
  if (is.null(titles)) {
    titles <- stats::setNames(lss_header_titles(lss, langs), langs)
  }

  # Optional logo at the very top of the cover page.
  if (!is.null(logo)) {
    doc <- officer::body_add_fpar(
      doc,
      officer::fpar(
        officer::external_img(
          src = logo, width = logo_width, height = logo_height
        ),
        fp_p = officer::fp_par(text.align = "center", padding.bottom = 6)
      )
    )
  }

  # Title in every language (largest font).
  for (lg in langs) {
    title <- titles[[lg]]
    if (is.null(title) || is.na(title) || !nzchar(title)) {
      title <- "(untitled survey)"
    }
    doc <- officer::body_add_fpar(
      doc,
      officer::fpar(
        lss_proofing_run(officer::ftext(
          title,
          prop = officer::fp_text(
            font.family = theme$font_body,
            font.size = theme$size_cover_title,
            color = theme$color_primary,
            bold = TRUE
          )
        ), theme, lg),
        fp_p = officer::fp_par(text.align = "center", padding.top = 6, padding.bottom = 2)
      )
    )
  }

  doc <- officer::body_add_par(doc, "", style = "Normal")
  doc <- officer::body_add_fpar(
    doc,
    officer::fpar(
      lss_proofing_run(officer::ftext(
        subtitle,
        prop = officer::fp_text(
          font.family = theme$font_body, font.size = theme$size_cover_subtitle,
          color = theme$color_muted, italic = TRUE
        )
      ), theme),
      fp_p = officer::fp_par(text.align = "center")
    )
  )

  doc <- lss_render_authors_block(doc, authors, theme)
  doc <- lss_render_description_block(doc, description, theme)

  # The rows of the metadata table: lss_cover_fields().
  field_pairs <- lss_cover_fields(
    lss, model, theme,
    show_source = show_source,
    show_privacy_settings = show_privacy_settings,
    show_admin_settings = show_admin_settings
  )

  meta <- data.frame(
    Field = names(field_pairs),
    Value = unlist(field_pairs, use.names = FALSE),
    stringsAsFactors = FALSE
  )
  ft <- flextable::flextable(meta)
  ft <- flextable::delete_part(ft, part = "header")
  ft <- flextable::bold(ft, j = 1, part = "body")
  ft <- flextable::color(ft, j = 1, color = theme$color_primary, part = "body")
  ft <- flextable::fontsize(ft, size = theme$size_cover_meta, part = "all")
  ft <- flextable::font(ft, fontname = theme$font_body, part = "all")
  ft <- flextable::width(ft, j = 1, width = 1.4, unit = "in")
  ft <- flextable::width(ft, j = 2, width = 3.2, unit = "in")
  ft <- flextable::border_remove(ft)
  ft <- flextable::hline(
    ft, border = officer::fp_border(color = theme$color_band, width = 0.5),
    part = "body"
  )
  ft <- flextable::align(ft, align = "left", part = "all")
  ft <- flextable::valign(ft, valign = "top", part = "all")
  ft <- flextable::padding(ft, padding.top = 2, padding.bottom = 2, part = "all")
  # The labels are chrome; the values are names, codes, counts and dates.
  ft <- lss_proofing_mark(ft, theme, c("chrome", ""))
  doc <- officer::body_add_par(doc, "", style = "Normal")
  doc <- flextable::body_add_flextable(doc, ft, align = "center")
  doc
}

#' Render the authors block on the cover page
#'
#' Each author becomes one centered line: `Name \u2014 Affiliation` (the
#' em-dash is omitted when affiliation is empty). When an ORCID iD is
#' supplied, a smaller monospace line below shows
#' `ORCID 0000-0000-0000-0000` as a hyperlink to
#' `https://orcid.org/<id>`. The whole block is muted gray so it
#' supports the title typographically rather than competing with it.
#'
#' @keywords internal
#' @noRd
lss_render_authors_block <- function(doc, authors, theme) {
  if (is.null(authors) || length(authors) == 0L) return(doc)
  name_props <- officer::fp_text(
    font.family = theme$font_body, font.size = theme$size_cover_meta + 1L,
    color = theme$color_text
  )
  affil_props <- officer::fp_text(
    font.family = theme$font_body, font.size = theme$size_cover_meta,
    color = theme$color_muted, italic = TRUE
  )
  orcid_label_props <- officer::fp_text(
    font.family = theme$font_code, font.size = theme$size_cover_meta - 1L,
    color = theme$color_muted
  )
  orcid_link_props <- officer::fp_text(
    font.family = theme$font_code, font.size = theme$size_cover_meta - 1L,
    color = theme$color_accent, underlined = TRUE
  )
  doc <- officer::body_add_par(doc, "", style = "Normal")
  for (i in seq_along(authors)) {
    a <- authors[[i]]
    chunks <- list(officer::ftext(a$name, prop = name_props))
    if (nzchar(lss_trim(a$affiliation))) {
      chunks[[length(chunks) + 1L]] <- officer::ftext(
        paste0("  \u2014  ", a$affiliation), prop = affil_props
      )
    }
    doc <- officer::body_add_fpar(
      doc,
      do.call(officer::fpar, c(chunks, list(
        fp_p = officer::fp_par(
          text.align = "center",
          padding.top = if (i == 1L) 6 else 2,
          padding.bottom = if (nzchar(lss_trim(a$orcid))) 0 else 2
        )
      )))
    )
    if (nzchar(lss_trim(a$orcid))) {
      orcid_id <- lss_trim(a$orcid)
      orcid_url <- paste0("https://orcid.org/", orcid_id)
      doc <- officer::body_add_fpar(
        doc,
        officer::fpar(
          officer::ftext(paste0(theme$chrome$orcid_label, " "), prop = orcid_label_props),
          officer::hyperlink_ftext(
            href = orcid_url, text = orcid_id, prop = orcid_link_props
          ),
          fp_p = officer::fp_par(text.align = "center", padding.bottom = 2)
        )
      )
    }
  }
  doc
}

#' Render the optional free-form description block on the cover page
#'
#' Splits the input string on newlines (each becomes a centered line).
#' Within each line, any `http://` or `https://` URL token is rendered
#' as a clickable hyperlink (officer's `hyperlink_ftext`), so a DOI
#' permalink or article URL becomes navigable. Trailing punctuation
#' (`.,;:)`) attached to a URL is stripped from the link target and
#' kept as plain text so the reader sees `(see https://example.org).`
#' with the URL only spanning the actual address.
#'
#' @keywords internal
#' @noRd
lss_render_description_block <- function(doc, description, theme) {
  if (is.null(description) || !nzchar(lss_trim(description))) return(doc)
  text_props <- officer::fp_text(
    font.family = theme$font_body, font.size = theme$size_cover_meta,
    color = theme$color_muted, italic = TRUE
  )
  link_props <- officer::fp_text(
    font.family = theme$font_body, font.size = theme$size_cover_meta,
    color = theme$color_accent, italic = TRUE
  )
  doc <- officer::body_add_par(doc, "", style = "Normal")
  lines <- strsplit(description, "\n", fixed = TRUE)[[1L]]
  for (li in seq_along(lines)) {
    chunks <- lss_split_text_urls(lines[li], text_props, link_props)
    if (length(chunks) == 0L) next
    doc <- officer::body_add_fpar(
      doc,
      do.call(officer::fpar, c(chunks, list(
        fp_p = officer::fp_par(
          text.align = "center",
          padding.top = if (li == 1L) 8 else 0,
          padding.bottom = 2
        )
      )))
    )
  }
  doc
}

#' Split a text fragment into alternating plain-text and hyperlink
#' chunks based on detected `http(s)://...` URLs.
#'
#' The pieces come from `lss_text_urls()`. Returns a list of
#' `officer::ftext()` / `officer::hyperlink_ftext()` chunks suitable
#' for splicing into `officer::fpar()`.
#'
#' @keywords internal
#' @noRd
lss_split_text_urls <- function(text, text_props, link_props) {
  lapply(lss_text_urls(text), function(piece) {
    if (is.null(piece$url)) {
      officer::ftext(piece$text, prop = text_props)
    } else {
      officer::hyperlink_ftext(
        href = piece$url, text = piece$text, prop = link_props
      )
    }
  })
}
