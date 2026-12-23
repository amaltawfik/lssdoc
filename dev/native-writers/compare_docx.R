# compare_docx.R - check that a .docx renders like another one, through
# Microsoft Word.
#
# Usage, from the repo root:
#   Rscript dev/native-writers/compare_docx.R old.docx new.docx outdir
#   Rscript dev/native-writers/compare_docx.R --render file.docx outdir
#
# Compare mode converts both files to PDF with Word (word_pdf.ps1, next to
# this script), renders each page to PNG and extracts its text, then
# compares the two documents page by page: page count, text of each page,
# share of pixels that differ. It prints a short report and writes into
# outdir:
#   old.pdf, new.pdf               the two PDFs made by Word
#   old-page-01.png, .txt ...      one PNG and one text per page
#   new-page-01.png, .txt ...
#   sidebyside-page-01.png ...     for each page that differs: old left,
#                                  new right
#   report.txt                     the printed report
# Exit status: 0 when the documents render alike, 1 when they differ,
# 2 on error.
#
# Render mode only converts and renders one file: <name>.pdf,
# <name>-page-01.png and <name>-page-01.txt ... in outdir, for a visual
# check.
#
# A pixel counts as different when one of its channels differs by more
# than PIXEL_TOL (on a 0-255 scale), which ignores faint anti-aliasing
# noise. Pages are rendered at DPI dots per inch.
#
# Needs Windows, Microsoft Word, and the R packages pdftools, png and
# magick. Word is driven only through a hidden instance that word_pdf.ps1
# starts and stops itself, under a time limit.

DPI <- 100
PIXEL_TOL <- 16
WORD_TIMEOUT_SEC <- 120

for (pkg in c("pdftools", "png", "magick")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("R package '", pkg, "' is needed.", call. = FALSE)
  }
}

script_dir <- function() {
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(file_arg) == 0) {
    return(file.path("dev", "native-writers"))
  }
  dirname(normalizePath(sub("^--file=", "", file_arg[1])))
}

fail <- function(...) {
  message("Error: ", ...)
  quit(status = 2, save = "no")
}

# Convert .docx files to PDF through Word; returns the page counts Word
# reports.
word_to_pdf <- function(docx, pdf) {
  ps1 <- file.path(script_dir(), "word_pdf.ps1")
  if (!file.exists(ps1)) {
    fail("cannot find ", ps1)
  }
  args <- c(
    "-NoProfile",
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    shQuote(normalizePath(ps1, winslash = "\\"), type = "cmd"),
    "-Docx",
    shQuote(paste(docx, collapse = "|"), type = "cmd"),
    "-Pdf",
    shQuote(paste(pdf, collapse = "|"), type = "cmd"),
    "-TimeoutSec",
    WORD_TIMEOUT_SEC
  )
  t0 <- Sys.time()
  out <- suppressWarnings(
    system2("powershell", args, stdout = TRUE, stderr = TRUE)
  )
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  ok <- grepl("^OK\t", out)
  if (sum(ok) != length(docx) || any(!file.exists(pdf))) {
    fail("Word conversion failed:\n", paste(out, collapse = "\n"))
  }
  cat(sprintf(
    "Word: %d file(s) converted in %.0f s\n",
    length(docx),
    secs
  ))
  out[ok] |> strsplit("\t") |> vapply(\(x) as.integer(x[2]), integer(1))
}

# One PNG and one text file per page; returns the PNG paths.
render_pdf <- function(pdf, outdir, prefix) {
  n <- pdftools::pdf_info(pdf)$pages
  stem <- file.path(outdir, sprintf("%s-page-%02d", prefix, seq_len(n)))
  png_files <- paste0(stem, ".png")
  pdftools::pdf_convert(
    pdf,
    format = "png",
    dpi = DPI,
    filenames = png_files,
    verbose = FALSE
  )
  texts <- pdftools::pdf_text(pdf)
  for (i in seq_len(n)) {
    con <- file(paste0(stem[i], ".txt"), open = "w", encoding = "UTF-8")
    writeLines(texts[i], con)
    close(con)
  }
  list(png = png_files, text = texts)
}

# Share of pixels that differ; pages of different sizes are padded with
# white to the larger size.
pixel_diff_share <- function(png_a, png_b) {
  a <- png::readPNG(png_a)
  b <- png::readPNG(png_b)
  pad <- function(x, h, w) {
    x <- x[,, 1:3, drop = FALSE]
    out <- array(1, c(h, w, 3))
    out[seq_len(dim(x)[1]), seq_len(dim(x)[2]), ] <- x
    out
  }
  h <- max(dim(a)[1], dim(b)[1])
  w <- max(dim(a)[2], dim(b)[2])
  delta <- abs(pad(a, h, w) - pad(b, h, w))
  differs <- pmax(delta[,, 1], delta[,, 2], delta[,, 3]) > PIXEL_TOL / 255
  list(share = mean(differs), same_size = identical(dim(a), dim(b)))
}

side_by_side <- function(png_a, png_b, file) {
  blank <- function() magick::image_blank(100, 100, "white")
  img_a <- if (is.na(png_a)) blank() else magick::image_read(png_a)
  img_b <- if (is.na(png_b)) blank() else magick::image_read(png_b)
  c(img_a, img_b) |>
    magick::image_border("grey50", "4x4") |>
    magick::image_append() |>
    magick::image_write(file, format = "png")
}

squish <- function(x) gsub("\\s+", " ", trimws(x))

# Remove page files left by an earlier run, so that none is mistaken for a
# page of this one.
clear_pages <- function(outdir, prefixes) {
  pattern <- sprintf(
    "^(%s)-page-[0-9]+\\.(png|txt)$",
    paste(prefixes, collapse = "|")
  )
  unlink(list.files(outdir, pattern = pattern, full.names = TRUE))
}

run_render <- function(docx, outdir) {
  name <- tools::file_path_sans_ext(basename(docx))
  pdf <- file.path(outdir, paste0(name, ".pdf"))
  clear_pages(outdir, name)
  word_pages <- word_to_pdf(docx, pdf)
  r <- render_pdf(pdf, outdir, name)
  cat(sprintf(
    "%s: %d page(s) (Word counts %d)\n",
    basename(docx),
    length(r$png),
    word_pages
  ))
  cat("PDF, page PNGs and page texts in", normalizePath(outdir), "\n")
  invisible(0)
}

run_compare <- function(old, new, outdir) {
  pdf <- file.path(outdir, c("old.pdf", "new.pdf"))
  clear_pages(outdir, c("old", "new", "sidebyside"))
  word_to_pdf(c(old, new), pdf)
  r_old <- render_pdf(pdf[1], outdir, "old")
  r_new <- render_pdf(pdf[2], outdir, "new")
  n_old <- length(r_old$png)
  n_new <- length(r_new$png)
  lines <- c(
    sprintf("old: %s (%d pages)", old, n_old),
    sprintf("new: %s (%d pages)", new, n_new),
    if (n_old == n_new) "page count: same" else "page count: DIFFERENT",
    "",
    sprintf("%-6s %-22s %s", "page", "text", "pixels differing")
  )
  n_diff <- 0
  for (i in seq_len(max(n_old, n_new))) {
    if (i > n_old || i > n_new) {
      side <- if (i > n_old) "new" else "old"
      row <- sprintf("%-6d only in %s", i, side)
      differs <- TRUE
    } else {
      t_old <- r_old$text[i]
      t_new <- r_new$text[i]
      text <- if (identical(t_old, t_new)) {
        "identical"
      } else if (identical(squish(t_old), squish(t_new))) {
        "same but spacing"
      } else {
        "DIFFERENT"
      }
      px <- pixel_diff_share(r_old$png[i], r_new$png[i])
      size <- if (px$same_size) "" else " (page size differs)"
      row <- sprintf(
        "%-6d %-22s %.4f%%%s",
        i,
        text,
        100 * px$share,
        size
      )
      differs <- text != "identical" || px$share > 0 || !px$same_size
    }
    if (differs) {
      n_diff <- n_diff + 1
      side_by_side(
        r_old$png[i],
        r_new$png[i],
        file.path(outdir, sprintf("sidebyside-page-%02d.png", i))
      )
    }
    lines <- c(lines, row)
  }
  verdict <- if (n_diff == 0 && n_old == n_new) {
    "RESULT: no difference"
  } else {
    sprintf(
      "RESULT: %d page(s) differ; side-by-side PNGs in %s",
      n_diff,
      normalizePath(outdir)
    )
  }
  lines <- c(lines, "", verdict)
  writeLines(lines)
  writeLines(lines, file.path(outdir, "report.txt"))
  invisible(if (n_diff == 0 && n_old == n_new) 0 else 1)
}

main <- function(args) {
  usage <- paste(
    "Usage:",
    "  Rscript dev/native-writers/compare_docx.R old.docx new.docx outdir",
    "  Rscript dev/native-writers/compare_docx.R --render file.docx outdir",
    sep = "\n"
  )
  if (length(args) != 3) {
    fail("three arguments expected.\n", usage)
  }
  render <- args[1] == "--render"
  docx <- if (render) args[2] else args[1:2]
  outdir <- args[3]
  missing <- docx[!file.exists(docx)]
  if (length(missing) > 0) {
    fail("file not found: ", paste(missing, collapse = ", "))
  }
  docx <- normalizePath(docx, winslash = "\\")
  dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
  outdir <- normalizePath(outdir, winslash = "\\")
  if (render) {
    run_render(docx, outdir)
  } else {
    run_compare(docx[1], docx[2], outdir)
  }
}

status <- main(commandArgs(trailingOnly = TRUE))
quit(status = status, save = "no")
