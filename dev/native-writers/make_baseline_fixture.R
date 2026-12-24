# Renders of render_questionnaire() on the fixture of its tests, which
# holds a question of every kind, the abridged lists, the missing
# translations and the conditions. Run from the repository root:
#
#   Rscript dev/native-writers/make_baseline_fixture.R [out_dir]
#
# The engine recorded is the one of the working tree. The baseline of the
# engine built on officer was made at commit cf2b683.
devtools::load_all(quiet = TRUE)

args <- commandArgs(trailingOnly = TRUE)
out_dir <- if (length(args) > 0) {
  args[[1]]
} else {
  "dev/examples/native-writers/baseline"
}
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# The fixture is a function of the test file: take its definition alone.
exprs <- parse(
  "tests/testthat/test-render_questionnaire.R",
  keep.source = FALSE
)
is_fixture <- vapply(
  exprs,
  function(e) {
    is.call(e) &&
      identical(e[[1]], as.name("<-")) &&
      identical(e[[2]], as.name("q_fixture_lss"))
  },
  NA
)
lss_fixture_cache <- new.env()
eval(exprs[[which(is_fixture)[[1]]]])
lss <- q_fixture_lss()

render <- function(name, ...) {
  path <- file.path(out_dir, name)
  suppressMessages(suppressWarnings(render_questionnaire(lss, path, ...)))
  cat("written:", path, "\n")
}

render("fixture_questionnaire_fr.docx", language = "fr")
render(
  "fixture_questionnaire_fr_nocodes.docx",
  language = "fr",
  show_codes = FALSE
)
render(
  "fixture_questionnaire_en_options.docx",
  language = "en",
  chrome_lang = "de",
  base_size = 12,
  toc_page_numbers = TRUE,
  colors = list(primary = "#5C9F1A"),
  max_options = 4,
  title = "A title of my own",
  subtitle = "Draft"
)
