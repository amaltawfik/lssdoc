# Small helpers of the documents: trimming, the render state, the names of
# the response variables, the bookmarks of the groups and sections, the
# names of the languages and their quotation marks, the truncated title, the
# group title, yes and no in the chrome language, and the formula of an
# equation.

#' Remove the white space at the two ends of strings
#'
#' The result of `trimws(x)`. The base function runs two `sub()` with
#' `perl = TRUE`, and on Windows such a call costs about 100 microseconds
#' on a string that is all ASCII (the tables of the locale are built
#' again at each call), against about 10 with the default engine. A
#' document trims tens of thousands of short strings, and most of them
#' have nothing to trim: their first and last characters say so without
#' a regular expression.
#'
#' @param x A character vector, or anything `sub()` takes.
#' @return `x` without the spaces, tabs and line ends at its two ends.
#' @keywords internal
#' @noRd
lss_trim <- function(x) {
  if (is.character(x)) {
    space <- c(" ", "\t", "\r", "\n")
    n <- nchar(x)
    if (!any(substr(x, 1L, 1L) %in% space | substr(x, n, n) %in% space)) {
      return(x)
    }
  }
  sub("[ \t\r\n]+$", "", sub("^[ \t\r\n]+", "", x))
}




#' Mutable state passed through the render functions
#'
#' Holds the question numbers, computed once from the model by
#' `lss_item_numbers()` (no renderer counts items itself), the running
#' group index that names the group bookmarks (`lss_group_bookmark()`),
#' the shared randomization groups (`lss_random_group_names()`), and the
#' variable-index entries collected while rendering.
#'
#' @keywords internal
#' @noRd
lss_render_state <- function(model) {
  state <- new.env(parent = emptyenv())
  state$group_index <- 0L
  state$model <- model
  state$numbers <- lss_item_numbers(model)
  # The randomization groups of questions and of groups that two or more
  # share, the only ones that move something (lss_random_group_names()).
  state$random_groups <- lss_random_group_names(model)
  state$index_entries <- list()
  state
}

#' Build a response-variable name in the requested style
#'
#' Assembles the name of a response column from its parts, in one of three
#' styles:
#' * `"brackets"` (default) -- the heading of the column in the CSV and
#'   Excel export of LimeSurvey 7.14.0, "question code" style:
#'   `parent[part]`, `parent[part][scale]` (e.g. `sleephours[WEEK]`,
#'   `trustinstitutions[PARL][1]`, `devicerank[1]`).
#' * `"underscore"` -- `parent_part`, `parent_part_scale`: the name of the
#'   column in the SPSS, Stata and R exports.
#' * `"expression"` -- the name the Expression Manager gives the column,
#'   used in conditions and as the heading of the column in a CSV or Excel
#'   export made with the option "Use ExpressionScript code".
#'
#' The last two differ for a dual scale only. The Expression Manager
#' counts its two scales from 0 (`viewHelper::getFieldCode()` with
#' `LEMcompat`, LimeSurvey 7.14.0): `parent_part_0`, `parent_part_1`. The
#' other exports count them from 1: `parent[part][1]`, `parent_part_1`.
#'
#' `part` is the subquestion code, one of the literals `"other"`,
#' `"comment"`, `"otherchecked"` and `"filecount"`, the part of a comment
#' variable (`lss_comment_variable()`), the rank of a ranking column, or
#' `"*"` for the family placeholder shown in a meta band. It is used as
#' given: a code made of digits keeps its leading zeros (`Q[001]`,
#' `Q_001`). `scale` is the scale id of a dual scale as the survey stores
#' it, 0 or 1.
#'
#' @keywords internal
#' @noRd
lss_variable_name <- function(parent, part = NULL, scale = NULL,
                              style = "brackets") {
  brackets <- !isTRUE(style %in% c("underscore", "expression"))
  wrap <- function(x) if (brackets) paste0("[", x, "]") else paste0("_", x)
  out <- parent
  if (!is.null(part)) out <- paste0(out, wrap(part))
  if (!is.null(scale)) {
    scale <- as.integer(scale)
    if (!identical(style, "expression")) scale <- scale + 1L
    out <- paste0(out, wrap(scale))
  }
  out
}

#' Data-column name of a question's free-text "Other" response
#'
#' `code[other]` in the brackets style and `code_other` in the underscore
#' style, for every type that has an "Other" field: list, dropdown list,
#' multiple choice and multiple choice with comments.
#'
#' @keywords internal
#' @noRd
lss_other_variable <- function(q, style = "brackets") {
  lss_variable_name(q$code, "other", style = style)
}

#' Data-column name of the box of "Other" of a multiple choice
#'
#' A multiple choice (type M) with "Other" has a column that records the
#' box of "Other": `Y` when it is ticked, empty otherwise. It is
#' `code[otherchecked]` in the brackets style and `code_otherchecked` in
#' the underscore style. The second is the name of the SPSS export: the
#' Expression Manager has no variable for this column. `NULL` for any
#' other question, a multiple choice with comments (type P) included: it
#' has no such column.
#'
#' @keywords internal
#' @noRd
lss_other_checked_variable <- function(q, style = "brackets") {
  if (!identical(q$type, "M") || !identical(q$other, "Y")) return(NULL)
  lss_variable_name(q$code, "otherchecked", style = style)
}

#' Data-column name of the number of files of a file upload question
#'
#' A file upload question (type `|`) has a column for the number of files
#' the respondent uploaded: `code[filecount]` in the brackets style,
#' `code_filecount` in the underscore style. `NULL` for any other question.
#'
#' @keywords internal
#' @noRd
lss_file_count_variable <- function(q, style = "brackets") {
  if (!identical(q$type, "|")) return(NULL)
  lss_variable_name(q$code, "filecount", style = style)
}

#' Data-column name of a comment variable
#'
#' The names LimeSurvey's field map gives the free-text comments:
#' * multiple choice with comments (type P), the comment of option `part`:
#'   the subquestion code followed by `comment`, `code[SQcomment]` or
#'   `code_SQcomment`; `part = "other"` gives the comment of "Other",
#'   `code[othercomment]`, and `part = "*"` the pattern of the names that
#'   the card prints, `code[*comment]`;
#' * list with comment (type O), `part = NULL`: `code[comment]` in the
#'   brackets style, `code_comment` in the underscore style.
#'
#' A code made of digits keeps its leading zeros (`Q[001comment]`), as in
#' the name of the option itself (`Q[001]`).
#'
#' @keywords internal
#' @noRd
lss_comment_variable <- function(q, part = NULL, style = "brackets") {
  part <- if (is.null(part)) "comment" else paste0(part, "comment")
  lss_variable_name(q$code, part, style = style)
}

#' Bookmark name for a group, used to wire TOC entries to group headings
#' @keywords internal
#' @noRd
lss_group_bookmark <- function(index) {
  sprintf("lssdoc_group_%d", as.integer(index))
}

#' Bookmark name for a top-level section (audit, consent, questionnaire,
#' quotas, index), used to wire the static TOC entries to the headings.
#' @keywords internal
#' @noRd
lss_section_bookmark <- function(name) {
  paste0("lssdoc_section_", name)
}

lss_language_label <- function(code) {
  map <- c(
    fr = "Fran\u00e7ais",
    de = "Deutsch",
    en = "English",
    it = "Italiano",
    es = "Espa\u00f1ol",
    pt = "Portugu\u00eas",
    nl = "Nederlands",
    pl = "Polski",
    ru = "\u0420\u0443\u0441\u0441\u043a\u0438\u0439"
  )
  out <- unname(map[code])
  out[is.na(out)] <- code[is.na(out)]
  out
}

#' The quotation marks of a language, opening and closing
#'
#' Read from the primary subtag of a LimeSurvey language code or of a
#' language tag, whatever its case: `fr-CA` quotes as `fr`, `de-informal` as
#' `de`. French takes guillemets with a no-break space inside, German the
#' low-high marks, Spanish and Italian bare guillemets; any other language,
#' and a missing code, the English curly double quotes. Swiss German
#' (`lss_swiss_german()`: `de-CH`, `de-LI`) takes bare guillemets, as
#' Spanish and Italian do.
#'
#' @param lang A language code or tag (`NA`, `""` and `NULL` accepted).
#' @return A character vector of two: the opening and the closing string.
#' @keywords internal
#' @noRd
lss_quote_marks <- function(lang) {
  primary <- if (length(lang) && !is.na(lang[1])) {
    tolower(sub("[-_].*$", "", as.character(lang[1])))
  } else {
    ""
  }
  switch(primary,
    fr = c("\u00AB\u00A0", "\u00A0\u00BB"),
    de = if (lss_swiss_german(lang)) {
      c("\u00AB", "\u00BB")
    } else {
      c("\u201E", "\u201C")
    },
    es = ,
    it = c("\u00AB", "\u00BB"),
    c("\u201C", "\u201D")
  )
}




#' Truncate a title with an ASCII ellipsis if it exceeds the budget
#' @keywords internal
#' @noRd
lss_truncate_title <- function(text, max_chars = 80L) {
  if (is.null(text) || is.na(text) || !nzchar(text)) return("")
  text <- lss_trim(text)
  if (nchar(text) <= max_chars) return(text)
  paste0(substr(text, 1L, max_chars - 3L), "...")
}

#' Helper: TRUE if at least one element of a named list of strings is
#' non-empty after trimming.
#' @keywords internal
#' @noRd
lss_any_present <- function(values) {
  any(vapply(
    values,
    function(v) !is.null(v) && !is.na(v) && nzchar(lss_trim(as.character(v))),
    logical(1)
  ))
}

#' Translate a LimeSurvey Y/N/blank value into a display label
#'
#' When `theme` is supplied, the localized strings from
#' `theme$chrome$mandatory_yes` / `mandatory_no` / `mandatory_soft` are
#' used so the Mandatory cell reads in the chrome language. Without
#' `theme`, returns English (the legacy default used by audit-text
#' generation where the chrome is not threaded through).
#'
#' `soft = TRUE` is for the Mandatory cell of a question: `S`, soft
#' mandatory, gives `mandatory_soft` (LimeSurvey asks once for an answer and
#' lets the respondent go on, so the answer can be missing in the data;
#' `mandSoft` in `application/helpers/expressions/em_manager_helper.php`).
#' Without it, `S` gives `mandatory_no`, as the cover reads its Y/N fields
#' of the survey, which never hold `S`.
#' @keywords internal
#' @noRd
lss_yes_no <- function(x, theme = NULL, soft = FALSE) {
  if (is.null(x) || is.na(x) || !nzchar(x)) return("\u2014")
  yes <- if (!is.null(theme)) theme$chrome$mandatory_yes else "Yes"
  no  <- if (!is.null(theme)) theme$chrome$mandatory_no  else "No"
  s <- no
  if (isTRUE(soft)) {
    s <- if (!is.null(theme)) theme$chrome$mandatory_soft else "Soft"
  }
  switch(toupper(x), Y = yes, N = no, S = s, x)
}

#' The title of a group in a document
#'
#' The first non-empty name of the group among `langs`, the languages of
#' the document, in their order, as the author wrote it; "Group <gid>"
#' when none of them has a name. The heading of the group in the cards
#' and its entry in the table of contents both read it, so that the entry
#' reads like the heading it points to.
#'
#' @keywords internal
#' @noRd
lss_group_title <- function(group, langs) {
  name <- lss_first_label(group$names, langs)
  if (is.na(name)) paste0("Group ", group$gid) else name
}

#' The formula of a computed question, as plain text
#'
#' The question attribute `equation` when it is not empty, else the
#' question text in `language` (HTML stripped as the questionnaire does),
#' trimmed. When the whole string is one `{...}` expression its outer
#' braces are removed; nothing else is rewritten. Shared by
#' render_questionnaire() and render_documentation().
#'
#' @param q A model question.
#' @param language The language of the text to fall back on; `NULL` reads
#'   the attribute only.
#' @return A string, `""` when there is no formula.
#' @keywords internal
#' @noRd
lss_equation_formula <- function(q, language = NULL) {
  attrs <- q$attributes
  s <- ""
  if (is.data.frame(attrs) && all(c("attribute", "value") %in% names(attrs))) {
    v <- attrs$value[attrs$attribute %in% "equation"]
    v <- v[!is.na(v) & nzchar(lss_trim(v))]
    if (length(v)) s <- lss_trim(v[1])
  }
  if (!nzchar(s) && !is.null(language)) {
    s <- lss_q_clean(q$texts[[language]]$question)
  }
  lss_strip_outer_braces(s)
}

#' Remove the braces around a string that is one `{...}` expression
#'
#' `"{a + b}"` gives `"a + b"`; `"{a} + {b}"` and `"Total: {a} points"`
#' are returned as they are.
#'
#' @keywords internal
#' @noRd
lss_strip_outer_braces <- function(s) {
  n <- nchar(s)
  if (n < 2L || !startsWith(s, "{") || !endsWith(s, "}")) {
    return(s)
  }
  ch <- strsplit(s, "", fixed = TRUE)[[1]]
  depth <- cumsum((ch == "{") - (ch == "}"))
  if (any(depth[-n] <= 0L) || depth[n] != 0L) {
    return(s)
  }
  lss_trim(substr(s, 2L, n - 1L))
}
