# ==================================================
# build_pkgdown_site.R
# Build the pkgdown site and remove internal dev docs
# ==================================================

# --- preflight ---------------------------------------------------------------

if (!file.exists("DESCRIPTION") || !file.exists("_pkgdown.yml")) {
  stop(
    "build_pkgdown_site.R must be sourced from the package root. ",
    "Current working directory: ",
    getwd(),
    call. = FALSE
  )
}

for (pkg in c("pkgdown", "jsonlite")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("Package '", pkg, "' is required.", call. = FALSE)
  }
}

# `development: mode: auto` (_pkgdown.yml) builds a development version
# (x.y.z.9000) under docs/dev/ and a release at the root of docs/. Every
# file this script adds or cleans goes where pkgdown writes the site, so
# the forms offered on each site are the ones its own reader expects: a
# user of the CRAN release must never download a form of a later version.
site_root <- "docs"
docs_dir <- pkgdown::as_pkgdown(".")$dst_path

internal_pages <- c("AGENTS", "CLAUDE", "SPEC")
legacy_pages <- character(0)
generated_reference_artifacts <- character(0)

internal_pattern <- paste(internal_pages, collapse = "|")
# `legacy_pattern` may be empty; use a sentinel that cannot match a
# real URL so the alternation `internal|legacy` keeps the same shape
# regardless of whether the legacy list is populated.
legacy_pattern <- if (length(legacy_pages) > 0L) {
  paste(legacy_pages, collapse = "|")
} else {
  "__lssdoc_no_legacy_pages__"
}

# --- helpers -----------------------------------------------------------------

remove_files <- function(paths) {
  existing <- paths[file.exists(paths)]
  if (length(existing)) {
    unlink(existing)
  }
  invisible(existing)
}

page_variants <- function(pages, dir = docs_dir) {
  as.vector(outer(file.path(dir, pages), c(".html", ".md"), paste0))
}

clean_sitemap <- function(sitemap = file.path(docs_dir, "sitemap.xml")) {
  if (!file.exists(sitemap)) {
    return(invisible(FALSE))
  }

  lines <- readLines(sitemap, warn = FALSE, encoding = "UTF-8")
  drop <- grepl(
    paste0(
      "/(",
      internal_pattern,
      "|",
      legacy_pattern,
      ")\\.(html|md)</loc>"
    ),
    lines
  )
  if (!any(drop)) {
    return(invisible(FALSE))
  }

  writeLines(lines[!drop], sitemap, useBytes = TRUE)
  invisible(TRUE)
}

clean_search_index <- function(
  search_index = file.path(docs_dir, "search.json")
) {
  if (!file.exists(search_index)) {
    return(invisible(FALSE))
  }

  entries <- jsonlite::fromJSON(search_index, simplifyVector = FALSE)
  internal_re <- paste0("/(", internal_pattern, ")\\.(html|md)$")
  legacy_re <- paste0(
    "^https://amaltawfik\\.github\\.io/lssdoc/",
    "(",
    legacy_pattern,
    ")\\.(html|md)$"
  )

  keep <- function(entry) {
    path <- entry$path
    if (!is.character(path) || length(path) != 1) {
      return(TRUE)
    }
    !grepl(internal_re, path) && !grepl(legacy_re, path)
  }

  filtered <- Filter(keep, entries)
  if (length(filtered) == length(entries)) {
    return(invisible(FALSE))
  }

  json <- jsonlite::toJSON(
    filtered,
    auto_unbox = TRUE,
    null = "null",
    force = TRUE
  )
  writeLines(json, search_index, useBytes = TRUE)
  invisible(TRUE)
}

fix_html_encoding_artifacts <- function(dir = docs_dir) {
  html_files <- list.files(
    dir,
    pattern = "\\.html$",
    recursive = TRUE,
    full.names = TRUE
  )

  changed <- character(0)
  for (path in html_files) {
    lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
    new_lines <- gsub(
      'type="”image/svg+xml”"',
      'type="image/svg+xml"',
      lines,
      fixed = TRUE
    )
    if (!identical(lines, new_lines)) {
      writeLines(new_lines, path, useBytes = TRUE)
      changed <- c(changed, path)
    }
  }

  invisible(changed)
}

# --- build -------------------------------------------------------------------
# Any error here propagates and cleanup below will not run on a partial site.

pkgdown::build_site()

# --- disable Jekyll on GitHub Pages ------------------------------------------
# GitHub Pages serves this branch with the legacy (Jekyll) builder. Without a
# `.nojekyll` marker, Jekyll runs its Liquid parser over the static pkgdown
# output and crashes on literal `{{ ... }}` sequences -- e.g. the BibTeX form
# of the citation, which contains `{{lssdoc}`. pkgdown normally writes this
# file; we force it so the deployed site always serves as-is.
# The marker belongs at the root of the published branch, whichever
# site this build writes.
nojekyll <- file.path(site_root, ".nojekyll")
if (!file.exists(nojekyll)) {
  file.create(nojekyll)
}

# --- downloadable rendered examples ------------------------------------------
# Render the bundled demo survey to .docx and drop the files into the built
# site so the Get Started article and the README can offer a "download the
# full rendered output" link. These binaries live ONLY in the deployed site:
# never committed to git (`*.docx` is .gitignore'd) and never shipped to CRAN
# (`docs/` and `pkgdown/` are .Rbuildignore'd). They are regenerated on every
# site build, so they cannot drift from the current renderer.

rendered_examples <- character(0)
form_templates <- character(0)
if (requireNamespace("officer", quietly = TRUE) &&
    requireNamespace("flextable", quietly = TRUE) &&
    requireNamespace("pkgload", quietly = TRUE)) {
  pkgload::load_all(".", quiet = TRUE, export_all = FALSE)
  demo <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  if (nzchar(demo)) {
    langs <- c("en", "de", "es", "fr")
    targets <- c(
      cards = file.path(docs_dir, "demo_survey-cards.docx"),
      table = file.path(docs_dir, "demo_survey-table.docx")
    )
    for (tmpl in names(targets)) {
      lssdoc::render_documentation(
        demo, targets[[tmpl]],
        template = tmpl, languages = langs, chrome_lang = "en"
      )
    }
    rendered_examples <- targets[file.exists(targets)]
  }

  # --- downloadable blank authoring forms ------------------------------------
  # A questionnaire author who does not use R can download a blank Word form
  # here, fill it in, and hand it back to someone who runs read_form_docx().
  # Same rule as the rendered examples above: generated at site-build time,
  # never committed, never shipped to CRAN. Each form carries the
  # template-version marker of the package that built the site, so what the
  # website offers is always what this version's reader expects.
  # The types a real questionnaire almost always needs, in the order an
  # author meets them: a single choice, a multiple choice, a yes/no, a
  # Likert grid, free text, a number, a date, and a text-only block.
  starter_kinds <- c("single", "multiple", "yesno", "array", "text",
                     "numeric", "date", "display")
  form_langs <- c("en", "fr", "de", "es", "it")
  form_targets <- stats::setNames(
    file.path(docs_dir, sprintf("lssdoc-form-%s.docx", form_langs)),
    form_langs
  )
  for (lang in form_langs) {
    lssdoc::lss_template_docx(
      form_targets[[lang]], lang = lang, kinds = starter_kinds
    )
  }
  # The long form: one example question for every supported type, so the
  # author can see every field a type carries and delete what they do not
  # need. `kinds` is left at its default, which is the whole table. Offered
  # in every interface language too: an author who fills the short form in
  # their own language should not have to read the long one in English.
  all_targets <- stats::setNames(
    file.path(docs_dir, sprintf("lssdoc-form-all-types-%s.docx", form_langs)),
    paste("all types", form_langs)
  )
  for (k in seq_along(form_langs)) {
    lssdoc::lss_template_docx(all_targets[[k]], lang = form_langs[[k]])
  }
  form_targets <- c(form_targets, all_targets)
  form_templates <- form_targets[file.exists(form_targets)]
}

# --- post-build cleanup ------------------------------------------------------

removed_internal <- remove_files(page_variants(internal_pages))
removed_legacy <- remove_files(page_variants(legacy_pages))
removed_artifacts <- remove_files(
  file.path(docs_dir, generated_reference_artifacts)
)

clean_sitemap()
clean_search_index()
fixed_html <- fix_html_encoding_artifacts()

# --- report ------------------------------------------------------------------

report <- function(label, files) {
  if (!length(files)) {
    return(invisible())
  }
  message(label, " in ", docs_dir, ": ", paste(basename(files), collapse = ", "))
}

report("Removed internal pkgdown pages", removed_internal)
report("Removed legacy pkgdown pages", removed_legacy)
report("Removed generated reference artifacts", removed_artifacts)
report("Fixed HTML encoding artifacts", fixed_html)
report("Rendered downloadable examples", rendered_examples)
report("Rendered blank authoring forms", form_templates)
