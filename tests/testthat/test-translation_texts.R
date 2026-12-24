test_that("tr_texts() gives unique keys, stable from one call to the next", {
  doc <- tr_read_doc(tr_demo_path())
  a <- tr_texts(doc, "en", "it")$texts
  b <- tr_texts(tr_read_doc(tr_demo_path()), "en", "it")$texts
  expect_gt(nrow(a), 100L)
  expect_false(anyDuplicated(a$key) > 0L)
  expect_identical(a$key, b$key)
  expect_true(all(nzchar(trimws(a$source))))
  expect_true(all(is.na(a$current)))
  expect_identical(a$key[1], "survey:title")
  expect_true(all(
    c("question:respondentrole:text", "answer:respondentrole:0:ST") %in% a$key
  ))
})

test_that("tr_texts() covers every localized section with texts", {
  tx <- tr_texts(tr_read_doc(tr_rich_path()), "en", "de")
  t <- tx$texts
  expect_setequal(
    unique(t$section),
    c(
      "surveys_languagesettings",
      "group_l10ns",
      "question_l10ns",
      "answer_l10ns",
      "question_attributes",
      "quota_languagesettings",
      "assessments"
    )
  )
  expect_true(all(
    c(
      "title",
      "welcometext",
      "endtext",
      "email_invite_subj",
      "email_invite",
      "group_name",
      "question",
      "help",
      "subquestion",
      "answer",
      "attribute:rank_title",
      "quota_message",
      "assessment_name",
      "assessment_message"
    ) %in%
      t$type
  ))
  expect_true(all(
    c(
      "assessment:1:name",
      "assessment:2:message",
      "survey:email_invite_subj"
    ) %in%
      t$key
  ))
  expect_true(any(
    startsWith(t$key, "attribute:") &
      endsWith(t$key, ":rank_title")
  ))
  expect_true(any(grepl("^quota:.+:message$", t$key)))
  expect_true(any(grepl("^subquestion:[^:]+:0:", t$key)))
  expect_false(anyNA(t$current))
  # defaultvalue_l10ns is localized (rows cloned) but never translated
  expect_true("defaultvalue_l10ns" %in% names(tx$sections))
})

test_that("tr_texts() gives each text a code and a block", {
  t <- tr_texts(tr_read_doc(tr_rich_path()), "en", "de")$texts
  code_of <- function(key) t$code[t$key == key]
  expect_identical(code_of("survey:title"), "")
  expect_identical(code_of("group:1:name"), "1")
  expect_identical(code_of("question:respondentrole:text"), "respondentrole")
  expect_identical(
    code_of("answer:respondentrole:0:ST"),
    "respondentrole / ST"
  )
  expect_identical(code_of("assessment:2:message"), "2")
  expect_identical(code_of("survey:email_invite"), "")
  # the texts of a question share a block, which no other text has
  q <- t$block[t$key == "question:respondentrole:text"]
  inside <- t$block == q
  expect_identical(
    sub(":.*$", "", t$type[inside]),
    c("question", rep("answer", sum(inside) - 1L))
  )
  expect_true(all(grepl("respondentrole", t$key[inside], fixed = TRUE)))
  # the subject of an e-mail and its text too
  expect_identical(
    t$block[t$key %in% c("survey:email_invite_subj", "survey:email_invite")],
    rep("email:email_invite", 2L)
  )
  # a block is one run of lines
  runs <- rle(t$block)$values
  expect_identical(anyDuplicated(runs), 0L)
  # the two scales of a dual-scale array name their answers, the columns of
  # an array of numbers are columns
  expect_true(all(c("answer_scale:0", "answer_scale:1") %in% t$type))
  expect_true("subquestion_column" %in% t$type)
})

test_that("tr_dedupe_keys() numbers the second and later copies", {
  expect_identical(
    tr_dedupe_keys(c("a", "b", "a", "a")),
    c("a", "b", "a#2", "a#3")
  )
  expect_identical(tr_dedupe_keys(character(0)), character(0))
})

test_that("a document read and written back is identical to the byte", {
  for (f in c("demo_survey.lss", "audit_demo.lss")) {
    path <- system.file("extdata", f, package = "lssdoc")
    out <- tempfile(fileext = ".lss")
    xml2::write_xml(tr_read_doc(path), out, options = character())
    expect_identical(tr_bytes(out), tr_bytes(path))
  }
})

test_that("tr_write_language() clones rows after their source, with new ids", {
  doc <- tr_read_doc(tr_rich_path())
  tx <- tr_texts(doc, "en", "it")
  key <- "question:respondentrole:text"
  tr_write_language(doc, tx, "en", "it", c(stats::setNames("Ruolo", key)))
  out <- tempfile(fileext = ".lss")
  xml2::write_xml(doc, out, options = character())
  lss <- read_lss(out)
  expect_true("it" %in% lss$languages)
  expect_match(lss$surveys$additional_languages, "\\bit$")
  ql <- lss$question_l10ns
  before <- ql[ql$language != "it", ]
  expect_false(anyDuplicated(ql$id) > 0L)
  it <- ql[ql$language == "it", ]
  expect_identical(nrow(it), sum(ql$language == "en"))
  expect_true(all(as.numeric(it$id) > max(as.numeric(before$id))))
  qid <- lss$questions$qid[lss$questions$title == "respondentrole"]
  expect_identical(it$question[it$qid == qid], "Ruolo")
  # the clone follows its source row
  en_rows <- which(ql$language == "en")
  expect_identical(ql$language[en_rows + 1L], rep("it", length(en_rows)))
  # an assessment keeps its id in the new language
  as <- lss$assessments
  expect_setequal(as$id[as$language == "it"], c("4", "9"))
})

test_that("carriage returns and a byte order mark are written back to the byte", {
  for (kind in c("crlf", "mixed", "bom")) {
    path <- tr_cr_path(kind)
    doc <- tr_read_doc(path)
    # a mark stands for the carriage returns; a file without any needs none
    expect_identical(is.null(attr(doc, "tr_io")$mark), kind == "bom")
    expect_identical(tr_serialize(doc), tr_bytes(path), info = kind)
    out <- tempfile(fileext = ".lss")
    tr_write_doc(doc, out)
    expect_identical(tr_bytes(out), tr_bytes(path), info = kind)
  }
})

test_that("the texts of a file with carriage returns have plain line breaks", {
  lf <- tr_texts(tr_read_doc(tr_demo_path()), "en", "de")$texts
  crlf <- tr_texts(tr_read_doc(tr_cr_path("crlf")), "en", "de")$texts
  expect_identical(crlf, lf)
  mixed <- tr_texts(tr_read_doc(tr_cr_path("mixed")), "en", "de")$texts
  all_texts <- c(mixed$source, mixed$current)
  expect_false(any(grepl("\r", all_texts, fixed = TRUE)))
  expect_false(any(grepl("[\\x{e000}-\\x{f8ff}]", all_texts, perl = TRUE)))
  expect_true(any(grepl("\nBye\n", mixed$source, fixed = TRUE)))
})

test_that("a file that cannot be rewritten is refused", {
  txt <- rawToChar(tr_bytes(tr_demo_path()))
  Encoding(txt) <- "UTF-8"
  utf16 <- tempfile(fileext = ".lss")
  writeBin(
    c(
      as.raw(c(0xff, 0xfe)),
      iconv(txt, "UTF-8", "UTF-16LE", toRaw = TRUE)[[1]]
    ),
    utf16
  )
  expect_error(tr_read_doc(utf16), class = "lssdoc_unsupported_encoding")
  broken <- tempfile(fileext = ".lss")
  writeLines("<document><a></document>", broken)
  expect_error(tr_read_doc(broken), class = "lssdoc_invalid_xml")
  # a NUL byte: the text cannot be read, nor the XML
  writeBin(
    c(charToRaw("<document>"), as.raw(0), charToRaw("</document>")),
    broken
  )
  expect_error(tr_read_doc(broken), class = "lssdoc_invalid_xml")
})

test_that("a document without the frame of its file is written as it is", {
  plain <- xml2::read_xml("<document/>")
  expect_match(rawToChar(tr_serialize(plain)), "<document/>", fixed = TRUE)
  other <- xml2::read_xml("<root/>")
  attr(other, "tr_io") <- list(mark = NULL, head = raw(), tail = raw())
  expect_match(rawToChar(tr_serialize(other)), "<root/>", fixed = TRUE)
  expect_null(tr_root_span("<root/>"))
  expect_null(tr_root_span("</document> <document>"))
})

test_that("no mark is found in a text that holds every one of them", {
  marks <- intToUtf8(0xe000 + 0:63)
  expect_null(tr_free_mark(marks))
  expect_identical(tr_free_mark("abc"), intToUtf8(0xe000))
})

# A survey file made of the sections given, each a data frame of its rows,
# or NULL for a section without fields.
tr_doc_of <- function(sections, languages = "<language>en</language>") {
  tag <- function(name, x) sprintf("<%s>%s</%s>", name, x, name)
  all <- function(x) paste(x, collapse = "")
  one <- function(name, df) {
    if (is.null(df)) {
      return(sprintf("<%s/>", name))
    }
    fields <- names(df)
    rows <- vapply(
      seq_len(nrow(df)),
      \(i) tag("row", all(tag(fields, unlist(df[i, ])))),
      character(1)
    )
    tag(
      name,
      paste0(
        tag("fields", all(tag("fieldname", fields))),
        tag("rows", all(rows))
      )
    )
  }
  body <- unlist(Map(one, names(sections), sections))
  xml2::read_xml(tag(
    "document",
    paste0(tag("languages", languages), all(body))
  ))
}

test_that("a section without fields, or of an unknown kind, is read with care", {
  doc <- tr_doc_of(list(groups = NULL))
  expect_null(tr_section(doc, "groups"))
  spec <- tr_section_spec(list(
    name = "foo_l10ns",
    fields = c("id", "fooid", "language")
  ))
  expect_identical(spec, list(lang = "language", entity = "fooid", id = "id"))
  spec <- tr_section_spec(list(
    name = "foo_l10ns",
    fields = c("fooid", "language")
  ))
  expect_identical(spec$entity, "fooid")
  expect_null(spec$id)
  expect_null(tr_section_spec(list(
    name = "foo_l10ns",
    fields = c("id", "language")
  )))
  expect_null(tr_section_spec(list(
    name = "group_l10ns",
    fields = c("id", "language")
  )))
})

test_that("the languages of a file without the section surveys", {
  info <- tr_doc_info(tr_doc_of(list()))
  expect_identical(info$base, "en")
  expect_identical(info$additional, character(0))
})

test_that("tr_texts() reads a file that lacks optional fields and sections", {
  df <- function(...) data.frame(..., stringsAsFactors = FALSE)
  l10n <- df(id = "1", gid = "1", group_name = "G", language = "en")
  doc <- tr_doc_of(list(
    groups = df(gid = "1", sid = "9"),
    questions = df(
      qid = c("1", "2"),
      parent_qid = "0",
      gid = c("1", "2"),
      title = c("Q1", "Q2"),
      question_order = "0"
    ),
    subquestions = df(
      qid = "3",
      parent_qid = "1",
      gid = "1",
      title = "SQ1",
      question_order = "0"
    ),
    answers = df(aid = "5", qid = "1", code = "A1"),
    question_l10ns = df(
      id = c("1", "2", "3"),
      qid = c("1", "2", "3"),
      question = c("First", "Orphan", "Sub"),
      language = "en"
    ),
    answer_l10ns = df(id = "1", aid = "5", answer = "Yes", language = "en"),
    group_l10ns = l10n,
    group_l10ns = l10n,
    quota_languagesettings = NULL
  ))
  t <- tr_texts(doc, "en", "de")$texts
  expect_identical(t$source, c("G", "First", "Sub", "Yes", "Orphan"))
  expect_identical(t$code, c("1", "Q1", "Q1 / SQ1", "Q1 / A1", "Q2"))
  empty <- tr_texts(tr_doc_of(list()), "en", "de")$texts
  expect_identical(nrow(empty), 0L)
  expect_identical(names(empty), names(t))
})

test_that("tr_set_field() adds a field the row lacks", {
  row <- xml2::read_xml("<row><id>1</id></row>")
  tr_set_field(row, "help", "Text")
  expect_identical(xml2::xml_text(xml2::xml_child(row, "help")), "Text")
})

test_that("a new language is added to a file that lists none, its ids from 1", {
  doc <- tr_doc_of(
    list(
      groups = data.frame(gid = "1"),
      questions = data.frame(
        qid = "1",
        parent_qid = "0",
        gid = "1",
        title = "Q1",
        question_order = "0"
      ),
      question_l10ns = data.frame(
        id = "",
        qid = "1",
        question = "A",
        language = "en"
      )
    ),
    languages = ""
  )
  tx <- tr_texts(doc, "en", "de")
  written <- tr_write_language(doc, tx, "en", "de", c("question:Q1:text" = "A"))
  expect_identical(written, 0L)
  langs <- xml2::xml_find_all(doc, "/document/languages/language")
  expect_identical(xml2::xml_text(langs), "de")
  de <- xml2::xml_find_first(doc, "//question_l10ns/rows/row[language='de']")
  expect_identical(xml2::xml_text(xml2::xml_child(de, "id")), "1")
})

test_that("a key does not depend on which texts are filled in", {
  keys <- function(help1, help2) {
    tr_texts(tr_tiny_doc(help1, help2), "en", "de")$texts$key
  }
  expect_identical(
    keys("H", "H"),
    c(
      "question:Q1:text",
      "question:Q1:help",
      "question:Q1:text#2",
      "question:Q1:help#2"
    )
  )
  expect_identical(
    keys("", "H"),
    c("question:Q1:text", "question:Q1:text#2", "question:Q1:help#2")
  )
})
