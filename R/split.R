#' Read page ranges typed as text
#'
#' Turns text such as `"1-3, 5, 8-"` into groups of page numbers and checks
#' them against the number of pages in the document.
#'
#' @param x Text with ranges separated by commas or semicolons. Each range
#'   is a page (`5`), a span (`1-3`), an open end (`8-`, meaning page 8 to
#'   the last page) or an open start (`-3`, meaning pages 1 to 3). `"all"`
#'   means every page.
#' @param n_pages Number of pages in the document.
#' @return A list of integer vectors, one per range, in the order given.
#' @examples
#' parse_page_ranges("1-3, 5, 8-", n_pages = 10)
#' @export
parse_page_ranges <- function(x, n_pages) {
  n_pages <- as.integer(n_pages)
  if (length(n_pages) != 1 || is.na(n_pages) || n_pages < 1) {
    stop("The document has no pages.", call. = FALSE)
  }
  parts <- trimws(unlist(strsplit(paste(x, collapse = ","), "[,;]+")))
  parts <- gsub("\\s+", "", gsub("\u2013|\u2014", "-", parts))
  parts <- parts[nzchar(parts)]
  if (length(parts) == 0) stop("Type at least one page or range, for example 1-3.", call. = FALSE)

  lapply(parts, function(p) {
    if (tolower(p) == "all") return(seq_len(n_pages))
    if (!grepl("^([0-9]+)?-?([0-9]+)?$", p) || p == "-") {
      stop("Could not read '", p, "'. Use pages and ranges such as 1-3, 5, 8-.", call. = FALSE)
    }
    if (grepl("-", p, fixed = TRUE)) {
      ends <- strsplit(p, "-", fixed = TRUE)[[1]]
      from <- if (nzchar(ends[1])) as.integer(ends[1]) else 1L
      to <- if (length(ends) > 1 && nzchar(ends[2])) as.integer(ends[2]) else n_pages
    } else {
      from <- to <- as.integer(p)
    }
    if (from < 1) stop("Pages start at 1, so '", p, "' is not a page.", call. = FALSE)
    if (from > to) stop("In '", p, "' the first page is after the last.", call. = FALSE)
    if (to > n_pages) {
      stop("'", p, "' goes past the last page: the document has ", n_pages,
           ngettext(n_pages, " page.", " pages."), call. = FALSE)
    }
    seq.int(from, to)
  })
}

#' Split pages into equal chunks
#'
#' @param n_pages Number of pages in the document.
#' @param size Pages per chunk. The last chunk holds whatever is left.
#' @return A list of integer vectors.
#' @examples
#' chunk_pages(10, 4)
#' @export
chunk_pages <- function(n_pages, size) {
  size <- as.integer(size)
  if (length(size) != 1 || is.na(size) || size < 1) {
    stop("Pages per file must be a whole number of at least 1.", call. = FALSE)
  }
  pages <- seq_len(n_pages)
  unname(split(pages, ceiling(pages / size)))
}

#' Write parts of a PDF to new files
#'
#' @param input Path to the PDF.
#' @param groups A list of page vectors, from [parse_page_ranges()] or
#'   [chunk_pages()].
#' @param outdir Folder for the new files.
#' @param prefix Start of each new file name.
#' @param combine If `TRUE`, write all the groups, in order, into one PDF.
#'   If `FALSE`, write one PDF per group.
#' @param progress Optional function called after each file is written, with
#'   the number of files done and the total.
#' @return A data frame with one row per file written: `file` (full path),
#'   `name`, `pages` (as text, such as `"1-3"`) and `n_pages`.
#' @examples
#' pdf <- tempfile(fileext = ".pdf")
#' grDevices::pdf(pdf)
#' for (i in 1:5) plot.new()
#' grDevices::dev.off()
#' split_pdf(pdf, chunk_pages(5, 2), tempdir())
#' @export
split_pdf <- function(input, groups, outdir, prefix = "split", combine = FALSE,
                      progress = NULL) {
  if (!file.exists(input)) stop("File not found: ", input, call. = FALSE)
  dir.create(outdir, recursive = TRUE, showWarnings = FALSE)
  if (combine) groups <- list(unlist(groups, use.names = FALSE))
  labels <- vapply(groups, describe_pages, character(1))
  names <- paste0(prefix, "_p", gsub(", ", "_", labels), ".pdf")
  if (combine && length(names) == 1 && nchar(names) > 80) names <- paste0(prefix, "_selected.pdf")
  names <- make.unique(names, sep = "_")
  files <- file.path(outdir, names)
  for (i in seq_along(groups)) {
    qpdf::pdf_subset(input, pages = groups[[i]], output = files[i])
    if (is.function(progress)) progress(i, length(groups))
  }
  data.frame(file = files, name = names, pages = labels,
             n_pages = lengths(groups), stringsAsFactors = FALSE)
}

#' Document information for a PDF
#'
#' @param path Path to the PDF.
#' @return A data frame with columns `field` and `value`: page count, PDF
#'   version, page size, whether it is encrypted, dates, and the title,
#'   author and other document fields that the file holds.
#' @examples
#' pdf <- tempfile(fileext = ".pdf")
#' grDevices::pdf(pdf, title = "Example")
#' plot.new()
#' grDevices::dev.off()
#' pdf_metadata(pdf)
#' @export
pdf_metadata <- function(path) {
  info <- pdftools::pdf_info(path)
  size <- tryCatch(pdftools::pdf_pagesize(path)[1, ], error = function(e) NULL)
  page_size <- if (is.null(size)) "" else {
    sprintf("%.0f x %.0f mm (first page)", size$width * 25.4 / 72, size$height * 25.4 / 72)
  }
  fmt_time <- function(x) if (is.null(x) || length(x) == 0 || is.na(x)) "" else format(x, "%Y-%m-%d %H:%M")
  fields <- c(
    Pages = as.character(info$pages),
    `PDF version` = as.character(info$version),
    `Page size` = page_size,
    Encrypted = if (isTRUE(info$encrypted)) "Yes" else "No",
    Created = fmt_time(info$created),
    Modified = fmt_time(info$modified),
    `File size` = format_bytes(file.size(path))
  )
  keys <- info$keys
  if (length(keys) > 0) {
    keys <- unlist(keys)
    keys <- keys[nzchar(keys) & !names(keys) %in% c("CreationDate", "ModDate")]
    fields <- c(fields, keys)
  }
  fields <- fields[nzchar(fields)]
  data.frame(field = names(fields), value = unname(fields), stringsAsFactors = FALSE)
}

# c(1, 2, 3, 5, 8, 9) -> "1-3, 5, 8-9"
describe_pages <- function(pages) {
  pages <- as.integer(pages)
  if (length(pages) == 0) return("")
  breaks <- c(0, which(diff(pages) != 1), length(pages))
  runs <- vapply(seq_len(length(breaks) - 1), function(i) {
    run <- pages[(breaks[i] + 1):breaks[i + 1]]
    if (length(run) == 1) as.character(run) else paste0(run[1], "-", run[length(run)])
  }, character(1))
  paste(runs, collapse = ", ")
}

format_bytes <- function(x) {
  if (is.na(x)) return("")
  units <- c("bytes", "KB", "MB", "GB")
  i <- max(1, min(length(units), floor(log(max(x, 1), 1024)) + 1))
  if (i == 1) paste(x, "bytes") else sprintf("%.1f %s", x / 1024^(i - 1), units[i])
}
