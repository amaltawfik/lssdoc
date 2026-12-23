# Finding and running Typst
#
# lssdoc lays out its PDF files with Typst (https://typst.app), a program
# the user installs: alone, or with Quarto, which brings its own. lssdoc
# never downloads it, and nothing of a questionnaire leaves the machine:
# Typst reads the files it is given and writes a PDF next to them.

# The oldest Typst the template is written for: tagged PDF and the
# artifacts of version 0.14.
typst_min_version <- "0.14.0"

# What typst_find() found, kept for the session: asking Quarto for the
# version of its Typst takes as long as a small render.
typst_cache <- new.env(parent = emptyenv())

#' Find Typst
#'
#' In this order: the program named by the option `lssdoc.typst` or the
#' environment variable `LSSDOC_TYPST`, `typst` on the PATH, then Quarto
#' (the variable `QUARTO_PATH`, `quarto` on the PATH, the one of RStudio),
#' whose `quarto typst` runs the Typst it brings. A program the user names
#' is taken or refused, never skipped. Among the others, one that is too
#' old is passed over.
#'
#' @return A list: `command`, the program; `prefix`, the arguments that
#'   come before those of Typst (`"typst"` for Quarto); `version`.
#' @keywords internal
#' @noRd
typst_find <- function(call = rlang::caller_env()) {
  candidates <- typst_candidates()
  key <- paste(
    vapply(candidates, \(x) paste(x[["command"]], x[["given"]]), ""),
    collapse = "\n"
  )
  found <- typst_cache$found
  if (
    !is.null(found) &&
      identical(typst_cache$key, key) &&
      file.exists(found[["command"]])
  ) {
    return(found)
  }

  too_old <- NULL
  for (candidate in candidates) {
    version <- typst_version(candidate)
    if (is.null(version)) {
      if (candidate[["given"]]) {
        typst_abort_missing(not_typst = candidate[["command"]], call = call)
      }
      next
    }
    if (version < typst_min_version) {
      too_old <- too_old %||% as.character(version)
      if (candidate[["given"]]) {
        break
      }
      next
    }
    found <- list(
      command = candidate[["command"]],
      prefix = candidate[["prefix"]],
      version = version
    )
    typst_cache$found <- found
    typst_cache$key <- key
    return(found)
  }
  typst_abort_missing(too_old = too_old, call = call)
}

#' The error of a Typst that is missing, too old or not Typst
#' @param not_typst The program the user named, when it does not answer as
#'   Typst.
#' @param too_old The version of a Typst that was found and is too old.
#' @keywords internal
#' @noRd
typst_abort_missing <- function(
  not_typst = NULL,
  too_old = NULL,
  call = rlang::caller_env()
) {
  lssdoc_abort(
    c(
      "Writing a PDF needs Typst {typst_min_version} or later.",
      if (!is.null(not_typst)) {
        c("x" = "{.path {not_typst}} is not Typst, or cannot be run.")
      },
      if (!is.null(too_old)) {
        c("x" = "Typst {too_old} was found: it is too old.")
      },
      "i" = "Install Quarto ({.url https://quarto.org}), which brings Typst, or Typst itself ({.url https://typst.app}).",
      "i" = "A program that is not on the PATH: give its path in the option {.code lssdoc.typst} or in the variable {.envvar LSSDOC_TYPST}.",
      "i" = "Typst runs on your machine: nothing is uploaded."
    ),
    class = "lssdoc_missing_typst",
    call = call,
    .envir = environment()
  )
}

#' Where Typst may be, in the order of preference
#'
#' @return A list of candidates: `command`, `prefix`, and `given`, `TRUE`
#'   for the program the user named.
#' @keywords internal
#' @noRd
typst_candidates <- function() {
  named <- getOption("lssdoc.typst", default = Sys.getenv("LSSDOC_TYPST"))
  out <- list()
  add <- function(command, given = FALSE) {
    if (!is.character(command) || length(command) != 1L || is.na(command)) {
      command <- ""
    }
    if (nzchar(command) && (given || file.exists(command))) {
      quarto <- grepl(
        "^quarto",
        tolower(basename(command))
      )
      out[[length(out) + 1L]] <<- list(
        command = command,
        prefix = if (quarto) "typst" else character(),
        given = given
      )
    }
  }
  if (is.character(named) && length(named) == 1L && nzchar(named)) {
    add(path.expand(named), given = TRUE)
    return(out)
  }
  add(unname(Sys.which("typst")))
  add(Sys.getenv("QUARTO_PATH"))
  add(unname(Sys.which("quarto")))
  add(Sys.getenv("RSTUDIO_QUARTO"))
  out
}

#' The version of a candidate, or `NULL` when it does not answer as Typst
#' @keywords internal
#' @noRd
typst_version <- function(candidate) {
  res <- typst_run(candidate, "--version", timeout = 60)
  if (res[["status"]] != 0L) {
    return(NULL)
  }
  line <- grep("^typst [0-9]", res[["output"]], value = TRUE)
  if (length(line) == 0L) {
    return(NULL)
  }
  version <- sub("^typst ([0-9]+(\\.[0-9]+)*).*$", "\\1", line[[1L]])
  tryCatch(numeric_version(version), error = function(e) NULL)
}

#' The font families Typst can use
#'
#' What `typst fonts` lists: the fonts of the system and those Typst
#' carries. Kept for the session, like the program.
#'
#' @param typst What `typst_find()` returns.
#' @return The names in lower case, or `NULL` when Typst gives no list.
#' @keywords internal
#' @noRd
typst_fonts <- function(typst) {
  command <- typst[["command"]]
  if (!is.null(typst_cache$fonts) && identical(typst_cache$fonts_of, command)) {
    return(typst_cache$fonts)
  }
  res <- typst_run(typst, "fonts", timeout = 120)
  families <- tolower(lss_trim(res[["output"]]))
  families <- families[nzchar(families)]
  if (res[["status"]] != 0L || length(families) == 0L) {
    return(NULL)
  }
  typst_cache$fonts <- families
  typst_cache$fonts_of <- command
  families
}

#' Run Typst
#'
#' @param typst A candidate, or what `typst_find()` returns.
#' @param args The arguments, already quoted.
#' @return A list: `status`, and `output`, the lines Typst printed.
#' @keywords internal
#' @noRd
typst_run <- function(typst, args, timeout = 600) {
  out <- tryCatch(
    suppressWarnings(system2(
      typst[["command"]],
      c(typst[["prefix"]], args),
      stdout = TRUE,
      stderr = TRUE,
      timeout = timeout
    )),
    error = function(e) structure(conditionMessage(e), status = 127L)
  )
  list(status = attr(out, "status") %||% 0L, output = as.character(out))
}
