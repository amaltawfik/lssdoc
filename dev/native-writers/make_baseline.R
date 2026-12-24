# Baseline documents of the working tree, to compare two versions of
# lssdoc with parity_docx.R or compare_docx.R. Run from the repository
# root.
devtools::load_all(quiet = TRUE)

out_dir <- "dev/examples/native-writers/baseline"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
commit <- tryCatch(
  system("git rev-parse --short HEAD", intern = TRUE),
  error = function(e) NA_character_
)

demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
audit <- system.file("extdata", "audit_demo.lss", package = "lssdoc")
d <- read_lss(demo)
a <- read_lss(audit)
d_base <- d$base_language
d_langs <- c(d_base, setdiff(as.character(d$languages), d_base))
a_base <- a$base_language
cat("demo languages:", d_langs, "\n")

only <- commandArgs(trailingOnly = TRUE)
jobs <- list()
job <- function(file, expr) {
  jobs[[length(jobs) + 1L]] <<- list(file = file, expr = substitute(expr))
}
f <- function(name) file.path(out_dir, name)

job(
  "demo_doc_cards_4lang.docx",
  render_documentation(
    d,
    f("demo_doc_cards_4lang.docx"),
    languages = d_langs,
    template = "cards"
  )
)
job(
  "demo_doc_cards_2lang.docx",
  render_documentation(
    d,
    f("demo_doc_cards_2lang.docx"),
    languages = d_langs[1:2],
    template = "cards"
  )
)
job(
  "demo_doc_cards_1lang.docx",
  render_documentation(
    d,
    f("demo_doc_cards_1lang.docx"),
    languages = d_base,
    template = "cards"
  )
)
job(
  "demo_doc_table_4lang.docx",
  render_documentation(
    d,
    f("demo_doc_table_4lang.docx"),
    languages = d_langs,
    template = "table"
  )
)
job(
  "demo_doc_table_1lang.docx",
  render_documentation(
    d,
    f("demo_doc_table_1lang.docx"),
    languages = d_base,
    template = "table"
  )
)
for (lg in d_langs) {
  nm <- sprintf("demo_questionnaire_%s.docx", lg)
  jobs[[length(jobs) + 1L]] <- list(
    file = nm,
    expr = bquote(render_questionnaire(d, f(.(nm)), language = .(lg)))
  )
}
job("demo_audit.docx", render_audit(d, f("demo_audit.docx")))
job("demo_form.docx", write_form_docx(d, f("demo_form.docx")))
job(
  "template_form_default.docx",
  lss_template_docx(f("template_form_default.docx"))
)
job(
  "audit_doc_cards.docx",
  render_documentation(a, f("audit_doc_cards.docx"), template = "cards")
)
job(
  "audit_doc_table.docx",
  render_documentation(a, f("audit_doc_table.docx"), template = "table")
)
job("audit_audit.docx", render_audit(a, f("audit_audit.docx")))
job(
  "audit_questionnaire_base.docx",
  render_questionnaire(a, f("audit_questionnaire_base.docx"), language = a_base)
)

if (length(only)) {
  jobs <- Filter(function(j) j$file %in% only, jobs)
}

man_path <- file.path(out_dir, "manifest.csv")
old <- if (length(only) && file.exists(man_path)) {
  utils::read.csv(man_path, stringsAsFactors = FALSE)
} else {
  NULL
}

rows <- lapply(jobs, function(j) {
  cat("==>", j$file, "\n")
  docx <- f(j$file)
  err <- NA_character_
  t_render <- NA_real_
  t_pdf <- NA_real_
  t_render <- tryCatch(
    system.time(eval(j$expr))[["elapsed"]],
    error = function(e) {
      err <<- paste("render:", conditionMessage(e))
      NA_real_
    }
  )
  if (file.exists(docx)) {
    pdf <- sub("\\.docx$", ".pdf", docx)
    t_pdf <- tryCatch(
      system.time(.docx_to_pdf(docx, pdf))[["elapsed"]],
      error = function(e) {
        err <<- paste(
          c(na.omit(err), paste("pdf:", conditionMessage(e))),
          collapse = " / "
        )
        NA_real_
      }
    )
  }
  data.frame(
    file = j$file,
    call = paste(deparse(j$expr, width.cutoff = 500L), collapse = " "),
    render_s = round(t_render, 2),
    pdf_s = round(t_pdf, 2),
    docx_bytes = if (file.exists(docx)) file.size(docx) else NA_real_,
    commit = commit,
    error = err,
    stringsAsFactors = FALSE
  )
})
man <- do.call(rbind, rows)
if (!is.null(old)) {
  man <- rbind(old[!old$file %in% man$file, ], man)
}
utils::write.csv(man, man_path, row.names = FALSE)
print(man[, c("file", "render_s", "pdf_s", "docx_bytes", "error")])
