test_that("server splits an uploaded PDF and offers a ZIP", {
  pdf <- make_pdf(6)
  shiny::testServer(pdfsplitr_server, {
    session$setInputs(pdf = data.frame(name = "report.pdf", size = file.size(pdf),
                                       type = "application/pdf", datapath = pdf),
                      mode = "ranges", ranges = "1-2, 4-", combine = FALSE, chunk = 10)
    expect_equal(doc()$n, 6L)
    session$setInputs(split = 1)
    expect_equal(nrow(state$files), 2)
    expect_equal(state$kind, "success")
    zipfile <- output$get_files
    expect_equal(sort(zip::zip_list(zipfile)$filename), c("report_p1-2.pdf", "report_p4-6.pdf"))

    session$setInputs(ranges = "1-9", split = 2)
    expect_null(state$files)
    expect_match(state$message, "6 pages")

    session$setInputs(mode = "chunks", chunk = 4, split = 3)
    expect_equal(state$files$n_pages, c(4L, 2L))

    session$setInputs(mode = "ranges", ranges = "2", split = 4)
    single <- output$get_files
    expect_equal(qpdf::pdf_length(single), 1L)
  })
})

test_that("a file that is not a PDF gives a message", {
  bad <- tempfile(fileext = ".pdf")
  writeLines("not a pdf", bad)
  shiny::testServer(pdfsplitr_server, {
    session$setInputs(pdf = data.frame(name = "bad.pdf", size = 10, type = "application/pdf",
                                       datapath = bad),
                      mode = "ranges", ranges = "1", combine = FALSE, chunk = 10)
    expect_match(state$message, "could not be read")
  })
})

test_that("ui builds", {
  expect_s3_class(pdfsplitr_ui(), "shiny.tag.list")
})
