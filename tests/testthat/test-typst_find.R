typst_env <- c("LSSDOC_TYPST", "QUARTO_PATH", "RSTUDIO_QUARTO", "PATH")

restore_env <- function(old) {
  set <- old[!is.na(old)]
  if (length(set) > 0L) {
    do.call(Sys.setenv, as.list(set))
  }
  if (anyNA(old)) {
    Sys.unsetenv(names(old)[is.na(old)])
  }
}

empty_typst_cache <- function() {
  rm(list = ls(typst_cache), envir = typst_cache)
}

fake_program <- function(dir, name) {
  path <- file.path(dir, name)
  writeLines("", path)
  Sys.chmod(path, "755")
  path
}

same_path <- function(x, y) {
  normalizePath(x, winslash = "/", mustWork = FALSE) ==
    normalizePath(y, winslash = "/", mustWork = FALSE)
}

test_that("a program the user names is the one candidate", {
  old <- Sys.getenv(typst_env, unset = NA)
  old_opt <- options(lssdoc.typst = "/opt/typst/typst")
  on.exit(
    {
      options(old_opt)
      restore_env(old)
    },
    add = TRUE
  )
  Sys.setenv(LSSDOC_TYPST = "/elsewhere/quarto")
  expect_identical(
    typst_candidates(),
    list(list(command = "/opt/typst/typst", prefix = character(), given = TRUE))
  )
  options(lssdoc.typst = NULL)
  expect_identical(
    typst_candidates(),
    list(list(command = "/elsewhere/quarto", prefix = "typst", given = TRUE))
  )
  for (name in c("Quarto.EXE", "quarto.cmd", "QUARTO")) {
    Sys.setenv(LSSDOC_TYPST = file.path("/bin", name))
    expect_identical(typst_candidates()[[1]][["prefix"]], "typst")
  }
  Sys.setenv(LSSDOC_TYPST = "/bin/typst.exe")
  expect_identical(typst_candidates()[[1]][["prefix"]], character())
  # a name that is not one string names no program: Typst is looked for
  options(lssdoc.typst = "")
  searched <- typst_candidates()
  for (name in list(NA_character_, c("a", "b"), 1)) {
    options(lssdoc.typst = name)
    expect_identical(typst_candidates(), searched)
  }
})

test_that("without a name, Typst comes first, then Quarto, if the files exist", {
  old <- Sys.getenv(typst_env, unset = NA)
  old_opt <- options(lssdoc.typst = NULL)
  dir <- tempfile("bin")
  other <- tempfile("quarto")
  third <- tempfile("rstudio")
  dir.create(dir)
  dir.create(other)
  dir.create(third)
  on.exit(
    {
      options(old_opt)
      restore_env(old)
      unlink(c(dir, other, third), recursive = TRUE)
    },
    add = TRUE
  )
  ext <- if (.Platform$OS.type == "windows") ".exe" else ""
  typst <- fake_program(dir, paste0("typst", ext))
  quarto <- fake_program(dir, paste0("quarto", ext))
  quarto_path <- fake_program(other, "quarto.cmd")
  rstudio <- fake_program(third, paste0("quarto", ext))
  Sys.unsetenv("LSSDOC_TYPST")
  Sys.setenv(
    PATH = dir,
    QUARTO_PATH = quarto_path,
    RSTUDIO_QUARTO = rstudio
  )
  found <- typst_candidates()
  expect_length(found, 4L)
  commands <- vapply(found, \(x) x[["command"]], "")
  expect_true(all(same_path(commands, c(typst, quarto_path, quarto, rstudio))))
  expect_identical(
    lapply(found, \(x) x[["prefix"]]),
    list(character(), "typst", "typst", "typst")
  )
  expect_false(any(vapply(found, \(x) x[["given"]], NA)))

  Sys.setenv(QUARTO_PATH = file.path(other, "missing"))
  unlink(typst)
  found <- typst_candidates()
  expect_true(all(
    same_path(vapply(found, \(x) x[["command"]], ""), c(quarto, rstudio))
  ))
})

test_that("typst_version() reads the version Typst prints", {
  answer <- list(status = 0L, output = "typst 0.15.1 (abc)")
  local_mocked_bindings(typst_run = function(...) answer)
  expect_identical(typst_version(list()), numeric_version("0.15.1"))
  answer <- list(status = 0L, output = c("note", "typst 0.15.1 (abc)"))
  expect_identical(typst_version(list()), numeric_version("0.15.1"))
  answer <- list(status = 1L, output = "typst 0.15.1 (abc)")
  expect_null(typst_version(list()))
  answer <- list(status = 0L, output = "quarto 1.8.0")
  expect_null(typst_version(list()))
})

test_that("typst_find() takes the first candidate recent enough", {
  empty_typst_cache()
  program <- tempfile()
  writeLines("", program)
  on.exit(
    {
      empty_typst_cache()
      unlink(program)
    },
    add = TRUE
  )
  candidate <- function(command, given = FALSE) {
    list(command = command, prefix = character(), given = given)
  }
  candidates <- list(candidate("none"), candidate("old"), candidate(program))
  versions <- list(old = "0.13.1")
  versions[[program]] <- "0.15.1"
  asked <- 0L
  local_mocked_bindings(
    typst_candidates = function() candidates,
    typst_version = function(candidate) {
      asked <<- asked + 1L
      version <- versions[[candidate[["command"]]]]
      if (!is.null(version)) numeric_version(version)
    }
  )
  expect_identical(
    typst_find(),
    list(
      command = program,
      prefix = character(),
      version = numeric_version("0.15.1")
    )
  )
  expect_identical(asked, 3L)
  typst_find()
  expect_identical(asked, 3L)
  candidates <- list(candidate(program))
  typst_find()
  expect_identical(asked, 4L)
})

test_that("typst_find() refuses what is missing, too old or not Typst", {
  empty_typst_cache()
  on.exit(empty_typst_cache(), add = TRUE)
  candidates <- list()
  version <- NULL
  local_mocked_bindings(
    typst_candidates = function() candidates,
    typst_version = function(candidate) version
  )
  expect_error(typst_find(), class = "lssdoc_missing_typst")
  candidates <- list(list(command = "a", prefix = character(), given = FALSE))
  expect_error(typst_find(), class = "lssdoc_missing_typst")
  version <- numeric_version("0.13.1")
  expect_error(typst_find(), class = "lssdoc_missing_typst")
  candidates[[1]][["given"]] <- TRUE
  expect_error(typst_find(), class = "lssdoc_missing_typst")
  version <- NULL
  expect_error(typst_find(), class = "lssdoc_missing_typst")
  expect_null(typst_cache$found)
})

test_that("typst_fonts() keeps the families in lower case for the session", {
  empty_typst_cache()
  on.exit(empty_typst_cache(), add = TRUE)
  asked <- 0L
  answer <- list(status = 0L, output = c("Calibri", "  DejaVu Sans Mono ", ""))
  local_mocked_bindings(typst_run = function(...) {
    asked <<- asked + 1L
    answer
  })
  typst <- list(command = "typst", prefix = character())
  expect_identical(typst_fonts(typst), c("calibri", "dejavu sans mono"))
  expect_identical(typst_fonts(typst), c("calibri", "dejavu sans mono"))
  expect_identical(asked, 1L)

  empty_typst_cache()
  answer <- list(status = 1L, output = "Calibri")
  expect_null(typst_fonts(typst))
  answer <- list(status = 0L, output = c("", " "))
  expect_null(typst_fonts(typst))
  expect_null(typst_cache$fonts)
})

test_that("typst_run() reports a program that cannot run without an error", {
  res <- typst_run(
    list(command = file.path(tempdir(), "no-such-typst"), prefix = character()),
    "--version"
  )
  expect_false(res[["status"]] == 0L)
})
