# Give a .docx of the native writer the two visible habits of the engine
# built on officer, so that compare_docx.R can say "no difference" between
# the two engines and anything else stands out.
#
# Run from the repository root:
#   Rscript dev/native-writers/mimic_officer.R in.docx out.docx
#
# Measured on the nine renders of the questionnaire (2026-12-23): written
# as they are, the two engines give the same pages in Word and in
# LibreOffice, text and positions, but for two things.
#   (a) officer left a tab without properties. It fell back to the
#       defaults of its template, Cambria 12 pt in black, and Word draws
#       the leader of a tab with those: large black dots. The native
#       writer gives a tab the font, the size and the color of the run
#       that follows.
#   (b) officer put the right tab stops at 6.30 in (9072 twips), 0.75 pt
#       short of the edge of the text, where the native writer puts them.
# The paragraph marks were in Cambria 12 pt too. That changes nothing in a
# paragraph that holds text: neither Word nor LibreOffice lets the mark, or
# a tab, make a line taller. So the marks are left alone here.
#
# The script copies in.docx to out.docx and edits word/document.xml,
# word/header*.xml and word/footer*.xml: every run that holds a tab alone
# gets the properties of (a), every right tab stop the position of (b).
# The other parts are kept byte for byte. It expects the XML of the native
# writer, without whitespace between elements.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) {
  stop("Usage: Rscript mimic_officer.R in.docx out.docx", call. = FALSE)
}
in_docx <- args[[1]]
out_docx <- args[[2]]
if (!file.exists(in_docx)) {
  stop("No such file: ", in_docx, call. = FALSE)
}
devtools::load_all(quiet = TRUE)

tab_rpr <- paste0(
  "<w:rPr><w:rFonts w:ascii=\"Cambria\" w:hAnsi=\"Cambria\" ",
  "w:eastAsia=\"Cambria\" w:cs=\"Cambria\"/><w:color w:val=\"auto\"/>",
  "<w:sz w:val=\"24\"/><w:szCs w:val=\"24\"/></w:rPr>"
)

mimic_xml <- function(xml) {
  # (a) Runs that hold only a tab.
  xml <- gsub(
    paste0(
      "(<w:r(?: [^>]*)?>)",
      "(?:<w:rPr>(?:(?!</w:rPr>).)*</w:rPr>|<w:rPr/>)?",
      "<w:tab/></w:r>"
    ),
    paste0("\\1", tab_rpr, "<w:tab/></w:r>"),
    xml,
    perl = TRUE
  )
  # (b) Right tab stops at 6.30 in.
  m <- gregexpr("<w:tab [^>]*w:val=\"right\"[^>]*/>", xml, perl = TRUE)
  regmatches(xml, m) <- list(
    sub("w:pos=\"[0-9]+\"", "w:pos=\"9072\"", regmatches(xml, m)[[1]])
  )
  xml
}

entries <- utils::unzip(in_docx, list = TRUE)$Name
tmp <- tempfile("mimic_")
dir.create(tmp)
on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
utils::unzip(in_docx, exdir = tmp)

targets <- "^word/(document|header[0-9]*|footer[0-9]*)\\.xml$"
parts <- lapply(entries, function(e) {
  path <- file.path(tmp, e)
  bytes <- readBin(path, "raw", file.size(path))
  if (!grepl(targets, e)) {
    return(bytes)
  }
  xml <- rawToChar(bytes)
  Encoding(xml) <- "UTF-8"
  mimic_xml(xml)
})
names(parts) <- entries

docx_zip(out_docx, parts)
cat("written:", out_docx, "\n")
