#' Convert a `.docx` to `.pdf` locally (internal)
#'
#' Internal `.docx` -> `.pdf` converter used by the `.pdf` branch of
#' [render_documentation()], [render_questionnaire()] and
#' [render_audit()]. Calls LibreOffice headless, in a user profile of its
#' own (`lss_soffice_args()`). All processing stays on the user's
#' machine: no upload, no network call.
#'
#' @keywords internal
#' @noRd
.docx_to_pdf <- function(docx, pdf) {
  if (!is.character(docx) || length(docx) != 1L || is.na(docx) || !file.exists(docx)) {
    lssdoc_abort(
      "{.arg docx} must point to an existing {.file .docx} file.",
      class = "lssdoc_bad_input"
    )
  }
  if (!is.character(pdf) || length(pdf) != 1L || is.na(pdf)) {
    lssdoc_abort(
      "{.arg pdf} must be a single file path.",
      class = "lssdoc_bad_output"
    )
  }
  # nocov start
  # LibreOffice-dependent conversion: not exercised in CI/coverage
  # environments that have no `soffice` (tested locally where it is
  # installed). The argument validation above stays covered, and so do
  # the arguments of the command (`lss_soffice_args()`).
  soffice <- lss_find_soffice()
  if (is.null(soffice)) {
    lssdoc_abort(
      c(
        "Converting to PDF requires LibreOffice installed locally.",
        "i" = "Install LibreOffice from {.url https://www.libreoffice.org/}, then retry.",
        "i" = "All processing stays on your machine."
      ),
      class = "lssdoc_missing_soffice"
    )
  }

  outdir <- normalizePath(dirname(pdf), mustWork = FALSE)
  if (!dir.exists(outdir)) {
    dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
  }
  # With the default profile, soffice hands the job over to a LibreOffice
  # already running, and the export takes the PDF options saved in that
  # profile, such as the last ones chosen in the export dialog. A new
  # profile starts an instance of its own, with the default options, for
  # about four seconds more per conversion.
  profile <- tempfile("lssdoc-soffice-")
  dir.create(profile)
  on.exit(unlink(profile, recursive = TRUE), add = TRUE)
  status <- suppressWarnings(system2(
    soffice,
    lss_soffice_args(
      docx = normalizePath(docx),
      outdir = outdir,
      profile = normalizePath(profile, winslash = "/")
    ),
    stdout = FALSE, stderr = FALSE
  ))
  produced <- file.path(
    outdir,
    paste0(tools::file_path_sans_ext(basename(docx)), ".pdf")
  )
  if (!file.exists(produced)) {
    lssdoc_abort(
      c(
        "LibreOffice did not produce a PDF (exit status {status}).",
        "i" = "Try opening the document in LibreOffice and exporting to PDF manually."
      ),
      class = "lssdoc_pdf_conversion_failed"
    )
  }
  if (!identical(normalizePath(produced, mustWork = FALSE),
                 normalizePath(pdf, mustWork = FALSE))) {
    if (file.exists(pdf)) file.remove(pdf)
    file.rename(produced, pdf)
  }
  invisible(pdf)
  # nocov end
}

#' The arguments of a headless LibreOffice conversion
#'
#' `-env:UserInstallation` gives LibreOffice the folder `profile` as its
#' user profile, so the conversion runs in an instance of its own, with
#' the default PDF options, even when LibreOffice is open. `system2()` does not quote its arguments:
#' every path is quoted, since a folder name can hold a space. A folder
#' that ends with a separator, such as a drive root `C:\`, takes a final
#' `.`, or its backslash would escape the closing quote on Windows.
#'
#' @param docx,outdir Paths of the document and of the folder that
#'   receives the PDF.
#' @param profile Path of the profile folder, with forward slashes.
#' @return A character vector for `system2(args = )`.
#' @keywords internal
#' @noRd
lss_soffice_args <- function(docx, outdir, profile) {
  if (grepl("[\\\\/]$", outdir)) outdir <- paste0(outdir, ".")
  c(
    shQuote(paste0("-env:UserInstallation=", lss_file_url(profile))),
    "--headless", "--norestore",
    "--convert-to", "pdf",
    "--outdir", shQuote(outdir),
    shQuote(docx)
  )
}

#' A local path as a `file://` URL
#'
#' Percent-encodes the UTF-8 bytes of every character but the letters,
#' the digits, `-._~`, the slash and the colon. `C:/Users/Jean Dupont`
#' gives `file:///C:/Users/Jean%20Dupont`, `/tmp/x` gives `file:///tmp/x`.
#'
#' @param path A path with forward slashes.
#' @keywords internal
#' @noRd
lss_file_url <- function(path) {
  url <- utils::URLencode(enc2utf8(path), reserved = TRUE, repeated = TRUE)
  url <- gsub("%2F", "/", url, fixed = TRUE)
  url <- gsub("%3A", ":", url, fixed = TRUE)
  paste0("file://", if (!startsWith(url, "/")) "/", url)
}

#' Locate the LibreOffice `soffice` executable
#' @keywords internal
#' @noRd
lss_find_soffice <- function() {
  # nocov start
  on_path <- Sys.which("soffice")
  candidates <- c(
    if (nzchar(on_path)) on_path,
    "C:/Program Files/LibreOffice/program/soffice.exe",
    "C:/Program Files (x86)/LibreOffice/program/soffice.exe",
    "/usr/bin/soffice",
    "/usr/local/bin/soffice",
    "/Applications/LibreOffice.app/Contents/MacOS/soffice"
  )
  ok <- candidates[file.exists(candidates)]
  if (length(ok) == 0L) NULL else ok[1]
  # nocov end
}
