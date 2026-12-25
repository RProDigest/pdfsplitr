# pdfsplitr

[![check](https://github.com/RProDigest/pdfsplitr/actions/workflows/check.yaml/badge.svg)](https://github.com/RProDigest/pdfsplitr/actions/workflows/check.yaml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE.md)

pdfsplitr is an R package and Shiny app that splits a PDF into new files: by page ranges such
as `1-3, 5, 8-`, into chunks of a set number of pages, or into single pages. Pages are copied
with [qpdf](https://qpdf.sourceforge.io/), not re-rendered, so text, links and quality are kept.

**Try it in your browser, with no R needed:** [open the PDF splitter][try]. The in-browser
version runs entirely on your own machine (it uses webR), so your PDF is never uploaded to a
server. The first load downloads R for the browser, so it takes a little while.

![The PDF splitter after splitting pages 1-3 and 5 of a 12-page PDF into two files, with the document's details on the right](man/figures/app.png)

## What it does

- **Pages and ranges:** `1-3, 5, 8-` gives three files; `8-` means page 8 to the end and `-3`
  means pages 1 to 3. Tick "Put all the ranges in one PDF" to get one file instead.
- **Every N pages:** splits the document into files of N pages; the last file holds the rest.
- **One file per page.**
- Checks every range against the page count before splitting, with a clear message such as
  "'1-12' goes past the last page: the document has 10 pages."
- Shows real progress, file by file, and the document's details: page count, PDF version,
  page size, encryption, dates, title, author and producer.
- Downloads one PDF, or a ZIP when there are several files.

## Install the package

```r
# install.packages("remotes")
remotes::install_github("RProDigest/pdfsplitr")

library(pdfsplitr)
run_app()                       # the Shiny app (accepts PDFs up to 200 MB)

groups <- parse_page_ranges("1-3, 5, 8-", n_pages = qpdf::pdf_length("report.pdf"))
split_pdf("report.pdf", groups, outdir = "parts")
split_pdf("report.pdf", chunk_pages(qpdf::pdf_length("report.pdf"), 10), outdir = "chunks")
pdf_metadata("report.pdf")
```

## Run without installing

You need R 4.1 or later.

- **Windows:** double-click `Start.bat`.
- **RStudio:** open `pdfsplitr.Rproj` and run `source("run.R")`.
- **Any terminal:** from this folder, run `Rscript run.R`.

On first use `run.R` installs `shiny`, `bslib`, `qpdf`, `pdftools` and `zip` into your user
library if they are missing, which needs an internet connection once.

## Functions

| Function | What it does |
|---|---|
| `parse_page_ranges()` | Reads `"1-3, 5, 8-"` into page groups and checks them against the page count |
| `chunk_pages()` | Splits pages into equal chunks |
| `split_pdf()` | Writes one PDF per group, or all groups into one PDF |
| `pdf_metadata()` | Page count, version, page size, dates and document fields |
| `run_app()` | Starts the Shiny app |

## Development

```r
devtools::test()      # unit and server tests, using small PDFs made on the fly
devtools::check()     # R CMD check
```

`tools/build_app.R` bundles the package into one `app.R`; `tools/build_site.R` exports it with
shinylive, and `tools/shinylive_url.js` prints the shinylive.io link used above.

## Author

Mubanga Nsofu ([mubangansofu.com](https://mubangansofu.com)). Bug reports and ideas are
welcome in the [issues](https://github.com/RProDigest/pdfsplitr/issues).

## Licence

GPL (>= 3). See [LICENSE.md](LICENSE.md).

[try]: https://shinylive.io/r/app/#code=NobwRAdghgtgpmAXGKAHVA6ASmANGAYwHsIAXOMpMAGwEsAjAJykYE8AKAZwAtaJWAlAB0IdJiw71OY4aIbM27AI6oAJgDNZYhRzXrSRItU5b5E9gC9aqWUVSlaJTl178MMKAA8scJQFc4TlIAZVoLOAACAF4IgCYABniIgCoIgEZ42IAWAD1Y2RFGPwgAfTRUCIAeAFoI9WKCBxJ2D08Sv1RqIihVEph6aLjE3AiMMYEIkBEIiKNVKtq7JohnHj5Wdy8ff0CQsMiY1vbO7t7+lPTM3Pzp2YgMOE9aUnYlxxXX6lUBEZ75mIAKlgAKoAUVkMzW-EQiCKEAAgugXOsYVDWIjUOw9JxOs9GO1aOwfhFsbjSPjOHBGAA3KnEsYYWQAXxEIlJdHJBIWdQayyJk1uUjEMNQUAA5nASpxaKo4PQWOxbjMHKRqAcIkIwAAFAAiADEIjiOeRGJrcEqIgB3PiqIiWkoqtWDTW6g1G54ms0W9S0ajUKD0J0xPXwgAywVB5ogM2V3Dg8EGQoYMKkDrj8HYtMY0pIgwArCNUIxaB42M6wABieIAITzAGF4dWvdGY622+2OzN5ZSSuoSKRE9Jk4g+2QSsQ-XBGu9FWAAJJkKlmjVgTisILx6p+WjLzWcKAraqU4vqTUCH4W6Wy+WMQfCxBXuUKi0za2qUjcQYAZi-8Sj7bRGEfTVBdUD8F5NT0XcwDrbhDEpCIoAiV1lygAgCDgexBgIWcMCgvAV3KOgCCgZYAHp8PPf820A2EekcatwIMD4XxjTUYCIWVoIACTtCIDENMlm07Ag4NoDDOGw2ctXFQJEIgeZmAgCVOE1cslJU4TO20mZNVBLNWAiAA5ElZNUsBy1E4oAGtzOonTO01AB5CBImAyJUCpUyJTUmI9z4MU1TPeyaLgNVGjgf4Vw0wJNVYi8W1bWjiAU553igagZNc6hFUSttNT4MDSHcTiDhiAByGLOHKrSANcVgYXITxSFA8DZyq6CZM0gjqQygJyzSaovxGPNgtYyF6phONqFQAFHggsA9SIW9HlgTpIkG4aIgLCIAA5anYfaIngA9JNFCU9v4oh+LjCIKG+DAxrypLJsQUSp2s+giE8VqFuIfo+DgTrwMQv0bsiKqIj4O5IhQnq+vVENw3BeKQomlE3pIVQ0pIDKsrC3LHLAQrwJK2VogqqyIFsmq8HGw1XogPx4GLAhftnKnrM6sySS89zl166h+piDIRhgaGRZGDcKhFiE2wSuqMbQ5ZGNIZjZ3dUhoOCMlkP1ZcCH9ThJL8sB6FICBqiLEsJCexXoUQbcnPAorZ1tS1RFOAkzwtBWY1op2Xba9jAn3HywD9rsh3oGF-VYIhwPHIxmZY56IgnEo3w-E30-YAB2EbI5jJMY7elhVEJjsS5hEjGF6OMeipWc9V9OSBPdz2ejtjtaNIAM1Wd0hXc1RhAj8agtYjtH-dewOh+DsBR84cfSBKeN7FYH206LqP71riv6ersu65KBvZUYWd4S+kGP1oSS4Z3meMb7wM4EH4ewHgPvVFIqBu-thqjtaDvwXl-Hov814wA3lvdscsZhFyPvvSurZEHl1PnARuF9NS8UtFdCIfgELPH-k-B2fcxScAACRGGQTRV6ZDKF0FnLBeCkQkKugwBEOcpAzqyXTgnMg8l5iyj7r6SS5QMG3lzB+CGtAxTcGKsQl6z9xQMMJPTXS2pxLWQiHBXBAlNZQ1IIgCI9BDLnTkgeRSB4VIjD4AJdykkiDqGMt5QIIxlowzqK3Xmt5zGPTAPTR+6NSEqIoYw9RK4tRL0kjrDkes9QjGkdGDuXQejgwiEvFexiSCw31O428SEABac4tRWjjNGaRo9EJVMpFmDKXi1ScH8YE1GrFaKYkNlAY25YmqkGqDAcCkVjr0GqPEWqDlIk8xYJEYgqBaBDK6eDQy0yRjWg-AnAco9qijwUlSAKUtrq9JGHQamYiFIRH8BlZ4yyqnWUwgoumadtKagBLdcoGTiiOOjPHPwkiPZ8KgYMxg+SoYrBlJEH5t4mB2mPKC9Jlo5QRCzDmCA5pHkTLYqua6kL4lQ0khAIgA5KQCIEgeQyx4sz+Mfqgk+fZCVN1otxAEABZUMNDWyakYr6AcpiIjMr8PKZSSEjKcCcX4DhlQkLcFHuoKI5V5FD04IgMiZEBmCrFKdMVGB-rlX4iwCUpA5UlEDAeay5UAB8arrGavqNqogMBKhkSgOa8ZHKLIADJxaqFtKQAA3FUKVMq5UKtQEqlVYpnjcAFXamAZEsBRKIDqWRuwKIaE1owXVfdGAGqNSa6mFq6ylUESYvwYoMmYWWtwx1zrXWYoiJ6mUPr-UAHEtShiGnFbecCIhy2ZKyCA7I8RSipFmbk9QIDTmaCTUg7ig4zsNKHd4EwpgtktMtay2Nbw1H4uvdys5B3kmqDAiIm7tWj1InAdga7GAbtoIwOWlJjbvCoRAYIi6SCgl2RXcdk6ID8mKCc6yV712bpGKPAgvzpS0kGECME55+2Qj7uQbktFz3TlpAANQRs4BxgwjLAlDKGMWodeExHw4RkY1kbTlj4H2LetxbQEBQ69NDDhaTsBXUoh2o8lDsGnRQvQ3bRQfm5PxvQFCf592E9wC00Zt3klYHWUiollB6BFBoEoaplIfixKRbgxIqSMA8TEH9fI4ATCMvCEodi4ASnxN2sB3IFNKdICpvQfQ4Df1-rpj8BnGBGdvCZ3kM5zPGQI6GbtdAgg+c-DEaTIxoAJhiAYIwSqRytxKNJqUp017NT4wO8CAmNAUMS+ZhLgxUXHU80hQ41W5ZMgKC2WiRApAjrgPpCgLwxMaBGJx-2SG4AUNw9u8joYLTzG3YxokFpaDOL4006A7BVAlfPAKNOQQL0UPgMbXh26Xm8Eku5Ph495gEp5RDDB8xFlsP1Bwrhx0oCGXoJEH+HgJTzA8aKY2175hFnpRFVQzT1sDYoVR85e2wCWhYBAAKnbWxMjusYSIfWkog+22HSII3wsWhZC2BrCGGYYxaxS9rtIyD5aKhQzWvXLwg+G7UUbM25t3wwEzP0FPCuCeXW0tHJGLoQ+YUQBCN2DQ+mzA8nnm2wcTdqJqKHjAYfKTh22UepBfl-u7bj1sMuT1EBwt22bER5us6gEtlbExVfq+m3lTJE8nNsBcyplHMYxRGY6JJbdnA1kqf4xxWU08MWtkhnFlgPZzElCqhz0gFCqojGWxAIJgeZicxzpzTLZkzeVf45zRPSfpTKSDOnKN1N08qUzyMNI8G07-XoIDUTsoyDiQylHrbpURgj2sbFCO9b3V4tg6CFvNfAbdpmBszdY7W54T08Bm9oG6jLQ8C8YI64MAOAzMSTUABSbim-mWb6csEL8Z4R8khlbQTwKGoDqElKVzPsBzNtNems7gCbXehxaHz9UmpYkelh-DIW6of4a2nYmsmWGgZu8WEQruCcoas6pAc+RYcAPoF+cWZ+ngIwQ+rk2E9qterkAeDkf2b+3SQWE6fItAiShKGU3OTyGKtElIpAr+0SfGEQZEV0fc1Ace1WvogwOIxYZA6gs4R2m+H2ziwhy45BbBVBJ+Ey+Oacsh8OIwhmxmPIpBIWEwD+EATORufAcYxY3C7Atu86moShpoEc1BAEvOO2-OtQKU2MywzKn+BhY8E8J+G25AoO1GEO8uiuYoyuMwCOYUCEzuiGm29O5ay8E8ku7h6Ou2tQvBdiAhmoOoOSxiwhEQm+kk56qgGwy4EARmloThERpAueSeHYyknmvS7AeRdohRK8G+YA-MBEmoDix+URg20u3Ie4fg6EocfhEQWu-RjWo+c6W2n+zGGMOy58wIc4HGl4LGvgXAlhGO3atE2M1I7AnSxBpkG48Qs4GUVIA4+xjAfSy4bh7RNoxIZxoxVhGh-hQxswIxYCkmSEnu8xuyjAAI-cl6zuqGCxU2AgoxfcKxSGaW9BRk9+zg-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-g-KRgaN4f-678-JZei3xgUYMLQhKbHvQMwxxTJQ9TEGZOPm9RpbydkaGXXPn+nz4gsYcLNbdA1zNjpku8e9AANJNh5yzKLAXvWbRYCVq3IVoOwHd7HQ+A2PT9uwE7bcIkyXQZaNjyIBigWgXgPLgP0uDZBVsi-V-jMAHKOUJgwbVgZqBAFd4T+gkPgqQESJgB9OaQUQtiQvysEMg2QHIMwVqB18zekpOfgALRAYgsQaaMkPiG3BEhCwegjkBSDaz3oRAYAJkD1SAA
