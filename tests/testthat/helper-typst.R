# A machine without the fonts of the fixture warns about them.
quiet_fonts <- function(expr) {
  withCallingHandlers(
    expr,
    lssdoc_missing_font = function(w) invokeRestart("muffleWarning")
  )
}

skip_if_no_typst <- function() {
  skip_on_cran()
  found <- tryCatch(typst_find(), lssdoc_missing_typst = function(e) NULL)
  if (is.null(found)) {
    skip("Typst is not found.")
  }
}

# A test that counts on the height of a line needs Calibri or Carlito,
# which has the same measures.
skip_if_no_calibri <- function() {
  skip_if_no_typst()
  fonts <- typst_fonts(typst_find())
  if (!any(c("calibri", "carlito") %in% fonts)) {
    skip("Typst finds neither Calibri nor Carlito.")
  }
}

# The number of pages Typst lays `doc` out on: it draws one image a page.
typst_pages <- function(doc) {
  typst <- typst_find()
  dir <- tempfile("lssdoc-typst-")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  data <- typst_data(doc, dir, fonts = typst_fonts(typst))
  writeBin(charToRaw(enc2utf8(typst_json(data))), file.path(dir, "data.json"))
  file.copy(typst_template(), file.path(dir, "lssdoc.typ"))
  typst_run(
    typst,
    c(
      "compile",
      "--root",
      shQuote(dir),
      "--ppi",
      "10",
      shQuote(file.path(dir, "lssdoc.typ")),
      shQuote(file.path(dir, "page-{0p}.png"))
    )
  )
  length(list.files(dir, pattern = "^page-[0-9]+[.]png$"))
}
