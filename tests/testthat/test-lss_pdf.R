# The arguments of the LibreOffice conversion. The conversion itself
# needs LibreOffice: see test-coverage-utils.R.

test_that("lss_file_url() turns a path into a percent-encoded file URL", {
  expect_identical(
    lss_file_url("C:/Users/Jean Dupont/AppData/Local/Temp/RtmpA1/lssdoc-soffice-1"),
    "file:///C:/Users/Jean%20Dupont/AppData/Local/Temp/RtmpA1/lssdoc-soffice-1"
  )
  expect_identical(
    lss_file_url("/tmp/RtmpA1/lssdoc-soffice-1"),
    "file:///tmp/RtmpA1/lssdoc-soffice-1"
  )
  expect_identical(
    lss_file_url("C:/Users/Zo\u00EB/T#1"),
    "file:///C:/Users/Zo%C3%AB/T%231"
  )
  expect_identical(lss_file_url("/tmp/50%/x"), "file:///tmp/50%25/x")
})

test_that("lss_soffice_args() gives LibreOffice a profile of its own", {
  args <- lss_soffice_args(
    docx = "C:/Users/Jean Dupont/survey.docx",
    outdir = "C:/Users/Jean Dupont/out",
    profile = "C:/Users/Jean Dupont/AppData/Local/Temp/RtmpA1/lssdoc-soffice-1"
  )
  expect_identical(args, c(
    shQuote(paste0(
      "-env:UserInstallation=",
      "file:///C:/Users/Jean%20Dupont/AppData/Local/Temp/RtmpA1/lssdoc-soffice-1"
    )),
    "--headless", "--norestore", "--convert-to", "pdf",
    "--outdir", shQuote("C:/Users/Jean Dupont/out"),
    shQuote("C:/Users/Jean Dupont/survey.docx")
  ))
})

test_that("lss_soffice_args() keeps a drive root clear of the closing quote", {
  args <- lss_soffice_args("C:\\survey.docx", "C:\\", "C:/RtmpA1/p")
  expect_identical(args[7], shQuote("C:\\."))
  args <- lss_soffice_args("/survey.docx", "/", "/tmp/p")
  expect_identical(args[7], shQuote("/."))
})
