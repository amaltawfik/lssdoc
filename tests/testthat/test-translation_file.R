tr_tricky_table <- function() {
  src <- c(
    "<p>Hello <strong>{TOKEN:FIRSTNAME}</strong> &amp; you</p>",
    "Line one\nLine two\n\nLine four",
    "A ]]> inside & a < sign",
    "\u4e2d\u6587 \u0395\u03bb\u03bb\u03b7\u03bd\u03b9\u03ba\u03ac \u00e9\u00e8",
    "  spaces around  "
  )
  data.frame(
    kind = "Question",
    context = paste0("Q", 1:5),
    source = src,
    current = c(NA, "Ligne", NA, NA, NA),
    translation = c(
      "<p>Bonjour <strong>{TOKEN:FIRSTNAME}</strong> &amp; vous</p>",
      "Ligne un\nLigne deux",
      "Un ]]> dedans & un < signe",
      "\u0420\u0443\u0441\u0441\u043a\u0438\u0439",
      ""
    ),
    comment = c("", "", "a remark", "", ""),
    key = paste0("question:Q", 1:5, ":text"),
    hash = tr_hash(src),
    stringsAsFactors = FALSE
  )
}

tr_meta_fixture <- function() {
  list(
    format = TR_FORMAT,
    format_version = TR_FORMAT_VERSION,
    sid = "123456",
    title = "Titre",
    from = "fr",
    to = "de",
    date = "2026-12-21T10:00:00Z",
    lssdoc_version = "0.5.0"
  )
}

test_that("tr_file_format() follows the extension", {
  expect_identical(tr_file_format("a.xlsx"), "xlsx")
  expect_identical(tr_file_format("a.XLF"), "xliff")
  expect_identical(tr_file_format("a.xliff"), "xliff")
  expect_error(tr_file_format("a.ods"), class = "lssdoc_bad_output_ext")
  expect_error(tr_file_format(1), class = "lssdoc_bad_path")
})

test_that("tr_hash() ignores the line endings and keeps 16 characters", {
  expect_identical(nchar(tr_hash("abc")), 16L)
  expect_identical(tr_hash("a\r\nb"), tr_hash("a\nb"))
  expect_false(identical(tr_hash("a"), tr_hash("b")))
})

test_that("the XLIFF file reads back as it was written", {
  tab <- tr_tricky_table()
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  # the translator writes into the targets and adds a note
  doc <- xml2::read_xml(path)
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  for (i in seq_along(units)) {
    tgt <- xml2::xml_find_first(units[[i]], "./*[local-name()='target']")
    xml2::xml_text(tgt) <- tab$translation[i]
    if (nzchar(tab$comment[i])) {
      xml2::xml_add_child(units[[i]], "note", tab$comment[i])
    }
  }
  xml2::write_xml(doc, path)
  got <- tr_read_file(path)
  expect_identical(got$table$key, tab$key)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$comment, tab$comment)
  expect_true(all(is.na(got$table$hash)))
  expect_identical(got$meta$from, "fr")
  expect_identical(got$meta$to, "de")
  expect_identical(got$meta$sid, "123456")
  expect_identical(got$meta$format_version, "1")
})

test_that("the XLIFF file writes the current text as a translated target", {
  path <- tempfile(fileext = ".xlf")
  tr_write_file(
    tr_tricky_table(),
    tr_meta_fixture(),
    path,
    "xliff",
    original = "s.lss"
  )
  doc <- xml2::read_xml(path)
  file <- xml2::xml_find_first(doc, "//*[local-name()='file']")
  expect_identical(xml2::xml_attr(file, "original"), "s.lss")
  expect_identical(xml2::xml_attr(file, "datatype"), "html")
  states <- xml2::xml_attr(
    xml2::xml_find_all(doc, "//*[local-name()='target']"),
    "state"
  )
  todo <- "needs-translation"
  expect_identical(states, c(todo, "translated", todo, todo, todo))
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  expect_identical(xml2::xml_attr(units, "id"), tr_tricky_table()$key)
  expect_identical(xml2::xml_attr(units, "resname"), tr_tricky_table()$key)
  expect_identical(tr_read_file(path)$table$translation[2], "Ligne")
})

test_that("an XLIFF file without the lssdoc attributes still reads", {
  path <- tempfile(fileext = ".xlf")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" target-language="it" datatype="html">',
      '<body><trans-unit id="1" resname="survey:title"><source>Title</source>',
      '<target>Titolo</target></trans-unit></body></file></xliff>'
    ),
    path
  )
  got <- tr_read_file(path)
  expect_identical(got$table$translation, "Titolo")
  expect_true(is.na(got$meta$sid))
})

test_that("an XLIFF unit without a name is found by its id", {
  path <- tempfile(fileext = ".xlf")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" target-language="it" datatype="html">',
      '<body><trans-unit id="survey:title"><source>Title</source>',
      '<target>Titolo</target></trans-unit></body></file></xliff>'
    ),
    path
  )
  expect_identical(tr_read_file(path)$table$key, "survey:title")
})

test_that("tr_is_translated() tells a translation from a copy of the source", {
  expect_true(tr_is_translated("Title", "Titel"))
  expect_false(tr_is_translated("Title", "Title"))
  expect_false(tr_is_translated("Title", NA_character_))
  expect_false(tr_is_translated("Title", "  "))
  # nothing to translate in a number or an image
  expect_true(tr_is_translated("10", "10"))
  expect_true(tr_is_translated("<img src='a.png'>", "<img src='a.png'>"))
  expect_false(tr_is_translated("10", NA_character_))
})

test_that("an XLIFF file segmented by a translation tool reads back", {
  # What a translation tool gives back: the text cut into segments, other
  # states, a note of the translator, and the source text in a target that
  # was left untranslated.
  path <- tempfile(fileext = ".xlf")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" target-language="it" datatype="html">',
      '<body><trans-unit id="1" resname="survey:title" approved="yes">',
      '<source>One. Two.</source>',
      '<seg-source><mrk mtype="seg" mid="1">One.</mrk> <mrk mtype="seg" mid="2">Two.</mrk></seg-source>',
      '<target state="final"><mrk mtype="seg" mid="1">Uno.</mrk> <mrk mtype="seg" mid="2">Due.</mrk></target>',
      '<note from="lssdoc">Survey text: title</note>',
      '<note from="translator">Check this title</note></trans-unit>',
      '<trans-unit id="2" resname="survey:description"><source>Text</source>',
      '<target state="needs-translation">Text</target></trans-unit>',
      '</body></file></xliff>'
    ),
    path
  )
  got <- tr_read_file(path)$table
  expect_identical(got$key, c("survey:title", "survey:description"))
  expect_identical(got$source, c("One. Two.", "Text"))
  expect_identical(got$translation, c("Uno. Due.", "Text"))
  expect_identical(got$comment, c("Check this title", ""))
})

test_that("a file that is not a translation file is refused", {
  path <- tempfile(fileext = ".xlf")
  writeLines("<root/>", path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  writeLines("not xml at all <", path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" datatype="html"><body/></file></xliff>'
    ),
    path
  )
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  expect_error(
    tr_read_file(tempfile(fileext = ".xlf")),
    class = "lssdoc_file_not_found"
  )
})

test_that("a newer format version is refused", {
  meta <- tr_meta_fixture()
  meta$format_version <- 2L
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tr_tricky_table(), meta, path, "xliff", original = "s.lss")
  expect_error(tr_read_file(path), class = "lssdoc_translation_version")
})

test_that("the Excel file reads back as it was written", {
  skip_if_not_installed("openxlsx2")
  tab <- tr_tricky_table()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  wb <- openxlsx2::wb_load(path)
  expect_identical(
    openxlsx2::wb_get_sheet_names(wb),
    c(Translation = "Translation", `Read me` = "Read me", Info = "Info")
  )
  got <- tr_read_file(path)
  expect_identical(got$table$key, tab$key)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$comment, tab$comment)
  expect_identical(got$table$hash, tab$hash)
  expect_identical(got$meta$from, "fr")
  expect_identical(got$meta$to, "de")
  expect_identical(got$meta$format, TR_FORMAT)
})

test_that("the Excel file finds its columns by their header", {
  skip_if_not_installed("openxlsx2")
  tab <- tr_tricky_table()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  df <- openxlsx2::wb_to_df(path, sheet = "Translation", convert = FALSE)
  expect_identical(
    names(df),
    c(
      "kind",
      "context",
      "source (fr)",
      "current (de)",
      "translation (de)",
      "comment",
      "key",
      "hash"
    )
  )
  df <- df[, rev(names(df))]
  wb <- openxlsx2::wb_load(path)
  wb$clean_sheet(sheet = "Translation")
  wb$add_data(sheet = "Translation", x = df, na.strings = NULL)
  wb$save(path, overwrite = TRUE)
  got <- tr_read_file(path)
  expect_identical(got$table$key, tab$key)
  expect_identical(got$table$translation, tab$translation)
})

test_that("an Excel file refuses a text longer than a cell holds", {
  skip_if_not_installed("openxlsx2")
  tab <- tr_tricky_table()[1, ]
  tab$source <- strrep("a", TR_XLSX_MAX_CHARS + 1L)
  expect_error(
    tr_write_file(tab, tr_meta_fixture(), tempfile(fileext = ".xlsx"), "xlsx"),
    class = "lssdoc_translation_too_long"
  )
})

test_that("an Excel file without the sheet Info is refused", {
  skip_if_not_installed("openxlsx2")
  path <- tempfile(fileext = ".xlsx")
  wb <- openxlsx2::wb_workbook()
  wb$add_worksheet("Translation")
  wb$add_data(x = data.frame(key = "a", translation = "b"))
  wb$save(path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  writeLines("not a zip", path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
})

test_that("the translation cells of the Excel file are unlocked text cells", {
  skip_if_not_installed("openxlsx2")
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(
    tr_tricky_table(),
    tr_meta_fixture(),
    path,
    "xlsx",
    original = "s.lss"
  )
  dir <- tempfile()
  utils::unzip(path, exdir = dir)
  part <- function(...) {
    xml2::xml_ns_strip(xml2::read_xml(file.path(dir, "xl", ...)))
  }
  sheet <- part("worksheets", "sheet1.xml")
  xf <- xml2::xml_find_all(part("styles.xml"), "//cellXfs/xf")
  style_of <- function(ref) {
    cell <- xml2::xml_find_first(sheet, sprintf("//c[@r='%s']", ref))
    xf[[as.integer(xml2::xml_attr(cell, "s")) + 1L]]
  }
  locked <- function(ref) {
    xml2::xml_attr(
      xml2::xml_find_first(style_of(ref), "./protection"),
      "locked"
    )
  }
  # format 49 is Text: Excel then keeps a typed "1-2" as it is
  for (ref in c("E2", "F2")) {
    expect_identical(xml2::xml_attr(style_of(ref), "numFmtId"), "49")
    expect_identical(locked(ref), "0", info = ref)
  }
  expect_identical(locked("C2"), "1")
  protection <- xml2::xml_find_first(sheet, "//sheetProtection")
  expect_identical(xml2::xml_attr(protection, "sheet"), "1")
  for (a in c("autoFilter", "formatColumns", "formatRows")) {
    expect_identical(xml2::xml_attr(protection, a), "0", info = a)
  }
})

test_that("a number typed in a translation cell is read as text", {
  skip_if_not_installed("openxlsx2")
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(
    tr_tricky_table(),
    tr_meta_fixture(),
    path,
    "xlsx",
    original = "s.lss"
  )
  wb <- openxlsx2::wb_load(path)
  wb$add_data(
    sheet = "Translation",
    x = 12,
    start_col = 5,
    start_row = 2,
    col_names = FALSE
  )
  wb$save(path, overwrite = TRUE)
  expect_identical(tr_read_file(path)$table$translation[1], "12")
})

test_that("a translation file whose language is not a code is refused", {
  path <- tempfile(fileext = ".xlf")
  meta <- tr_meta_fixture()
  meta$to <- "de CH"
  tr_write_file(tr_tricky_table(), meta, path, "xliff", original = "s.lss")
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
})
