test_that("page ranges are read and checked against the page count", {
  expect_equal(parse_page_ranges("1-3, 5, 8-", 10), list(1:3, 5L, 8:10))
  expect_equal(parse_page_ranges("-2; 4 - 4", 10), list(1:2, 4L))
  expect_equal(parse_page_ranges("all", 3), list(1:3))
  expect_equal(parse_page_ranges("2\u20134", 5), list(2:4))
  expect_error(parse_page_ranges("1-12", 10), "10 pages")
  expect_error(parse_page_ranges("0-2", 10), "start at 1")
  expect_error(parse_page_ranges("5-3", 10), "after the last")
  expect_error(parse_page_ranges("a-b", 10), "Could not read")
  expect_error(parse_page_ranges("", 10), "at least one")
  expect_error(parse_page_ranges("-", 10), "Could not read")
})

test_that("chunks cover every page once", {
  ch <- chunk_pages(10, 4)
  expect_equal(ch, list(1:4, 5:8, 9:10))
  expect_equal(unlist(chunk_pages(7, 1)), 1:7)
  expect_error(chunk_pages(10, 0), "at least 1")
})

test_that("describe_pages compresses runs", {
  expect_equal(describe_pages(c(1, 2, 3, 5, 8, 9)), "1-3, 5, 8-9")
  expect_equal(describe_pages(4), "4")
})

test_that("split_pdf writes files with the right pages", {
  pdf <- make_pdf(7)
  out <- tempfile()
  calls <- 0
  res <- split_pdf(pdf, parse_page_ranges("1-3, 5, 6-", 7), out, prefix = "doc",
                   progress = function(i, total) calls <<- calls + 1)
  expect_equal(nrow(res), 3)
  expect_equal(calls, 3)
  expect_true(all(file.exists(res$file)))
  expect_equal(vapply(res$file, qpdf::pdf_length, integer(1), USE.NAMES = FALSE), c(3L, 1L, 2L))
  expect_equal(res$name, c("doc_p1-3.pdf", "doc_p5.pdf", "doc_p6-7.pdf"))
  expect_equal(pdftools::pdf_text(res$file[2]), pdftools::pdf_text(pdf)[5])

  one <- split_pdf(pdf, parse_page_ranges("1-2, 6", 7), out, prefix = "doc", combine = TRUE)
  expect_equal(nrow(one), 1)
  expect_equal(qpdf::pdf_length(one$file), 3L)
  expect_equal(one$name, "doc_p1-2_6.pdf")

  each <- split_pdf(pdf, chunk_pages(7, 1), out, prefix = "doc")
  expect_equal(nrow(each), 7)
})

test_that("metadata reports page count, size and title", {
  pdf <- make_pdf(3, title = "Quarterly report")
  m <- pdf_metadata(pdf)
  v <- stats::setNames(m$value, m$field)
  expect_equal(v[["Pages"]], "3")
  expect_equal(v[["Title"]], "Quarterly report")
  expect_match(v[["Page size"]], "^210 x 297 mm")
  expect_equal(v[["Encrypted"]], "No")
})

test_that("format_bytes and safe_name behave", {
  expect_equal(format_bytes(512), "512 bytes")
  expect_equal(format_bytes(2048), "2.0 KB")
  expect_equal(safe_name("My report (final).v2"), "My_report_final_.v2")
  expect_equal(safe_name("***"), "document")
})
