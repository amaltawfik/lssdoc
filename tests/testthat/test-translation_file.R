tr_tricky_table <- function() {
  src <- c(
    "<p>Hello <strong>{TOKEN:FIRSTNAME}</strong> &amp; you</p>",
    "Line one\nLine two\n\nLine four",
    "A ]]> inside & a < sign",
    "\u4e2d\u6587 \u0395\u03bb\u03bb\u03b7\u03bd\u03b9\u03ba\u03ac \u00e9\u00e8",
    "  spaces around  "
  )
  # the table as it is written: the second text has a translation already
  data.frame(
    type = "question",
    label = "Question",
    code = paste0("Q", 1:5),
    block = paste0("question:", 1:5),
    source = src,
    translation = c("", "Ligne", "", "", ""),
    comment = "",
    key = paste0("question:Q", 1:5, ":text"),
    hash = tr_hash(src),
    stringsAsFactors = FALSE
  )
}

# What the translator writes in the five translation cells, and a remark.
tr_tricky_filled <- function() {
  list(
    translation = c(
      "<p>Bonjour <strong>{TOKEN:FIRSTNAME}</strong> &amp; vous</p>",
      "Ligne un\nLigne deux",
      "Un ]]> dedans & un < signe",
      "\u0420\u0443\u0441\u0441\u043a\u0438\u0439",
      ""
    ),
    comment = c("", "", "a remark", "", "")
  )
}

test_that("tr_file_format() follows the extension", {
  expect_identical(tr_file_format("a.xlsx"), "xlsx")
  expect_identical(tr_file_format("a.XLF"), "xliff")
  expect_identical(tr_file_format("a.xliff"), "xliff")
  expect_error(tr_file_format("a.ods"), class = "lssdoc_bad_output_ext")
  expect_error(tr_file_format(1), class = "lssdoc_bad_path")
})

test_that("an openxlsx2 that is missing or too old gives one error", {
  expect_error(
    tr_need_openxlsx2(min = "999.0"),
    class = "lssdoc_missing_suggest"
  )
})

test_that("tr_hash() ignores the line endings and keeps 16 characters", {
  expect_identical(nchar(tr_hash("abc")), 16L)
  expect_identical(tr_hash("a\r\nb"), tr_hash("a\nb"))
  expect_false(identical(tr_hash("a"), tr_hash("b")))
})

test_that("the XLIFF file reads back as it was written", {
  tab <- tr_tricky_table()
  filled <- tr_tricky_filled()
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  got <- tr_read_file(path)
  expect_identical(got$table$translation, tab$translation)
  # the translator writes into the targets and adds a note
  doc <- xml2::read_xml(path)
  units <- xml2::xml_find_all(doc, "//*[local-name()='trans-unit']")
  for (i in seq_along(units)) {
    tgt <- xml2::xml_find_first(units[[i]], "./*[local-name()='target']")
    xml2::xml_text(tgt) <- filled$translation[i]
    if (nzchar(filled$comment[i])) {
      xml2::xml_add_child(units[[i]], "note", filled$comment[i])
    }
  }
  xml2::write_xml(doc, path)
  got <- tr_read_file(path)
  expect_identical(got$table$key, tab$key)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, filled$translation)
  expect_identical(got$table$comment, filled$comment)
  expect_true(all(is.na(got$table$hash)))
  # the text each target started with, whatever it holds now
  expect_identical(got$table$initial, tr_hash(tab$translation))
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
  notes <- xml2::xml_text(xml2::xml_find_all(doc, "//*[local-name()='note']"))
  expect_identical(notes, paste0("Question [Q", 1:5, "]"))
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
  expect_true(is.na(got$table$initial))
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

test_that("an XLIFF unit without a target has no translation", {
  path <- tempfile(fileext = ".xlf")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" target-language="it" datatype="html">',
      '<body><trans-unit id="1" resname="survey:title"><source>Title</source>',
      "</trans-unit></body></file></xliff>"
    ),
    path
  )
  expect_identical(tr_read_file(path)$table$translation, "")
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
      '<note from="lssdoc">Title</note>',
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

test_that("an XLIFF target is given as a translation by its state or its approval", {
  unit <- function(id, target, attrs = "") {
    sprintf(
      '<trans-unit id="%s"%s><source>Text</source>%s</trans-unit>',
      id,
      attrs,
      target
    )
  }
  path <- tempfile(fileext = ".xlf")
  writeLines(
    c(
      '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
      '<file original="s.lss" source-language="en" target-language="it" datatype="html">',
      '<body>',
      unit("a", '<target state="translated">Text</target>'),
      unit("b", '<target state="final">Text</target>'),
      unit("c", '<target state="signed-off">Text</target>'),
      unit("d", '<target state="needs-review-translation">Text</target>'),
      unit("e", '<target state="needs-translation">Text</target>'),
      unit("f", '<target state="new">Text</target>'),
      unit("g", '<target>Text</target>'),
      unit("h", '<target>Text</target>', ' approved="yes"'),
      unit("i", '<target state="new">Text</target>', ' approved="no"'),
      '</body></file></xliff>'
    ),
    path
  )
  got <- tr_read_file(path)$table
  expect_identical(got$key, letters[1:9])
  expect_identical(
    got$confirmed,
    rep(c(TRUE, FALSE, TRUE, FALSE), c(4, 3, 1, 1))
  )
})

test_that("the XLIFF file keeps the language codes in attributes of its own", {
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
  ns <- c(lssdoc = TR_LSSDOC_NS)
  expect_identical(xml2::xml_attr(file, "lssdoc:from", ns = ns), "fr")
  expect_identical(xml2::xml_attr(file, "lssdoc:to", ns = ns), "de")
  # a tool rewrites the two standard attributes: the codes of lssdoc are read
  xml2::xml_set_attr(file, "source-language", "fr-FR")
  xml2::xml_set_attr(file, "target-language", "de-DE")
  xml2::write_xml(doc, path)
  got <- tr_read_file(path)$meta
  expect_identical(c(got$from, got$to), c("fr", "de"))
  # the caller may give the codes
  got <- tr_read_file(path, to = "de-informal", from = "en")$meta
  expect_identical(c(got$from, got$to), c("en", "de-informal"))
  # without the attributes of lssdoc, the standard ones are read
  xml2::xml_set_attr(file, "lssdoc:from", NULL, ns = ns)
  xml2::xml_set_attr(file, "lssdoc:to", NULL, ns = ns)
  xml2::write_xml(doc, path)
  got <- tr_read_file(path)$meta
  expect_identical(c(got$from, got$to), c("fr-FR", "de-DE"))
})

test_that("a line with neither a key nor a translation is left out", {
  path <- tempfile(fileext = ".xlf")
  tab <- tr_tricky_table()
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  doc <- xml2::read_xml(path)
  body <- xml2::xml_find_first(doc, "//*[local-name()='body']")
  bare <- xml2::xml_add_child(body, "trans-unit")
  xml2::xml_add_child(bare, "source", "x")
  target <- xml2::xml_add_child(bare, "target")
  xml2::write_xml(doc, path)
  expect_identical(tr_read_file(path)$table$key, tab$key)
  # with a translation the line stays, to be reported as ignored
  xml2::xml_text(target) <- "y"
  xml2::write_xml(doc, path)
  got <- tr_read_file(path)$table
  expect_identical(got$key, c(tab$key, ""))
  expect_identical(got$translation[nrow(got)], "y")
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
  writeLines(
    c(
      '<xliff version="2.0" xmlns="urn:oasis:names:tc:xliff:document:2.0">',
      '<file id="f"/></xliff>'
    ),
    path
  )
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  writeLines(
    '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2"/>',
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

test_that("another format, or a version that is no number, is refused", {
  meta <- tr_meta_fixture()
  expect_error(
    tr_check_meta(utils::modifyList(meta, list(format = "other")), "a.xlf"),
    class = "lssdoc_bad_translation_file"
  )
  expect_error(
    tr_check_meta(utils::modifyList(meta, list(format_version = "x")), "a.xlf"),
    class = "lssdoc_bad_translation_file"
  )
})

# Write the texts of the translator into the cells of an Excel file.
test_that("the Excel file reads back as it was written", {
  tr_skip_without_openxlsx2()
  tab <- tr_tricky_table()
  filled <- tr_tricky_filled()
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
  expect_identical(got$table$initial, tr_hash(tab$translation))
  expect_identical(got$meta$from, "fr")
  expect_identical(got$meta$to, "de")
  expect_identical(got$meta$format, TR_FORMAT)
  # the translator fills the cells in: the texts the cells started with stay
  tr_type_in_xlsx(path, filled)
  got <- tr_read_file(path)
  expect_identical(got$table$translation, filled$translation)
  expect_identical(got$table$comment, filled$comment)
  expect_identical(got$table$initial, tr_hash(tab$translation))
})

test_that("a missing value of the metadata is written as a blank cell", {
  tr_skip_without_openxlsx2()
  meta <- tr_meta_fixture()
  meta$title <- NA_character_
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tr_tricky_table(), meta, path, "xlsx")
  expect_true(is.na(tr_read_file(path)$meta$title))
})

test_that("a sheet name too long for Excel is the language code", {
  chrome <- list(tr_translation = strrep("x", 30))
  expect_identical(tr_xlsx_sheet_name(chrome, "de", TRUE), "de")
  expect_identical(
    tr_xlsx_sheet_name(list(tr_translation = "Translation"), "de", TRUE),
    "Translation (de)"
  )
})

test_that("the Excel file finds its columns by their header", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  tab <- tr_tricky_table()
  filled <- tr_tricky_filled()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  tr_type_in_xlsx(path, filled)
  df <- tr_xlsx_sheet(path)
  expect_identical(
    names(df),
    c(
      "Type",
      "Code",
      "Source text (fr)",
      "Translation (de)",
      "Comment",
      "key",
      "hash",
      "initial",
      "form",
      "basis"
    )
  )
  # the columns in another order
  wb <- openxlsx2::wb_load(path)
  wb$clean_sheet(sheet = 1)
  wb$add_data(sheet = 1, x = df[, rev(names(df))], na = NULL)
  wb$save(path, overwrite = TRUE)
  got <- tr_read_file(path)
  expect_identical(got$table$key, tab$key)
  expect_identical(got$table$translation, filled$translation)
  expect_identical(got$table$initial, tr_hash(tab$translation))

  # a sheet "Info" that names neither the sheet nor the columns: the columns
  # are found by their header in a language of lssdoc
  for (lang in c("en", "it")) {
    tr_write_file(
      tab,
      tr_meta_fixture(),
      path,
      "xlsx",
      chrome = lss_chrome_strings(lang)
    )
    tr_type_in_xlsx(path, filled)
    wb <- openxlsx2::wb_load(path)
    info <- openxlsx2::wb_to_df(wb, sheet = "Info", convert = FALSE)
    wb$clean_sheet(sheet = "Info")
    keep <- !grepl("^(sheet|column_)", info$name)
    wb$add_data(sheet = "Info", x = info[keep, ])
    wb$save(path, overwrite = TRUE)
    got <- tr_read_file(path)
    expect_null(got$meta$column_translation)
    expect_identical(got$table$translation, filled$translation, info = lang)
    expect_identical(got$table$comment, filled$comment, info = lang)
    expect_identical(got$table$source, tab$source, info = lang)
  }

  # without the hidden column, the text a cell started with is not known
  wb <- openxlsx2::wb_load(path)
  df <- tr_xlsx_sheet(path)
  wb$clean_sheet(sheet = 1)
  wb$add_data(sheet = 1, x = df[, names(df) != "initial"], na = NULL)
  wb$save(path, overwrite = TRUE)
  expect_true(all(is.na(tr_read_file(path)$table$initial)))

  # a copy of the translation column: the reader cannot tell which one the
  # translator filled in
  twice <- cbind(df, df[4], stringsAsFactors = FALSE)
  names(twice)[ncol(twice)] <- names(df)[4]
  wb <- openxlsx2::wb_load(path)
  wb$clean_sheet(sheet = 1)
  wb$add_data(sheet = 1, x = twice, na = NULL)
  wb$save(path, overwrite = TRUE)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
})

test_that("an Excel file refuses a text longer than a cell holds", {
  tr_skip_without_openxlsx2()
  tab <- tr_tricky_table()[1, ]
  tab$source <- strrep("a", TR_XLSX_MAX_CHARS + 1L)
  expect_error(
    tr_write_file(tab, tr_meta_fixture(), tempfile(fileext = ".xlsx"), "xlsx"),
    class = "lssdoc_translation_too_long"
  )
})

test_that("an Excel file without the sheet Info is refused", {
  tr_skip_without_openxlsx2()
  path <- tempfile(fileext = ".xlsx")
  wb <- openxlsx2::wb_workbook()
  wb$add_worksheet("Translation")
  wb$add_data(x = data.frame(key = "a", translation = "b"))
  wb$save(path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  writeLines("not a zip", path)
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
})

test_that("an Excel file whose sheets lack what lssdoc wrote is refused", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  workbook <- function(sheets) {
    path <- tempfile(fileext = ".xlsx")
    wb <- openxlsx2::wb_workbook()
    for (name in names(sheets)) {
      wb$add_worksheet(name)
      if (!is.null(sheets[[name]])) {
        wb$add_data(sheet = name, x = sheets[[name]])
      }
    }
    wb$save(path)
    path
  }
  info <- function(...) {
    x <- c(...)
    data.frame(name = names(x), value = unname(x))
  }
  head <- c(format = TR_FORMAT, from = "en", to = "de")
  lines <- data.frame(key = "a", translation = "b")
  refused <- function(sheets) {
    expect_error(
      suppressMessages(tr_read_units(workbook(sheets))),
      class = "lssdoc_bad_translation_file"
    )
  }
  refused(list(Info = NULL, Translation = lines))
  refused(list(Info = data.frame(a = 1), Translation = lines))
  refused(list(Info = info(to = "de"), Translation = lines))
  refused(list(Info = info(head)))
  refused(list(Info = info(head), Translation = NULL))
  refused(list(Info = info(head, to = "fr"), Translation = lines))
})

test_that("the translation cells of the Excel file are unlocked text cells", {
  tr_skip_without_openxlsx2()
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
  for (ref in c("D2", "E2")) {
    expect_identical(xml2::xml_attr(style_of(ref), "numFmtId"), "49")
    expect_identical(locked(ref), "0", info = ref)
  }
  for (ref in c("A2", "B2", "C2")) {
    expect_identical(locked(ref), "1", info = ref)
  }
  protection <- xml2::xml_find_first(sheet, "//sheetProtection")
  expect_identical(xml2::xml_attr(protection, "sheet"), "1")
  for (a in c("autoFilter", "formatColumns", "formatRows")) {
    expect_identical(xml2::xml_attr(protection, a), "0", info = a)
  }
  # the key, the hash, the text each cell started with and the form of the
  # line are hidden
  cols <- xml2::xml_find_all(sheet, "//cols/col")
  hidden <- xml2::xml_attr(cols, "hidden") %in% c("1", "true")
  expect_identical(
    range(as.integer(xml2::xml_attr(cols, "min"))[hidden]),
    c(6L, 10L)
  )
  # two colors tell the state of a translation cell, from the hidden column
  rules <- xml2::xml_text(xml2::xml_find_all(sheet, "//cfRule/formula"))
  expect_length(rules, 2L)
  expect_match(rules[2], "EXACT($D2,$H2)", fixed = TRUE)
  # a font every Excel has
  fonts <- xml2::xml_attr(
    xml2::xml_find_all(part("styles.xml"), "//fonts/font/name"),
    "val"
  )
  expect_identical(unique(fonts), "Calibri")
})

test_that("a line starts each block of the Excel file and a band each group", {
  tr_skip_without_openxlsx2()
  tab <- tr_tricky_table()
  tab$type <- c("group_name", "question", "help", "answer", "question")
  tab$block <- c(
    "group:1",
    "question:1",
    "question:1",
    "question:1",
    "question:2"
  )
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  dir <- tempfile()
  utils::unzip(path, exdir = dir)
  part <- function(...) {
    xml2::xml_ns_strip(xml2::read_xml(file.path(dir, "xl", ...)))
  }
  sheet <- part("worksheets", "sheet1.xml")
  styles <- part("styles.xml")
  xf <- xml2::xml_find_all(styles, "//cellXfs/xf")
  style_of <- function(ref) {
    cell <- xml2::xml_find_first(sheet, sprintf("//c[@r='%s']", ref))
    xf[[as.integer(xml2::xml_attr(cell, "s")) + 1L]]
  }
  of <- function(ref, id, path) {
    i <- as.integer(xml2::xml_attr(style_of(ref), id)) + 1L
    xml2::xml_find_all(styles, path)[[i]]
  }
  top <- function(ref) {
    edge <- xml2::xml_find_first(
      of(ref, "borderId", "//borders/border"),
      "./top"
    )
    paste(
      xml2::xml_attr(edge, "style"),
      xml2::xml_attr(xml2::xml_find_first(edge, "./color"), "rgb")
    )
  }
  bold <- function(ref) {
    font <- of(ref, "fontId", "//fonts/font")
    !inherits(xml2::xml_find_first(font, "./b"), "xml_missing")
  }
  fill <- function(ref) {
    color <- xml2::xml_find_first(
      of(ref, "fillId", "//fills/fill"),
      "./patternFill/fgColor"
    )
    xml2::xml_attr(color, "rgb")
  }
  block_line <- paste("thin", TR_XLSX_COLORS[["block_line"]])
  row_line <- paste("thin", TR_XLSX_COLORS[["row_line"]])
  # rows 2 to 6: a group, a question with its help and an answer, a question
  expect_identical(top("C2"), paste("medium", TR_XLSX_COLORS[["block_line"]]))
  expect_identical(top("C3"), block_line)
  expect_identical(top("C4"), row_line)
  expect_identical(top("C5"), row_line)
  expect_identical(top("D6"), block_line)
  expect_identical(fill("A2"), TR_XLSX_COLORS[["group"]])
  expect_true(is.na(fill("D2")))
  expect_true(is.na(fill("A3")))
  expect_identical(
    vapply(c("A2", "C2", "A3", "C3", "A4", "A6"), bold, logical(1)),
    c(A2 = TRUE, C2 = TRUE, A3 = TRUE, C3 = FALSE, A4 = FALSE, A6 = TRUE)
  )
})

test_that("a number typed in a translation cell is read as text", {
  tr_skip_without_openxlsx2()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(
    tr_tricky_table(),
    tr_meta_fixture(),
    path,
    "xlsx",
    original = "s.lss"
  )
  wb <- openxlsx2::wb_load(path)
  # in a line shown as it is stored, and in a line shown in plain text
  wb$add_data(
    sheet = "Translation",
    x = 12,
    start_col = 4,
    start_row = 5,
    col_names = FALSE
  )
  wb$add_data(
    sheet = "Translation",
    x = 12,
    start_col = 4,
    start_row = 2,
    col_names = FALSE
  )
  wb$save(path, overwrite = TRUE)
  expect_identical(tr_read_file(path)$table$translation[4], "12")
  expect_identical(tr_read_file(path)$table$translation[1], "<p>12</p>")
})

test_that("a carriage return Excel keeps in a cell is a line break", {
  tr_skip_without_openxlsx2()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tr_tricky_table(), tr_meta_fixture(), path, "xlsx")
  # a text pasted with carriage returns, as Excel writes it in the file
  typed <- c("Ligne un_x000D_\nLigne deux", "Un_x000D_Deux")
  wb <- openxlsx2::wb_load(path)
  wb$add_data(
    sheet = 1,
    x = typed,
    start_col = 4,
    start_row = 3,
    col_names = FALSE
  )
  wb$save(path, overwrite = TRUE)
  expect_identical(tr_xlsx_sheet(path)[[4]][2:3], typed)
  expect_identical(
    tr_read_file(path)$table$translation[2:3],
    c("Ligne un\nLigne deux", "Un\nDeux")
  )
})

test_that("a text that reads like an escape of Excel is kept as it is", {
  tr_skip_without_openxlsx2()
  odd <- c(
    "x _x000D_ y",
    "_x000D_x000D_",
    "u _x005F_ _x000d_ v",
    "_x0041_ and _x12_ and _xZZZZ_",
    "plain_text_x"
  )
  expect_identical(
    tr_xlsx_escape(odd),
    c(
      "x _x005F_x000D_ y",
      "_x005F_x000D_x005F_x000D_",
      "u _x005F_x005F_ _x005F_x000d_ v",
      "_x005F_x0041_ and _x12_ and _xZZZZ_",
      "plain_text_x"
    )
  )
  expect_identical(tr_xlsx_unescape(tr_xlsx_escape(odd)), odd)
  # what Excel writes: a carriage return, a tab, an escaped underscore, and
  # an escape of another character, which stays
  expect_identical(
    tr_xlsx_unescape(c("a_x000D_b", "a_x0009_b", "a_x005F_b", "a_x0008_b", NA)),
    c("a\rb", "a\tb", "a_b", "a_x0008_b", NA)
  )
  # a source text and a translation with such a text read back as they are
  tab <- tr_tricky_table()
  tab$source[5] <- odd[1]
  tab$hash <- tr_hash(tab$source)
  tab$translation[5] <- odd[3]
  meta <- tr_meta_fixture()
  meta$title <- "Titre _x000D_"
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, meta, path, "xlsx")
  expect_identical(tr_xlsx_sheet(path)[[3]][5], "x _x005F_x000D_ y")
  got <- tr_read_file(path)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$initial, tr_hash(tab$translation))
  expect_identical(got$meta$title, "Titre _x000D_")
})

test_that("a translation file whose language is not a code is refused", {
  path <- tempfile(fileext = ".xlf")
  meta <- tr_meta_fixture()
  meta$to <- "de CH"
  tr_write_file(tr_tricky_table(), meta, path, "xliff", original = "s.lss")
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  # the error names the argument that gives the code, which then reads
  expect_error(tr_read_file(path), "argument `to`", fixed = TRUE)
  expect_identical(tr_read_file(path, to = "de")$meta$to, "de")
})

test_that("an XLIFF file without a target language reads once the code is given", {
  path <- tempfile(fileext = ".xlf")
  unit <- '<body><trans-unit id="survey:title"><source>Title</source><target>Titolo</target></trans-unit></body>'
  write <- function(attrs) {
    writeLines(
      c(
        '<xliff version="1.2" xmlns="urn:oasis:names:tc:xliff:document:1.2">',
        sprintf('<file original="s.lss" datatype="html" %s>', attrs),
        unit,
        '</file></xliff>'
      ),
      path
    )
  }
  write('source-language="en"')
  expect_error(tr_read_file(path), class = "lssdoc_bad_translation_file")
  expect_error(tr_read_file(path), "argument `to`", fixed = TRUE)
  expect_identical(tr_read_file(path, to = "it")$meta$to, "it")
  # a code with spaces around it is read without them
  write('source-language=" en " target-language=" it "')
  got <- tr_read_file(path)$meta
  expect_identical(c(got$from, got$to), c("en", "it"))
})
