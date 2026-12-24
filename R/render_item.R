# The rows of the items of the documentation, as records that the cards
# (R/cards_build.R) and the rows of the table (R/render_table_template.R)
# take: the headers of the scales, the value rows, the number cells, the
# order and randomization notes, the attribute rows, the exclusive options
# and the default values.

#' Per-language header text for one scale of a dual-scale array (type 1)
#'
#' Reads `dualscale_headerA` (scale 1) or `dualscale_headerB` (scale 2)
#' from the question attributes and returns a list named by language, or
#' `NULL` when the question defines no header for that scale.
#'
#' @keywords internal
#' @noRd
lss_dualscale_header <- function(q, scale_idx, langs) {
  if (is.null(q$attributes) || nrow(q$attributes) == 0L) return(NULL)
  attr_name <- if (scale_idx == 1L) "dualscale_headerA" else "dualscale_headerB"
  rows <- q$attributes[q$attributes$attribute == attr_name, , drop = FALSE]
  if (nrow(rows) == 0L) return(NULL)
  pick <- function(lg) {
    v <- rows$value[rows$language == lg]
    if (length(v) && !is.na(v[1]) && nzchar(lss_trim(v[1]))) return(v[1])
    ev <- rows$value[is.na(rows$language) | !nzchar(rows$language)]
    if (length(ev) && !is.na(ev[1]) && nzchar(lss_trim(ev[1]))) ev[1] else NA_character_
  }
  vals <- stats::setNames(lapply(langs, pick), langs)
  if (all(vapply(vals, function(v) is.na(v) || !nzchar(lss_trim(v)), logical(1)))) {
    return(NULL)
  }
  vals
}

#' Second-axis facet label for a subquestion block, in one language
#'
#' The facet appended in parentheses to the "Subquestion" line: for a
#' dual-scale array, the translated `dualscale_header` (e.g. "Trust"), or a
#' "Scale N" fallback when the author left it blank; for a 2-D array, the
#' column subquestion label (e.g. "Today"). Returns `NULL` when there is no
#' facet for this language, so the caller can omit the parentheses.
#'
#' @keywords internal
#' @noRd
lss_subq_facet <- function(scale, column, lg, theme) {
  if (!is.null(scale)) {
    h <- if (!is.null(scale$header)) scale$header[[lg]] else NULL
    if (!is.null(h) && !is.na(h) && nzchar(lss_trim(h))) return(h)
    return(sprintf("%s %d", theme$chrome$item_scale, scale$index))
  }
  if (!is.null(column)) {
    v <- column$texts[[lg]]$question
    if (!is.null(v) && !is.na(v) && nzchar(lss_trim(v))) return(v)
  }
  NULL
}

#' "Value" section header plus one row per answer for a plain answer list
#'
#' The single-scale core of `lss_answer_rows()`: a "Value" section header
#' followed by one row per code (code on the left, label per language on
#' the right). Used directly for one scale of a dual-scale array, where
#' each scale is rendered as its own single-choice block.
#'
#' @keywords internal
#' @noRd
lss_value_section_rows <- function(answers, langs, theme) {
  out <- list(list(
    label = theme$chrome$item_value,
    texts = stats::setNames(as.list(rep("", length(langs))), langs),
    size = theme$size_meta, section_header = TRUE
  ))
  for (a in answers) {
    out[[length(out) + 1L]] <- list(
      label = a$code,
      texts = stats::setNames(lapply(langs, function(lg) a$labels[[lg]]), langs),
      size = theme$size_answer, value_row = TRUE
    )
  }
  out
}

#' Build the rows that document the answer scale of a (sub)question
#'
#' Emits a "Value" section header followed by one row per answer option,
#' code on the left, label per language on the right. Returns an empty
#' list when the question carries no enumerated answers (e.g.
#' multiple-choice M, free numeric input K) -- in those cases the coding
#' row already documents the response value mapping. Dual-scale arrays
#' (type 1) no longer reach this helper: each scale is rendered as its
#' own single-choice block via `lss_value_section_rows()` upstream, so
#' the multi-scale branch here is retained only as a defensive fallback.
#'
#' @keywords internal
#' @noRd
lss_answer_rows <- function(q, langs, theme) {
  if (length(q$answers) == 0L) return(list())
  out <- list()
  multi_scale <- !is.null(q$scales) && length(q$scales) > 1L
  bundles <- if (multi_scale) q$scales else list(q$answers)
  for (si in seq_along(bundles)) {
    answers <- bundles[[si]]
    if (length(answers) == 0L) next
    if (multi_scale) {
      # Dual-scale array: label the scale and, when the question defines
      # them, show the per-scale header (dualscale_headerA / _headerB),
      # translated across the language columns.
      hdr <- lss_dualscale_header(q, si, langs)
      out[[length(out) + 1L]] <- if (!is.null(hdr)) {
        list(label = sprintf(theme$chrome$item_value_scale_fmt, si),
             texts = hdr, size = theme$size_meta,
             section_header = TRUE, section_with_text = TRUE)
      } else {
        list(label = sprintf(theme$chrome$item_value_scale_fmt, si),
             texts = stats::setNames(as.list(rep("", length(langs))), langs),
             size = theme$size_meta, section_header = TRUE)
      }
    } else {
      out[[length(out) + 1L]] <- list(
        label = theme$chrome$item_value,
        texts = stats::setNames(as.list(rep("", length(langs))), langs),
        size = theme$size_meta, section_header = TRUE
      )
    }
    for (a in answers) {
      out[[length(out) + 1L]] <- list(
        label = a$code,
        texts = stats::setNames(lapply(langs, function(lg) a$labels[[lg]]), langs),
        size = theme$size_answer,
        value_row = TRUE
      )
    }
  }
  out
}

#' Width of the Label column of the cards, in inches
#'
#' One width for every item table of a document, so that no word of the
#' column breaks inside the word: 1.0 in, or what the widest word needs,
#' up to the cap of `lss_grow_columns()` (15% of the room the language
#' columns have, the content width less 1.0 in). The words are those of:
#'
#' * the row labels of the chrome pack in use (the `item_*` strings but
#'   for those printed elsewhere, the label of the description of a group,
#'   the label of the formula, of the two families of rules and of the text
#'   attributes, the label of the filter of an option), and the headers of
#'   the sections that carry a count ("Options (12)"), in bold;
#' * the labels the attribute rows of this document print (the name as
#'   stored for an attribute without a label in the chrome), in bold;
#' * the codes the cards print in the column: the answer codes, the codes
#'   of the options of a multiple choice, `otherchecked`, the items and the
#'   positions of a ranking, and the codes of the predefined scales, in the
#'   regular weight.
#'
#' Each is measured at `theme$size_question` by `lss_filter_label_width()`
#' (4 pt of padding on each side of the cell, 1 pt, rounded up to 0.01 in).
#' The labels of the pack count whether or not the document prints them:
#' two documents in the same chrome language and theme share a width,
#' unless a name or a code of one of them needs more.
#'
#' @param model An `lss_model`.
#' @param show_attrs The names of `show_attrs`.
#' @param measure Passed to `lss_filter_label_width()`.
#' @keywords internal
#' @noRd
lss_cards_label_width <- function(model, theme, langs, show_attrs,
                                  measure = NULL) {
  chrome <- theme$chrome
  known <- lss_attr_known()
  text_attrs <- names(known)[vapply(known, function(k) {
    identical(k$kind, "text")
  }, logical(1L))]
  # The item_* strings are the row labels of the column, but for those the
  # documents print elsewhere: under the meta band, in a language cell, in
  # the Filter cell or in the table layout. item_group and
  # description_title label the table that opens a group.
  elsewhere <- c("item_hidden", "item_encrypted", "item_field",
                 "item_rank_fmt", "item_scale")
  keys <- c(setdiff(grep("^item_", names(chrome), value = TRUE), elsewhere),
            "description_title", "attr_equation", "attr_family_validation",
            "attr_family_time_limit", paste0("attr_", text_attrs),
            "meta_filter")
  labels <- unlist(chrome[intersect(keys, names(chrome))])
  codes <- character(0)
  qs <- unlist(lapply(model$groups, function(g) g$questions),
               recursive = FALSE)
  for (q in qs) {
    for (x in c(list(q), q$subquestions)) {
      labels <- c(labels, vapply(lss_attr_rows(x, langs, theme, show_attrs),
                                 function(r) as.character(r$label),
                                 character(1L)))
    }
    answers <- c(q$answers, unlist(q$scales, recursive = FALSE))
    codes <- c(codes, vapply(answers, function(a) as.character(a$code),
                             character(1L)))
    pre <- lss_predefined_value_rows(q, langs, theme)
    codes <- c(codes, vapply(pre, function(r) as.character(r$label),
                             character(1L)))
    if (q$type %in% c("M", "P")) {
      n <- length(q$subquestions)
      labels <- c(labels, sprintf("%s (%d)", chrome$item_options, n))
      codes <- c(codes, vapply(q$subquestions, function(s) {
        as.character(s$code)
      }, character(1L)))
      if (identical(q$type, "M") && identical(q$other, "Y")) {
        codes <- c(codes, "otherchecked")
      }
    }
    if (identical(q$type, "R")) {
      n <- lss_ranking_positions(q)
      labels <- c(labels, sprintf("%s (%d)", chrome$item_positions, n))
      codes <- c(codes, as.character(seq_len(n)),
                 vapply(lss_ranking_items(q, langs), function(a) {
                   as.character(a$code)
                 }, character(1L)))
    }
  }
  need <- max(
    lss_filter_label_width(labels, theme$font_body, theme$size_question, 8,
                           measure = measure, bold = TRUE),
    lss_filter_label_width(codes, theme$font_body, theme$size_question, 8,
                           measure = measure)
  )
  lss_grow_columns(1.0, need, theme$content_width_in - 1.0)
}

#' Whether a table opens with the row of language names
#'
#' The item tables of the `"cards"` template, the table that opens a group,
#' the text blocks and the consent block open with a row that names the
#' language of each column. `theme$show_language_header` holds the choice of
#' `render_documentation()`. `TRUE` or `FALSE` forces the row. Without a
#' choice (`NULL`), the row is shown when the document has more than one
#' language.
#'
#' @keywords internal
#' @noRd
lss_show_language_header <- function(theme, langs) {
  show <- theme$show_language_header
  if (is.null(show)) length(langs) > 1L else isTRUE(show)
}

#' The rows of an item table kept with the row under them
#'
#' A row that opens a section of the card (`section_header`: "Value",
#' "Value (scale 1)" of a dual-scale array, "Options") heads the rows under
#' it. It is kept with the next row, so that it does not end a page away
#' from them, unless the next row opens a section too or it is the last row
#' of the table: then nothing stands under it.
#'
#' @param rows The rows of the item table, in order.
#' @return A logical vector, one value per row.
#' @keywords internal
#' @noRd
lss_card_keep_rows <- function(rows) {
  n <- length(rows)
  if (n == 0L) return(logical(0))
  section <- vapply(rows, function(r) isTRUE(r$section_header), logical(1L))
  section & c(!section[-1L], FALSE)
}

#' Build a single-row "Value" section header carrying the response
#' format descriptor for question types that have no enumerated answer
#' table.
#'
#' Every variable in the dataset has a domain of valid responses; the
#' Value section of the item table is where reviewers expect to find
#' it. For enumerated types (L, !, F, 1) the rows come from
#' `lss_answer_rows()`; for the rest we emit a single section-header
#' row that holds the descriptor in the language columns (with the
#' band tone background, matching the enumerated case visually).
#' Returns `NULL` only for X (boilerplate/display-only), which stores
#' no response.
#'
#' @keywords internal
#' @noRd
lss_value_implicit_row <- function(q, langs, theme) {
  chrome <- theme$chrome
  text <- switch(
    q$type,
    # Multi-choice subquestions: each subq is a binary Y/blank flag.
    "M" = chrome$value_multi_y_blank,
    # With comments: the same, then the pattern of the names of the
    # comment variables, one per option (`Q[*comment]`).
    "P" = sprintf(chrome$value_multi_y_blank_with_comment,
                  lss_comment_variable(q, "*", theme$variable_names)),
    # Pre-defined enumerated types with implicit (not stored) codes.
    "Y" = chrome$value_yes_no,
    "G" = chrome$value_gender,
    "5" = chrome$value_5point,
    # Numeric inputs. K shares N's descriptor; the multi-variable
    # fan-out is conveyed by the `Type` cell and the `parent_subq`
    # variable code, not by a parenthetical on Value.
    "N" = chrome$value_numeric_input,
    "K" = chrome$value_numeric_input,
    # Free-text inputs. S is single-line (no line breaks in the data);
    # T and U are both multi-line (U is only a larger textarea), so they
    # share the multi-line descriptor.
    "S" = chrome$value_free_text_short,
    "T" = chrome$value_free_text,
    "U" = chrome$value_free_text,
    "Q" = chrome$value_free_text_short,
    # Array (Texts): one free-text cell per subquestion (multi-line
    # textarea like T). Array (Numbers): what one cell takes
    # (lss_number_cell_value()). The structural fan-out is in the Type
    # cell.
    ";" = chrome$value_free_text,
    ":" = lss_number_cell_value(q, chrome),
    # Date / time picker.
    "D" = chrome$value_date_input,
    # Equation: server-computed value, not respondent-entered.
    "*" = chrome$value_computed,
    # Ranking: respondent orders the subquestions.
    "R" = chrome$value_ranking,
    # File upload.
    "|" = chrome$value_file_upload,
    # Map: a position the respondent chose on a map, its parts by the map
    # service (lss_map_value()).
    "J" = lss_map_value(q, chrome),
    # Anything else (including X = boilerplate / display-only) gets no
    # Value section, since the variable carries no response in the data.
    NULL
  )
  if (is.null(text)) return(NULL)
  list(
    label = chrome$item_value,
    texts = stats::setNames(rep(list(text), length(langs)), langs),
    size = theme$size_answer,
    section_header = TRUE,
    section_with_text = TRUE,
    # The descriptor is the same chrome sentence in every language, so
    # the renderer spans it once across the language columns.
    span_note = TRUE
  )
}

#' The parts of a map answer that a question asks for
#'
#' With OpenStreetMap (`location_mapservice` not 1; 100 is the default)
#' the answer is latitude;longitude and this returns `NULL`. With Google
#' Maps (`location_mapservice` 1) the answer has six parts,
#' latitude;longitude;city;state;country;postal code, and each of the last
#' four is empty unless its attribute (`location_city`, `location_state`,
#' `location_country`, `location_postal`) is 1: this returns a logical
#' vector named `city`, `state`, `country`, `postal`, TRUE for a part
#' asked for. The Value descriptor of the cards (`lss_map_value()`) and the
#' token of the table (`lss_map_token()`) both read it.
#'
#' @param q A question of `lss_model()`.
#' @return `NULL`, or a named logical vector of length 4.
#' @keywords internal
#' @noRd
lss_map_parts <- function(q) {
  is_one <- function(name) {
    v <- lss_question_attr_value(q, name)
    !is.null(v) && identical(lss_trim(v), "1")
  }
  if (!is_one("location_mapservice")) return(NULL)
  vapply(c(city = "location_city", state = "location_state",
           country = "location_country", postal = "location_postal"),
         is_one, logical(1))
}

#' The Value descriptor of a map question
#'
#' `value_map` with OpenStreetMap; with Google Maps,
#' `value_map_google_fmt` with the six parts joined by ";", a part not
#' asked for written empty (`lss_map_parts()`).
#'
#' @param q A question of `lss_model()`.
#' @param chrome The chrome strings of the document.
#' @return A string.
#' @keywords internal
#' @noRd
lss_map_value <- function(q, chrome) {
  asked <- lss_map_parts(q)
  if (is.null(asked)) return(chrome$value_map)
  names4 <- c(chrome$map_part_city, chrome$map_part_state,
              chrome$map_part_country, chrome$map_part_postal)
  parts <- c(chrome$map_part_latitude, chrome$map_part_longitude,
             ifelse(asked, names4, ""))
  sprintf(chrome$value_map_google_fmt, paste(parts, collapse = ";"))
}

#' The token of a map question in the table layout
#'
#' `[lat;lng]` with OpenStreetMap; with Google Maps the six parts joined by
#' ";" with their short English names, a part not asked for left empty
#' (`[lat;lng;city;;country;]`). Like the other tokens it is not
#' translated.
#'
#' @param q A question of `lss_model()`.
#' @return A string.
#' @keywords internal
#' @noRd
lss_map_token <- function(q) {
  asked <- lss_map_parts(q)
  if (is.null(asked)) return("[lat;lng]")
  parts <- c("lat", "lng",
             ifelse(asked, c("city", "state", "country", "postal"), ""))
  sprintf("[%s]", paste(parts, collapse = ";"))
}

#' What a cell of an array of numbers takes
#'
#' LimeSurvey 7.14.0's rule
#' (`application/core/QuestionTypes/ArrayMultiFlexNumbers/RenderArrayMultiFlexNumbers.php`,
#' `setLayout()` and `setMinMaxStep()`): a checkbox when
#' `multiflexible_checkbox` is set, else a number field when `input_boxes`
#' is set, else a dropdown list of numbers. Each value is trimmed. The ends
#' of the list: both bounds empty, 1 to 10; the maximum alone, 1 to the
#' maximum; the minimum alone, the minimum to the minimum plus 10; a
#' minimum not below the maximum, 1 to 10. The step is 1 unless it is above
#' 0. A value that is not a number counts as not set.
#'
#' The list holds the values of PHP's `range()` over these ends
#' (`application/views/survey/questions/answer/arrays/multiflexi/rows/cells/answer_td.twig`):
#' the minimum, the minimum plus the step, and so on while the value is not
#' above the maximum. With `reverse` at 1, `setMinMaxStep()` swaps the ends
#' and makes the step negative: the maximum, the maximum less the step, and
#' so on while the value is not below the minimum. When the step does not
#' divide the range the far end is never offered, and `reverse` changes the
#' values (1 to 10 in steps of 4: 1, 5, 9; with `reverse` 10, 6, 2).
#'
#' `get(name)` returns the value of an attribute as stored (`NA` when the
#' question has none); by default the first value the question stores
#' (`lss_question_attr_value()`).
#'
#' Returns `NULL` for another type, else `list(kind, min, max, step)`:
#' `kind` is `"checkbox"`, `"number"` or `"list"`; for a list `min` and
#' `max` are the lowest and the highest value offered, and the three
#' numbers are `NA` for the other kinds.
#'
#' @keywords internal
#' @noRd
lss_number_cell <- function(q, get = NULL) {
  if (!identical(as.character(q$type), ":")) return(NULL)
  if (is.null(get)) {
    get <- function(name) {
      v <- lss_question_attr_value(q, name)
      if (is.null(v)) NA_character_ else v
    }
  }
  num <- function(name) suppressWarnings(as.numeric(lss_trim(get(name))))
  on <- function(name) {
    v <- num(name)
    !is.na(v) && v != 0
  }
  none <- list(min = NA_real_, max = NA_real_, step = NA_real_)
  if (on("multiflexible_checkbox")) return(c(list(kind = "checkbox"), none))
  if (on("input_boxes")) return(c(list(kind = "number"), none))
  lo <- num("multiflexible_min")
  hi <- num("multiflexible_max")
  if (is.na(lo) && is.na(hi)) {
    lo <- 1
    hi <- 10
  } else if (is.na(lo)) {
    lo <- 1
  } else if (is.na(hi)) {
    hi <- lo + 10
  } else if (lo >= hi) {
    lo <- 1
    hi <- 10
  }
  step <- num("multiflexible_step")
  if (is.na(step) || step <= 0) step <- 1
  # The number of steps the list takes, guarded against the noise of
  # doubles (0 to 1 in steps of 0.1 takes 10).
  n <- floor((hi - lo) / step + 1e-9)
  if (isTRUE(num("reverse") == 1)) {
    lo <- hi - n * step
  } else {
    hi <- lo + n * step
  }
  list(kind = "list", min = lo, max = hi, step = step)
}

#' A number as the documents print it: no scientific notation, no
#' trailing zero
#'
#' @keywords internal
#' @noRd
lss_number_text <- function(x) {
  format(x, scientific = FALSE, trim = TRUE, drop0trailing = TRUE,
         digits = 15)
}

#' The token of a cell of an array of numbers, in the Value cell of the table
#'
#' No word, so that it reads the same in every chrome language, like the
#' tokens of the other types (`Y/blank`, `1-5`, `[num]`). For a list
#' (`lss_number_cell()`): its range (`0-10`) when the step is 1, the
#' lowest value is 0 or more and the list holds more than one value; else
#' the values offered, all of them when they are four or fewer
#' (`1, 5, 9`), else the first two, an ellipsis and the last
#' (`0, 5, ..., 20`, the ellipsis one character). `1/blank` for a
#' checkbox, `[num]` for a number field.
#'
#' @keywords internal
#' @noRd
lss_number_token <- function(cell) {
  if (identical(cell$kind, "checkbox")) return("1/blank")
  if (identical(cell$kind, "number")) return("[num]")
  n <- floor((cell$max - cell$min) / cell$step + 1e-9) + 1
  if (cell$step == 1 && cell$min >= 0 && n > 1) {
    return(paste0(lss_number_text(cell$min), "-", lss_number_text(cell$max)))
  }
  at <- function(i) lss_number_text(cell$min + (i - 1) * cell$step)
  values <- if (n <= 4) {
    vapply(seq_len(n), at, "")
  } else {
    c(at(1), at(2), "\u2026", lss_number_text(cell$max))
  }
  paste(values, collapse = ", ")
}

#' The Value descriptor of a cell of an array of numbers, in the cards
#'
#' The sentence of the kind of cell `lss_number_cell()` gives: the
#' checkbox and its values, the number field, or the range of the list,
#' with its step when it is not 1.
#'
#' @keywords internal
#' @noRd
lss_number_cell_value <- function(q, chrome) {
  cell <- lss_number_cell(q)
  if (identical(cell$kind, "checkbox")) return(chrome$value_number_checkbox)
  if (identical(cell$kind, "number")) return(chrome$value_numeric_input)
  lo <- lss_number_text(cell$min)
  hi <- lss_number_text(cell$max)
  if (cell$step == 1) {
    sprintf(chrome$value_number_range_fmt, lo, hi)
  } else {
    sprintf(chrome$value_number_step_fmt, lo, hi, lss_number_text(cell$step))
  }
}

#' Code/label pairs for the labelled predefined scales LimeSurvey builds
#' in (and therefore does not store in the `.lss`)
#'
#' Yes/No/Uncertain (C), Increase/Same/Decrease (E), Yes/No (Y) and
#' gender (G) carry fixed, localizable labels. Returns a list of
#' `c(code, chrome_key)` pairs (the chrome key resolves to the label in
#' a pack of chrome strings, the one of each language column given by
#' `lss_builtin_strings()`), or `NULL` for any other type. Shared by the
#' cards Value rows (`lss_predefined_value_rows()`), the table layout
#' and the questionnaire so all three document the same mapping.
#'
#' @keywords internal
#' @noRd
lss_predefined_labelled <- function(type) {
  # `EXPR = type` is explicit so the "E" case label is not seen as a
  # partial match for switch()'s `EXPR` formal (R CMD check NOTE).
  switch(
    EXPR = type,
    "C" = list(c("Y", "value_array_yes"), c("U", "value_array_uncertain"),
               c("N", "value_array_no")),
    "E" = list(c("I", "value_array_increase"), c("S", "value_array_same"),
               c("D", "value_array_decrease")),
    "Y" = list(c("Y", "value_array_yes"), c("N", "value_array_no")),
    "G" = list(c("F", "value_gender_female"), c("M", "value_gender_male")),
    NULL
  )
}

#' Value rows for question types whose response scale is predefined by
#' LimeSurvey and therefore NOT stored in the `.lss`
#'
#' Some array / choice types carry a fixed scale that LimeSurvey builds
#' in (so `q$answers` is empty): Yes/No/Uncertain (C), Increase/Same/
#' Decrease (E), Yes/No (Y), and the 5- and 10-point arrays (A, B) and
#' the 5-point single choice (5). For the labelled scales we list each
#' code with its label, like a stored answer scale: each language column
#' takes the label in its own language, or in the chrome language when
#' lssdoc has no strings for it (`lss_builtin_strings()`). For the
#' numeric N-point scales LimeSurvey stores no labels at all, so we put
#' a "%d-point scale (1 to %d)" descriptor on the Value header and list
#' the bare points 1..N (their language cells are intentionally blank).
#' Returns `NULL` for any other type, so the caller falls back to the
#' implicit single-line descriptor.
#'
#' @keywords internal
#' @noRd
lss_predefined_value_rows <- function(q, langs, theme) {
  chrome <- theme$chrome
  blank <- stats::setNames(as.list(rep("", length(langs))), langs)
  header <- function(text = NULL) {
    if (is.null(text)) {
      list(label = chrome$item_value, texts = blank, size = theme$size_meta,
           section_header = TRUE)
    } else {
      list(label = chrome$item_value,
           texts = stats::setNames(rep(list(text), length(langs)), langs),
           size = theme$size_meta, section_header = TRUE,
           section_with_text = TRUE, span_note = TRUE)
    }
  }
  value_row <- function(code, texts) {
    list(label = code, texts = texts, size = theme$size_answer,
         value_row = TRUE)
  }

  # Labelled predefined scales: list each code with its label, taken in
  # each language column from the strings of that language.
  labelled <- lss_predefined_labelled(q$type)
  if (!is.null(labelled)) {
    packs <- stats::setNames(
      lapply(langs, lss_builtin_strings, chrome = chrome), langs
    )
    rows <- list(header())
    for (cl in labelled) {
      rows[[length(rows) + 1L]] <- value_row(
        cl[1], lapply(packs, function(p) p[[cl[2]]])
      )
    }
    return(rows)
  }

  # Numeric N-point scales (no stored labels): descriptor on the header,
  # then the bare points 1..N with blank language cells.
  npoint <- switch(q$type, "5" = 5L, "A" = 5L, "B" = 10L, NA_integer_)
  if (!is.na(npoint)) {
    rows <- list(header(sprintf(chrome$value_npoint_fmt, npoint, npoint)))
    for (i in seq_len(npoint)) {
      rows[[length(rows) + 1L]] <- list(
        label = as.character(i), texts = blank,
        size = theme$size_answer, value_row = TRUE, blank = TRUE
      )
    }
    return(rows)
  }
  NULL
}

#' First non-empty value of a question-level attribute
#'
#' `answer_order` / `subquestion_order` are stored without a language
#' (one global value per question), so this returns the first non-blank
#' `value` across all rows for `attr_name`, or `NULL` when absent.
#'
#' @keywords internal
#' @noRd
lss_question_attr_value <- function(q, attr_name) {
  if (is.null(q$attributes) || nrow(q$attributes) == 0L) return(NULL)
  hit <- q$attributes[q$attributes$attribute == attr_name, , drop = FALSE]
  if (nrow(hit) == 0L) return(NULL)
  v <- hit$value[!is.na(hit$value) & nzchar(lss_trim(hit$value))]
  if (length(v) == 0L) return(NULL)
  v[1]
}

#' The order in which the items of a question are presented
#'
#' The one reader of the order attributes, as LimeSurvey 7.14.0 applies
#' them. Each type has one order attribute (its `config.xml` under
#' `application/views/survey/questions/answer/`), and LimeSurvey still
#' honours the older ones a file of an earlier version holds. Another
#' order attribute on a type is not read: LimeSurvey deletes the
#' attributes a type does not have when the question is saved
#' (`AttributesService::sanitizeAttributesByType()`,
#' `application/models/services/QuestionAggregateService/`).
#'
#' * Lists (`!`, `L`, `O`), whose answer options are ordered:
#'   `answer_order` when it is set; else, the attributes of older files,
#'   which the import merges into `answer_order`
#'   (`application/helpers/admin/import_helper.php`): `random_order`
#'   neither empty nor `0` gives random, else `alphasort` neither empty
#'   nor `0` gives alphabetical.
#' * Multiple choice (`M`, `P`) and ranking (`R`), whose subquestions are
#'   ordered: random when `random_order` is 1 or `subquestion_order` is
#'   `random`, else the other values of `subquestion_order`
#'   (`application/models/services/QuestionOrderingService/SortingStrategy.php`).
#'   The `random_order` of a ranking is read as the file holds it, as
#'   `as_lss_spec()` reads it: the import of LimeSurvey turns it into an
#'   `answer_order`, which it never reads on a ranking.
#' * Arrays (`A`, `B`, `C`, `E`, `F`, `H`, `1`, `:`, `;`), multiple
#'   numeric (`K`) and multiple short text (`Q`): random when
#'   `random_order` is 1.
#'
#' Returns `"random"`, `"alphabetical"` or `"random_alphabetical"`
#' (alphabetical, A to Z or Z to A drawn at random), or `NULL` for the
#' order of the survey.
#'
#' @keywords internal
#' @noRd
lss_item_order <- function(q) {
  type <- q$type
  value <- function(name) {
    v <- lss_question_attr_value(q, name)
    if (is.null(v)) NULL else tolower(lss_trim(v))
  }
  is_one <- function(v) {
    !is.null(v) && isTRUE(suppressWarnings(as.numeric(v)) == 1)
  }
  known <- c("random", "alphabetical", "random_alphabetical")
  pick <- function(v) if (!is.null(v) && v %in% known) v else NULL
  if (is.null(type) || length(type) != 1L || is.na(type)) return(NULL)
  if (type %in% c("!", "L", "O")) {
    ao <- value("answer_order")
    if (!is.null(ao)) return(pick(ao))
    ro <- value("random_order")
    if (!is.null(ro) && !identical(ro, "0")) return("random")
    al <- value("alphasort")
    if (!is.null(al) && !identical(al, "0")) return("alphabetical")
    return(NULL)
  }
  if (type %in% c("M", "P", "R")) {
    if (is_one(value("random_order"))) return("random")
    return(pick(value("subquestion_order")))
  }
  if (type %in% c("A", "B", "C", "E", "F", "H", "1", ":", ";", "K", "Q")) {
    if (is_one(value("random_order"))) return("random")
  }
  NULL
}

#' The codes of the items that keep their place
#'
#' `keep_codes_order`, split at `;`, each code trimmed, the empty ones
#' dropped (`RandomizerHelper::splitCodes()`,
#' `application/models/services/QuestionOrderingService/RandomizerHelper.php`).
#' The items with these codes keep their position in a random or an
#' alphabetical order.
#'
#' @keywords internal
#' @noRd
lss_keep_codes <- function(q) {
  v <- lss_question_attr_value(q, "keep_codes_order")
  if (is.null(v)) return(character(0))
  codes <- lss_trim(strsplit(v, ";", fixed = TRUE)[[1]])
  codes[nzchar(codes)]
}

#' The note on the order of the items of a question
#'
#' The sentence of `lss_item_order()`: on the labels for a list, a
#' multiple choice and a ranking, on the subquestions for an array, a
#' multiple numeric and a multiple short text. When codes keep their place
#' (`lss_keep_codes()`), a second sentence follows after a full stop. `NULL`
#' for the order of the survey: the codes kept at their place print
#' nothing then. Printed on the header of the Value or Options rows of the
#' cards (`lss_apply_order_note()`) and in the "Order" row of the table.
#'
#' @keywords internal
#' @noRd
lss_order_note <- function(q, theme) {
  chrome <- theme$chrome
  order <- lss_item_order(q)
  if (is.null(order)) return(NULL)
  note <- if (!q$type %in% c("!", "L", "O", "M", "P", "R")) {
    chrome$value_order_subquestions_random
  } else {
    switch(order,
           random = chrome$value_order_random,
           alphabetical = chrome$value_order_alphabetical,
           random_alphabetical = chrome$value_order_random_alphabetical)
  }
  keep <- lss_keep_codes(q)
  if (length(keep)) {
    note <- paste0(note, ". ",
                   sprintf(chrome$value_order_keep_fmt,
                           paste(keep, collapse = ", ")))
  }
  note
}

#' The randomization groups that move something
#'
#' LimeSurvey shuffles the places of the questions whose `random_group` is
#' the same non-empty name, compared as stored (`randomizationQuestion()`,
#' `application/helpers/frontend_helper.php`), and those of the groups
#' whose `randomization_group` is the same (`randomizationGroup()`). A name
#' held by one question or one group alone moves nothing. Returns
#' `list(questions, groups)`, the names held by two questions or more and
#' by two groups or more. An equation is left out: its type is the only
#' one without `random_group`, an attribute LimeSurvey deletes from it at
#' the next save (`AttributesService::sanitizeAttributesByType()`).
#'
#' @keywords internal
#' @noRd
lss_random_group_names <- function(model) {
  shared <- function(x) {
    x <- x[!is.na(x) & nzchar(lss_trim(x))]
    unique(x[duplicated(x)])
  }
  qs <- unlist(lapply(model$groups, function(g) {
    lapply(g$questions, function(q) {
      if (identical(q$type, "*")) return(NULL)
      lss_question_attr_value(q, "random_group")
    })
  }))
  gs <- unlist(lapply(model$groups, function(g) g$randomization_group))
  list(questions = as.character(shared(qs)), groups = as.character(shared(gs)))
}

#' The sentence of the randomization group of a question
#'
#' `value_order_random_group_fmt` with the name of the `random_group` of
#' `q`, when that name is one of `shared` (`lss_random_group_names()`);
#' `NULL` otherwise, and always for an equation.
#'
#' @keywords internal
#' @noRd
lss_random_group_note <- function(q, theme, shared) {
  if (identical(q$type, "*")) return(NULL)
  name <- lss_question_attr_value(q, "random_group")
  if (is.null(name) || !name %in% shared) return(NULL)
  sprintf(theme$chrome$value_order_random_group_fmt, name)
}

#' The sentence of the randomization group of a group of questions
#'
#' `group_random_fmt` with the `randomization_group` of `group`, when that
#' name is one of `shared` (`lss_random_group_names()`); `NULL` otherwise.
#'
#' @keywords internal
#' @noRd
lss_group_random_note <- function(group, theme, shared) {
  name <- group$randomization_group
  if (is.null(name) || length(name) != 1L || is.na(name) ||
      !nzchar(lss_trim(name)) || !name %in% shared) {
    return(NULL)
  }
  sprintf(theme$chrome$group_random_fmt, name)
}

#' Attach the answer-order note to a block of Value rows
#'
#' Places the note on the "Value" section header, in the language-column
#' area (spanning the columns as a single annotation, like the other
#' chrome notes). When that header already carries an implicit-format
#' descriptor (e.g. "Numeric input"), the note is appended to it; when
#' the header is otherwise blank (enumerated or labelled scales), the
#' note becomes its text, rendered muted and italic. Returns the rows
#' unchanged when there is no note or no section header to attach to.
#'
#' @keywords internal
#' @noRd
lss_apply_order_note <- function(value_rows, note, langs, theme) {
  if (is.null(note) || length(value_rows) == 0L) return(value_rows)
  idx <- NULL
  for (i in seq_along(value_rows)) {
    if (isTRUE(value_rows[[i]]$section_header)) { idx <- i; break }
  }
  if (is.null(idx)) return(value_rows)
  row <- value_rows[[idx]]
  if (isTRUE(row$section_with_text)) {
    # Append to the existing descriptor, keeping its styling: a sentence
    # of its own, after a full stop.
    row$texts <- stats::setNames(lapply(langs, function(lg) {
      base <- row$texts[[lg]]
      if (is.null(base) || !nzchar(lss_trim(base))) note else paste0(base, ". ", note)
    }), langs)
  } else {
    row$texts <- stats::setNames(rep(list(note), length(langs)), langs)
    row$section_with_text <- TRUE
    row$span_note <- TRUE
    row$color <- theme$color_muted
    row$italic <- TRUE
  }
  value_rows[[idx]] <- row
  value_rows
}

#' The attributes lssdoc knows, with their kind and their "off" values
#'
#' One entry per attribute name as stored in the `.lss` (and `preg`, a field
#' of the question that is printed like an attribute), in the order in which
#' a family prints its members. Each entry is
#' `list(kind, family, off, needs)`:
#'
#' - `kind`: `"text"` (a text of the author, one per language),
#'   `"expression"` (printed as written), `"value"` (a bound, a sum, a count,
#'   a date, a file size or types, seconds: printed as written, since it can
#'   hold an expression), `"switch"` (printed only when on, `1` or `Y`),
#'   `"keyword"` (the chrome sentence `attr_<name>_<value>`, an unknown value
#'   as written), or `"formula"` (the formula of a computed question);
#' - `family`: `"validation"`, `"time_limit"` or `NA`, the name of
#'   `show_attrs` that stands for the attribute with the others of its
#'   family;
#' - `off`: the values, besides an empty one, that print nothing;
#' - `needs`: `NA`, or the attribute without which this one is never shown
#'   to the respondent, so is not printed: a validation message needs its
#'   condition.
#' - `cell`: `NA`, or the kind of cell of an array of numbers
#'   (`lss_number_cell()`) on which alone the attribute restricts the
#'   answer: the bounds `multiflexible_min` and `multiflexible_max` are
#'   checked by the Expression Manager only when the cells are number
#'   fields (`em_manager_helper.php`); for a list they are the ends of the
#'   list, which the Value row gives.
#'
#' The kinds, the "off" values and the dependencies follow LimeSurvey
#' 7.14.0, `application/helpers/expressions/em_manager_helper.php`: `0` and
#' `N` for a switch, `0` for `min_answers` and `min_num_of_files`,
#' `allways` for `commented_checkbox`; `max_answers` is a limit whenever it
#' is not empty; the message of a validation is set only when its
#' condition is not empty. The label of an attribute is the chrome string
#' `attr_<name>`.
#'
#' @keywords internal
#' @noRd
lss_attr_known <- function() {
  k <- function(kind, family = NA_character_, off = character(0),
                needs = NA_character_, cell = NA_character_) {
    list(kind = kind, family = family, off = off, needs = needs,
         cell = cell)
  }
  sw <- c("0", "N")
  v <- "validation"
  tl <- "time_limit"
  list(
    prefix = k("text"),
    suffix = k("text"),
    equation = k("formula"),
    em_validation_q = k("expression", v),
    em_validation_q_tip = k("text", v, needs = "em_validation_q"),
    em_validation_sq = k("expression", v),
    em_validation_sq_tip = k("text", v, needs = "em_validation_sq"),
    preg = k("expression", v),
    min_num_value_n = k("value", v),
    max_num_value_n = k("value", v),
    multiflexible_min = k("value", v, cell = "number"),
    multiflexible_max = k("value", v, cell = "number"),
    num_value_int_only = k("switch", v, sw),
    min_num_value = k("value", v),
    max_num_value = k("value", v),
    equals_num_value = k("value", v),
    maximum_chars = k("value", v),
    numbers_only = k("switch", v, sw),
    min_answers = k("value", v, "0"),
    max_answers = k("value", v),
    other_numbers_only = k("switch", v, sw),
    other_comment_mandatory = k("switch", v, sw),
    commented_checkbox = k("keyword", v, "allways"),
    date_min = k("value", v),
    date_max = k("value", v),
    min_num_of_files = k("value", v, "0"),
    max_num_of_files = k("value", v),
    max_filesize = k("value", v),
    allowed_filetypes = k("value", v),
    time_limit = k("value", tl),
    time_limit_action = k("keyword", tl),
    time_limit_countdown_message = k("text", tl),
    time_limit_message = k("text", tl),
    time_limit_warning_message = k("text", tl),
    time_limit_warning_2_message = k("text", tl)
  )
}

#' Is the attribute an attribute depends on set?
#'
#' `TRUE` when `attr_name` needs no other attribute (`needs` of
#' `lss_attr_known()`), or when the attribute it needs has a non-empty value
#' in one of the rows of `attrs` (a validation message and its condition).
#' Read by the documentation and by the readable questionnaire.
#'
#' @keywords internal
#' @noRd
lss_attr_needs_met <- function(attrs, attr_name) {
  needs <- lss_attr_known()[[attr_name]]$needs
  if (is.null(needs) || is.na(needs)) return(TRUE)
  if (is.null(attrs) || nrow(attrs) == 0L) return(FALSE)
  v <- attrs$value[attrs$attribute == needs]
  any(!is.na(v) & nzchar(lss_trim(v)))
}

#' The attribute names that a `show_attrs` vector stands for
#'
#' Each family name (`"validation"`, `"time_limit"`) is replaced by the
#' members of its family, in the order of `lss_attr_known()`; any other
#' name is kept. A missing or an empty name is dropped. A name met a second
#' time, by itself or through a family, is dropped: the first place wins.
#'
#' @keywords internal
#' @noRd
lss_attr_names <- function(show_attrs) {
  known <- lss_attr_known()
  family <- vapply(known, function(k) k$family, "")
  wanted <- as.character(show_attrs)
  wanted <- wanted[!is.na(wanted) & nzchar(wanted)]
  out <- unlist(lapply(wanted, function(a) {
    if (a %in% family) names(known)[family %in% a] else a
  }))
  unique(as.character(out))
}

#' The attributes of a question to print, one item each
#'
#' The names of `show_attrs` are read by `lss_attr_names()` (families, a
#' name printed once); the items come in that order. An attribute is
#' skipped when it is empty in every language, when it holds an "off" value
#' of `lss_attr_known()`, when the attribute it needs is not set, when the
#' question is not an array of numbers whose cells are of the kind the
#' attribute asks for (`cell`), and, for the time limit family, when
#' `time_limit` does not hold a number above 0.
#' `other_replace_text` is omitted because it is documented on its own card
#' (`lss_card_other()`). `preg` is read from the field of the question.
#'
#' Each item is a list with `attribute` (the name), `kind` and `label` (the
#' chrome string `attr_<name>`, else the name as stored), then:
#'
#' - a text of the author (a name lssdoc does not know included) and the
#'   formula: `texts`, one per language (the row of the language, else the
#'   row without a language); the formula is its text without the outer
#'   braces, and no item when that leaves nothing (`{}`);
#' - an expression, a value, a switch, a keyword: `family`, `text` and
#'   `face`. `text` is the first non-empty value in the order of `langs`
#'   (LimeSurvey stores these without a language), as stored, in the face
#'   `"code"` for an expression and `"plain"` for a value; for a keyword the
#'   chrome sentence of its value in the face `"chrome"`, else the value as
#'   stored in the face `"plain"`; a switch that is on has no text and no
#'   face, its label says it.
#'
#' The layouts draw the rows of `lss_attr_rows()`.
#'
#' @keywords internal
#' @noRd
lss_attr_items <- function(q, langs, theme, show_attrs) {
  wanted <- setdiff(lss_attr_names(show_attrs), "other_replace_text")
  if (length(wanted) == 0L) {
    return(list())
  }
  attrs <- q$attributes
  known <- lss_attr_known()
  # An attribute the question does not store is empty in every language
  # and gives no item: only `preg` (a field of the question) and the
  # stored names are looked at.
  a_name <- if (is.null(attrs)) character(0) else attrs$attribute
  a_lang <- if (is.null(attrs)) character(0) else attrs$language
  a_value <- if (is.null(attrs)) character(0) else attrs$value
  wanted <- wanted[wanted == "preg" | wanted %in% a_name]
  # The value of an attribute in each language: the row of the language,
  # else the row without a language, else "". `preg` is a field of the
  # question, the same in every language.
  value_of <- function(attr_name) {
    if (identical(attr_name, "preg")) {
      v <- q$preg
      v <- if (length(v) == 0L || is.na(v[1])) "" else as.character(v[1])
      return(stats::setNames(rep(v, length(langs)), langs))
    }
    if (is.null(attrs)) {
      return(stats::setNames(rep("", length(langs)), langs))
    }
    hit <- a_name == attr_name
    m_value <- a_value[hit]
    m_lang <- a_lang[hit]
    vapply(langs, function(lg) {
      lang_hit <- m_value[m_lang == lg]
      if (length(lang_hit) > 0L && nzchar(lss_trim(lang_hit[1]))) return(lang_hit[1])
      empty_lang <- m_value[!nzchar(m_lang)]
      if (length(empty_lang) > 0L && nzchar(lss_trim(empty_lang[1]))) return(empty_lang[1])
      ""
    }, character(1))
  }
  # The time limit family prints only when time_limit holds a number above
  # 0.
  limit <- suppressWarnings(as.numeric(lss_trim(value_of("time_limit")[1])))
  timed <- isTRUE(limit > 0)
  items <- list()
  for (attr_name in wanted) {
    per_lang <- value_of(attr_name)
    if (!lss_any_present(as.list(per_lang))) next
    info <- known[[attr_name]]
    kind <- if (is.null(info)) "text" else info$kind
    if (identical(info$family, "time_limit") && !timed) next
    if (!lss_attr_needs_met(attrs, attr_name)) next
    if (!is.null(info) && !is.na(info$cell) &&
        !identical(lss_number_cell(q)$kind, info$cell)) next
    stored <- unname(per_lang[nzchar(lss_trim(per_lang))][1])
    value <- lss_trim(stored)
    if (value %in% info$off) next
    if (identical(kind, "switch") && !value %in% c("1", "Y")) next
    if (identical(kind, "formula")) {
      # The formula of a computed question, its outer braces removed; no
      # item when nothing is left.
      per_lang[] <- lss_equation_formula(q)
      if (!nzchar(lss_trim(per_lang[1]))) next
    }

    # Skip technical attributes when they hold their default/inactive
    # value (so a reviewer never sees a noisy row like
    # `exclude_all_others_auto = 0` that documents the absence of a
    # behavior).
    fmt <- lss_format_attr(attr_name, per_lang, langs)
    if (is.null(fmt)) next
    # The label in the chrome when it has one, else the name as stored.
    label <- theme$chrome[[paste0("attr_", attr_name)]]
    if (!is.null(label) && nzchar(label)) fmt$label <- label

    item <- list(attribute = attr_name, kind = kind, label = fmt$label)
    if (kind %in% c("text", "formula")) {
      item$texts <- fmt$texts
    } else {
      item$family <- info$family
      if (identical(kind, "keyword")) {
        sentence <- theme$chrome[[paste0("attr_", attr_name, "_", value)]]
        item$text <- if (is.null(sentence)) stored else sentence
        item$face <- if (is.null(sentence)) "plain" else "chrome"
      } else if (!identical(kind, "switch")) {
        item$text <- stored
        item$face <- if (identical(kind, "expression")) "code" else "plain"
      }
    }
    items[[length(items) + 1L]] <- item
  }
  items
}

#' Build item-table rows for the requested question attributes
#'
#' The rows both layouts draw, from the items of `lss_attr_items()`, in
#' italic muted gray so they stay visually distinct from the question text
#' and the answer values:
#'
#' - a text of the author: its own row, `texts` one per language, `kind`
#'   `"text"` and `attribute`;
#' - the formula of a computed question: its own row, `kind` `"formula"`,
#'   `raw = TRUE` (each layout prints it as written in its monospace face
#'   and never reads it as HTML) and `span_note = TRUE` (its text is the
#'   same in every language: the language columns are merged);
#' - the rules of a family (its expressions, values, switches, keywords):
#'   one row, where the first of them stood, labelled with the chrome string
#'   `attr_family_<family>`, with `kind = "rules"`, `family`, `lines` (the
#'   items, one line each, drawn by `lss_attr_rule_runs()`) and
#'   `span_note = TRUE`. Its `texts` give, in every language, the lines
#'   joined by a line break, a line being
#'   `sprintf(chrome$filter_level_fmt, label, text)`, or the label alone for
#'   a switch.
#'
#' @keywords internal
#' @noRd
lss_attr_rows <- function(q, langs, theme, show_attrs) {
  rows <- list()
  at <- list()
  for (it in lss_attr_items(q, langs, theme, show_attrs)) {
    if (it$kind %in% c("text", "formula")) {
      row <- list(
        label = it$label,
        texts = it$texts,
        size = theme$size_meta,
        color = theme$color_muted,
        italic = TRUE,
        attribute = it$attribute,
        kind = it$kind
      )
      if (identical(it$kind, "formula")) {
        row$raw <- TRUE
        row$span_note <- TRUE
      }
      rows[[length(rows) + 1L]] <- row
      next
    }
    line <- list(attribute = it$attribute, kind = it$kind, label = it$label,
                 text = it$text, face = it$face)
    k <- at[[it$family]]
    if (is.null(k)) {
      rows[[length(rows) + 1L]] <- list(
        label = theme$chrome[[paste0("attr_family_", it$family)]],
        size = theme$size_meta,
        color = theme$color_muted,
        italic = TRUE,
        kind = "rules",
        family = it$family,
        lines = list(line),
        span_note = TRUE
      )
      at[[it$family]] <- length(rows)
    } else {
      rows[[k]]$lines[[length(rows[[k]]$lines) + 1L]] <- line
    }
  }
  fmt <- theme$chrome$filter_level_fmt
  for (k in unlist(at)) {
    text <- paste(vapply(rows[[k]]$lines, function(ln) {
      if (is.null(ln$text)) ln$label else sprintf(fmt, ln$label, ln$text)
    }, ""), collapse = "\n")
    rows[[k]]$texts <- stats::setNames(rep(list(text), length(langs)), langs)
  }
  rows
}

#' Format a question/subquestion attribute for display in the item table
#'
#' Returns a `list(label, texts)` ready to be wrapped into an
#' attribute row, or `NULL` when the attribute should be hidden.
#'
#' `exclude_all_others` and `exclude_all_others_auto` are intentionally
#' suppressed here. They live on the parent question of a compound
#' multi-choice question, and surfacing them through the generic
#' attribute loop repeats the same exclusion notice on every
#' subquestion. The rows of the exclusive options print them instead
#' (`lss_exclusive_text()`, `lss_exclusive_options_text()`), which know
#' the subquestion and put the message on its row only.
#'
#' All other attributes pass through with the name as stored as label and
#' the per-language value.
#'
#' @keywords internal
#' @noRd
lss_format_attr <- function(attr_name, per_lang, langs) {
  if (attr_name %in% c("exclude_all_others", "exclude_all_others_auto")) {
    return(NULL)
  }
  list(
    label = attr_name,
    texts = stats::setNames(as.list(per_lang), langs)
  )
}

#' Extract the exclusive subquestion codes of a question
#'
#' Returns the subquestion codes listed in the parent's
#' `exclude_all_others` attribute, which LimeSurvey (and `write_lss()`)
#' separates with a semicolon (`"4;5"`), or an empty character vector
#' when the question has no exclusive option. Shared by the
#' per-subquestion path (`lss_exclusive_text()`) and the grouped form
#' (`lss_exclusive_options_text()`), in both layouts.
#'
#' @keywords internal
#' @noRd
lss_exclusive_codes <- function(q) {
  if (is.null(q$attributes) || nrow(q$attributes) == 0L) return(character(0))
  hit <- q$attributes[q$attributes$attribute == "exclude_all_others", , drop = FALSE]
  if (nrow(hit) == 0L) return(character(0))
  raw <- lss_trim(as.character(hit$value[1L]))
  if (!nzchar(raw)) return(character(0))
  codes <- lss_trim(strsplit(raw, ";", fixed = TRUE)[[1L]])
  codes[nzchar(codes)]
}

#' The sentence of the exclusive options of a multiple choice
#'
#' `sprintf(chrome$exclusive_options_fmt, <codes>)`, the codes of
#' `lss_exclusive_codes()` joined by ", ", or `NULL` when the question has
#' none. The "Exclusive" row of the card of a multiple choice and of its
#' block in the table.
#'
#' @keywords internal
#' @noRd
lss_exclusive_options_text <- function(q, chrome) {
  codes <- lss_exclusive_codes(q)
  if (length(codes) == 0L) return(NULL)
  sprintf(chrome$exclusive_options_fmt, paste(codes, collapse = ", "))
}

#' The sentence of an exclusive subquestion
#'
#' For a question shown as one item per subquestion: when `sq` is named in
#' the `exclude_all_others` attribute of `q` (`lss_exclusive_codes()`),
#' `sprintf(chrome$exclusive_text_fmt, <question code>)`, else `NULL`. A
#' cell of a two-dimensional array passes its row subquestion. Read by the
#' card of the subquestion (`lss_exclusive_row()`) and by its row in the
#' table, so that both print it under the same condition.
#'
#' @keywords internal
#' @noRd
lss_exclusive_text <- function(q, sq, chrome) {
  if (!(sq$code %in% lss_exclusive_codes(q))) return(NULL)
  sprintf(chrome$exclusive_text_fmt, q$code)
}

#' The "Exclusive" row of the card of a subquestion
#'
#' A muted italic row spanning the language columns, holding
#' `lss_exclusive_text()`; `NULL` (no row) when the attribute is absent or
#' does not name this subquestion.
#'
#' @keywords internal
#' @noRd
lss_exclusive_row <- function(q, sq, langs, theme) {
  text <- lss_exclusive_text(q, sq, theme$chrome)
  if (is.null(text)) return(NULL)
  list(
    label = theme$chrome$item_exclusive,
    texts = stats::setNames(rep(list(text), length(langs)), langs),
    size = theme$size_meta,
    color = theme$color_muted,
    italic = TRUE,
    span_note = TRUE
  )
}

#' The default value of an item, per language
#'
#' LimeSurvey 7.14.0 gives a field its default in three places only
#' (`createFieldMap()`, `application/helpers/common_helper.php`): a question
#' without subquestions, the ranking and the file upload apart, takes the
#' row of `q$defaults` with `sqid` 0 and no special type; the "Other" text
#' of a list (`L`, `!`) with "Other" (`other = TRUE`) the row with the
#' special type `other`; each subquestion `sq` of the types with one answer
#' per subquestion (`M`, `P`, `A`, `B`, `C`, `E`, `F`, `H`, `K`, `Q`) the
#' row whose `sqid` is the id of the subquestion. An array of numbers or of
#' texts, a dual scale, a ranking, a file upload and the "Other" text of a
#' multiple choice take none, so a row of the file for them gives nothing.
#'
#' A text display, an equation and a language switch (`X`, `*`, `I`) are
#' questions without subquestions for `createFieldMap()`, but the
#' respondent finds no field a default would fill: the first two have no
#' input, and the language switch shows the language of the session
#' (`RenderLanguageSelector::render()`,
#' `application/core/QuestionTypes/Language/`). The editor of LimeSurvey
#' offers these three types no default value (`hasdefaultvalues` 0 in
#' their `config.xml`). A row of the file for them gives nothing either.
#'
#' Each language has the value stored for it. With `same_default = "1"` the
#' value of `base`, the base language of the survey, serves every language,
#' those that store a value of their own included. The value is as stored;
#' an empty one is none.
#'
#' @return A list named by `langs`, a value or `NA` in each, or `NULL` when
#'   no language has one.
#' @keywords internal
#' @noRd
lss_item_default <- function(q, langs, base, sq = NULL, other = FALSE) {
  dv <- q$defaults
  if (is.null(dv) || nrow(dv) == 0L) return(NULL)
  type <- if (length(q$type)) as.character(q$type[1]) else NA_character_
  if (is.na(type)) return(NULL)
  per_sq <- c("M", "P", "A", "B", "C", "E", "F", "H", "K", "Q")
  special <- dv$specialtype
  special[is.na(special)] <- ""
  if (isTRUE(other)) {
    if (!type %in% c("L", "!") || !identical(q$other, "Y")) return(NULL)
    hit <- special == "other"
  } else if (!is.null(sq)) {
    if (!type %in% per_sq) return(NULL)
    hit <- special == "" & dv$sqid %in% sq$qid
  } else {
    if (type %in% c(per_sq, ":", ";", "1", "R", "|", "X", "*", "I")) {
      return(NULL)
    }
    hit <- special == "" & dv$sqid %in% "0"
  }
  rows <- dv[hit, , drop = FALSE]
  same <- identical(q$same_default, "1")
  out <- lapply(langs, function(lg) {
    v <- rows$value[rows$language %in% (if (same) base else lg)]
    v <- v[length(v)]
    if (length(v) == 1L && !is.na(v) && nzchar(lss_trim(v))) v else NA_character_
  })
  names(out) <- langs
  if (!lss_any_present(out)) return(NULL)
  out
}

#' The default values of the options of a multiple choice, per language
#'
#' The editor of LimeSurvey offers, for each option of a multiple choice,
#' no value or `Y`, checked (`getDefaultValues()`,
#' `application/controllers/QuestionAdministrationController.php`). In
#' each language: `sprintf(chrome$default_checked_fmt, <codes>)`, the codes
#' of the options whose default is `Y` (`lss_item_default()`) joined by
#' ", ", then one line per option with another value,
#' `sprintf(chrome$filter_level_fmt, <code>, <value as stored>)`, the lines
#' joined by a line break.
#'
#' @return A list named by `langs`, a text or `NA` in each, or `NULL` when
#'   no option has a default.
#' @keywords internal
#' @noRd
lss_default_options_text <- function(q, langs, base, chrome) {
  vals <- lapply(q$subquestions, function(s) {
    lss_item_default(q, langs, base, sq = s)
  })
  codes <- vapply(q$subquestions, function(s) as.character(s$code), "")
  out <- lapply(langs, function(lg) {
    v <- vapply(vals, function(x) if (is.null(x)) NA_character_ else x[[lg]], "")
    yes <- !is.na(v) & v == "Y"
    set <- !is.na(v) & !yes
    lines <- c(
      if (any(yes)) {
        sprintf(chrome$default_checked_fmt, paste(codes[yes], collapse = ", "))
      },
      sprintf(chrome$filter_level_fmt, codes[set], v[set])
    )
    if (length(lines)) paste(lines, collapse = "\n") else NA_character_
  })
  names(out) <- langs
  if (!lss_any_present(out)) return(NULL)
  out
}

#' The "Default value" row of an item, for the cards and the table
#'
#' Labelled `item_default`, `kind = "default"`, its `texts` the values of
#' `lss_item_default()` for the item (`sq`, `other` as there), or, for a
#' multiple choice itself (`M`, `P`, no `sq`), the text of
#' `lss_default_options_text()`. `plain = TRUE`: each layout prints a text
#' as stored, in the body face, upright, in the text colour, never read as
#' HTML, and the empty marker for a language without one. `span_note` is
#' `TRUE` when every language has the same text: the language columns are
#' merged. `NULL` when the item has no default.
#'
#' @keywords internal
#' @noRd
lss_default_row <- function(q, langs, theme, base, sq = NULL, other = FALSE) {
  options <- is.null(sq) && !isTRUE(other) && length(q$type) == 1L &&
    q$type %in% c("M", "P")
  texts <- if (options) {
    lss_default_options_text(q, langs, base, theme$chrome)
  } else {
    lss_item_default(q, langs, base, sq = sq, other = other)
  }
  if (is.null(texts)) return(NULL)
  vals <- unlist(texts)
  list(
    label = theme$chrome$item_default,
    texts = texts,
    kind = "default",
    size = theme$size_meta,
    plain = TRUE,
    span_note = !anyNA(vals) && length(unique(vals)) == 1L,
    # The text of the options of a multiple choice is a chrome sentence.
    chrome_note = options
  )
}
