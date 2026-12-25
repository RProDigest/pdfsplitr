#' Run the PDF splitter app
#'
#' The app runs on your own computer: the PDF you choose is read and split
#' locally and is not sent anywhere.
#'
#' @param max_upload_mb Largest PDF the app accepts, in MB.
#' @param ... Passed to [shiny::runApp()], for example `launch.browser = TRUE`.
#' @return Runs the app; returns nothing useful.
#' @examples
#' if (interactive()) run_app()
#' @export
run_app <- function(max_upload_mb = 200, ...) {
  old <- options(shiny.maxRequestSize = max_upload_mb * 1024^2)
  on.exit(options(old), add = TRUE)
  shiny::runApp(shiny::shinyApp(pdfsplitr_ui(), pdfsplitr_server), ...)
}

#' @rdname run_app
#' @export
pdfsplitr_ui <- function() {
  bslib::page_sidebar(
    title = "PDF splitter",
    window_title = "PDF splitter",
    fillable = FALSE,
    theme = bslib::bs_theme(version = 5, primary = "#0B5CAB",
                            base_font = bslib::font_collection("Inter", "system-ui", "sans-serif")),
    sidebar = bslib::sidebar(
      width = 330,
      shiny::fileInput("pdf", "Choose a PDF", accept = c(".pdf", "application/pdf")),
      shiny::radioButtons(
        "mode", "How to split",
        choices = c("Pages and ranges" = "ranges",
                    "Every N pages" = "chunks",
                    "One file per page" = "single"),
        selected = "ranges"
      ),
      shiny::conditionalPanel(
        "input.mode == 'ranges'",
        shiny::textInput("ranges", "Pages", value = "1-3, 5"),
        shiny::helpText("For example 1-3, 5, 8- (8- means page 8 to the end)."),
        shiny::checkboxInput("combine", "Put all the ranges in one PDF", value = FALSE)
      ),
      shiny::conditionalPanel(
        "input.mode == 'chunks'",
        shiny::numericInput("chunk", "Pages per file", value = 10, min = 1, step = 1)
      ),
      shiny::actionButton("split", "Split PDF", class = "btn-primary"),
      shiny::uiOutput("download_ui")
    ),
    browser_download_fix(),
    shiny::uiOutput("message"),
    bslib::layout_columns(
      col_widths = c(7, 5),
      bslib::card(
        bslib::card_header("Files to download"),
        shiny::tableOutput("result"),
        shiny::uiOutput("result_empty")
      ),
      bslib::card(
        bslib::card_header("About this PDF"),
        shiny::tableOutput("metadata"),
        shiny::uiOutput("metadata_empty")
      )
    ),
    bslib::card(
      bslib::card_header("How to use it"),
      shiny::tags$ol(
        shiny::tags$li("Choose a PDF. Its page count and details appear on the right."),
        shiny::tags$li(
          "Pick how to split it: by pages and ranges, into files of N pages, or one file per page."
        ),
        shiny::tags$li(
          "Press Split PDF, then download the result: one PDF, or a ZIP when there are several files."
        )
      ),
      shiny::p(class = "text-muted mb-0",
               "Pages are copied as they are, without re-rendering, so text, links and quality are kept.",
               "The app runs on your own computer, or inside your browser in the web version,",
               "so your PDF is not sent to any server."),
      bslib::card_footer(shiny::HTML(
        "Built by Mubanga Nsofu. <a href='https://mubangansofu.com' target='_blank'>mubangansofu.com</a>",
        " &middot; <a href='https://github.com/RProDigest/pdfsplitr' target='_blank'>Code and bug reports</a>",
        " &middot; GPL-3"
      ))
    )
  )
}

#' @rdname run_app
#' @param input,output,session Shiny server arguments.
#' @export
pdfsplitr_server <- function(input, output, session) {
  workdir <- tempfile("pdfsplitr-")
  dir.create(workdir)
  session$onSessionEnded(function() unlink(workdir, recursive = TRUE))

  state <- shiny::reactiveValues(files = NULL, message = NULL, kind = "info")

  doc <- shiny::reactive({
    shiny::req(input$pdf)
    path <- input$pdf$datapath
    n <- tryCatch(qpdf::pdf_length(path), error = function(e) NA_integer_)
    meta <- tryCatch(pdf_metadata(path), error = function(e) NULL)
    list(path = path, name = tools::file_path_sans_ext(input$pdf$name), n = n, meta = meta)
  })

  shiny::observeEvent(input$pdf, {
    state$files <- NULL
    d <- doc()
    if (is.na(d$n)) {
      state$message <- "This file could not be read as a PDF. It may be damaged or password protected."
      state$kind <- "warning"
    } else {
      state$message <- NULL
    }
  })

  shiny::observeEvent(input$split, {
    state$files <- NULL
    if (is.null(input$pdf)) {
      state$message <- "Choose a PDF first."
      state$kind <- "warning"
      return()
    }
    d <- doc()
    if (is.na(d$n)) return()
    result <- tryCatch({
      groups <- switch(input$mode,
                       ranges = parse_page_ranges(input$ranges, d$n),
                       chunks = chunk_pages(d$n, input$chunk),
                       single = chunk_pages(d$n, 1))
      combine <- identical(input$mode, "ranges") && isTRUE(input$combine)
      outdir <- file.path(workdir, format(Sys.time(), "%H%M%OS3"))
      prefix <- safe_name(d$name)
      shiny::withProgress(message = "Splitting", value = 0, {
        split_pdf(d$path, groups, outdir, prefix = prefix, combine = combine,
                  progress = function(i, total) {
                    shiny::setProgress(i / total, detail = sprintf("file %d of %d", i, total))
                  })
      })
    }, error = function(e) e)

    if (inherits(result, "error")) {
      state$message <- conditionMessage(result)
      state$kind <- "warning"
    } else {
      state$files <- result
      state$message <- sprintf("Done: %d %s ready.", nrow(result),
                               ngettext(nrow(result), "file", "files"))
      state$kind <- "success"
    }
  })

  output$message <- shiny::renderUI({
    shiny::req(state$message)
    shiny::div(class = paste0("alert alert-", state$kind), state$message)
  })

  output$metadata <- shiny::renderTable({
    shiny::req(doc()$meta)
    stats::setNames(doc()$meta, c("Field", "Value"))
  }, spacing = "s", width = "100%")
  output$metadata_empty <- shiny::renderUI({
    if (is.null(input$pdf)) shiny::p(class = "text-muted", "Choose a PDF to see its details.")
  })

  output$result <- shiny::renderTable({
    f <- state$files
    shiny::req(f)
    data.frame(File = f$name, Pages = f$pages, `Page count` = f$n_pages,
               Size = vapply(file.size(f$file), format_bytes, character(1)),
               check.names = FALSE)
  }, spacing = "s", width = "100%")
  output$result_empty <- shiny::renderUI({
    if (is.null(state$files)) shiny::p(class = "text-muted", "Nothing split yet.")
  })

  output$download_ui <- shiny::renderUI({
    f <- state$files
    shiny::req(f)
    label <- if (nrow(f) == 1) "Download PDF" else sprintf("Download ZIP (%d files)", nrow(f))
    shiny::downloadButton("get_files", label, class = "btn-success w-100 mt-2")
  })

  output$get_files <- shiny::downloadHandler(
    filename = function() {
      f <- state$files
      if (nrow(f) == 1) f$name else paste0(safe_name(doc()$name), "_split.zip")
    },
    content = function(file) {
      f <- state$files
      if (nrow(f) == 1) {
        file.copy(f$file, file, overwrite = TRUE)
      } else {
        zip::zip(file, files = f$file, mode = "cherry-pick")
      }
    }
  )
}

safe_name <- function(x) {
  x <- gsub("[^A-Za-z0-9._-]+", "_", x)
  x <- gsub("^_+|_+$", "", x)
  if (!nzchar(x)) "document" else substr(x, 1, 60)
}
