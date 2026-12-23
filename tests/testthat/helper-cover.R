# The model and the theme of a survey as .render_audit_file() prepares
# them, for the tests of the cover and of the audit builders.
cover_setup <- function(
  lss,
  languages = NULL,
  chrome_lang = "en",
  proofing_lang = NULL
) {
  model <- lss_model(lss, languages = languages)
  theme <- lss_render_theme()
  chrome_lang <- lss_resolve_chrome_lang(chrome_lang, model$languages)
  theme$chrome <- lss_chrome_strings(chrome_lang)
  theme$chrome_lang <- chrome_lang
  theme$lang_tags <- stats::setNames(
    lss_proofing_tags(proofing_lang, model$languages),
    model$languages
  )
  list(lss = lss_current_form(lss), model = model, theme = theme)
}

# The text of the runs of a paragraph, links included, in one string.
cover_par_text <- function(par) {
  texts <- vapply(
    par$runs,
    function(r) {
      if (r$kind == "link") {
        cover_par_text(r)
      } else if (r$kind == "text") {
        r$text
      } else {
        ""
      }
    },
    ""
  )
  paste(texts, collapse = "")
}
