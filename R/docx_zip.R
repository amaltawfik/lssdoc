# A ZIP archive written in base R
#
# A .docx file is a ZIP archive of XML parts. Base R reads one
# (utils::unzip()) and cannot write one without an external program or
# another package. docx_zip() fills the gap with what base R has: gzfile()
# deflates each part and, in the trailer of its gzip stream, gives the
# CRC-32 the ZIP format asks for. The records of the archive are put
# together here, byte by byte (PKWARE APPNOTE, sections 4.3.7, 4.3.12 and
# 4.3.16). Every entry carries the same date, so the same parts give the
# same file.
#
# The archive is a plain one, without the ZIP64 records: fewer than 65,536
# entries and less than 4 GiB, far above what a document needs.

#' Write a ZIP archive
#'
#' @param path The file to write.
#' @param parts A named list: the name of each entry and its content, a raw
#'   vector or a character vector, whose strings are joined and written as
#'   UTF-8. The entries are written in the order of the list.
#' @return `path`, invisibly.
#' @keywords internal
#' @noRd
docx_zip <- function(path, parts) {
  entries <- names(parts)
  # A name is made of segments separated by "/". No segment is empty or
  # ends with a dot, and two names never differ by case alone: Word reads
  # them without regard to case.
  segment <- "[][A-Za-z0-9_.-]*[][A-Za-z0-9_-]"
  if (
    length(parts) == 0L ||
      is.null(entries) ||
      anyNA(entries) ||
      !all(grepl(paste0("^", segment, "(/", segment, ")*$"), entries)) ||
      anyDuplicated.default(tolower(entries)) > 0L ||
      !all(vapply(parts, \(x) is.raw(x) || is.character(x), logical(1)))
  ) {
    lssdoc_abort(
      c(
        "The archive to write is not sound.",
        "x" = "Its entries need distinct names made of ASCII letters, digits and the characters / _ . - [ ], and a content in bytes or in text.",
        "i" = "This is a bug in lssdoc. Please report it at {.url https://github.com/amaltawfik/lssdoc/issues}."
      ),
      class = "lssdoc_bad_archive"
    )
  }

  n <- length(parts)
  locals <- vector("list", n)
  centrals <- vector("list", n)
  offset <- 0
  for (i in seq_len(n)) {
    bytes <- parts[[i]]
    if (is.character(bytes)) {
      bytes <- charToRaw(paste(enc2utf8(bytes), collapse = ""))
    }
    name <- charToRaw(entries[i])
    packed <- docx_deflate(bytes)
    # Version needed 2.0, no flag, method 8 (deflate), time 00:00:00, date
    # 1980-01-01, then the CRC-32, the two sizes and the two lengths (name,
    # extra field).
    common <- c(
      docx_u16(20),
      docx_u16(0),
      docx_u16(8),
      docx_u16(0),
      docx_u16(0x21),
      packed$crc,
      docx_u32(length(packed$data)),
      docx_u32(length(bytes)),
      docx_u16(length(name)),
      docx_u16(0)
    )
    locals[[i]] <- c(
      as.raw(c(0x50, 0x4B, 0x03, 0x04)),
      common,
      name,
      packed$data
    )
    # Made by version 2.0 on MS-DOS, then the shared fields, no comment,
    # disk 0, no attribute, and where the local record starts.
    centrals[[i]] <- c(
      as.raw(c(0x50, 0x4B, 0x01, 0x02)),
      docx_u16(20),
      common,
      docx_u16(0),
      docx_u16(0),
      docx_u16(0),
      docx_u32(0),
      docx_u32(offset),
      name
    )
    offset <- offset + length(locals[[i]])
  }
  directory <- unlist(centrals)
  end <- c(
    as.raw(c(0x50, 0x4B, 0x05, 0x06)),
    docx_u16(0),
    docx_u16(0),
    docx_u16(n),
    docx_u16(n),
    docx_u32(length(directory)),
    docx_u32(offset),
    docx_u16(0)
  )
  writeBin(c(unlist(locals), directory, end), path)
  invisible(path)
}

#' Deflate bytes
#'
#' @return `data`, the raw deflate stream, and `crc`, the four bytes of the
#'   CRC-32 of the input, least significant first, as ZIP stores it.
#' @keywords internal
#' @noRd
docx_deflate <- function(bytes) {
  tmp <- tempfile(fileext = ".gz")
  on.exit(unlink(tmp), add = TRUE)
  con <- gzfile(tmp, "wb", compression = 6L)
  tryCatch(writeBin(bytes, con), finally = close(con))
  docx_gzip_parts(readBin(tmp, "raw", file.size(tmp)))
}

#' Take a gzip stream apart
#'
#' A gzip stream: a header of ten bytes, the optional fields its flags
#' announce, the deflate stream, then the CRC-32 and the size (RFC 1952).
#' R writes none of the optional fields. They are skipped all the same, so
#' that a later R that writes one gives the same ZIP file.
#'
#' @param gz The bytes of the stream.
#' @return As `docx_deflate()`.
#' @keywords internal
#' @noRd
docx_gzip_parts <- function(gz) {
  n <- length(gz)
  flags <- as.integer(gz[4L])
  at <- 11L
  if (bitwAnd(flags, 4L) > 0L) {
    at <- at + 2L + as.integer(gz[at]) + 256L * as.integer(gz[at + 1L])
  }
  if (bitwAnd(flags, 8L) > 0L) {
    at <- at + which(gz[at:n] == as.raw(0))[1L]
  }
  if (bitwAnd(flags, 16L) > 0L) {
    at <- at + which(gz[at:n] == as.raw(0))[1L]
  }
  if (bitwAnd(flags, 2L) > 0L) {
    at <- at + 2L
  }
  list(data = gz[at:(n - 8L)], crc = gz[(n - 7L):(n - 4L)])
}

# A number as two or four bytes, least significant first.
docx_u16 <- function(x) {
  as.raw(c(x %% 256, x %/% 256))
}

docx_u32 <- function(x) {
  as.raw(c(x %% 256, (x %/% 256) %% 256, (x %/% 65536) %% 256, x %/% 16777216))
}
