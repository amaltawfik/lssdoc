# Write a document that uses everything docx_write() handles, and validate
# it against the ECMA-376 schema (validate_docx.R, next to this file).
#
# From the repository root:
#   Rscript dev/native-writers/sink_docx.R out.docx
# prints the parts of the file and "OK" or the errors of the schema, and
# exits with status 1 when the file does not pass. Open the file in Word
# and in LibreOffice to see it: a logo, a table of contents with page
# numbers, a running header from page 2 on, links, a line break, tabs with
# and without a leader, a paragraph written right to left.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) {
  stop("Usage: Rscript dev/native-writers/sink_docx.R out.docx")
}
devtools::load_all(quiet = TRUE)
source("dev/native-writers/validate_docx.R")

primary <- "#133B52"
accent <- "#3A7C8C"
muted <- "#6E6E6E"
note <- "#5B5B5B"

styles <- list(
  doc_style(
    "lssdocQuestionGroup",
    "Question group",
    level = 1,
    par = list(
      space_before = 16,
      space_after = 3,
      keep_next = TRUE,
      rule_below = doc_rule(1, primary)
    ),
    run = list(bold = TRUE, size = 13, color = primary)
  ),
  doc_style(
    "lssdocNote",
    "Survey note",
    based_on = "lssdocQuestionGroup",
    run = list(
      bold = FALSE,
      italic = TRUE,
      size = 9,
      color = note,
      font = "body"
    )
  )
)

small <- function(text, ...) doc_text(text, size = 8, color = muted, ...)

footer <- list(doc_par(
  list(
    small("A survey & its <questions>"),
    doc_tab(),
    doc_field("page", size = 8, color = muted),
    small("/"),
    doc_field("pages", size = 8, color = muted)
  ),
  tabs = list(doc_tabstop("end", "right"))
))

header <- list(doc_par(
  doc_field("running", style = "lssdocQuestionGroup", size = 8, color = muted),
  align = "right"
))

toc <- function(name, target, range = NULL) {
  doc_par(
    list(
      doc_ref(target, doc_text(name, color = accent)),
      if (!is.null(range)) list(doc_tab(), small(range)),
      doc_tab(),
      doc_field(
        "pageref",
        target = target,
        size = 8,
        color = muted,
        noproof = TRUE
      )
    ),
    space_before = 1,
    space_after = 1,
    keep_lines = TRUE,
    hyphenate = FALSE,
    tabs = c(
      if (!is.null(range)) list(doc_tabstop(200)),
      list(doc_tabstop("end", "right", "dot"))
    )
  )
}

question <- function(n, text, code) {
  doc_par(
    list(
      doc_text(n, bold = TRUE, color = primary),
      doc_tab(),
      text,
      doc_text(
        paste0("  ", code),
        size = 8,
        color = muted,
        font = "code",
        noproof = TRUE
      )
    ),
    space_before = 8,
    space_after = 1,
    indent = 28,
    hanging = 28,
    keep_next = TRUE,
    keep_lines = TRUE,
    hyphenate = FALSE
  )
}

option <- function(code, text, last = FALSE) {
  doc_par(
    list(small(code), doc_tab(), doc_text(text, size = 9)),
    indent = 49,
    hanging = 21,
    keep_next = if (!last) TRUE,
    keep_lines = TRUE,
    hyphenate = FALSE
  )
}

long <- paste(
  rep(
    "Fiktiver LimeSurvey-Fragebogen zum Testen der Dokumentation, mit Bedingungen, Quoten und Kodierungsoptionen.",
    6
  ),
  collapse = " "
)

blocks <- list(
  doc_par(doc_image("man/figures/logo.png", 54, 54), space_after = 6),
  doc_par(
    doc_text(
      "A survey & its <questions>",
      bold = TRUE,
      size = 16,
      color = primary
    ),
    space_after = 2
  ),
  doc_par(
    doc_text("Questionnaire", size = 11, color = primary, lang = "fr-FR"),
    space_after = 6
  ),
  doc_par(
    doc_text("Contents", bold = TRUE, color = primary),
    space_before = 8,
    space_after = 2
  ),
  toc("Welcome", "lssdoc_section_welcome"),
  toc("Profile \"A\" & more", "lssdoc_group_1", "questions 1 to 2"),
  toc("Right to left", "lssdoc_group_2", "question 3"),
  doc_par(
    "Welcome",
    style = "lssdocQuestionGroup",
    id = "lssdoc_section_welcome",
    keep_lines = TRUE,
    hyphenate = FALSE
  ),
  doc_par(
    list(
      small("text", lang = "fr-FR"),
      doc_tab(),
      doc_text(long, color = note)
    ),
    align = "justify",
    space_before = 8,
    space_after = 1,
    indent = 28,
    hanging = 28,
    hyphenate = TRUE
  ),
  doc_par("A note in a style based on another.", style = "lssdocNote"),
  doc_space(12),
  doc_par(
    list(
      "Plain text with a link: ",
      doc_link(
        "https://example.org/a?b=1&c=\"2\"",
        doc_text("example.org", color = accent, underline = TRUE)
      ),
      ", a line break",
      doc_break(),
      "then x",
      doc_text("2", vert = "super"),
      " and H",
      doc_text("2", vert = "sub"),
      "O, ",
      doc_text("italic", italic = TRUE),
      ", ",
      doc_text("not bold", bold = FALSE),
      ", caf\u00e9 \u4e2d\u6587 \U0001F600."
    )
  ),
  doc_page_break(),
  doc_par(
    "Profile \"A\" & more",
    style = "lssdocQuestionGroup",
    id = "lssdoc_group_1",
    keep_lines = TRUE,
    hyphenate = FALSE
  ),
  question("1", "Which role describes you best?", "role"),
  option("ST", "Student"),
  option("TE", "Teacher"),
  option("OT", "Other", last = TRUE),
  question("2", "How old are you?", "age"),
  doc_par(
    list(
      doc_text("Answer: ", italic = TRUE, size = 9, color = note),
      doc_text("[number]", italic = TRUE, size = 9, color = note),
      doc_text(" years", italic = TRUE, size = 9, color = note)
    ),
    indent = 28,
    keep_lines = TRUE,
    hyphenate = FALSE
  ),
  doc_page_break(),
  doc_space(6),
  doc_par(
    "Right to left",
    style = "lssdocQuestionGroup",
    id = "lssdoc_group_2",
    keep_lines = TRUE,
    hyphenate = FALSE
  ),
  doc_par(
    list(
      doc_text(
        "\u0645\u0627 \u0647\u0648 \u0639\u0645\u0631\u0643\u061f (Q3)",
        lang = "ar"
      ),
      doc_text(" [mandatory]", size = 8, color = muted)
    ),
    dir = "rtl",
    indent = 28
  ),
  doc_par(
    doc_text(
      "\u0645\u0627 \u0647\u0648 \u0639\u0645\u0631\u0643\u061f",
      lang = "ar"
    ),
    dir = "rtl",
    align = "left"
  ),
  doc_par(
    doc_text(
      "\u0645\u0627 \u0647\u0648 \u0639\u0645\u0631\u0643\u061f",
      lang = "ar"
    ),
    dir = "rtl",
    align = "right"
  ),
  doc_par("Left by default."),
  doc_par("Centered.", align = "center"),
  doc_par("To the right.", align = "right")
)

doc <- doc_document(
  blocks = blocks,
  page = doc_page(
    width = 595.276,
    height = 841.89,
    margin = doc_in(c(1, 0.98, 1, 0.98)),
    header = doc_in(0.4),
    footer = doc_in(0.4)
  ),
  defaults = list(
    font_body = "Calibri",
    font_code = "Consolas",
    size = 10,
    color = "#222222"
  ),
  meta = list(
    title = "A survey & its <questions>",
    subject = "Questionnaire",
    author = "lssdoc",
    lang = "en-GB",
    custom = c(
      "lssdoc-template-version" = "2",
      "lssdoc \"chrome\"" = "fr & <en>"
    )
  ),
  styles = styles,
  header = header,
  footer = footer,
  header_first = list(),
  settings = list(hyphenate = TRUE, update_fields = TRUE)
)

docx_write(doc, args[1])
cat(names(docx_parts(doc)), sep = "\n")
errors <- validate_docx(args[1])
if (nrow(errors) == 0L) {
  cat("OK\n")
} else {
  print(errors[, c("part", "message")])
  quit(status = 1L)
}
