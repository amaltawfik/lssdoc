# The languages of the documents, declared to Word.
#
# render_documentation() shows up to four languages side by side. The tag of
# the first language goes into styles.xml, for the whole document. A run in
# another language, or in a chrome language other than the first, declares
# its own tag (lss_proofing_tag()). The audit report and the form follow the
# same rule.

#' The language tags of the document, one per language
#'
#' Each language derives its tag from its code (`lss_q_proofing_lang()`:
#' `fr` gives `fr-FR`, `de-CH` stays), unless `proofing_lang` gives it. A
#' named vector gives the tags by language code; the languages it does not
#' name keep their derived tag. A tag without a name is accepted for a
#' document in one language only: in a document of several languages its
#' language would depend on their order, which the caller may not have
#' set. Each tag is a language tag as `render_questionnaire()` accepts one.
#'
#' @param proofing_lang `NULL`, a named character vector of language tags,
#'   or one tag for a document in one language.
#' @param langs The language codes of the document, in order.
#' @return An unnamed character vector, one tag per language of `langs`.
#' @keywords internal
#' @noRd
lss_proofing_tags <- function(proofing_lang, langs) {
  tags <- vapply(langs, lss_q_proofing_lang, character(1),
                 USE.NAMES = FALSE)
  if (is.null(proofing_lang)) {
    return(tags)
  }
  if (!is.character(proofing_lang) || length(proofing_lang) == 0L ||
      anyNA(proofing_lang) ||
      !all(grepl("^[A-Za-z]{2,3}(-[A-Za-z0-9]{1,8})*$", proofing_lang))) {
    lssdoc_abort(
      paste("{.arg proofing_lang} must be {.code NULL} or language tags",
            "such as {.val fr-CH}."),
      class = "lssdoc_bad_proofing_lang"
    )
  }
  keys <- names(proofing_lang)
  if (is.null(keys)) {
    if (length(proofing_lang) != 1L || length(langs) != 1L) {
      lssdoc_abort(
        c(
          paste("{.arg proofing_lang} must name the language of each tag,",
                "as in {.code c(fr = \"fr-CH\", de = \"de-CH\")}."),
          "i" = "Only a document in one language takes a tag without a name."
        ),
        class = "lssdoc_bad_proofing_lang"
      )
    }
    return(unname(proofing_lang))
  }
  if (any(!nzchar(keys)) || anyDuplicated(keys) > 0L ||
      !all(keys %in% langs)) {
    lssdoc_abort(
      paste("Each name of {.arg proofing_lang} must be a language of the",
            "document, once: {.val {langs}}."),
      class = "lssdoc_bad_proofing_lang"
    )
  }
  tags[match(keys, langs)] <- unname(proofing_lang)
  tags
}

#' The tag a run declares, or `NULL` when it needs none
#'
#' `role` names the language of a text. A language code of the document
#' (`names(theme$lang_tags)`) gives its tag. `"chrome"`, the labels lssdoc
#' adds, gives the tag of the language of the document that the chrome
#' language names (its primary subtag), so that a German chrome follows
#' German content declared `de-CH`, else the tag of `lss_q_chrome_tag()`.
#' Any other code, a text
#' lssdoc writes in that language (the messages of the audit, in English),
#' gives the tag that function derives for it. `NULL` for `""`, for the tag
#' of the first language, which `styles.xml` declares for the whole
#' document, and when the theme declares no language.
#'
#' @keywords internal
#' @noRd
lss_proofing_tag <- function(theme, role) {
  tags <- theme$lang_tags
  if (is.null(tags) || is.null(role) || !nzchar(role)) return(NULL)
  tag <- if (identical(role, "chrome")) {
    lss_chrome_tag(theme)
  } else if (role %in% names(tags)) {
    tags[[role]]
  } else {
    lss_q_chrome_tag(role, tags[[1]])
  }
  if (is.null(tag) || identical(tag, tags[[1]])) NULL else tag
}

#' Whether a language tag names Swiss Standard German
#'
#' German with the region of Switzerland or of Liechtenstein, whatever the
#' case, with `-` or `_` between the subtags: `de-CH`, `de-LI`, `de-Latn-CH`.
#' `NA`, `""` and `NULL` give `FALSE`.
#'
#' @param tag A language tag or a LimeSurvey language code.
#' @return `TRUE` or `FALSE`.
#' @keywords internal
#' @noRd
lss_swiss_german <- function(tag) {
  if (!length(tag) || is.na(tag[1])) {
    return(FALSE)
  }
  parts <- strsplit(tolower(as.character(tag[1])), "[-_]")[[1]]
  identical(parts[1], "de") && any(parts[-1] %in% c("ch", "li"))
}

#' The tag a language of the document declares, else its code
#'
#' @param theme The theme, with its `lang_tags` named by language code.
#' @param lang A language code.
#' @return A length-one character.
#' @keywords internal
#' @noRd
lss_lang_tag <- function(theme, lang) {
  tags <- theme$lang_tags
  if (!is.null(tags) && lang %in% names(tags)) tags[[lang]] else lang
}

#' The tag of the chrome
#'
#' That of the language of the document that the chrome language names (its
#' primary subtag), else the tag `lss_q_chrome_tag()` derives for it, else
#' the tag of the first language. `NULL` when the theme declares no language
#' or has no chrome language.
#'
#' @param theme The theme, with its `lang_tags` and its `chrome_lang`.
#' @return A length-one character, or `NULL`.
#' @keywords internal
#' @noRd
lss_chrome_tag <- function(theme) {
  tags <- theme$lang_tags
  if (is.null(tags) || is.null(theme$chrome_lang)) {
    return(NULL)
  }
  same <- which(tolower(sub("-.*$", "", names(tags))) == theme$chrome_lang)
  if (length(same)) {
    return(tags[[same[1]]])
  }
  lss_q_chrome_tag(theme$chrome_lang, tags[[1]]) %||% tags[[1]]
}

#' The strings of the chrome in the spelling of their region
#'
#' German labels declared Swiss German (`lss_swiss_german()`) take the Swiss
#' spelling: guillemets for the low and high quotation marks, `ss` for the
#' sharp s. Any other chrome comes back as it is.
#'
#' @param chrome The strings of `lss_chrome_strings(chrome_lang)`.
#' @param chrome_lang The language of the chrome.
#' @param tag The tag of the chrome (`lss_chrome_tag()`), or `NULL`.
#' @return `chrome`, its strings respelled when the tag is Swiss German.
#' @keywords internal
#' @noRd
lss_chrome_regional <- function(chrome, chrome_lang, tag) {
  if (!identical(chrome_lang, "de") || !lss_swiss_german(tag)) {
    return(chrome)
  }
  rapply(chrome, lss_swiss_spelling, classes = "character", how = "replace")
}

#' Swiss spelling of German strings
#'
#' @param x A character vector.
#' @return `x` with guillemets for the low and high marks and `ss` for the
#'   sharp s.
#' @keywords internal
#' @noRd
lss_swiss_spelling <- function(x) {
  x <- gsub("\u201E", "\u00AB", x, fixed = TRUE)
  x <- gsub("\u201C", "\u00BB", x, fixed = TRUE)
  gsub("\u00DF", "ss", x, fixed = TRUE)
}
