# A small PDF with n pages, each showing its page number.
make_pdf <- function(n = 7, title = "Test document") {
  path <- tempfile(fileext = ".pdf")
  grDevices::pdf(path, width = 8.27, height = 11.69, title = title)
  for (i in seq_len(n)) {
    graphics::plot.new()
    graphics::text(0.5, 0.5, paste("Page", i), cex = 3)
  }
  grDevices::dev.off()
  path
}
