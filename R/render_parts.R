# Blocks shared by the documents built in the model (R/doc_model.R): the
# heading of a section and the page counter of the footer.

#' A heading of the first level: a section of the document
#'
#' The look of the group headings: the body font in bold and in the primary
#' color above a thin line, kept with what follows. Level 1 lists it in the
#' navigation pane of Word and in the bookmarks of the PDF.
#'
#' @param id The anchor of the heading, for the table of contents.
#' @return A `doc_par()`.
#' @keywords internal
#' @noRd
lss_section_heading <- function(theme, text, id = NULL) {
  doc_par(
    doc_text(
      text,
      bold = TRUE,
      color = theme$color_primary,
      size = theme$size_heading1,
      lang = lss_proofing_tag(theme, "chrome")
    ),
    level = 1L,
    space_before = 18,
    space_after = 6,
    keep_next = TRUE,
    rule_below = doc_rule(1, theme$color_primary),
    id = id
  )
}

#' The page counter of the footer: "2/5" at the right of the page
#'
#' In the size and the color of the running texts, as in every document of
#' a survey.
#'
#' @return A `doc_par()`, for the `footer` of `doc_document()`.
#' @keywords internal
#' @noRd
lss_page_counter <- function(theme) {
  look <- list(color = theme$color_muted, size = theme$size_meta)
  doc_par(
    list(
      do.call(doc_field, c(list("page"), look)),
      do.call(doc_text, c(list("/"), look)),
      do.call(doc_field, c(list("pages"), look))
    ),
    align = "right"
  )
}
