test_that("a section heading is a heading of the first level above a rule", {
  theme <- lss_render_theme()
  par <- lss_section_heading(theme, "Findings", id = "lssdoc_section_audit")
  expect_identical(par$level, 1L)
  expect_true(par$keep_next)
  expect_identical(par$id, "lssdoc_section_audit")
  expect_identical(par$rule_below, doc_rule(1, theme$color_primary))
  expect_identical(par$runs[[1]]$text, "Findings")
  expect_null(lss_section_heading(theme, "Findings")$id)
})

test_that("the page counter is the page, a slash and the number of pages", {
  theme <- lss_render_theme()
  par <- lss_page_counter(theme)
  expect_identical(par$align, "right")
  expect_identical(
    vapply(par$runs, \(run) run$kind, ""),
    c("field", "text", "field")
  )
  expect_identical(par$runs[[1]]$type, "page")
  expect_identical(par$runs[[3]]$type, "pages")
  expect_identical(par$runs[[2]]$size, theme$size_meta)
})
