test_that("render_documentation parses then renders to .docx", {
  skip_on_cran()
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  res <- render_documentation(path, out)
  expect_identical(res, out)
  expect_true(file.size(out) > 10000)
})

test_that("render_audit writes an audit-only document", {
  skip_on_cran()
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))
  out <- tempfile(fileext = ".docx")
  on.exit(unlink(out), add = TRUE)
  # Force English chrome so the assertion can match the exact
  # heading text; the default chrome_lang follows the survey's
  # primary language and would translate it.
  res <- render_audit(path, out, chrome_lang = "en")
  expect_identical(res, out)
  s <- read_docx_summary(out)
  expect_true(any(grepl("Audit findings", s$text)))
})

test_that("render_documentation produces a PDF from a path with Typst", {
  skip_if_no_typst()
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  skip_if_not(file.exists(path))

  pdf_full <- tempfile(fileext = ".pdf")
  on.exit(unlink(pdf_full), add = TRUE)

  suppressMessages(quiet_fonts(render_documentation(path, pdf_full)))
  expect_true(file.exists(pdf_full))
  expect_true(file.size(pdf_full) > 50000)
})

test_that("render_audit produces a PDF from a path with Typst", {
  skip_if_no_typst()
  path <- system.file("extdata", "demo_survey.lss", package = "lssdoc")
  pdf_aud <- tempfile(fileext = ".pdf")
  on.exit(unlink(pdf_aud), add = TRUE)
  suppressMessages(quiet_fonts(render_audit(path, pdf_aud)))
  expect_true(file.exists(pdf_aud))
})
