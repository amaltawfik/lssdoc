#' Signal a classed lssdoc error
#'
#' Internal helper used throughout the package to raise errors that
#' downstream code can dispatch on by class rather than by matching the
#' message string. Every error carries the parent class `lssdoc_error`
#' plus a specific leaf class.
#'
#' The error names the function of lssdoc the user called, whichever helper
#' raises it: `lssdoc_entry_frame()` finds that function from `call`. A
#' helper needs no `call` argument for that.
#'
#' @param message The error message, passed to [cli::cli_abort()].
#' @param class A character vector of leaf classes prepended to
#'   `lssdoc_error`.
#' @param ... Additional arguments forwarded to [cli::cli_abort()].
#' @param call The frame the error is raised from, the caller by default. A
#'   call or `NULL` is used as given.
#' @param .envir The environment the message is interpolated in. Defaults
#'   to `call`; a helper that reports on behalf of its caller passes its own
#'   environment here.
#'
#' @return Never returns; always raises a condition.
#' @keywords internal
#' @noRd
lssdoc_abort <- function(message, class = NULL, ..., call = rlang::caller_env(),
                         .envir = call) {
  cli::cli_abort(
    message,
    class = c(class, "lssdoc_error"),
    ...,
    call = lssdoc_entry_frame(call),
    .envir = .envir
  )
}

#' The frame an error is reported for
#'
#' An error names the function the user called, not the helper that found
#' the problem. From the frame `from`, the callers are followed one by one,
#' and the frame of the outermost function of lssdoc among them is returned.
#' The callers are those of `sys.parents()`: a function of lssdoc written as
#' an argument, such as `read_lss()` in
#' `render_documentation(read_lss(path), output)`, is called by the user and
#' its errors name it.
#'
#' A function of lssdoc is one defined at the top level of the package. A
#' function defined inside another one is reached through the function that
#' calls it.
#'
#' @param from The frame an error is raised from. A call, `NULL` or an
#'   environment that is no frame of the stack is returned as given.
#' @return A frame, or `from`.
#' @keywords internal
#' @noRd
lssdoc_entry_frame <- function(from) {
  if (!is.environment(from)) {
    return(from)
  }
  frames <- as.list(sys.frames())
  parents <- sys.parents()
  ns <- topenv(environment())
  entry <- from
  i <- Position(\(frame) identical(frame, from), frames, nomatch = 0L)
  while (i > 0L) {
    if (identical(environment(sys.function(i)), ns)) {
      entry <- frames[[i]]
    }
    # The caller of a frame is lower on the stack. Where R names none, the
    # walk ends.
    up <- parents[[i]]
    i <- if (up < i) up else 0L
  }
  entry
}

#' Signal a classed lssdoc warning
#'
#' Counterpart to `lssdoc_abort()` for recoverable adjustments. Carries the
#' parent class `lssdoc_warning` plus a specific leaf class.
#'
#' @inheritParams lssdoc_abort
#' @return Invisibly `NULL`; called for its side effect.
#' @keywords internal
#' @noRd
lssdoc_warn <- function(message, class = NULL, ..., call = rlang::caller_env()) {
  cli::cli_warn(
    message,
    class = c(class, "lssdoc_warning"),
    ...,
    .envir = call
  )
}
