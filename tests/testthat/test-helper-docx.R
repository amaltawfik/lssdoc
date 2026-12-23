# read_docx_part() and read_docx_summary() (helper-docx.R), on a document
# written by docx_write(). No officer here.

# A document of two paragraphs, an empty paragraph, a table and a last
# paragraph. The table has a header row, a cell spanning two columns and
# an empty cell.
helper_docx_doc <- function() {
  doc_fixture(
    blocks = list(
      doc_par("First paragraph.", style = "Lead"),
      doc_par(
        list("Line one", doc_break(), "line two", doc_tab(), "end"),
        tabs = list(doc_tabstop(200))
      ),
      doc_par(),
      doc_table(
        widths = c(100, 100, 100),
        header_rows = 1,
        rows = list(
          doc_row(c("Code", "Label", "Note")),
          doc_row(list(doc_cell("Merged", colspan = 2), "Right")),
          doc_row(list("A", doc_cell(), "C"))
        )
      ),
      "Last paragraph."
    ),
    styles = list(doc_style("Lead", name = "Lead paragraph"))
  )
}

# `fun` applied to that document written to a temporary .docx.
with_helper_docx <- function(fun) {
  path <- tempfile(fileext = ".docx")
  on.exit(unlink(path), add = TRUE)
  docx_write(helper_docx_doc(), path)
  fun(path)
}

test_that("read_docx_part() returns a part as an XML document", {
  parts <- with_helper_docx(function(path) {
    list(
      body = read_docx_part(path),
      styles = read_docx_part(path, "word/styles.xml"),
      none = tryCatch(read_docx_part(path, "word/none.xml"), error = identity)
    )
  })
  expect_s3_class(parts$body, "xml_document")
  expect_identical(xml2::xml_name(parts$body), "document")
  expect_identical(xml2::xml_name(parts$styles), "styles")
  expect_match(conditionMessage(parts$none), "no part word/none.xml")
})

test_that("paragraphs come first, in order, then the table cells", {
  s <- with_helper_docx(read_docx_summary)
  expect_identical(
    s$content_type,
    c(rep("paragraph", 3L), rep("table cell", 7L))
  )
  expect_identical(
    s$text[s$content_type == "paragraph"],
    c("First paragraph.", "Line one\nline two\tend", "Last paragraph.")
  )
  # The last paragraph (after the table) comes before the cells.
  expect_identical(s$doc_index[1:4], c(1L, 2L, 12L, 4L))
  expect_true(all(diff(s$doc_index[s$content_type == "table cell"]) > 0))
})

test_that("an empty paragraph or an empty cell has no row", {
  s <- with_helper_docx(read_docx_summary)
  expect_false(any(s$text == ""))
  # The empty paragraph keeps its number: the table starts at 4.
  expect_identical(s$doc_index[1:2], 1:2)
  expect_false(3L %in% s$doc_index)
  expect_identical(s$doc_index[[4L]], 4L)
})

test_that("style_name is the name of the style, NA without one", {
  s <- with_helper_docx(read_docx_summary)
  expect_identical(s$style_name[1:3], c("Lead paragraph", NA, NA))
})

test_that("the cells carry their table, row, column and header flag", {
  s <- with_helper_docx(read_docx_summary)
  cells <- s[s$content_type == "table cell", ]
  expect_identical(cells$table_index, rep(1L, 7L))
  expect_identical(
    cells$text,
    c("Code", "Label", "Note", "Merged", "Right", "A", "C")
  )
  expect_identical(cells$row_id, c(1L, 1L, 1L, 2L, 2L, 3L, 3L))
  # The merged cell pushes the next one to column 3. The empty cell has no
  # row but keeps its column: "C" is in column 3.
  expect_identical(cells$cell_id, c(1L, 2L, 3L, 1L, 3L, 1L, 3L))
  expect_identical(cells$col_span, c(1L, 1L, 1L, 2L, 1L, 1L, 1L))
  expect_identical(
    cells$is_header,
    c(TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE)
  )
  expect_true(all(is.na(s$is_header[s$content_type == "paragraph"])))
})
