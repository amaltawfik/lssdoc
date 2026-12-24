test_that("docx_zip() writes an archive utils::unzip() reads back", {
  path <- tempfile(fileext = ".zip")
  out <- tempfile()
  on.exit(unlink(c(path, out), recursive = TRUE), add = TRUE)
  binary <- as.raw(c(0:255, 255:0))
  parts <- list(
    "[Content_Types].xml" = "<Types/>",
    "_rels/.rels" = c("<Relationships>", "</Relationships>"),
    "word/document.xml" = paste(
      rep("<w:p>caf\u00e9 \u4e2d\u6587</w:p>", 2000),
      collapse = ""
    ),
    "word/media/image1.png" = binary,
    "empty.txt" = raw()
  )
  expect_identical(docx_zip(path, parts), path)

  listed <- utils::unzip(path, list = TRUE)
  expect_identical(listed$Name, names(parts))
  expect_identical(listed$Length[4:5], c(512, 0))
  expect_lt(file.size(path), 2000)

  utils::unzip(path, exdir = out)
  read <- function(name) readBin(file.path(out, name), "raw", 1e6)
  expect_identical(read("word/media/image1.png"), binary)
  expect_identical(read("empty.txt"), raw())
  expect_identical(
    read("_rels/.rels"),
    charToRaw("<Relationships></Relationships>")
  )
  expect_identical(read("word/document.xml"), charToRaw(enc2utf8(parts[[3]])))
})

test_that("the same parts give the same file", {
  first <- tempfile()
  second <- tempfile()
  on.exit(unlink(c(first, second)), add = TRUE)
  parts <- list(a.xml = "<a/>", "b/c.xml" = strrep("<c>text</c>", 500))
  docx_zip(first, parts)
  docx_zip(second, parts)
  bytes <- readBin(first, "raw", 1e6)
  expect_identical(bytes, readBin(second, "raw", 1e6))
  # The time and the date of the first entry: 1980-01-01 at midnight.
  expect_identical(bytes[11:14], as.raw(c(0, 0, 0x21, 0)))
})

test_that("docx_zip() refuses entries an archive cannot take", {
  path <- tempfile()
  on.exit(unlink(path), add = TRUE)
  bad <- function(...) {
    expect_error(docx_zip(path, list(...)), class = "lssdoc_bad_archive")
  }
  bad()
  bad("<a/>")
  bad(a.xml = "<a/>", A.xml = "<a/>")
  bad("/a.xml" = "<a/>")
  bad("a\\b.xml" = "<a/>")
  bad("a//b.xml" = "<a/>")
  bad("caf\u00e9.xml" = "<a/>")
  bad("a/../b.xml" = "<a/>")
  bad(a.xml = 1)
  expect_false(file.exists(path))
})

test_that("the optional fields of a gzip header are skipped", {
  tmp <- tempfile(fileext = ".gz")
  on.exit(unlink(tmp), add = TRUE)
  con <- gzfile(tmp, "wb")
  writeBin(charToRaw("lssdoc"), con)
  close(con)
  gz <- readBin(tmp, "raw", file.size(tmp))
  expect_identical(gz[4L], as.raw(0))
  # An extra field of three bytes, a name, a comment and a header CRC, in
  # the order of RFC 1952.
  fields <- as.raw(c(3, 0, 1, 0, 3, 0x61, 0, 0x62, 0x63, 0, 0xAA, 0xBB))
  full <- c(gz[1:3], as.raw(2 + 4 + 8 + 16), gz[5:10], fields, gz[-(1:10)])
  expect_identical(docx_gzip_parts(full), docx_gzip_parts(gz))
})

test_that("numbers are written least significant byte first", {
  expect_identical(docx_u16(0x1234), as.raw(c(0x34, 0x12)))
  expect_identical(docx_u32(0x12345678), as.raw(c(0x78, 0x56, 0x34, 0x12)))
  expect_identical(docx_u32(4294967295), as.raw(rep(0xFF, 4)))
})
