# The sections of the full documentation (render_documentation()) around
# the questionnaire, built in the model (R/doc_model.R): the table of
# contents, the audit findings, the consent block, the notes under the
# heading of the questionnaire, the description, welcome and end texts of
# the cards, the quotas, the assessments and the variable index. Each
# function returns the blocks the old officer function added, in the same
# order; the old functions stay in R/render_toc.R, R/render_assessments.R
# and R/render_audit_section.R until the switch.
#
# Where the old tables left the color of a plain cell to flextable (black),
# the runs here state none and take the color of the text of the document.

#' A table of a section: a row of headers on the band, then the body
#'
#' The look the old tables of the back matter had: a thin line in the color
#' of the grid on every edge but the top of the row of headers, the headers
#' in bold and in the primary color on the band, centered vertically and
#' repeated on each page, the body aligned at the top.
#'
#' @param widths The widths of the columns, in inches.
#' @param head The labels of the headers, in the chrome language.
#' @param body The rows of the body: lists of `doc_cell()`.
#' @param size The size of the headers.
#' @param align The alignment of each header, `NULL` for the left.
#' @param padding The padding of every cell, in points.
#' @param vlines `FALSE` draws the horizontal lines only.
#' @return A `doc_table()`.
#' @keywords internal
#' @noRd
lss_section_table <- function(
  widths,
  head,
  body,
  theme,
  size,
  align = NULL,
  padding = 3,
  vlines = NULL
) {
  head_row <- doc_row(
    lapply(seq_along(head), function(j) {
      doc_cell(
        doc_par(
          lss_run(
            head[[j]],
            theme,
            "chrome",
            bold = TRUE,
            color = theme$color_primary,
            size = size
          ),
          align = align[[j]]
        ),
        fill = theme$color_band,
        valign = "center"
      )
    })
  )
  # An empty cell keeps the line of the body size, as the old mark did.
  body <- lapply(body, function(cells) {
    lapply(cells, function(cell) {
      cell[["blocks"]] <- lapply(cell[["blocks"]], function(p) {
        p[["size"]] <- p[["size"]] %||% size
        p
      })
      cell
    })
  })
  lss_grid_table(
    doc_in(widths),
    c(list(head_row), lapply(body, doc_row)),
    theme,
    header_rows = 1L,
    padding = rep(padding, 4L),
    vlines = vlines
  )
}

#' A cell of the body of a section table, aligned at the top
#' @param runs The runs of its paragraph.
#' @keywords internal
#' @noRd
lss_section_cell <- function(runs, align = NULL) {
  doc_cell(doc_par(runs, align = align), valign = "top")
}

#' The runs of a cell that holds one message per language
#'
#' One line for each language that has a message, opened by the name of the
#' language in bold and muted when the document has several, the line in
#' its language. The empty marker, in the color of the text, when no
#' language has one.
#'
#' @param messages A character vector of plain texts named by language, in
#'   the order of the document.
#' @param n_langs The number of languages of the document.
#' @return A list of run nodes.
#' @keywords internal
#' @noRd
lss_message_runs <- function(messages, n_langs, theme) {
  size <- theme$size_question
  if (length(messages) == 0L) {
    return(list(lss_run(
      theme$empty_marker,
      theme,
      NULL,
      color = theme$color_text,
      size = size
    )))
  }
  runs <- list()
  for (k in seq_along(messages)) {
    lg <- names(messages)[[k]]
    if (k > 1L) {
      runs[[length(runs) + 1L]] <- doc_break()
    }
    if (n_langs > 1L) {
      runs[[length(runs) + 1L]] <- lss_run(
        sprintf("%s  ", lss_language_label(lg)),
        theme,
        lg,
        bold = TRUE,
        color = theme$color_muted,
        size = size
      )
    }
    runs[[length(runs) + 1L]] <- lss_run(
      messages[[k]],
      theme,
      lg,
      color = theme$color_text,
      size = size
    )
  }
  runs
}

#' The table of contents of the documentation
#'
#' A static list of links, as `lss_render_toc()` wrote it: the heading, then
#' one entry per section and, under the questionnaire, one indented entry
#' per group with the range of its question numbers after a left tab stop.
#' With `page_numbers`, each entry ends with the page of its target after a
#' dot leader at the right edge of the text. The targets are the bookmarks
#' of the section headings and of the groups (`lss_group_bookmark()`).
#'
#' @param sections Which sections are listed: `audit`, `consent`,
#'   `quotas`, `assessments`, `index`, each `TRUE` or `FALSE`.
#' @param numbers The question numbers (`lss_item_numbers()`), computed
#'   when `NULL`.
#' @param show_groups Whether the groups are listed.
#' @param page_numbers Whether the entries end with their page.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_toc_blocks <- function(
  model,
  theme,
  sections = list(),
  numbers = NULL,
  show_groups = TRUE,
  page_numbers = FALSE
) {
  chrome <- theme$chrome
  size <- theme$size_question + 1L
  out <- list(lss_section_heading(
    theme,
    chrome$toc_title,
    lss_section_bookmark("toc")
  ))
  entry <- function(
    label,
    target,
    bold = FALSE,
    indent = NULL,
    range = "",
    tab = NULL,
    role = "chrome"
  ) {
    ranged <- nzchar(range)
    runs <- c(
      list(doc_ref(
        target,
        lss_run(
          label,
          theme,
          role,
          bold = if (bold) TRUE,
          color = theme$color_accent,
          size = size
        )
      )),
      if (ranged) {
        list(
          doc_tab(),
          lss_run(
            range,
            theme,
            "chrome",
            color = theme$color_muted,
            size = size
          )
        )
      },
      if (isTRUE(page_numbers)) {
        list(
          doc_tab(),
          doc_field(
            "pageref",
            target = target,
            color = theme$color_muted,
            size = size,
            noproof = TRUE
          )
        )
      }
    )
    doc_par(
      runs,
      space_before = 2,
      space_after = 2,
      indent = indent,
      tabs = c(
        if (ranged) list(doc_tabstop(tab)),
        if (isTRUE(page_numbers)) list(doc_tabstop("end", "right", "dot"))
      )
    )
  }
  section <- function(name, label) {
    entry(label, lss_section_bookmark(name), bold = TRUE)
  }

  if (isTRUE(sections$audit)) {
    out[[length(out) + 1L]] <- section("audit", chrome$audit_findings_title)
  }
  if (isTRUE(sections$consent)) {
    out[[length(out) + 1L]] <- section("consent", chrome$consent_title)
  }
  out[[length(out) + 1L]] <- section(
    "questionnaire",
    chrome$questionnaire_title
  )
  if (isTRUE(show_groups) && length(model$groups)) {
    if (is.null(numbers)) {
      numbers <- lss_item_numbers(model)
    }
    names <- vapply(
      model$groups,
      lss_group_title,
      character(1),
      langs = model$languages
    )
    ranges <- vapply(
      model$groups,
      function(group) {
        qids <- vapply(
          group$questions,
          function(q) as.character(q$qid),
          character(1)
        )
        nums <- numbers$no[numbers$qid %in% qids & !is.na(numbers$no)]
        if (length(nums) == 0L) {
          ""
        } else if (length(nums) == 1L) {
          sprintf(chrome$q_toc_question_fmt, nums[1])
        } else {
          sprintf(chrome$q_toc_questions_fmt, min(nums), max(nums))
        }
      },
      character(1)
    )
    # The ranges start past the longest name, from the margin as Word
    # counts tab stops, and far enough from the right edge for a range.
    tab <- 18 + lss_q_text_width(names, theme$font_body, size) + 14
    tab <- min(tab, doc_in(theme$content_width_in - 1.25))
    for (i in seq_along(model$groups)) {
      # A group is named in the first language that has a name: no
      # language is declared for it.
      out[[length(out) + 1L]] <- entry(
        names[[i]],
        lss_group_bookmark(i),
        indent = 18,
        range = ranges[[i]],
        tab = tab,
        role = NULL
      )
    }
  }
  if (isTRUE(sections$quotas)) {
    out[[length(out) + 1L]] <- section("quotas", chrome$quotas_title)
  }
  if (isTRUE(sections$assessments)) {
    out[[length(out) + 1L]] <- section("assessments", chrome$assess_title)
  }
  if (isTRUE(sections$index)) {
    out[[length(out) + 1L]] <- section("index", chrome$variable_index_title)
  }
  out
}

#' The audit section of the documentation
#'
#' The heading, the line of the counts of `audit_lss()` and one row per
#' finding: its severity as stored, in bold and in its color, its place,
#' its language (a code, centered) and its message. `audit_lss()` writes in
#' English; the language column holds codes. Nothing when the audit has
#' no finding.
#'
#' @param audit The result of `audit_lss()`.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_audit_section_blocks <- function(audit, theme) {
  if (is.null(audit) || nrow(audit$findings) == 0L) {
    return(list())
  }
  chrome <- theme$chrome
  size <- theme$size_answer
  summary <- doc_par(lss_run(
    sprintf(
      chrome$audit_summary_fmt,
      audit$n_findings,
      audit$n_errors,
      audit$n_warnings,
      audit$n_notes
    ),
    theme,
    "chrome",
    color = theme$color_text,
    size = theme$size_question
  ))
  colors <- c(
    error = theme$color_error,
    warning = theme$color_warning,
    note = theme$color_note
  )
  found <- audit$findings
  text <- function(x) if (is.na(x)) "" else x
  body <- lapply(seq_len(nrow(found)), function(i) {
    sev <- found$severity[[i]]
    list(
      lss_section_cell(lss_run(
        text(sev),
        theme,
        "en",
        bold = TRUE,
        color = colors[[sev]],
        size = size
      )),
      lss_section_cell(lss_run(
        text(found$location[[i]]),
        theme,
        "en",
        size = size
      )),
      lss_section_cell(
        lss_run(text(found$language[[i]]), theme, "code", size = size),
        align = "center"
      ),
      lss_section_cell(lss_run(
        text(found$message[[i]]),
        theme,
        "en",
        size = size
      ))
    )
  })
  list(
    lss_section_heading(
      theme,
      chrome$audit_findings_title,
      lss_section_bookmark("audit")
    ),
    summary,
    lss_section_table(
      c(0.70, 1.85, 0.70, theme$content_width_in - 3.25),
      c(
        chrome$audit_col_severity,
        chrome$audit_col_location,
        chrome$audit_col_language,
        chrome$audit_col_message
      ),
      body,
      theme,
      size = size,
      padding = 2
    )
  )
}

#' The data-protection and consent block, before the questionnaire
#'
#' A gap, the heading, then side by side across the languages: one table
#' whose rows are the box the respondent ticks, with its label, and the
#' notice; then, under its label, the message shown when the box is left
#' unticked. The old document set the box and the notice in two tables
#' that touched, each under its row of language names. The rules of
#' `lss_render_consent()`: with `showsurveypolicynotice` at 1 or 2 the box
#' is always drawn, and a language whose text LimeSurvey replaces by a
#' sentence of its own (`lss_consent_replaced()`) names that sentence in
#' the muted italic of a note. Each column is in its language. Nothing when
#' `lss_consent_present()` is `FALSE`.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_consent_blocks <- function(lss, langs, theme) {
  if (!lss_consent_present(lss, langs)) {
    return(list())
  }
  ls <- lss$survey_language_settings
  getf <- function(field, lang) {
    if (!(field %in% names(ls))) {
      return(NA_character_)
    }
    i <- which(ls$surveyls_language == lang)
    if (length(i)) ls[[field]][i[1]] else NA_character_
  }
  has <- function(field) {
    any(vapply(
      langs,
      function(lg) {
        v <- getf(field, lg)
        !is.na(v) && nzchar(lss_trim(v))
      },
      logical(1)
    ))
  }
  header <- lss_show_language_header(theme, langs)
  # One row for each function: the cell of a language.
  table <- function(...) {
    rows <- lapply(list(...), \(cell) lapply(langs, cell))
    lss_lang_table(rows, langs, theme, header = header)
  }
  drawn <- lss_policy_notice_setting(lss) %in% c("1", "2")
  replaced <- function(field, lg) lss_consent_replaced(lss, field, lg)
  default_run <- function(lg) {
    lss_run(
      theme$chrome$consent_default_label,
      theme,
      lg,
      italic = TRUE,
      color = theme$color_muted,
      size = theme$size_help
    )
  }

  out <- list(
    doc_space(14.1),
    lss_section_heading(
      theme,
      theme$chrome$consent_title,
      lss_section_bookmark("consent")
    )
  )
  box <- function(lg) {
    # An empty square a few points larger than the label, so that it
    # reads as a box to tick.
    square <- lss_run(
      "\u25a1  ",
      theme,
      lg,
      color = theme$color_text,
      size = theme$size_heading1 + 2L
    )
    if (replaced("surveyls_policy_notice_label", lg)) {
      return(list(square, default_run(lg)))
    }
    lab <- getf("surveyls_policy_notice_label", lg)
    lab <- if (is.na(lab)) "" else lss_trim(gsub("<[^>]+>", " ", lab))
    # Without the setting, a language without a label has no box.
    if (!nzchar(lab) && !drawn) {
      return(doc_par(list(), size = theme$size_answer))
    }
    list(
      square,
      lss_run(
        lab,
        theme,
        lg,
        bold = TRUE,
        color = theme$color_text,
        size = theme$size_question
      )
    )
  }
  notice <- function(lg) {
    lss_rich_runs(
      getf("surveyls_policy_notice", lg),
      theme,
      size = theme$size_subq,
      role = lg
    )
  }
  gate <- c(
    if (drawn || has("surveyls_policy_notice_label")) list(box),
    if (has("surveyls_policy_notice")) list(notice)
  )
  if (length(gate) > 0L) {
    out[[length(out) + 1L]] <- do.call(table, gate)
  }
  if (has("surveyls_policy_error")) {
    out[[length(out) + 1L]] <- doc_par(
      lss_run(
        theme$chrome$consent_error,
        theme,
        "chrome",
        italic = TRUE,
        color = theme$color_muted,
        size = theme$size_subq
      ),
      space_before = 6,
      space_after = 2,
      keep_next = TRUE
    )
    out[[length(out) + 1L]] <- table(function(lg) {
      if (replaced("surveyls_policy_error", lg)) {
        return(list(default_run(lg)))
      }
      lss_rich_runs(
        getf("surveyls_policy_error", lg),
        theme,
        size = theme$size_subq,
        role = lg
      )
    })
  }
  out
}

#' The notes under the heading of the questionnaire
#'
#' One paragraph per note (`lss_survey_notes()`, or the note of the
#' assessments), in the muted italic of a note at the size of a help, kept
#' with what follows.
#'
#' @param notes A character vector.
#' @return A list of `doc_par()`.
#' @keywords internal
#' @noRd
lss_survey_notes_blocks <- function(notes, theme) {
  lapply(notes, function(note) {
    doc_par(
      lss_run(
        note,
        theme,
        "chrome",
        italic = TRUE,
        color = theme$color_muted,
        size = theme$size_help
      ),
      space_after = 4,
      keep_next = TRUE
    )
  })
}

#' A text of the survey side by side across the languages (cards layout)
#'
#' A gap, the title in the style of a heading but plain (no spacing, no
#' rule), kept with its table, and a table with one column per language
#' holding the HTML of `field` in each language. Nothing when no language
#' has the text.
#'
#' @param field A column of `survey_language_settings`.
#' @param title The title, in the chrome language.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_localized_blocks <- function(lss, langs, theme, field, title) {
  ls <- lss$survey_language_settings
  if (is.null(ls) || nrow(ls) == 0L) {
    return(list())
  }
  vals <- vapply(
    langs,
    function(lg) {
      v <- ls[[field]][ls$surveyls_language == lg]
      if (length(v) == 0L) NA_character_ else v[1]
    },
    character(1)
  )
  if (!any(!is.na(vals) & nzchar(lss_trim(vals)))) {
    return(list())
  }
  list(
    doc_space(14.1),
    doc_par(
      lss_run(
        title,
        theme,
        "chrome",
        bold = TRUE,
        color = theme$color_primary,
        size = theme$size_heading1
      ),
      keep_next = TRUE
    ),
    lss_lang_table(
      list(lapply(langs, function(lg) {
        lss_rich_runs(vals[[lg]], theme, size = theme$size_question, role = lg)
      })),
      langs,
      theme,
      header = lss_show_language_header(theme, langs)
    )
  )
}

#' The description of the survey, side by side (cards layout)
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_description_blocks <- function(lss, langs, theme) {
  lss_localized_blocks(
    lss,
    langs,
    theme,
    field = "surveyls_description",
    title = theme$chrome$description_title
  )
}

#' The welcome text of the survey, side by side (cards layout)
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_welcome_blocks <- function(lss, langs, theme) {
  lss_localized_blocks(
    lss,
    langs,
    theme,
    field = "surveyls_welcometext",
    title = theme$chrome$welcome_text_title
  )
}

#' The end text of the survey, side by side (cards layout)
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_endtext_blocks <- function(lss, langs, theme) {
  lss_localized_blocks(
    lss,
    langs,
    theme,
    field = "surveyls_endtext",
    title = theme$chrome$end_text_title
  )
}

#' The quotas of the survey, on a page of their own
#'
#' One row per quota: its name in the first language that has one, with
#' its state; its limit; what happens when it is full; its condition
#' (`lss_quota_condition()`, with the answer labels of the first language);
#' and its message in every language (`lss_message_runs()`). Nothing when
#' the survey has no quota.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_quotas_blocks <- function(lss, langs, theme) {
  quotas <- lss$quotas
  if (is.null(quotas) || nrow(quotas) == 0L) {
    return(list())
  }
  chrome <- theme$chrome
  qls <- lss$quota_languagesettings
  qls_field <- function(quota_id, lang, field) {
    if (is.null(qls)) {
      return(NA_character_)
    }
    li <- which(qls$quotals_quota_id == quota_id & qls$quotals_language == lang)
    if (length(li) && field %in% names(qls)) {
      qls[[field]][li[1]]
    } else {
      NA_character_
    }
  }
  size <- theme$size_question
  plain <- function(text, role = NULL, align = NULL) {
    lss_section_cell(lss_run(text, theme, role, size = size), align = align)
  }
  body <- lapply(seq_len(nrow(quotas)), function(qi) {
    qrow <- quotas[qi, , drop = FALSE]
    id <- qrow$id
    name <- NA_character_
    for (lg in langs) {
      v <- qls_field(id, lg, "quotals_name")
      if (!is.na(v) && nzchar(lss_trim(v))) {
        name <- v
        break
      }
    }
    if (is.na(name) || !nzchar(lss_trim(name))) {
      name <- qrow$name
    }
    state <- if (identical(qrow$active, "1")) {
      chrome$quota_active
    } else {
      chrome$quota_inactive
    }
    action <- switch(
      as.character(qrow$action),
      "1" = chrome$quota_action_terminate,
      "2" = chrome$quota_action_confirm,
      as.character(qrow$action)
    )
    cond <- lss_quota_condition(lss, id, theme, label_lang = langs[1])
    messages <- character(0)
    for (lg in langs) {
      m <- qls_field(id, lg, "quotals_message")
      if (is.na(m) || !nzchar(lss_trim(m))) {
        next
      }
      messages[[lg]] <- gsub(
        "[ \t\r\n]+",
        " ",
        lss_trim(gsub("<[^>]+>", " ", m))
      )
    }
    list(
      lss_section_cell(lss_run(
        sprintf("%s (%s)", name, state),
        theme,
        NULL,
        bold = TRUE,
        color = theme$color_primary,
        size = size
      )),
      plain(as.character(qrow$qlimit), align = "center"),
      plain(action, "chrome"),
      plain(if (nzchar(cond)) cond else theme$empty_marker),
      lss_section_cell(lss_message_runs(messages, length(langs), theme))
    )
  })
  list(
    doc_page_break(),
    lss_section_heading(
      theme,
      chrome$quotas_title,
      lss_section_bookmark("quotas")
    ),
    lss_section_table(
      c(1.00, 0.55, 1.15, 1.70, theme$content_width_in - 4.40),
      c(
        chrome$quotas_title,
        chrome$quota_limit,
        chrome$quota_when_full,
        chrome$quota_condition,
        chrome$quota_message
      ),
      body,
      theme,
      size = size,
      align = list(NULL, "center", NULL, NULL, NULL)
    )
  )
}

#' The assessments of the survey, on a page of their own
#'
#' The heading, the note of `lss_assessment_note()`, the table of the rules
#' (`lss_assessment_rule_rows()`, the message of each rule in every
#' language) and, when a question has scores, a gap and the table of the
#' scores (`lss_assessment_score_rows()`, codes left out of proofing).
#' Nothing when the survey has no rule.
#'
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_assessments_blocks <- function(lss, model, langs, theme) {
  if (!lss_assessments_present(model)) {
    return(list())
  }
  chrome <- theme$chrome
  size <- theme$size_question
  plain <- function(text, role = NULL, font = NULL) {
    lss_section_cell(lss_run(text, theme, role, size = size, font = font))
  }
  rules <- lss_assessment_rule_rows(model, theme)
  body <- lapply(seq_len(nrow(rules)), function(i) {
    list(
      lss_section_cell(lss_run(
        rules$rule[[i]],
        theme,
        NULL,
        bold = TRUE,
        color = theme$color_primary,
        size = size
      )),
      plain(rules$scope[[i]]),
      plain(rules$total[[i]]),
      lss_section_cell(lss_message_runs(
        rules$messages[[i]],
        length(langs),
        theme
      ))
    )
  })
  out <- c(
    list(
      doc_page_break(),
      lss_section_heading(
        theme,
        chrome$assess_title,
        lss_section_bookmark("assessments")
      )
    ),
    lss_survey_notes_blocks(lss_assessment_note(lss, theme), theme),
    list(lss_section_table(
      c(1.50, 1.40, 0.90, theme$content_width_in - 3.80),
      c(
        chrome$assess_rule,
        chrome$assess_scope,
        chrome$assess_total,
        chrome$assess_message
      ),
      body,
      theme,
      size = size
    ))
  )
  scores <- lss_assessment_score_rows(model, theme)
  if (nrow(scores) > 0L) {
    out <- c(
      out,
      list(
        doc_space(14.1),
        lss_section_table(
          c(1.60, theme$content_width_in - 1.60),
          c(chrome$assess_question, chrome$assess_scores),
          lapply(seq_len(nrow(scores)), function(i) {
            list(
              plain(scores$question[[i]], "code", font = "code"),
              plain(scores$scores[[i]], "code")
            )
          }),
          theme,
          size = size
        )
      )
    )
  }
  out
}

#' The variable index, on a page of its own
#'
#' One row per variable, sorted without regard to case: its name in the
#' code font, left out of proofing, and the number the document printed
#' for it, at the right. Horizontal lines only; the table is narrower than
#' the text. Nothing without entries.
#'
#' @param entries The entries the renderer collected: `code` and `no`.
#' @return A list of blocks.
#' @keywords internal
#' @noRd
lss_index_blocks <- function(entries, theme) {
  if (length(entries) == 0L) {
    return(list())
  }
  codes <- vapply(entries, function(e) e$code, character(1))
  nos <- vapply(
    entries,
    function(e) {
      v <- e$no
      if (is.null(v) || length(v) == 0L || is.na(v[1])) {
        ""
      } else {
        as.character(v[1])
      }
    },
    character(1)
  )
  size <- theme$size_question
  body <- lapply(order(tolower(codes)), function(i) {
    list(
      lss_section_cell(lss_run(
        codes[[i]],
        theme,
        NULL,
        size = size,
        font = "code"
      )),
      lss_section_cell(
        lss_run(nos[[i]], theme, NULL, size = size),
        align = "right"
      )
    )
  })
  list(
    doc_page_break(),
    lss_section_heading(
      theme,
      theme$chrome$variable_index_title,
      lss_section_bookmark("index")
    ),
    lss_section_table(
      c(2.6, 0.6),
      c(theme$chrome$meta_variable, theme$chrome$meta_no),
      body,
      theme,
      size = size,
      align = list(NULL, "right"),
      padding = 2,
      vlines = FALSE
    )
  )
}
