# Extra baseline of render_questionnaire() that exercises the optional
# constructs: logo, TOC with page numbers, chrome language different from
# the content language (runs carry w:lang), codes, hidden questions,
# quotas, consent, end text and group descriptions. Run from the
# repository root.
devtools::load_all(quiet = TRUE)

out_dir <- "dev/examples/native-writers/baseline"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
logo <- "man/figures/logo.png"

render_questionnaire(
  demo,
  file.path(out_dir, "demo_questionnaire_full.docx"),
  language = "de",
  chrome_lang = "fr",
  show_codes = TRUE,
  show_hidden = TRUE,
  show_help = TRUE,
  show_group_description = TRUE,
  show_toc = TRUE,
  show_description = TRUE,
  show_welcome = TRUE,
  show_consent = TRUE,
  show_endtext = TRUE,
  show_quotas = TRUE,
  logo = logo,
  toc_page_numbers = TRUE
)
cat("written:", file.path(out_dir, "demo_questionnaire_full.docx"), "\n")
