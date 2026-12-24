# A sound document around `blocks`, for the tests of the document model and
# of its writers. A4 page, 6.31 in between the margins.
doc_fixture <- function(blocks = list("Text."), ...) {
  doc_document(
    blocks = blocks,
    page = doc_page(
      width = doc_in(8.27),
      height = doc_in(11.69),
      margin = doc_in(c(1, 0.98, 1, 0.98)),
      header = doc_in(0.4),
      footer = doc_in(0.4)
    ),
    defaults = list(font_body = "Calibri", font_code = "Consolas", size = 10),
    meta = list(title = "A survey", lang = "en"),
    ...
  )
}

# doc_check() refuses `doc` and names `path`.
expect_breach <- function(doc, path) {
  cnd <- expect_error(doc_check(doc), class = "lssdoc_bad_document")
  expect_identical(cnd$path, path)
}

# A PNG image of two pixels, written to a temporary file.
doc_png_file <- function() {
  hex <- paste0(
    "89504e470d0a1a0a0000000d49484452000000020000000108020000007b40e8",
    "dd0000000f4944415478da6310b60e7af9e91b00087d0372e199c5f100000000",
    "49454e44ae426082"
  )
  at <- seq(1, nchar(hex), by = 2)
  path <- tempfile(fileext = ".png")
  writeBin(as.raw(strtoi(substring(hex, at, at + 1), 16L)), path)
  path
}
