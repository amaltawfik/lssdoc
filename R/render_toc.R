# What the sections of the documentation (R/sections_build.R) and the
# readable questionnaire read from the survey: the membership condition of a
# quota, the consent settings and the notes under the heading of the
# questionnaire.

#' The membership condition of a quota, as plain text
#'
#' The members are grouped by question, in the order of their first
#' member, each question named by its code. One answer reads `Q = a`;
#' several answers of the same question are alternatives and read as a
#' set, `Q \u2208 {a, b}`, as lss_humanize_relevance() writes one. With
#' `label_lang`, each code is followed by its answer label in that
#' language, as plain text, in parentheses. The questions are joined by
#' the localized AND. A question that is not in the survey is named by its
#' id. An answer without a label, or whose label is its own code (`2` on a
#' scale whose ends alone are named), shows its code alone.
#'
#' @param lss An `lss` object.
#' @param quota_id The `id` of the quota.
#' @param theme Optional theme, for the localized AND.
#' @param label_lang `NULL`, or the language of the answer labels.
#' @return A string, `""` for a quota without member.
#' @keywords internal
#' @noRd
lss_quota_condition <- function(lss, quota_id, theme = NULL,
                                label_lang = NULL) {
  members <- lss$quota_members
  if (is.null(members) || nrow(members) == 0L) return("")
  mem <- members[members$quota_id == quota_id, , drop = FALSE]
  if (nrow(mem) == 0L) return("")
  chrome <- lss_filter_chrome(theme)
  q_title <- function(qid) {
    i <- which(lss$questions$qid == qid)
    if (length(i)) lss$questions$title[i[1]] else qid
  }
  ans_label <- function(qid, code) {
    if (is.null(label_lang) || is.null(lss$answers) ||
        is.null(lss$answer_l10ns)) {
      return(NA_character_)
    }
    ai <- which(lss$answers$qid == qid & lss$answers$code == code)
    if (!length(ai)) return(NA_character_)
    aid <- lss$answers$aid[ai[1]]
    li <- which(lss$answer_l10ns$aid == aid &
                  lss$answer_l10ns$language == label_lang)
    if (!length(li)) return(NA_character_)
    lss_q_clean(lss$answer_l10ns$answer[li[1]])
  }
  parts <- vapply(unique(mem$qid), function(qid) {
    codes <- unique(mem$code[mem$qid == qid])
    vals <- vapply(codes, function(code) {
      lbl <- ans_label(qid, code)
      if (!is.na(lbl) && nzchar(lbl) && !identical(lbl, as.character(code))) {
        sprintf("%s (%s)", code, lbl)
      } else {
        code
      }
    }, character(1), USE.NAMES = FALSE)
    if (length(vals) == 1L) {
      sprintf("%s = %s", q_title(qid), vals)
    } else {
      sprintf("%s %s {%s}", q_title(qid), chrome$inset,
              paste(vals, collapse = ", "))
    }
  }, character(1), USE.NAMES = FALSE)
  paste(parts, collapse = sprintf(" %s ", chrome$and))
}

#' The setting `showsurveypolicynotice` of the survey, as a string
#' (`NA` when the file has no such column).
#' @keywords internal
#' @noRd
lss_policy_notice_setting <- function(lss) {
  if (is.null(lss$surveys) ||
      !("showsurveypolicynotice" %in% names(lss$surveys))) {
    return(NA_character_)
  }
  as.character(lss$surveys$showsurveypolicynotice[1])
}

#' TRUE when the document shows the data-protection / consent block.
#' With `showsurveypolicynotice` at 1 or 2 LimeSurvey draws a box the
#' respondent must tick, whatever the texts of the survey; at 0 it draws
#' nothing. Without the column, TRUE when a notice or a label is present in
#' at least one displayed language. Shared by the consent renderer and the
#' table of contents so both agree on whether the section shows.
#' @keywords internal
#' @noRd
lss_consent_present <- function(lss, langs) {
  ls <- lss$survey_language_settings
  if (is.null(ls) || !("surveyls_language" %in% names(ls))) return(FALSE)
  show <- lss_policy_notice_setting(lss)
  if (!is.na(show) && show %in% c("1", "2")) return(TRUE)
  if (!is.na(show) && identical(show, "0")) return(FALSE)
  getf <- function(field, lang) {
    if (!(field %in% names(ls))) return(NA_character_)
    i <- which(ls$surveyls_language == lang)
    if (length(i)) ls[[field]][i[1]] else NA_character_
  }
  has <- function(field) any(vapply(langs, function(lg) {
    v <- getf(field, lg); !is.na(v) && nzchar(lss_trim(v))
  }, logical(1)))
  has("surveyls_policy_notice") || has("surveyls_policy_notice_label")
}

#' TRUE when LimeSurvey shows a sentence of its own for a text of the box
#'
#' With `showsurveypolicynotice` at 1 or 2 LimeSurvey draws the consent box
#' in every language. Where the stored text of `field` in `lang` (the label
#' of the box, or the message shown when it is left unticked) is empty for
#' PHP's `empty()` (missing, `""` or `"0"`), it shows a sentence of its
#' translation files instead (`setDefaultPrivacyText()`,
#' `application/core/LSETwigViewRenderer.php`). A text without a visible
#' character is not empty for PHP. Shared by the full documentation and the
#' readable questionnaire, so that both name that sentence in the same
#' places.
#'
#' @param lss An `lss` object.
#' @param field A column of `survey_language_settings`.
#' @param lang A language code.
#' @keywords internal
#' @noRd
lss_consent_replaced <- function(lss, field, lang) {
  if (!lss_policy_notice_setting(lss) %in% c("1", "2")) return(FALSE)
  ls <- lss$survey_language_settings
  v <- if (field %in% names(ls)) ls[[field]][ls$surveyls_language %in% lang]
  length(v) == 0L || is.na(v[1]) || v[1] %in% c("", "0")
}

#' The notes printed under the heading of the questionnaire
#'
#' One sentence for each setting of the survey that changes what the
#' respondent meets and that no row of the document shows, in this order:
#' `note_no_answer` when `shownoanswer` is `Y` (single-choice questions that
#' are not mandatory then offer a "No answer" option:
#' `setNoAnswerMode()`, `application/helpers/qanda_helper.php`; `N` hides
#' it, `I` inherits a setting the file does not hold), and the meaning of
#' the word `mandatory_soft` when one question or more is soft mandatory
#' (`mandatory = S`), filled with the full label of the Mandatory column.
#' `character(0)` when none applies.
#'
#' @param lss The `lss` object (its `surveys` row).
#' @param model The model of the document (`lss_model()`).
#' @param theme The theme (its `chrome`).
#' @keywords internal
#' @noRd
lss_survey_notes <- function(lss, model, theme) {
  chrome <- theme$chrome
  notes <- character(0)
  show <- toupper(lss_trim(as.character(lss$surveys$shownoanswer[1])))
  if (identical(show, "Y")) {
    notes <- c(notes, chrome$note_no_answer)
  }
  soft <- vapply(model$groups, function(g) {
    any(vapply(g$questions, function(q) {
      identical(toupper(as.character(q$mandatory)), "S")
    }, logical(1)))
  }, logical(1))
  if (any(soft)) {
    notes <- c(notes, sprintf(chrome$note_mandatory_soft_fmt,
                              chrome$meta_mandatory, chrome$mandatory_soft))
  }
  notes
}
