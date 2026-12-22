# Several languages in one call: one file per language, or one Excel file
# with one sheet per language, and the files that come back applied
# together.

# The texts of the language `to` in a survey file, by key.
tr_texts_of <- function(path, to, from = "en") {
  t <- tr_texts(tr_read_doc(path), from, to)$texts
  stats::setNames(t$current, t$key)
}

# What a translator writes in each text: the source text after a prefix.
tr_prefix_lang <- function(lang) {
  force(lang)
  function(source, key) paste0("[", lang, "] ", source)
}

test_that("one file per language is written, in the order of `to`", {
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  files <- c(tempfile(fileext = ".xlsx"), tempfile(fileext = ".xlf"))
  msgs <- testthat::capture_messages(
    out <- write_translation_file(src, files, to = c("it", "pt"), from = "en")
  )
  expect_identical(out, files)
  expect_length(grep("Wrote", msgs, fixed = TRUE), 2L)
  it <- tr_read_file(files[1])
  pt <- tr_read_file(files[2])
  expect_identical(c(it$meta$to, pt$meta$to), c("it", "pt"))
  expect_identical(it$table$key, pt$table$key)
  expect_identical(it$table$source, pt$table$source)
})

test_that("the files of several languages apply in one call, as one after the other", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  files <- c(tempfile(fileext = ".xlsx"), tempfile(fileext = ".xlf"))
  suppressMessages(
    write_translation_file(src, files, to = c("it", "pt"), from = "en")
  )
  tr_fill_xlsx(files[1], tr_prefix_lang("it"))
  tr_fill_xliff(files[2], tr_prefix_lang("pt"))
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, files, out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$to, c("it", "pt"))
  expect_identical(chk$from, c("en", "en"))
  expect_identical(chk$counts$file, files)
  n <- nrow(tr_texts(tr_read_doc(src), "en", "it")$texts)
  expect_identical(chk$counts$translated, c(n, n))
  expect_true(all(c("it", "pt") %in% read_lss(out)$languages))
  source <- tr_texts(tr_read_doc(src), "en", "it")$texts$source
  expect_identical(unname(tr_texts_of(out, "pt")), paste0("[pt] ", source))
  # one file after the other gives the same survey file
  step <- tempfile(fileext = ".lss")
  tr_apply_quiet(src, files[1], step)
  chain <- tempfile(fileext = ".lss")
  tr_apply_quiet(step, files[2], chain)
  expect_identical(tr_bytes(out), tr_bytes(chain))
  # the counts are given by language
  txt <- paste(cli::cli_fmt(print(chk)), collapse = "\n")
  expect_match(txt, "Translation files", fixed = TRUE)
  expect_match(txt, "\"it\": ", fixed = TRUE)
  expect_match(txt, "\"pt\": ", fixed = TRUE)
})

test_that("one Excel file holds one sheet per language", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  xlsx <- tempfile(fileext = ".xlsx")
  msgs <- testthat::capture_messages(
    write_translation_file(src, xlsx, to = c("it", "pt"), from = "en")
  )
  expect_match(paste(msgs, collapse = ""), "one sheet per language")
  sheets <- unname(openxlsx2::wb_get_sheet_names(openxlsx2::wb_load(xlsx)))
  expect_identical(
    sheets,
    c("Translation (it)", "Translation (pt)", "Read me", "Info")
  )
  info <- openxlsx2::wb_to_df(xlsx, sheet = "Info", convert = FALSE)
  expect_identical(info$value[info$name == "to"], c("it", "pt"))
  expect_identical(info$value[info$name == "sheet"], sheets[1:2])
  readme <- openxlsx2::wb_to_df(
    xlsx,
    sheet = "Read me",
    col_names = FALSE,
    convert = FALSE
  )
  expect_true(any(grepl(
    "one sheet per language",
    unlist(readme),
    fixed = TRUE
  )))
  units <- tr_read_units(xlsx)
  expect_identical(vapply(units, function(u) u$meta$to, ""), c("it", "pt"))
  # each sheet is the file of its language
  one <- tempfile(fileext = ".xlsx")
  suppressMessages(write_translation_file(src, one, to = "pt", from = "en"))
  expect_identical(units[[2]]$table, tr_read_file(one)$table)
  # the codes of a file of several languages are not replaced
  expect_error(
    check_translation_file(xlsx, src, to = "it"),
    class = "lssdoc_bad_language"
  )
})

test_that("the sheets of one Excel file apply as separate files would", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  xlsx <- tempfile(fileext = ".xlsx")
  suppressMessages(
    write_translation_file(src, xlsx, to = c("it", "pt"), from = "en")
  )
  tr_fill_xlsx(xlsx, tr_prefix_lang("it"), sheet = 1L)
  tr_fill_xlsx(xlsx, tr_prefix_lang("pt"), sheet = 2L)
  files <- c(tempfile(fileext = ".xlsx"), tempfile(fileext = ".xlsx"))
  suppressMessages(
    write_translation_file(src, files, to = c("it", "pt"), from = "en")
  )
  tr_fill_xlsx(files[1], tr_prefix_lang("it"))
  tr_fill_xlsx(files[2], tr_prefix_lang("pt"))
  a <- tempfile(fileext = ".lss")
  b <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, xlsx, a)
  tr_apply_quiet(src, files, b)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$counts$to, c("it", "pt"))
  expect_identical(chk$counts$file, c(xlsx, xlsx))
  expect_identical(tr_bytes(a), tr_bytes(b))
})

test_that("a sheet renamed is read, a sheet taken out is reported", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  xlsx <- tempfile(fileext = ".xlsx")
  suppressMessages(
    write_translation_file(src, xlsx, to = c("it", "pt", "ro"), from = "en")
  )
  tr_fill_xlsx(xlsx, tr_prefix_lang("it"), sheet = 1L)
  wb <- openxlsx2::wb_load(xlsx)
  wb$set_sheet_names(old = "Translation (it)", new = "Italiano")
  wb$remove_worksheet(sheet = "Translation (pt)")
  wb$save(xlsx, overwrite = TRUE)
  chk <- check_translation_file(xlsx, src)
  expect_identical(chk$to, c("it", "ro"))
  n <- nrow(tr_texts(tr_read_doc(src), "en", "it")$texts)
  expect_identical(chk$counts$translated, c(n, 0L))
  p <- as.data.frame(chk)
  gone <- p[p$problem == "sheet_missing", , drop = FALSE]
  expect_identical(gone$to, "pt")
  expect_identical(gone$severity, "warning")
  expect_identical(gone$file, xlsx)
  # a file without any sheet of translations is refused
  wb <- openxlsx2::wb_load(xlsx)
  wb$remove_worksheet(sheet = "Italiano")
  wb$remove_worksheet(sheet = "Translation (ro)")
  wb$save(xlsx, overwrite = TRUE)
  expect_error(
    check_translation_file(xlsx, src),
    class = "lssdoc_bad_translation_file"
  )
})

test_that("two files of one language: the last one wins where they differ", {
  skip_on_cran()
  tr_skip_without_openxlsx2()
  src <- tr_rich_path()
  files <- c(tempfile(fileext = ".xlsx"), tempfile(fileext = ".xlf"))
  for (f in files) {
    suppressMessages(write_translation_file(src, f, to = "it", from = "en"))
  }
  keys <- c("survey:title", "survey:description", "survey:welcometext")
  first <- c("Titolo", "Descrizione", "Benvenuti")
  # a new title, the same description, the welcome text left as it was
  second <- c("Titolo nuovo", "Descrizione", NA)
  tr_fill_xlsx(files[1], function(source, key) {
    if (key %in% keys) first[match(key, keys)] else NA
  })
  tr_fill_xliff(files[2], function(source, key) {
    if (key %in% keys) second[match(key, keys)] else NA
  })
  out <- tempfile(fileext = ".lss")
  expect_warning(
    chk <- tr_apply_quiet(src, files, out),
    class = "lssdoc_translation_problems"
  )
  # the welcome text is the one of the first file, its paragraph put back
  # (one paragraph where the source has two: a warning, which this test
  # leaves aside)
  alone <- tempfile(fileext = ".lss")
  suppressWarnings(tr_apply_quiet(src, files[1], alone))
  expect_identical(
    unname(tr_texts_of(out, "it")[keys]),
    c("Titolo nuovo", "Descrizione", tr_texts_of(alone, "it")[[keys[3]]])
  )
  p <- as.data.frame(chk)
  twice <- p[p$problem == "translated_twice", , drop = FALSE]
  expect_identical(twice$key, "survey:title")
  expect_identical(twice$severity, "warning")
  expect_identical(twice$file, files[2])
  expect_match(twice$message, basename(files[1]), fixed = TRUE)
  expect_identical(chk$counts$to, c("it", "it"))
  # where a language comes in two files, the counts name the file
  txt <- paste(cli::cli_fmt(print(chk)), collapse = "\n")
  expect_match(txt, basename(files[2]), fixed = TRUE)
})

test_that("a file may translate from a language an earlier file of the call adds", {
  skip_on_cran()
  src <- tr_rich_path()
  it <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(src, it, to = "it", from = "en"))
  tr_fill_xliff(it, tr_prefix_lang("it"))
  with_it <- tempfile(fileext = ".lss")
  tr_apply_quiet(src, it, with_it)
  pt <- tempfile(fileext = ".xlf")
  suppressMessages(write_translation_file(with_it, pt, to = "pt", from = "it"))
  tr_fill_xliff(pt, tr_prefix_lang("pt"))
  out <- tempfile(fileext = ".lss")
  chk <- tr_apply_quiet(src, c(it, pt), out)
  expect_identical(chk$n_errors + chk$n_warnings, 0L)
  expect_identical(chk$from, c("en", "it"))
  chain <- tempfile(fileext = ".lss")
  tr_apply_quiet(with_it, pt, chain)
  expect_identical(tr_bytes(out), tr_bytes(chain))
  # alone, or before the first one, the second file needs the language the
  # first one adds
  expect_error(
    check_translation_file(pt, src),
    class = "lssdoc_unknown_language"
  )
  expect_error(
    check_translation_file(c(pt, it), src),
    "order",
    class = "lssdoc_unknown_language"
  )
})

test_that("the paths and the codes of several languages are checked", {
  skip_on_cran()
  src <- tr_demo_path()
  xlf <- function() tempfile(fileext = ".xlf")
  expect_error(
    write_translation_file(src, c(xlf(), xlf(), xlf()), to = c("it", "pt")),
    class = "lssdoc_bad_path"
  )
  expect_error(
    write_translation_file(src, xlf(), to = c("it", "pt")),
    class = "lssdoc_bad_output_ext"
  )
  same <- xlf()
  expect_error(
    write_translation_file(src, c(same, same), to = c("it", "pt")),
    class = "lssdoc_bad_path"
  )
  expect_error(
    write_translation_file(src, c(xlf(), xlf()), to = c("it", "IT")),
    class = "lssdoc_bad_language"
  )
  expect_error(
    write_translation_file(src, c(xlf(), xlf()), to = c("it", "fr")),
    class = "lssdoc_same_language"
  )
  files <- c(xlf(), xlf())
  suppressMessages(
    write_translation_file(src, files, to = c("it", "pt"), from = "en")
  )
  expect_error(
    check_translation_file(files, src, to = "it"),
    class = "lssdoc_bad_language"
  )
  expect_error(
    check_translation_file(character(0), src),
    class = "lssdoc_bad_path"
  )
  # one code per file, NA where the code of the file is right
  chk <- check_translation_file(
    files,
    src,
    to = c(NA, "pt"),
    from = c("en", NA)
  )
  expect_identical(chk$to, c("it", "pt"))
})
