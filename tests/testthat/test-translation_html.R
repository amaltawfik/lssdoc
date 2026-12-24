# The paragraphs and the line breaks of a text, in the two file formats.

# A text, its plain text and the text read back from it.
tr_plain_round <- function(x) {
  form <- tr_plain_form(x)
  if (is.null(form)) {
    return(NULL)
  }
  shown <- tr_plain_show(x, form)
  list(form = form, shown = shown, back = tr_plain_restore(shown, form))
}

test_that("a text is shown without its paragraph and line break tags", {
  cases <- list(
    c("<p>Hello</p>", "Hello"),
    c("One<br />Two", "One\nTwo"),
    c("One<br>Two<br>Three", "One\nTwo\nThree"),
    c("One<br/><br/>Two", "One\n\nTwo"),
    c("<p>One</p><p>Two</p>", "One\n\nTwo"),
    c("<p>One<br />Two</p>\n<p>Three</p>", "One\nTwo\n\nThree"),
    c("<p class=\"a\">One</p>", "One"),
    c("<P>One<BR>Two</P>", "One\nTwo"),
    # a paragraph written on several lines
    c("<p>\n\tOne</p>\n", "One"),
    c("<p>\n\tOne\n</p>\n<p>\n\tTwo\n</p>\n", "One\n\nTwo"),
    # a new line after each line break tag, or after each run of them
    c("One<br />\nTwo<br />\nThree", "One\nTwo\nThree"),
    c("One<br /><br />\nTwo", "One\n\nTwo"),
    # the other tags, the entities and the expressions stay
    c(
      "<p>Hello <strong>you</strong> &amp; {TOKEN:FIRSTNAME}</p>",
      "Hello <strong>you</strong> &amp; {TOKEN:FIRSTNAME}"
    ),
    c("<p>A <a href=\"https://x.org\">link</a><br />B</p>", NA)
  )
  for (case in cases) {
    got <- tr_plain_round(case[1])
    expect_false(is.null(got), info = case[1])
    expect_identical(got$back, case[1], info = case[1])
    expect_false(grepl(TR_HTML_BLOCK, got$shown, perl = TRUE), info = case[1])
    if (!is.na(case[2])) {
      expect_identical(got$shown, case[2], info = case[1])
    }
  }
})

test_that("a text that cannot be read back exactly keeps its tags", {
  kept <- c(
    "No tag",
    "",
    NA,
    # a text before the first paragraph, or after the last one
    "Intro<p>One</p>",
    "<p>One</p> and more",
    # paragraphs or line breaks written in two ways
    "<p>One</p><p class=\"x\">Two</p><p>Three</p>",
    "<p>One</p><p>Two</p>\n<p>Three</p>",
    "One<br>Two<br />Three",
    "One<br />\nTwo<br />Three",
    # a new line that no tag asks for
    "One\nTwo<br />Three",
    # a paragraph inside another element
    "<div><p>One</p></div>",
    "<p>One<p>Two</p></p>",
    # nothing to show
    "<p></p>",
    "<br />",
    "<p> <br /> </p>"
  )
  for (x in kept) {
    expect_null(tr_plain_form(x), info = x)
  }
  # an element whose name starts like a paragraph is no paragraph
  expect_null(tr_plain_form("<pre>One</pre>"))
  expect_null(tr_plain_form("<param name=\"a\">"))
})

test_that("a form is kept as one string", {
  form <- list(
    open = "<p class=\"a;b:c\">\n\t",
    close = "\n</p>\n",
    sep = "\n</p>\n<p class=\"a;b:c\">\n\t",
    br = "<br />",
    run = "\n"
  )
  expect_identical(tr_form_decode(tr_form_encode(form)), form)
  none <- list(open = "", close = "", sep = "", br = "", run = "")
  expect_identical(tr_form_encode(none), "0:;0:;0:;0:;0:;")
  expect_identical(
    tr_form_encode(tr_plain_form("<p>One<br />Two</p>")),
    "3:<p>;4:</p>;0:;6:<br />;0:;"
  )
  bad <- c(
    "",
    NA,
    "x",
    "3:ab;",
    "0:;0:;0:;0:;",
    "0:;0:;0:;0:;0:;x",
    "2:<p>;0:;0:;0:;0:;",
    "99999999999999999999:;0:;0:;0:;0:;",
    # a string of five parts that `tr_plain_form()` cannot give
    "0:;0:;0:;0:;0:;",
    "0:;0:;0:;6:<br />;1:x;",
    "0:;0:;0:;0:;1:\n;",
    "0:;0:;0:;8:<br />\n\n;0:;",
    "3:<p>;0:;0:;0:;0:;",
    "0:;0:;7:</p><p>;0:;0:;",
    "2:ab;2:cd;0:;0:;0:;",
    "5:<div>;6:</div>;0:;0:;0:;",
    "0:;0:;0:;4:<hr>;0:;"
  )
  for (x in bad) {
    expect_null(tr_form_decode(x), info = x)
  }
})

test_that("a cell is read back with the tags of its line", {
  form <- tr_plain_form("<p>One<br />Two</p>")
  expect_identical(tr_plain_read("Un\nDeux", form), "<p>Un<br />Deux</p>")
  expect_identical(tr_plain_read("", form), "")
  # blank lines alone give one empty paragraph
  paragraphs <- tr_plain_form("<p>One</p><p>Two</p>")
  expect_identical(tr_plain_restore("\n\n", paragraphs), "<p></p>")
  # a text written with its tags is taken as it is
  expect_identical(
    tr_plain_read("<p>Un</p><p>Deux</p>", form),
    "<p>Un</p><p>Deux</p>"
  )
  expect_identical(tr_plain_read("Un<BR>Deux", form), "Un<BR>Deux")
  # a source text without a line break: the usual tag
  form <- tr_plain_form("<p>One</p>")
  expect_identical(tr_plain_read("Un\nDeux", form), "<p>Un<br />Deux</p>")
  # one paragraph: a blank line is two line breaks
  expect_identical(
    tr_plain_read("Un\n\nDeux", form),
    "<p>Un<br /><br />Deux</p>"
  )
  # paragraphs: blank lines between two, however many, none at the ends
  form <- tr_plain_form("<p>One</p>\n<p>Two</p>")
  expect_identical(
    tr_plain_read("Un\n\n\nDeux\n\n", form),
    "<p>Un</p>\n<p>Deux</p>"
  )
  expect_identical(
    tr_plain_read("Un\nDeux\n\nTrois\n\nQuatre", form),
    "<p>Un<br />Deux</p>\n<p>Trois</p>\n<p>Quatre</p>"
  )
  # the form of a text read from a cell whose lines end as Windows writes
  # them
  form <- tr_plain_form("<p>One</p>\n<p>Two</p>")
  crlf <- gsub("\n", "\r\n", tr_form_encode(form), fixed = TRUE)
  expect_null(tr_form_decode(crlf))
  expect_identical(tr_form_decode(lss_eol(crlf)), form)
  # line breaks only, a new line after each tag
  form <- tr_plain_form("One<br>\nTwo")
  expect_identical(
    tr_plain_read("Un\nDeux\nTrois", form),
    "Un<br>\nDeux<br>\nTrois"
  )
})

test_that("a line is shown in plain text when both its texts can be read back", {
  source <- c(
    "<p>One<br />Two</p>",
    "No tag",
    "<p>One</p>",
    "<p>One</p>",
    "<div><p>One</p></div>",
    "<p>One</p>"
  )
  translation <- c("", "", "<p>Un</p>", "Un", "", "<p>Un</p><p>Deux</p>")
  got <- tr_plain_table(source, translation)
  expect_identical(
    got$source,
    c("One\nTwo", "No tag", "One", source[4:6])
  )
  expect_identical(got$translation, c("", "", "Un", translation[4:6]))
  expect_identical(nzchar(got$form), c(TRUE, FALSE, TRUE, FALSE, FALSE, FALSE))
  # the two cells of a line are read back with the form of the line
  for (i in which(nzchar(got$form))) {
    form <- tr_form_decode(got$form[i])
    expect_identical(tr_plain_read(got$source[i], form), source[i])
    expect_identical(tr_plain_read(got$translation[i], form), translation[i])
  }
  empty <- tr_plain_table(character(0), character(0))
  expect_identical(nrow(empty), 0L)
  expect_named(empty, c("source", "translation", "form"))
})

# A table with paragraphs and line breaks: the third text has a translation.
tr_html_table <- function() {
  src <- c(
    "<p>Dear {TOKEN:FIRSTNAME},</p>\n<p>Line one<br />Line two</p>",
    "Line one<br />\nLine two",
    "<p>Hello <strong>you</strong> &amp; all</p>",
    "<div><p>Kept as it is</p></div>",
    "No tag"
  )
  data.frame(
    type = "question",
    label = "Question",
    code = paste0("Q", 1:5),
    block = paste0("question:", 1:5),
    source = src,
    translation = c("", "", "<p>Bonjour <strong>vous</strong></p>", "", ""),
    comment = "",
    key = paste0("question:Q", 1:5, ":text"),
    hash = tr_hash(src),
    stringsAsFactors = FALSE
  )
}

test_that("the Excel file shows paragraphs and line breaks as plain text", {
  tr_skip_without_openxlsx2()
  tab <- tr_html_table()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  cells <- tr_xlsx_sheet(path)
  expect_identical(
    lss_eol(cells[[3]]),
    c(
      "Dear {TOKEN:FIRSTNAME},\n\nLine one\nLine two",
      "Line one\nLine two",
      "Hello <strong>you</strong> &amp; all",
      "<div><p>Kept as it is</p></div>",
      "No tag"
    )
  )
  expect_identical(
    cells[[4]],
    c(NA, NA, "Bonjour <strong>vous</strong>", NA, NA)
  )
  expect_identical(cells$initial, cells[[4]])
  expect_identical(is.na(cells$form), c(FALSE, FALSE, FALSE, TRUE, TRUE))
  # the file reads back as the texts the survey stores
  got <- tr_read_file(path)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$hash, tab$hash)
  expect_identical(got$table$initial, tr_hash(tab$translation))
  # the translator types plain text, with line breaks in the cells
  typed <- c(
    "Madame, Monsieur {TOKEN:FIRSTNAME},\n\nLigne un\r\nLigne deux",
    "Ligne un\nLigne deux\nLigne trois",
    "Salut <strong>vous</strong> &amp; tous",
    "<div><p>Garde tel quel</p></div>",
    "Sans balise"
  )
  tr_type_in_xlsx(path, list(typed, rep("", 5)))
  got <- tr_read_file(path)
  expect_identical(
    got$table$translation,
    c(
      "<p>Madame, Monsieur {TOKEN:FIRSTNAME},</p>\n<p>Ligne un<br />Ligne deux</p>",
      "Ligne un<br />\nLigne deux<br />\nLigne trois",
      "<p>Salut <strong>vous</strong> &amp; tous</p>",
      "<div><p>Garde tel quel</p></div>",
      "Sans balise"
    )
  )
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$initial, tr_hash(tab$translation))
})

test_that("an Excel file without the form of its lines reads as it is written", {
  tr_skip_without_openxlsx2()
  tab <- tr_html_table()
  path <- tempfile(fileext = ".xlsx")
  tr_write_file(tab, tr_meta_fixture(), path, "xlsx")
  cells <- tr_xlsx_sheet(path)
  col <- which(names(cells) == "form")
  expect_identical(col, 9L)
  # the column is emptied, then holds what is no form
  for (value in list(rep(NA_character_, 5), rep("x", 5))) {
    wb <- openxlsx2::wb_load(path)
    wb$add_data(
      sheet = 1,
      x = value,
      start_col = col,
      start_row = 2,
      col_names = FALSE,
      na = NULL
    )
    wb$save(path, overwrite = TRUE)
    got <- tr_read_file(path)
    expect_identical(lss_eol(got$table$source), lss_eol(cells[[3]]))
    expect_identical(got$table$translation, tr_cell_text(cells[[4]]))
  }
})

# The demo survey with paragraphs and line breaks in two English texts: the
# welcome text, which German has too, and the end text, which German lacks.
tr_html_survey <- function() {
  en <- "/document/surveys_languagesettings/rows/row[surveyls_language='en']"
  de <- "/document/surveys_languagesettings/rows/row[surveyls_language='de']"
  path <- tr_edited_copy(
    tr_demo_path(),
    en,
    "surveyls_welcometext",
    "<p>Welcome.</p>\n<p>Two lines<br />of <em>text</em>.</p>"
  )
  path <- tr_edited_copy(
    path,
    de,
    "surveyls_welcometext",
    "<p>Willkommen.</p>\n<p>Zwei Zeilen<br />mit <em>Text</em>.</p>"
  )
  path <- tr_edited_copy(
    path,
    en,
    "surveyls_endtext",
    "Thank you.<br />\nGoodbye."
  )
  tr_edited_copy(path, de, "surveyls_endtext", "")
}

test_that("an Excel file of plain texts changes nothing until a cell is typed", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_html_survey()
  texts <- tr_texts(tr_read_doc(src), "en", "de")$texts
  welcome <- "survey:welcometext"
  end <- "survey:endtext"
  expect_true(all(c(welcome, end) %in% texts$key))
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "de", from = "en")
  cells <- tr_xlsx_sheet(xlsx)
  expect_identical(
    lss_eol(cells[[3]][cells$key == welcome]),
    "Welcome.\n\nTwo lines\nof <em>text</em>."
  )
  expect_identical(
    lss_eol(cells[[4]][cells$key == welcome]),
    "Willkommen.\n\nZwei Zeilen\nmit <em>Text</em>."
  )
  expect_identical(
    lss_eol(cells[[3]][cells$key == end]),
    "Thank you.\nGoodbye."
  )
  # the file as it was written
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlsx, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
  # the translator types the two texts as plain text
  wb <- openxlsx2::wb_load(xlsx)
  typed <- c(
    "Herzlich willkommen.\n\nZwei Zeilen\nmit <em>Text</em>.",
    "Vielen Dank.\nAuf Wiedersehen."
  )
  rows <- match(c(welcome, end), cells$key) + 1L
  for (i in 1:2) {
    wb$add_data(sheet = 1, x = typed[i], start_col = 4, start_row = rows[i])
  }
  wb$save(xlsx, overwrite = TRUE)
  chk <- tr_apply_quiet(src, xlsx, out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$counts[["translated"]], 2L)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(
    after$current[after$key == welcome],
    "<p>Herzlich willkommen.</p>\n<p>Zwei Zeilen<br />mit <em>Text</em>.</p>"
  )
  expect_identical(
    after$current[after$key == end],
    "Vielen Dank.<br />\nAuf Wiedersehen."
  )
  others <- !after$key %in% c(welcome, end)
  expect_identical(after$current[others], texts$current[others])
})

test_that("a plain text typed as the source text is the same as the source", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_html_survey()
  xlsx <- tempfile(fileext = ".xlsx")
  write_translation_file(src, xlsx, to = "de", from = "en")
  cells <- tr_xlsx_sheet(xlsx)
  row <- match("survey:endtext", cells$key) + 1L
  wb <- openxlsx2::wb_load(xlsx)
  wb$add_data(
    sheet = 1,
    x = cells[[3]][row - 1L],
    start_col = 4,
    start_row = row
  )
  wb$save(xlsx, overwrite = TRUE)
  chk <- check_translation_file(xlsx, src)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  p <- as.data.frame(chk)
  expect_identical(p$key[p$problem == "same_as_source"], "survey:endtext")
  # a line break less than the source text has is reported
  wb$add_data(
    sheet = 1,
    x = "Vielen Dank. Tschuess.",
    start_col = 4,
    start_row = row
  )
  wb$save(xlsx, overwrite = TRUE)
  p <- as.data.frame(check_translation_file(xlsx, src))
  hit <- p[p$problem == "tags_differ", , drop = FALSE]
  expect_identical(hit$key, "survey:endtext")
  expect_identical(hit$severity, "warning")
})

# ---- XLIFF -------------------------------------------------------------------

test_that("tr_inline() cuts a text into its tags and what stands between", {
  x <- "<p>A <strong>b</strong><br />c <img src=\"x.png\"> d</p>"
  got <- tr_inline(x)
  expect_identical(
    got$kind,
    c("bpt", "text", "bpt", "text", "ept", "ph", "text", "ph", "text", "ept")
  )
  expect_identical(got$id, c(1L, NA, 2L, NA, 2L, 3L, NA, 4L, NA, 1L))
  expect_identical(
    got$name,
    c("p", NA, "strong", NA, "strong", "br", NA, "img", NA, "p")
  )
  expect_identical(paste(got$text, collapse = ""), x)
  expect_identical(
    tr_inline_ctype(got$name, got$kind),
    c("x-html-p", NA, "bold", NA, "bold", "lb", NA, "image", NA, "x-html-p")
  )
  # a text without a tag is one piece
  plain <- tr_inline("a < b & c > d")
  expect_identical(plain$kind, "text")
  expect_identical(plain$text, "a < b & c > d")
  expect_identical(nrow(tr_inline("")), 1L)
})

test_that("tr_inline() keeps a tag without its partner as a code of its own", {
  got <- tr_inline("a</b> c <i>d")
  expect_identical(got$kind, c("text", "it", "text", "it", "text"))
  expect_identical(got$pos, c(NA, "close", NA, "open", NA))
  expect_identical(got$id, c(NA, 1L, NA, 2L, NA))
  # tags that cross: the inner pair is one, the two others stand alone
  got <- tr_inline("<b><i>x</b></i>")
  expect_identical(got$kind, c("it", "bpt", "text", "it", "ept"))
  expect_identical(got$pos, c("open", NA, NA, "close", NA))
  expect_identical(got$id, c(1L, 2L, NA, 3L, 2L))
  # a comment, a tag closed in itself and upper case
  x <- "<!-- a\nnote --><SPAN class=\"x\"/><EM>y</em>"
  got <- tr_inline(x)
  expect_identical(got$kind, c("ph", "ph", "bpt", "text", "ept"))
  expect_identical(got$name, c(NA, "span", "em", NA, "em"))
  expect_identical(
    tr_inline_ctype(got$name, got$kind),
    c(NA, "x-html-span", "italic", NA, "italic")
  )
  expect_identical(paste(got$text, collapse = ""), x)
  expect_identical(
    tr_inline_ctype(c("u", "a", "i", "table"), c("bpt", "it", "it", "bpt")),
    c("underlined", "link", "italic", "x-html-table")
  )
})

test_that("the XLIFF file writes the tags of a text as inline codes", {
  tab <- tr_html_table()
  tab$source[5] <- "a < b &amp; c&nbsp;d \"e\" ]]> f"
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  doc <- xml2::read_xml(path)
  src <- xml2::xml_find_all(doc, "//*[local-name()='source']")
  tgt <- xml2::xml_find_all(doc, "//*[local-name()='target']")
  # the text of an element is the text the survey stores
  expect_identical(xml2::xml_text(src), tab$source)
  expect_identical(xml2::xml_text(tgt), tab$translation)
  codes <- function(node) {
    kids <- xml2::xml_children(node)
    data.frame(
      name = xml2::xml_name(kids),
      id = xml2::xml_attr(kids, "id"),
      ctype = xml2::xml_attr(kids, "ctype"),
      text = xml2::xml_text(kids),
      stringsAsFactors = FALSE
    )
  }
  first <- codes(src[[1]])
  expect_identical(first$name, c("bpt", "ept", "bpt", "ph", "ept"))
  expect_identical(first$id, c("1", "1", "2", "3", "2"))
  expect_identical(first$ctype, c("x-html-p", NA, "x-html-p", "lb", NA))
  expect_identical(first$text, c("<p>", "</p>", "<p>", "<br />", "</p>"))
  third <- codes(tgt[[3]])
  expect_identical(third$name, c("bpt", "bpt", "ept", "ept"))
  expect_identical(third$id, c("1", "2", "2", "1"))
  expect_identical(third$ctype, c("x-html-p", "bold", NA, NA))
  expect_identical(nrow(codes(src[[5]])), 0L)
  expect_identical(nrow(codes(tgt[[1]])), 0L)
  # what stands between the codes is text, new lines included
  between <- xml2::xml_text(xml2::xml_find_all(src[[1]], "./text()"))
  expect_identical(
    between,
    c("Dear {TOKEN:FIRSTNAME},", "\n", "Line one", "Line two")
  )
  # the file reads back as the texts the survey stores
  got <- tr_read_file(path)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$initial, tr_hash(tab$translation))
})

test_that("a tag without its partner is an isolated code that says its side", {
  tab <- tr_html_table()
  tab$source[1] <- "a</b> c <i>d"
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  doc <- xml2::read_xml(path)
  src <- xml2::xml_find_first(doc, "//*[local-name()='source']")
  kids <- xml2::xml_children(src)
  expect_identical(xml2::xml_name(kids), c("it", "it"))
  expect_identical(xml2::xml_attr(kids, "pos"), c("close", "open"))
  expect_identical(tr_read_file(path)$table$source[1], tab$source[1])
})

test_that("an XLIFF file with inline codes applies as it is translated", {
  skip_on_cran()
  src <- tr_html_survey()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  # the file as it was written
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
  # a translation tool copies the codes of the source into the target and
  # the translator writes between them
  doc <- xml2::read_xml(xlf)
  unit <- xml2::xml_find_first(
    doc,
    "//*[local-name()='trans-unit'][@resname='survey:endtext']"
  )
  source <- xml2::xml_find_first(unit, "./*[local-name()='source']")
  target <- xml2::xml_find_first(unit, "./*[local-name()='target']")
  expect_identical(xml2::xml_attr(target, "state"), "needs-translation")
  for (node in xml2::xml_contents(source)) {
    xml2::xml_add_child(target, node)
  }
  words <- xml2::xml_find_all(target, "./text()")
  expect_length(words, 2L)
  xml2::xml_text(words[[1]]) <- "Vielen Dank."
  xml2::xml_text(words[[2]]) <- "\nAuf Wiedersehen."
  xml2::xml_set_attr(target, "state", "translated")
  xml2::write_xml(doc, xlf)
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$counts[["translated"]], 1L)
  after <- tr_texts(tr_read_doc(out), "en", "de")$texts
  expect_identical(
    after$current[after$key == "survey:endtext"],
    "Vielen Dank.<br />\nAuf Wiedersehen."
  )
  # a target that lost a code is reported
  xml2::xml_remove(xml2::xml_find_first(target, "./*[local-name()='ph']"))
  xml2::write_xml(doc, xlf)
  p <- as.data.frame(check_translation_file(xlf, src))
  hit <- p[p$problem == "tags_differ", , drop = FALSE]
  expect_identical(hit$key, "survey:endtext")
})

test_that("a target that holds tags and no text is no translation", {
  skip_on_cran()
  src <- tr_html_survey()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  # the codes of the source text and no word between them: in a text German
  # lacks, and in place of a German text
  doc <- xml2::read_xml(xlf)
  for (key in c("survey:endtext", "survey:welcometext")) {
    unit <- xml2::xml_find_first(
      doc,
      sprintf("//*[local-name()='trans-unit'][@resname='%s']", key)
    )
    source <- xml2::xml_find_first(unit, "./*[local-name()='source']")
    target <- xml2::xml_find_first(unit, "./*[local-name()='target']")
    xml2::xml_remove(xml2::xml_contents(target))
    for (node in xml2::xml_find_all(source, "./*")) {
      xml2::xml_add_child(target, node)
    }
    xml2::xml_set_attr(target, "state", "translated")
  }
  xml2::write_xml(doc, xlf)
  tab <- tr_read_file(xlf)$table
  expect_identical(
    tab$translation[tab$key == "survey:welcometext"],
    "<p></p><p><br /><em></em></p>"
  )
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
  p <- as.data.frame(chk)
  gone <- p[p$problem == "translation_deleted", , drop = FALSE]
  expect_identical(gone$key, "survey:welcometext")
  expect_identical(
    gone$message,
    "The target holds tags and no text: the survey keeps its text."
  )
  # tags around a text, an image or a number are a text
  expect_true(tr_has_content("<p>12</p>"))
  expect_true(tr_has_content("<p>&amp;</p>"))
  expect_false(tr_has_content("<p> &nbsp;<br />\n&#160;&#xA0;</p>"))
  expect_false(tr_has_content(""))
})

test_that("a text made of tags only reads back from the XLIFF file", {
  skip_on_cran()
  tab <- tr_html_table()
  tab$source <- c(
    "<img src=\"logo.png\" />",
    "<p><img src=\"a.png\"></p>",
    "<!-- a note -->",
    "<br>",
    "<p><strong></strong></p>\n<p><br /></p>"
  )
  tab$translation <- c("<img src=\"logo_fr.png\" />", "", "", "<br>", "")
  path <- tempfile(fileext = ".xlf")
  tr_write_file(tab, tr_meta_fixture(), path, "xliff", original = "s.lss")
  got <- tr_read_file(path)
  expect_identical(got$table$source, tab$source)
  expect_identical(got$table$translation, tab$translation)
  expect_identical(got$table$initial, tr_hash(tab$translation))
  # a survey whose end text is an image in both languages: the file as it
  # was written changes nothing
  en <- "/document/surveys_languagesettings/rows/row[surveyls_language='en']"
  de <- "/document/surveys_languagesettings/rows/row[surveyls_language='de']"
  src <- tr_edited_copy(
    tr_demo_path(),
    en,
    "surveyls_endtext",
    "<img src=\"logo.png\" />"
  )
  src <- tr_edited_copy(
    src,
    de,
    "surveyls_endtext",
    "<p><img src=\"logo_de.png\" /></p>"
  )
  for (ext in c(".xlf", ".xlsx")) {
    if (ext == ".xlsx" && !requireNamespace("openxlsx2", quietly = TRUE)) {
      next
    }
    file <- tempfile(fileext = ext)
    write_translation_file(src, file, to = "de", from = "en")
    out <- tempfile(fileext = ".lss")
    chk <- tr_apply_quiet(src, file, out)
    expect_identical(chk$counts[["translated"]], 0L, info = ext)
    expect_identical(chk$n_errors + chk$n_warnings, 0L, info = ext)
    expect_identical(tr_bytes(out), tr_bytes(src), info = ext)
  }
})

test_that("a translation of tags only that is left as written says nothing", {
  skip_on_cran()
  de <- "/document/surveys_languagesettings/rows/row[surveyls_language='de']"
  src <- tr_edited_copy(
    tr_html_survey(),
    de,
    "surveyls_endtext",
    "<p>&nbsp;</p>"
  )
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlf, out)
  p <- as.data.frame(chk)
  expect_false("translation_deleted" %in% p$problem)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
  # without the record of the text the target started with, the target is
  # read as empty and the survey keeps its text
  tr_drop_initial(xlf)
  chk <- tr_apply_quiet(src, xlf, out)
  expect_identical(chk$counts[["translated"]], 0L)
  expect_identical(tr_bytes(out), tr_bytes(src))
})

test_that("two lists of tags that differ by a count do not print the same", {
  skip_on_cran()
  expect_identical(tr_count_list(c("br", "br", "p")), "2 br, p")
  expect_identical(tr_count_list(c("p", "br", "p", "br", "br")), "2 p, 3 br")
  expect_identical(tr_count_list("p"), "p")
  expect_identical(tr_count_list(character(0)), "none")
  # a line break more than the source text has
  src <- tr_html_survey()
  xlf <- tempfile(fileext = ".xlf")
  write_translation_file(src, xlf, to = "de", from = "en")
  tr_fill_xliff(xlf, function(source, key) {
    if (key == "survey:endtext") "Danke.<br />\nAuf<br />\nWiedersehen." else NA
  })
  p <- as.data.frame(check_translation_file(xlf, src))
  expect_identical(
    p$message[p$problem == "tags_differ"],
    "The HTML tags differ from the source (source: br; translation: 2 br)."
  )
})
