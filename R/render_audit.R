#' Render the audit as a focused Word or PDF document
#'
#' Build a short, action-oriented document containing only the audit
#' findings: the same cover page as the full questionnaire document,
#' summary counts, then one table per severity (errors, warnings,
#' notes) listing every finding with its location and message. Use it
#' for QA follow-up or to share issues with a colleague without
#' distributing the full questionnaire.
#'
#' @param input Either a path to a `.lss` file (character string) or a
#'   pre-parsed `lss` object returned by [read_lss()]. Passing a path
#'   parses it on the fly; passing an `lss` object avoids re-parsing in
#'   a workflow that already inspected the audit.
#' @param output Character. Path to the file to create. The extension
#'   sets the format: `.docx` writes a Word document, `.pdf` a PDF file
#'   of the same document, which needs Typst (see the section on PDF
#'   files of [render_questionnaire()]). Any other extension is rejected
#'   with `lssdoc_bad_output_ext`.
#' @param languages Character vector of language codes used on the
#'   cover page. `NULL` (default) keeps all languages of the survey in
#'   their declared order.
#' @param logo Optional path (character) to a PNG or JPEG image
#'   displayed at the top of the cover page. `NULL` (default) keeps
#'   the cover logo-free.
#' @param logo_width,logo_height Image dimensions in inches. Defaults
#'   `1.5` and `0.75`, tuned to a 2:1 logo. Resize or pre-crop your
#'   image to fit a different aspect ratio. The logo must fit between
#'   the margins of the page.
#' @param font Optional body font name (character). `NULL` (default)
#'   keeps Calibri. See [render_documentation()] for guidance on
#'   overrides.
#' @param font_code Optional monospace font (character) used for
#'   code-like content (variable codes, raw expressions). `NULL`
#'   (default) keeps Consolas.
#' @param colors Optional named list of hex color overrides for the
#'   editorial petrol-blue palette. `NULL` (default) keeps the
#'   package palette intact. Same shape and accepted names as in
#'   [render_documentation()].
#' @param authors,description Optional cover-page credit block
#'   (`authors`) and free-form note (`description`). `NULL` (default)
#'   for both. Same shapes as in [render_documentation()].
#' @param chrome_lang Language used for the document chrome (column
#'   headers, row labels, audit section). One of `"en"`, `"fr"`,
#'   `"de"`, `"es"`, `"it"`. `NULL` (default) follows `languages[1]`
#'   when supported, otherwise falls back to `"en"`.
#' @param proofing_lang `NULL`, or the language tags that the languages of
#'   the report declare to Word, so that its spelling checker follows each
#'   text: a vector named by language code, `c(fr = "fr-CH", de = "de-CH")`,
#'   or a single tag for a survey in one language. The first language goes
#'   to the whole report, the labels to the language of `chrome_lang`. A
#'   language without a tag of its own derives it from its code (`"fr"`
#'   gives `"fr-FR"`, `"de-CH"` stays as it is). Word does not check the
#'   codes and the expressions. With a Swiss German tag (`"de-CH"`,
#'   `"de-LI"`), German labels take the Swiss spelling: guillemets for the
#'   low and high quotation marks and `ss` for the sharp s.
#' @param pdf_standard The standard a `.pdf` declares. `NULL`, the default:
#'   none. The PDF is tagged for screen readers all the same. `"ua-1"`:
#'   PDF/UA-1, the standard of accessible PDF files. Typst then checks the
#'   document against the standard. A document that breaks one of its
#'   rules, such as a character that no installed font can draw, stops the
#'   call with an error of class `lssdoc_pdf_standard` that lists them.
#'   Ignored for a `.docx`.
#'
#' @return The `output` path, invisibly.
#'
#' @seealso [audit_lss()] to inspect the same findings in the console;
#'   [render_documentation()] for the full questionnaire document;
#'   [render_questionnaire()] for the questionnaire as it reads.
#'
#' @examples
#' \donttest{
#' # The audit of a survey with flaws left in on purpose, as a Word file
#' file <- system.file("extdata", "audit_demo.lss", package = "lssdoc")
#' out <- tempfile(fileext = ".docx")
#' render_audit(file, out)
#' unlink(out)
#' }
#'
#' \dontrun{
#' # A PDF needs Typst: the same call with a .pdf path
#' render_audit("survey.lss", "audit.pdf")
#' }
#' @export
render_audit <- function(
  input,
  output,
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
  pdf_standard = NULL
) {
  lss <- lss_resolve_input(input)
  if (!is.character(output) || length(output) != 1L || is.na(output)) {
    lssdoc_abort(
      "{.arg output} must be a single file path.",
      class = "lssdoc_bad_output"
    )
  }
  format <- lss_detect_output_format(output)
  lss_validate_logo(logo)
  lss_validate_logo_size(logo_width, logo_height, page = lss_q_page())
  lss_validate_font(font, "font")
  lss_validate_font(font_code, "font_code")
  lss_validate_pdf_standard(pdf_standard)
  .render_audit_file(
    lss,
    output,
    format = format,
    languages = languages,
    logo = logo,
    logo_width = logo_width,
    logo_height = logo_height,
    font = font,
    font_code = font_code,
    colors = lss_validate_colors(colors),
    authors = lss_normalize_authors(authors),
    description = lss_normalize_description(description),
    chrome_lang = chrome_lang,
    proofing_lang = proofing_lang,
    pdf_standard = pdf_standard
  )
}
