# The titles and the page of the documents: the titles by language, the
# side margin and the usable width of the body for each page format.

#' Resolve the final per-language titles from the user `title` argument
#'
#' Returns a named character vector keyed by `langs`. When `title` is
#' `NULL`, the survey-language settings of the `.lss` are used. A bare
#' string is used for every language. A named vector is matched on
#' language code; missing entries fall back to the `.lss` setting.
#'
#' @keywords internal
#' @noRd
lss_resolve_titles <- function(title, lss, langs) {
  defaults <- lss_header_titles(lss, langs)
  names(defaults) <- langs
  if (is.null(title)) {
    return(defaults)
  }
  if (length(title) == 1L && is.null(names(title))) {
    return(stats::setNames(rep(as.character(title), length(langs)), langs))
  }
  out <- defaults
  for (lg in intersect(langs, names(title))) {
    out[[lg]] <- as.character(title[[lg]])
  }
  out
}

#' Per-language survey titles for the header, in the order of `langs`.
#'
#' Empty / missing titles produce empty strings (the header helper
#' skips them); the order of the returned vector matches `langs` so
#' the primary language shows on the top line.
#'
#' @keywords internal
#' @noRd
lss_header_titles <- function(lss, langs) {
  ls_settings <- lss$survey_language_settings
  if (is.null(ls_settings) || nrow(ls_settings) == 0L) {
    return(rep("", length(langs)))
  }
  vapply(langs, function(lg) {
    v <- ls_settings$surveyls_title[ls_settings$surveyls_language == lg]
    if (length(v) == 0L) "" else as.character(v[1])
  }, character(1))
}

# Side margins (in) applied on every page, both orientations. The usable
# content width derives from this, so it is defined once and shared by
# lss_content_width_in() and lss_doc_page().
lss_margin_side_in <- 0.98

#' Usable body width (in) for a page format
#'
#' The meta table, item table, audit table, quota table and the dense
#' table are all laid out to this width so they sit flush
#' between the margins instead of overflowing the page or leaving an
#' empty band. It depends ONLY on the page orientation (never on the
#' language count): portrait fits 6.30 in, A4 landscape 9.72 in, A3
#' landscape 14.56 in. `"auto"` resolves to portrait, matching
#' `lss_doc_page()`.
#'
#' Anchored on the canonical 6.30 in portrait width (the theme default)
#' plus the page-width delta of the wider format, so the portrait number
#' stays exactly 6.30 and the landscape / A3 widths land just inside the
#' real printable width (page width - 2 x 0.98 in margin), never over it.
#'
#' @keywords internal
#' @noRd
lss_content_width_in <- function(page_format) {
  extra <- switch(
    if (identical(page_format, "auto")) "A4-portrait" else page_format,
    "A4-portrait"  = 0,
    "A4-landscape" = 11.69 - 8.27,
    "A3"           = 16.53 - 8.27
  )
  6.30 + extra
}
