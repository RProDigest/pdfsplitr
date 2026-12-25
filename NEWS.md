# pdfsplitr 2.0.1

- Fixed the web version saving "download.xml" instead of the split PDF or ZIP. Some
  browsers sent the download link to the web server instead of the app running in the page;
  downloads are now fetched inside the page and saved under the right name and type.

# pdfsplitr 2.0.0

- Rewritten as an R package with tests, a modern bslib interface, and an in-browser
  (shinylive) version.
- Split by several ranges, by chunks of N pages or into single pages, with ranges checked
  against the page count.
- Real progress, file by file (the first version paused one second per page instead).
- Document details shown as a table; several files download as one ZIP.
