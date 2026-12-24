# The state of the writer for the fixture document, in the body.
docx_fixture_state <- function(...) {
  st <- docx_state(doc_fixture(...))
  st$rels <- docx_rels()
  st
}

w_t <- function(text, props = "") {
  paste0("<w:r>", props, "<w:t xml:space=\"preserve\">", text, "</w:t></w:r>")
}

test_that("text is escaped and kept as it is", {
  st <- docx_fixture_state()
  expect_identical(
    docx_par(doc_par(" a < b & c > d \"e\" caf\u00e9 "), st, 9000L),
    paste0("<w:p>", w_t(" a &lt; b &amp; c &gt; d \"e\" caf\u00e9 "), "</w:p>")
  )
  expect_identical(docx_par(doc_par(), st, 9000L), "<w:p></w:p>")
  expect_identical(
    docx_attr("a \"b\" & <c>"),
    "a &quot;b&quot; &amp; &lt;c&gt;"
  )
})

test_that("run properties come in the order of the schema", {
  st <- docx_fixture_state()
  run <- doc_text(
    "a",
    lang = "fr-CH",
    vert = "super",
    underline = TRUE,
    size = 10.5,
    color = "#133B52",
    noproof = TRUE,
    italic = FALSE,
    bold = TRUE,
    font = "code"
  )
  expect_identical(
    docx_rpr(run, st),
    paste0(
      "<w:rPr><w:rFonts w:ascii=\"Consolas\" w:hAnsi=\"Consolas\"",
      " w:eastAsia=\"Consolas\" w:cs=\"Consolas\"/><w:b/><w:bCs/>",
      "<w:i w:val=\"0\"/><w:iCs w:val=\"0\"/><w:noProof/>",
      "<w:color w:val=\"133B52\"/><w:sz w:val=\"21\"/><w:szCs w:val=\"21\"/>",
      "<w:u w:val=\"single\"/><w:vertAlign w:val=\"superscript\"/>",
      "<w:lang w:val=\"fr-CH\" w:eastAsia=\"fr-CH\" w:bidi=\"fr-CH\"/></w:rPr>"
    )
  )
  expect_identical(
    docx_rpr(doc_text("a", noproof = FALSE, underline = FALSE), st),
    "<w:rPr><w:noProof w:val=\"0\"/><w:u w:val=\"none\"/></w:rPr>"
  )
  expect_null(docx_rpr(doc_text("a"), st))
  expect_null(docx_rpr(doc_field("pageref", target = "x"), st))
})

test_that("paragraph properties come in the order of the schema", {
  st <- docx_fixture_state(styles = list(doc_style("Group")))
  par <- doc_par(
    "a",
    style = "Group",
    level = 2,
    align = "justify",
    space_before = 8,
    space_after = 1.5,
    indent = 28,
    hanging = 14,
    keep_next = TRUE,
    keep_lines = FALSE,
    hyphenate = FALSE,
    rule_below = doc_rule(1, "#133B52"),
    tabs = list(doc_tabstop(100), doc_tabstop("end", "right", "dot")),
    id = "anchor_1"
  )
  expect_identical(
    docx_par(par, st, 9000L),
    paste0(
      "<w:p><w:pPr><w:pStyle w:val=\"Group\"/><w:keepNext/>",
      "<w:keepLines w:val=\"0\"/><w:pBdr><w:bottom w:val=\"single\"",
      " w:sz=\"8\" w:space=\"0\" w:color=\"133B52\"/></w:pBdr><w:tabs>",
      "<w:tab w:val=\"left\" w:pos=\"2000\"/>",
      "<w:tab w:val=\"right\" w:leader=\"dot\" w:pos=\"9000\"/></w:tabs>",
      "<w:suppressAutoHyphens/><w:spacing w:before=\"160\" w:after=\"30\"/>",
      "<w:ind w:left=\"560\" w:hanging=\"280\"/><w:jc w:val=\"both\"/>",
      "<w:outlineLvl w:val=\"1\"/></w:pPr>",
      "<w:bookmarkStart w:id=\"1\" w:name=\"anchor_1\"/>",
      w_t("a"),
      "<w:bookmarkEnd w:id=\"1\"/></w:p>"
    )
  )
  expect_identical(
    docx_par(doc_par("b", id = "anchor_2", hyphenate = TRUE), st, 9000L),
    paste0(
      "<w:p><w:pPr><w:suppressAutoHyphens w:val=\"0\"/></w:pPr>",
      "<w:bookmarkStart w:id=\"2\" w:name=\"anchor_2\"/>",
      w_t("b"),
      "<w:bookmarkEnd w:id=\"2\"/></w:p>"
    )
  )
})

test_that("the paragraph mark, a tab and a line break borrow from a run", {
  st <- docx_fixture_state()
  small <- "<w:rPr><w:color w:val=\"6E6E6E\"/><w:sz w:val=\"16\"/><w:szCs w:val=\"16\"/></w:rPr>"
  nine <- "<w:rPr><w:sz w:val=\"18\"/><w:szCs w:val=\"18\"/></w:rPr>"
  par <- doc_par(list(
    doc_text("ST", size = 8, color = "#6E6E6E"),
    doc_tab(),
    doc_text("Student", size = 9, underline = TRUE),
    doc_break(),
    doc_link("https://example.org", doc_text("x", size = 8, color = "#6E6E6E"))
  ))
  expect_identical(
    docx_par(par, st, 9000L),
    paste0(
      "<w:p><w:pPr>",
      small,
      "</w:pPr>",
      w_t("ST", small),
      "<w:r>",
      nine,
      "<w:tab/></w:r>",
      w_t(
        "Student",
        "<w:rPr><w:sz w:val=\"18\"/><w:szCs w:val=\"18\"/><w:u w:val=\"single\"/></w:rPr>"
      ),
      "<w:r>",
      nine,
      "<w:br/></w:r><w:hyperlink r:id=\"rId1\">",
      w_t("x", small),
      "</w:hyperlink></w:p>"
    )
  )
  expect_identical(
    docx_par(doc_par(list(doc_tab(), doc_break(), "a")), st, 9000L),
    paste0("<w:p><w:r><w:tab/></w:r><w:r><w:br/></w:r>", w_t("a"), "</w:p>")
  )
})

test_that("an empty paragraph states the size of its line", {
  st <- docx_fixture_state()
  expect_identical(
    docx_par(doc_par(list(), size = 8), st, 9000L),
    paste0(
      "<w:p><w:pPr><w:rPr><w:sz w:val=\"16\"/><w:szCs w:val=\"16\"/></w:rPr>",
      "</w:pPr></w:p>"
    )
  )
  expect_identical(docx_par(doc_par(list()), st, 9000L), "<w:p></w:p>")
  expect_identical(
    docx_par(doc_par("a", size = 8), st, 9000L),
    paste0("<w:p>", w_t("a"), "</w:p>")
  )
})

test_that("a field is three runs, and only the page of an anchor is dirty", {
  st <- docx_fixture_state(styles = list(doc_style("Group", "Question group")))
  field <- function(code, props = "", dirty = "") {
    paste0(
      "<w:r>",
      props,
      "<w:fldChar w:fldCharType=\"begin\"",
      dirty,
      "/></w:r><w:r>",
      props,
      "<w:instrText xml:space=\"preserve\">",
      code,
      "</w:instrText></w:r><w:r>",
      props,
      "<w:fldChar w:fldCharType=\"end\"/></w:r>"
    )
  }
  expect_identical(
    docx_field(doc_field("page", noproof = TRUE), st),
    field("PAGE", "<w:rPr><w:noProof/></w:rPr>")
  )
  expect_identical(docx_field(doc_field("pages"), st), field("NUMPAGES"))
  expect_identical(
    docx_field(doc_field("pageref", target = "anchor_1"), st),
    field("PAGEREF anchor_1 \\h", dirty = " w:dirty=\"true\"")
  )
  expect_identical(
    docx_field(doc_field("running", style = "Group"), st),
    field("STYLEREF \"Question group\"")
  )
})

test_that("a link has one relationship for each address, a reference none", {
  st <- docx_fixture_state()
  par <- doc_par(list(
    doc_link("https://example.org/?a=1&b=2", "site"),
    doc_link("https://example.org/?a=1&b=2", "again"),
    doc_link("mailto:someone@example.org", "mail"),
    doc_ref("anchor_1", "there")
  ))
  expect_identical(
    docx_par(par, st, 9000L),
    paste0(
      "<w:p><w:hyperlink r:id=\"rId1\">",
      w_t("site"),
      "</w:hyperlink><w:hyperlink r:id=\"rId1\">",
      w_t("again"),
      "</w:hyperlink><w:hyperlink r:id=\"rId2\">",
      w_t("mail"),
      "</w:hyperlink><w:hyperlink w:anchor=\"anchor_1\">",
      w_t("there"),
      "</w:hyperlink></w:p>"
    )
  )
  expect_identical(
    st$rels$xml,
    paste0(
      "<Relationship Id=\"rId",
      1:2,
      "\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/",
      "relationships/hyperlink\" Target=\"",
      c("https://example.org/?a=1&amp;b=2", "mailto:someone@example.org"),
      "\" TargetMode=\"External\"/>"
    )
  )
})

test_that("a page break is carried by the block that follows", {
  st <- docx_fixture_state()
  blocks <- list(
    doc_par("a"),
    doc_page_break(),
    doc_space(6, keep_next = TRUE),
    doc_page_break(),
    doc_par("b"),
    doc_space(0.01)
  )
  expect_identical(
    docx_blocks(blocks, st, 9000L),
    c(
      paste0("<w:p>", w_t("a"), "</w:p>"),
      "",
      paste0(
        "<w:p><w:pPr><w:keepNext/><w:pageBreakBefore/><w:spacing",
        " w:before=\"0\" w:after=\"0\" w:line=\"120\" w:lineRule=\"exact\"/>",
        "<w:rPr><w:sz w:val=\"2\"/><w:szCs w:val=\"2\"/></w:rPr></w:pPr></w:p>"
      ),
      "",
      paste0("<w:p><w:pPr><w:pageBreakBefore/></w:pPr>", w_t("b"), "</w:p>"),
      paste0(
        "<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"1\"",
        " w:lineRule=\"exact\"/><w:rPr><w:sz w:val=\"2\"/><w:szCs w:val=\"2\"/>",
        "</w:rPr></w:pPr></w:p>"
      )
    )
  )
  expect_false(st$break_before)
})

test_that("a space writes its space before", {
  expect_identical(
    docx_blocks(
      list(doc_space(14.1, space_before = 14)),
      docx_fixture_state(),
      9000L
    ),
    paste0(
      "<w:p><w:pPr><w:spacing w:before=\"280\" w:after=\"0\" w:line=\"282\"",
      " w:lineRule=\"exact\"/><w:rPr><w:sz w:val=\"2\"/><w:szCs w:val=\"2\"/>",
      "</w:rPr></w:pPr></w:p>"
    )
  )
})

test_that("an image is stored once and described, or marked as decorative", {
  png <- doc_png_file()
  on.exit(unlink(png), add = TRUE)
  doc <- doc_fixture(
    list(doc_par(list(
      doc_image(png, 72, 36, "A \"logo\""),
      doc_image(png, 10, 10)
    ))),
    footer = list(doc_par(doc_image(png, 10, 10)))
  )
  parts <- docx_parts(doc)
  expect_identical(
    names(parts),
    c(
      "[Content_Types].xml",
      "_rels/.rels",
      "docProps/core.xml",
      "docProps/app.xml",
      "word/document.xml",
      "word/_rels/document.xml.rels",
      "word/styles.xml",
      "word/settings.xml",
      "word/footer1.xml",
      "word/_rels/footer1.xml.rels",
      "word/media/image1.png"
    )
  )
  expect_identical(
    parts[["word/media/image1.png"]],
    readBin(png, "raw", 1000)
  )
  expect_match(
    parts[["[Content_Types].xml"]],
    "<Default Extension=\"png\" ContentType=\"image/png\"/>",
    fixed = TRUE
  )
  ns <- docx_xmlns
  document <- xml2::read_xml(parts[["word/document.xml"]])
  expect_identical(
    xml2::xml_attr(xml2::xml_find_all(document, "//wp:extent", ns), "cx"),
    c("914400", "127000")
  )
  expect_identical(
    xml2::xml_attr(xml2::xml_find_all(document, "//wp:docPr", ns), "descr"),
    c("A \"logo\"", NA)
  )
  expect_length(xml2::xml_find_all(document, "//wp:docPr/a:extLst", ns), 1L)
  expect_identical(
    xml2::xml_attr(xml2::xml_find_all(document, "//a:blip", ns), "embed"),
    c("rId4", "rId4")
  )
  expect_match(
    parts[["word/_rels/footer1.xml.rels"]],
    "Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/image\" Target=\"media/image1.png\"",
    fixed = TRUE
  )
})

test_that("a paragraph written right to left swaps left and right", {
  st <- docx_fixture_state()
  arabic <- "<w:rPr><w:rtl/><w:lang w:val=\"ar\" w:eastAsia=\"ar\" w:bidi=\"ar\"/></w:rPr>"
  expect_identical(
    docx_par(
      doc_par(
        doc_text("x", lang = "ar"),
        dir = "rtl",
        align = "left",
        indent = 10
      ),
      st,
      9000L
    ),
    paste0(
      "<w:p><w:pPr><w:bidi/><w:ind w:left=\"200\"/><w:jc w:val=\"right\"/>",
      "</w:pPr>",
      w_t("x", arabic),
      "</w:p>"
    )
  )

  doc <- doc_fixture()
  doc$meta$lang <- "ar"
  st <- docx_state(doc)
  expect_match(
    docx_styles(doc, st),
    "<w:rtl/><w:lang w:val=\"ar\"",
    fixed = TRUE
  )
  expect_identical(
    docx_rpr(doc_text("x", lang = "en"), st),
    "<w:rPr><w:rtl w:val=\"0\"/><w:lang w:val=\"en\" w:eastAsia=\"en\" w:bidi=\"en\"/></w:rPr>"
  )
  expect_identical(
    docx_rpr(doc_text("x", lang = "he"), st),
    "<w:rPr><w:lang w:val=\"he\" w:eastAsia=\"he\" w:bidi=\"he\"/></w:rPr>"
  )
})

test_that("a paragraph written right to left states the side its style gives", {
  st <- docx_fixture_state(
    styles = list(
      doc_style("Side", par = list(align = "right")),
      doc_style("Sub", based_on = "Side"),
      doc_style("Mid", par = list(align = "center")),
      doc_style("Bare"),
      doc_style("Start", par = list(align = "left"))
    )
  )
  jc <- function(...) {
    xml <- docx_par(doc_par("a", ...), st, 9000L)
    if (grepl("<w:jc ", xml, fixed = TRUE)) {
      sub("^.*<w:jc w:val=\"([a-z]+)\"/>.*$", "\\1", xml)
    }
  }
  expect_identical(jc(style = "Side", dir = "rtl"), "left")
  expect_identical(jc(style = "Sub", dir = "rtl"), "left")
  expect_identical(jc(style = "Start", dir = "rtl"), "right")
  expect_identical(jc(style = "Side", dir = "rtl", align = "left"), "right")
  # Nothing to state: the style is read the same in both directions, or
  # the paragraph is written left to right.
  expect_null(jc(style = "Mid", dir = "rtl"))
  expect_null(jc(style = "Bare", dir = "rtl"))
  expect_null(jc(style = "Side"))
})

test_that("styles, settings and properties say what the document holds", {
  doc <- doc_fixture(
    styles = list(
      doc_style(
        "Group",
        "Question group",
        level = 1,
        par = list(space_before = 16, keep_next = TRUE),
        run = list(bold = TRUE, size = 13)
      ),
      doc_style("Note", based_on = "Group", run = list(italic = TRUE))
    ),
    settings = list(hyphenate = TRUE, update_fields = TRUE)
  )
  doc$defaults$color <- "#222222"
  doc$meta <- list(
    title = "A & B",
    subject = "S",
    author = "Me",
    lang = "fr-CH",
    custom = c("lssdoc-form" = "2", other = "a < b")
  )
  parts <- docx_parts(doc)

  expect_identical(
    parts[["word/styles.xml"]],
    paste0(
      docx_head,
      "<w:styles xmlns:w=\"",
      docx_xmlns[["w"]],
      "\"><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii=\"Calibri\"",
      " w:hAnsi=\"Calibri\" w:eastAsia=\"Calibri\" w:cs=\"Calibri\"/>",
      "<w:color w:val=\"222222\"/><w:sz w:val=\"20\"/><w:szCs w:val=\"20\"/>",
      "<w:lang w:val=\"fr-CH\" w:eastAsia=\"fr-CH\" w:bidi=\"fr-CH\"/>",
      "</w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:spacing w:before=\"0\"",
      " w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\"/></w:pPr>",
      "</w:pPrDefault></w:docDefaults><w:style w:type=\"paragraph\"",
      " w:default=\"1\" w:styleId=\"Normal\"><w:name w:val=\"Normal\"/>",
      "<w:qFormat/></w:style><w:style w:type=\"paragraph\"",
      " w:customStyle=\"1\" w:styleId=\"Group\"><w:name",
      " w:val=\"Question group\"/><w:basedOn w:val=\"Normal\"/>",
      "<w:next w:val=\"Normal\"/><w:qFormat/><w:pPr><w:keepNext/>",
      "<w:spacing w:before=\"320\"/><w:outlineLvl w:val=\"0\"/></w:pPr>",
      "<w:rPr><w:b/><w:bCs/><w:sz w:val=\"26\"/><w:szCs w:val=\"26\"/></w:rPr>",
      "</w:style><w:style w:type=\"paragraph\" w:customStyle=\"1\"",
      " w:styleId=\"Note\"><w:name w:val=\"Note\"/><w:basedOn w:val=\"Group\"/>",
      "<w:qFormat/><w:rPr><w:i/><w:iCs/></w:rPr></w:style></w:styles>"
    )
  )
  expect_identical(
    parts[["word/settings.xml"]],
    paste0(
      docx_head,
      "<w:settings xmlns:w=\"",
      docx_xmlns[["w"]],
      "\"><w:autoHyphenation/><w:updateFields w:val=\"true\"/><w:compat>",
      "<w:compatSetting w:name=\"compatibilityMode\"",
      " w:uri=\"http://schemas.microsoft.com/office/word\" w:val=\"15\"/>",
      "</w:compat></w:settings>"
    )
  )
  expect_no_match(
    docx_parts(doc_fixture())[["word/settings.xml"]],
    "autoHyphenation|updateFields"
  )
  expect_match(
    parts[["docProps/core.xml"]],
    "<dc:title>A &amp; B</dc:title><dc:subject>S</dc:subject><dc:creator>Me</dc:creator><dc:language>fr-CH</dc:language>",
    fixed = TRUE
  )
  expect_no_match(parts[["docProps/core.xml"]], "created|modified")
  expect_match(
    parts[["docProps/app.xml"]],
    paste0("<Application>lssdoc ", utils::packageVersion("lssdoc"), "<"),
    fixed = TRUE
  )
  expect_match(
    parts[["docProps/custom.xml"]],
    "pid=\"2\" name=\"lssdoc-form\"><vt:lpwstr>2</vt:lpwstr></property><property fmtid=\"{D5CDD505-2E9C-101B-9397-08002B2CF9AE}\" pid=\"3\" name=\"other\"><vt:lpwstr>a &lt; b</vt:lpwstr>",
    fixed = TRUE
  )
  expect_match(
    parts[["_rels/.rels"]],
    "Id=\"rId4\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/custom-properties\" Target=\"docProps/custom.xml\"",
    fixed = TRUE
  )
})

test_that("headers and footers are parts, with a first page that keeps the rest", {
  page <- doc_par(doc_field("page"))
  plain <- docx_parts(doc_fixture(
    header = list(doc_par("Head")),
    footer = list(page)
  ))
  expect_identical(
    grep("^word/(header|footer)", names(plain), value = TRUE),
    c("word/header1.xml", "word/footer1.xml")
  )
  expect_match(
    plain[["word/document.xml"]],
    paste0(
      "<w:sectPr><w:headerReference w:type=\"default\" r:id=\"rId3\"/>",
      "<w:footerReference w:type=\"default\" r:id=\"rId4\"/>",
      "<w:pgSz w:w=\"11909\" w:h=\"16834\"/><w:pgMar w:top=\"1440\"",
      " w:right=\"1411\" w:bottom=\"1440\" w:left=\"1411\" w:header=\"576\"",
      " w:footer=\"576\" w:gutter=\"0\"/></w:sectPr>"
    ),
    fixed = TRUE
  )

  first <- docx_parts(doc_fixture(
    header = list(doc_par("Head")),
    footer = list(page),
    header_first = list()
  ))
  expect_identical(
    grep("^word/(header|footer)", names(first), value = TRUE),
    paste0("word/", c("header1", "header2", "footer1", "footer2"), ".xml")
  )
  expect_match(first[["word/header2.xml"]], "><w:p/></w:hdr>", fixed = TRUE)
  expect_identical(first[["word/footer2.xml"]], first[["word/footer1.xml"]])
  expect_match(
    first[["word/document.xml"]],
    "w:gutter=\"0\"/><w:titlePg/></w:sectPr>",
    fixed = TRUE
  )

  wide <- doc_fixture()
  wide$page$width <- 842
  wide$page$height <- 595
  expect_match(
    docx_parts(wide)[["word/document.xml"]],
    "<w:pgSz w:w=\"16840\" w:h=\"11900\" w:orient=\"landscape\"/>",
    fixed = TRUE
  )
})

test_that("docx_write() writes a file whose parts are sound XML", {
  png <- doc_png_file()
  path <- tempfile(fileext = ".docx")
  out <- tempfile()
  on.exit(unlink(c(png, path, out), recursive = TRUE), add = TRUE)
  doc <- doc_fixture(
    list(
      doc_par(doc_image(png, 20, 10, "Logo")),
      doc_par("Group", style = "Group", id = "group_1"),
      doc_par(
        list(
          doc_ref("group_1", "Group"),
          doc_tab(),
          doc_field("pageref", target = "group_1")
        ),
        tabs = list(doc_tabstop("end", "right", "dot"))
      ),
      doc_par(doc_link("https://example.org", "A link & more"))
    ),
    styles = list(doc_style("Group", "Question group", level = 1)),
    header = list(doc_par(doc_field("running", style = "Group"))),
    footer = list(doc_par(list(doc_field("page"), "/", doc_field("pages")))),
    header_first = list()
  )
  expect_identical(docx_write(doc, path), path)
  expect_identical(
    utils::unzip(path, list = TRUE)$Name,
    names(docx_parts(doc))
  )
  files <- utils::unzip(path, exdir = out)
  for (file in grep("\\.(xml|rels)$", files, value = TRUE)) {
    expect_no_error(xml2::read_xml(file))
  }
  again <- tempfile(fileext = ".docx")
  on.exit(unlink(again), add = TRUE)
  docx_write(doc, again)
  expect_identical(readBin(path, "raw", 1e6), readBin(again, "raw", 1e6))
})

test_that("docx_write() checks the document and the path first", {
  path <- tempfile(fileext = ".docx")
  expect_error(
    docx_write(doc_fixture(list(doc_par("a", style = "Missing"))), path),
    class = "lssdoc_bad_document"
  )
  expect_false(file.exists(path))
  expect_error(
    docx_write(doc_fixture(), file.path(tempdir(), "no-such-folder", "a.docx")),
    class = "lssdoc_cannot_write"
  )
})

test_that("docx_write() writes a document that holds a table", {
  path <- tempfile(fileext = ".docx")
  on.exit(unlink(path), add = TRUE)
  table <- doc_table(100, list(doc_row(list("a"))))
  expect_identical(docx_write(doc_fixture(list(table)), path), path)
  expect_no_error(xml2::read_xml(
    docx_parts(doc_fixture(list(table)))[["word/document.xml"]]
  ))
})

test_that("a table has a fixed layout, its width, its padding and its grid", {
  st <- docx_fixture_state()
  table <- doc_table(
    c(50, 25),
    list(doc_row(list("a", "b"))),
    padding = c(1, 2, 3, 4)
  )
  expect_identical(
    docx_table(table, st),
    paste0(
      "<w:tbl><w:tblPr><w:tblW w:w=\"1500\" w:type=\"dxa\"/>",
      "<w:tblLayout w:type=\"fixed\"/><w:tblCellMar>",
      "<w:top w:w=\"20\" w:type=\"dxa\"/><w:left w:w=\"80\" w:type=\"dxa\"/>",
      "<w:bottom w:w=\"60\" w:type=\"dxa\"/><w:right w:w=\"40\" w:type=\"dxa\"/>",
      "</w:tblCellMar></w:tblPr><w:tblGrid><w:gridCol w:w=\"1000\"/>",
      "<w:gridCol w:w=\"500\"/></w:tblGrid><w:tr><w:tc><w:tcPr>",
      "<w:tcW w:w=\"1000\" w:type=\"dxa\"/></w:tcPr><w:p>",
      w_t("a"),
      "</w:p></w:tc><w:tc><w:tcPr><w:tcW w:w=\"500\" w:type=\"dxa\"/>",
      "</w:tcPr><w:p>",
      w_t("b"),
      "</w:p></w:tc></w:tr></w:tbl>"
    )
  )
  centered <- docx_table(
    doc_table(c(50, 25), list(doc_row(list("a", "b"))), align = "center"),
    st
  )
  expect_match(
    centered,
    "<w:tblW w:w=\"1500\" w:type=\"dxa\"/><w:jc w:val=\"center\"/>",
    fixed = TRUE
  )
})

test_that("the grid of a table is six edges, or three without vertical lines", {
  st <- docx_fixture_state()
  row <- doc_row(list("a"))
  grid <- doc_rule(0.6, "#D3DCE2")
  sides <- function(xml) {
    inner <- sub("^.*<w:tblBorders>(.*)</w:tblBorders>.*$", "\\1", xml)
    regmatches(inner, gregexpr("(?<=<w:)[A-Za-z]+", inner, perl = TRUE))[[1]]
  }
  full <- docx_table(doc_table(100, list(row), grid = grid), st)
  expect_identical(
    sides(full),
    c("top", "left", "bottom", "right", "insideH", "insideV")
  )
  expect_match(
    full,
    "<w:top w:val=\"single\" w:sz=\"5\" w:space=\"0\" w:color=\"D3DCE2\"/>",
    fixed = TRUE
  )
  flat <- docx_table(doc_table(100, list(row), grid = grid, vlines = FALSE), st)
  expect_identical(sides(flat), c("top", "bottom", "insideH"))
  expect_no_match(
    docx_table(doc_table(100, list(row)), st),
    "tblBorders",
    fixed = TRUE
  )
})

test_that("header rows repeat and a row kept together cannot split", {
  st <- docx_fixture_state()
  xml <- docx_table(
    doc_table(
      100,
      list(
        doc_row(list("a")),
        doc_row(list("b"), keep_together = TRUE),
        doc_row(list("c"))
      ),
      header_rows = 2
    ),
    st
  )
  rows <- strsplit(xml, "<w:tr>", fixed = TRUE)[[1]][-1]
  expect_identical(
    grepl("<w:trPr><w:tblHeader/></w:trPr>", rows, fixed = TRUE),
    c(TRUE, FALSE, FALSE)
  )
  expect_match(
    rows[[2]],
    "<w:trPr><w:cantSplit/><w:tblHeader/></w:trPr>",
    fixed = TRUE
  )
  expect_no_match(rows[[3]], "trPr", fixed = TRUE)
})

test_that("a cell states its width, span, fill, alignment and own padding", {
  st <- docx_fixture_state()
  xml <- docx_table(
    doc_table(
      c(50, 25),
      list(
        doc_row(list(doc_cell(
          "a",
          colspan = 2,
          fill = "#E9F2F6",
          valign = "center"
        ))),
        doc_row(
          list(doc_cell("b", valign = "top"), doc_cell("c", valign = "bottom")),
          padding = c(1, 1, 1, 1)
        )
      )
    ),
    st
  )
  expect_match(
    xml,
    paste0(
      "<w:tcPr><w:tcW w:w=\"1500\" w:type=\"dxa\"/><w:gridSpan w:val=\"2\"/>",
      "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"E9F2F6\"/>",
      "<w:vAlign w:val=\"center\"/></w:tcPr>"
    ),
    fixed = TRUE
  )
  mar <- paste0(
    "<w:tcMar><w:top w:w=\"20\" w:type=\"dxa\"/><w:left w:w=\"20\"",
    " w:type=\"dxa\"/><w:bottom w:w=\"20\" w:type=\"dxa\"/><w:right",
    " w:w=\"20\" w:type=\"dxa\"/></w:tcMar>"
  )
  expect_match(
    xml,
    paste0("<w:tcW w:w=\"1000\" w:type=\"dxa\"/>", mar, "</w:tcPr>"),
    fixed = TRUE
  )
  expect_match(
    xml,
    paste0(
      "<w:tcW w:w=\"500\" w:type=\"dxa\"/>",
      mar,
      "<w:vAlign w:val=\"bottom\"/>"
    ),
    fixed = TRUE
  )
  expect_length(gregexpr("<w:tcMar>", xml, fixed = TRUE)[[1]], 2L)
  expect_length(gregexpr("<w:vAlign", xml, fixed = TRUE)[[1]], 2L)
})

test_that("the cells on both sides of an edge state its line", {
  st <- docx_fixture_state()
  rule <- doc_rule(1, "#133B52")
  rows <- list(
    doc_row(list("a", "b"), rule_above = FALSE, rule_below = rule),
    doc_row(list("c", "d"))
  )
  bottom <- "<w:bottom w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"133B52\"/>"
  top <- "<w:top w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"133B52\"/>"
  grid <- doc_rule(0.5, "#D3DCE2")
  tr <- strsplit(
    docx_table(doc_table(c(50, 50), rows, grid = grid), st),
    "<w:tr>",
    fixed = TRUE
  )[[1]][-1]
  first <- paste0(
    "<w:tcBorders><w:top w:val=\"nil\"/>",
    bottom,
    "</w:tcBorders>"
  )
  expect_length(gregexpr(first, tr[[1]], fixed = TRUE)[[1]], 2L)
  second <- paste0("<w:tcBorders>", top, "</w:tcBorders>")
  expect_length(gregexpr(second, tr[[2]], fixed = TRUE)[[1]], 2L)

  bare <- docx_table(doc_table(c(50, 50), rows), st)
  expect_no_match(bare, "w:val=\"nil\"", fixed = TRUE)
  expect_match(
    bare,
    paste0("<w:tcBorders>", bottom, "</w:tcBorders>"),
    fixed = TRUE
  )
})

test_that("a row kept with the next keeps each paragraph of its cells", {
  st <- docx_fixture_state()
  xml <- docx_table(
    doc_table(
      c(50, 50),
      list(doc_row(
        list(
          doc_cell(list(doc_par("a"), doc_par("b"))),
          doc_cell(doc_par("c", keep_next = FALSE))
        ),
        keep_next = TRUE
      ))
    ),
    st
  )
  expect_length(gregexpr("<w:keepNext/>", xml, fixed = TRUE)[[1]], 2L)
  expect_match(
    xml,
    paste0("<w:p><w:pPr><w:keepNext w:val=\"0\"/></w:pPr>", w_t("c")),
    fixed = TRUE
  )
})

test_that("the anchor of a cell is around its first paragraph, in document order", {
  st <- docx_fixture_state()
  blocks <- docx_blocks(
    list(
      doc_par("a", id = "p1"),
      doc_table(
        100,
        list(doc_row(list(doc_cell(
          list(doc_par("b"), doc_par("c")),
          id = "c1"
        ))))
      )
    ),
    st,
    9000L
  )
  expect_match(
    blocks[[1]],
    "<w:bookmarkStart w:id=\"1\" w:name=\"p1\"/>",
    fixed = TRUE
  )
  expect_match(
    blocks[[2]],
    paste0(
      "</w:tcPr><w:bookmarkStart w:id=\"2\" w:name=\"c1\"/><w:p>",
      w_t("b"),
      "</w:p><w:bookmarkEnd w:id=\"2\"/><w:p>",
      w_t("c")
    ),
    fixed = TRUE
  )
})

test_that("a tab stop at the end of a cell sits inside its padding", {
  st <- docx_fixture_state()
  par <- doc_par(
    list("a", doc_tab(), "b"),
    tabs = list(doc_tabstop("end", "right"))
  )
  xml <- docx_table(
    doc_table(
      c(100, 50),
      list(doc_row(list(doc_cell(par), "x"))),
      padding = c(0, 3, 0, 5)
    ),
    st
  )
  expect_match(xml, "<w:tab w:val=\"right\" w:pos=\"1840\"/>", fixed = TRUE)
})

test_that("a tab stop at the end of a cell stays clear of a thick vertical line", {
  st <- docx_fixture_state()
  par <- doc_par(
    list("a", doc_tab(), "b"),
    tabs = list(doc_tabstop("end", "right"))
  )
  table <- function(...) {
    doc_table(
      100,
      list(doc_row(list(doc_cell(par)))),
      grid = doc_rule(3, "#000000"),
      padding = c(0, 1, 0, 0),
      ...
    )
  }
  expect_match(docx_table(table(), st), "w:pos=\"1940\"", fixed = TRUE)
  expect_match(
    docx_table(table(vlines = FALSE), st),
    "w:pos=\"1980\"",
    fixed = TRUE
  )
})

test_that("a page break before a table goes to the first paragraph of its first cell", {
  st <- docx_fixture_state()
  blocks <- docx_blocks(
    list(
      doc_par("a"),
      doc_page_break(),
      doc_table(
        c(50, 50),
        list(doc_row(list("b", "c")), doc_row(list("d", "e")))
      )
    ),
    st,
    9000L
  )
  expect_length(
    gregexpr("<w:pageBreakBefore/>", blocks[[3]], fixed = TRUE)[[1]],
    1L
  )
  expect_match(
    blocks[[3]],
    paste0("<w:p><w:pPr><w:pageBreakBefore/></w:pPr>", w_t("b")),
    fixed = TRUE
  )
  expect_false(st$break_before)
})

test_that("a document that ends with a table gets a last small paragraph", {
  table <- doc_table(100, list(doc_row(list("a"))))
  ends <- function(blocks) {
    xml <- docx_parts(doc_fixture(blocks))[["word/document.xml"]]
    sub("^.*</w:tbl>(.*)<w:sectPr>.*$", "\\1", xml)
  }
  expect_identical(
    ends(list(table)),
    paste0(
      "<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"20\"",
      " w:lineRule=\"exact\"/><w:rPr><w:sz w:val=\"2\"/><w:szCs w:val=\"2\"/>",
      "</w:rPr></w:pPr></w:p>"
    )
  )
  expect_identical(
    ends(list(table, doc_par("b"))),
    paste0("<w:p>", w_t("b"), "</w:p>")
  )
})

test_that("a document without blocks is written", {
  expect_no_error(docx_parts(doc_fixture(list())))
})
