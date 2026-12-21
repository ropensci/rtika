context("Connecting to Tika")

# we are not allowed to install the Tika jar automatically on CRAN

# the plan is to use skip_on_cran()

# so tests run on travis but are skipped on CRAN.

# install the jar after the skip_on_cran(), s
install_if_needed <- function(){
  if(is.na(rtika::tika_jar())){
      rtika::install_tika()
  }
}


input <- c(
  system.file("extdata", "jsonlite.pdf", package = "rtika"),
  system.file("extdata", "curl.pdf", package = "rtika"),
  system.file("extdata", "table.docx", package = "rtika"),
  system.file("extdata", "xml2.pdf", package = "rtika"),
  system.file("extdata", "R-FAQ.html", package = "rtika"),
  system.file("extdata", "calculator.jpg", package = "rtika"),
  system.file("extdata", "tika.apache.org.zip", package = "rtika")
)

test_that("gets valid path", {
  skip_on_cran()
  install_if_needed()
  
  path <- tika_jar()
  expect_true(length(path) == 1)
  expect_true(class(path) == "character")
  expect_true(file.exists(path))
})

test_that("explicit checks accept the checksum of the selected JAR", {
  skip_on_cran()
  install_if_needed()
  digest <- digest::digest(file = tika_jar(), algo = "sha512")
  expect_true(tika_check(toupper(digest)))
  expect_identical(tika_check(), digest == .tika_sha512)
  expect_error(tika_check(777))
  expect_false(tika_check("not a checksum"))
})

test_that("a mixed batch respects the file size limit and keeps input order", {
  skip_on_cran()
  install_if_needed()
  limit <- file.size(input[1])
  expect_gt(file.size(input[2]), limit)
  text <- tika(input[c(2, 1)], max_file_size = limit)
  expect_true(is.na(text[1]))
  expect_gt(nchar(text[2]), 0)
})

# causes problem with travis, but not locally. May need to skip
test_that("tika warns with url to nowhere without curl package", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- "https://rtika.invalid/missing.txt"
  expect_warning(tika(nowhere, lib.loc = ""))
})
# causes problem with travis, but not locally. May need to skip
test_that("tika stops when output_dir is root", {
  skip_on_cran()
  install_if_needed()
  
  expect_error(tika(input[1], output_dir = file.path("/")))
})

test_that("tika parses a local pdf without curl packages", {
  skip_on_cran()
  install_if_needed()
  
  text <- tika(input[1], lib.loc = "")
  expect_equal(length(text), 1)
  expect_true(!is.na(text[1]))
  expect_true(nchar(text[1]) > 0)
})

test_that("tika handles fake file without curl packages", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- file.path("/rtika_fake_file_not_here.txt")
  expect_warning(text <- tika(nowhere, lib.loc = ""))
  expect_equal(length(text), 1)
  expect_equal(text[1], as.character(NA))
})

test_that("tika parses a single remote pdf without curl package", {
  skip_on_cran()
  install_if_needed()
  
  urls <- c(
    "https://cran.r-project.org/doc/manuals/r-release/R-data.pdf"
    , "https://cran.r-project.org/doc/manuals/r-release/R-exts.epub"
    , "https://cran.r-project.org/doc/manuals/r-release/R-FAQ.html"
  )
  text <- tika(urls[1], lib.loc = "")
  expect_equal(length(text), 1)
  expect_true(!is.na(text[1]))
  expect_true(nchar(text[1]) > 0)
})


# causes problem with travis, but not locally. Skipping on github for now.
test_that("tika warns with url to nowhere with curl package", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- "https://rtika.invalid/missing.txt"
  expect_warning(tika(nowhere))
})

test_that("tika parses single local pdf", {
  skip_on_cran()
  install_if_needed()
  
  text <- tika(input[1])
  expect_equal(length(text), 1)
  expect_true(!is.na(text[1]))
  expect_true(nchar(text[1]) > 0)
})

# Line wrapping and spacing vary with Tika's parsers.
squish_text <- function(x) trimws(gsub("[[:space:]\u00a0]+", " ", x))

test_that("local text preserves each PDF's title or description and body", {
  skip_on_cran()
  install_if_needed()

  text <- tika(input)
  expect_length(text, length(input))
  expect_false(anyNA(text))
  names(text) <- basename(input)
  text <- squish_text(text)
  # A JPEG has no required plain text when OCR is unavailable.
  expect_true(all(nzchar(text[names(text) != "calculator.jpg"])))

  expect_match(text[["jsonlite.pdf"]], "JSON Parser and Generator")
  expect_match(text[["jsonlite.pdf"]], "a string contains valid JSON")
  expect_match(text[["curl.pdf"]], "Web Client for R")
  expect_match(text[["curl.pdf"]], "Parse response header data")
  expect_match(text[["xml2.pdf"]], "simple, consistent interface")
  expect_match(text[["xml2.pdf"]], "Extract or modify the text")
})

test_that("tika parses a single remote pdf", {
  skip_on_cran()
  install_if_needed()
  
  urls <- c(
    "https://cran.r-project.org/doc/manuals/r-release/R-data.pdf"
    , "https://cran.r-project.org/doc/manuals/r-release/R-exts.epub"
    , "https://cran.r-project.org/doc/manuals/r-release/R-FAQ.html"
  )
  text <- tika(urls[1])
  expect_equal(length(text), 1)
  expect_true(!is.na(text[1]))
  expect_true(nchar(text[1]) > 0)
})


test_that("tika warns with path to nowhere", {
  skip_on_cran()
  install_if_needed()
  
  expect_warning(tika(file.path("/rtika_fake_file_not_here.txt")))
})

test_that("tika outputs NA with a path to nowhere", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- file.path("/rtika_fake_file_not_here.txt")
  text <- ""
  text <- expect_warning(tika(nowhere))
  expect_equal(length(text), 1)
  expect_equal(text[1], as.character(NA))
})

test_that("tika outputs NA with a path to nowhere in right order", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- file.path("/rtika_fake_file_not_here.txt")
  text <- tika(c(input[1], nowhere, input[2]))
  expect_equal(text[2], as.character(NA))
  expect_equal(length(text), 3)
  expect_true(all(nchar(text[c(1, 3)]) > 0))
})

test_that("tika warns with NA input", {
  skip_on_cran()
  install_if_needed()
  
  nowhere <- as.character(NA)
  expect_warning(text <- tika(nowhere))
  expect_equal(length(text), 1)
  expect_equal(text[1], as.character(NA))
})

test_that("XML parses and preserves the Word table's rows and cells", {
  skip_on_cran()
  install_if_needed()

  text <- tika_xml(input)
  names(text) <- basename(input)
  docs <- lapply(text[c("jsonlite.pdf", "curl.pdf", "table.docx")], xml2::read_xml)
  for (doc in docs) expect_s3_class(doc, "xml_document")

  # Tika versions differ in namespace, tbody and paragraph wrappers.
  word <- docs[["table.docx"]]
  xml2::xml_ns_strip(word)
  rows <- xml2::xml_find_all(word, "//table//tr")
  cells <- lapply(rows, function(row) {
    squish_text(xml2::xml_text(xml2::xml_find_all(row, "./th | ./td")))
  })
  expect_equal(cells, list(
    c("Col_1", "Col_2", "Col_3"),
    c("a", "1", "z"),
    c("b", "2", "y")
  ))
})

test_that("HTML parses and preserves FAQ headings", {
  skip_on_cran()
  install_if_needed()

  text <- tika_html(input)
  names(text) <- basename(input)
  files <- c("jsonlite.pdf", "curl.pdf", "table.docx", "R-FAQ.html")
  docs <- lapply(text[files], xml2::read_html)
  for (doc in docs) expect_s3_class(doc, "xml_document")

  # Match headings rather than repeated text in the table of contents.
  nodes <- xml2::xml_find_all(docs[["R-FAQ.html"]],
                              "//h1 | //h2 | //h3 | //h4 | //h5 | //h6")
  headings <- squish_text(xml2::xml_text(nodes))
  expect_true("Frequently Asked Questions on R" %in% headings)
  expect_true(any(grepl("How to report a bug", headings, fixed = TRUE)))
})

test_that("recursive JSON preserves JPEG metadata and ZIP members", {
  skip_on_cran()
  install_if_needed()

  records <- lapply(tika_json(input), jsonlite::fromJSON)
  names(records) <- basename(input)
  for (doc in records) expect_gte(nrow(doc), 1L)

  # Accept equivalent metadata keys and dimensions with or without units.
  photo <- records[["calculator.jpg"]]
  photo_values <- function(keys) {
    unlist(photo[intersect(keys, names(photo))], use.names = FALSE)
  }
  expect_match(photo[["Content-Type"]][1], "^image/jpeg")
  width <- photo_values(c("tiff:ImageWidth", "Image Width"))
  height <- photo_values(c("tiff:ImageLength", "Image Height"))
  model <- photo_values(c("tiff:Model", "Exif IFD0:Model"))
  expect_true(any(grepl("^600([^0-9]|$)", width)))
  expect_true(any(grepl("^800([^0-9]|$)", height)))
  expect_true("iPhone 5s" %in% model)

  # Check all files in the archive, allowing extra metadata records and
  # different path prefixes, directory entries and record order.
  zip <- records[["tika.apache.org.zip"]]
  entries <- utils::unzip(input[basename(input) == "tika.apache.org.zip"],
                          list = TRUE)$Name
  expected <- basename(entries[!endsWith(entries, "/")])
  paths <- zip[["resourceName"]]
  if (is.null(paths)) paths <- zip[["X-TIKA:embedded_resource_path"]]
  members <- basename(chartr("\\", "/", paths))
  expect_gte(nrow(zip), length(expected) + 1L)
  expect_equal(setdiff(expected, members), character())
  index <- match("index.html", members)
  expect_match(squish_text(zip[["X-TIKA:content"]][index]),
               "detects and extracts metadata and text")
})

test_that("tika_text works", {
  skip_on_cran()
  install_if_needed()
  
  text <- tika_text(input[1])
  expect_equal(length(text), 1)
  expect_true(!is.na(text[1]))
  expect_true(nchar(text[1]) > 0)
})

test_that("tika puts files into the specified output_dir", {
  skip_on_cran()
  install_if_needed()
  
  test_dir <- tempfile("testthat_rtika_test")
  dir.create(test_dir)
  test_dir <- normalizePath(test_dir, winslash = "/")
  text <- tika(input[1], output_dir = test_dir, cleanup = TRUE)
  files <- list.files(
    test_dir
    , include.dirs = FALSE
    , recursive = TRUE
  )
  expect_true(length(files) > 0)
  full_path <- file.path(test_dir, files)

  expect_true(all(file.exists(full_path)))
  file_info <- file.info(full_path)
  expect_true(!all(file_info$isdir))
})


test_that("cleanup only removes temporary files from the current call", {
  skip_on_cran()
  install_if_needed()
  previous <- tempfile("rtika_file")
  previous_dir <- tempfile("rtika_dir")
  writeLines("keep", previous)
  dir.create(previous_dir)
  on.exit(unlink(c(previous, previous_dir), recursive = TRUE))
  artifacts <- function() list.files(tempdir(), pattern = "^rtika_(file|dir)")
  before <- artifacts()
  tika(input[1], cleanup = TRUE)
  expect_equal(artifacts(), before)
  tika(input[1], output_dir = previous_dir, return = FALSE)
  expect_equal(artifacts(), before)
  expect_gt(length(list.files(previous_dir, recursive = TRUE)), 0)
})

test_that("reusing output_dir never returns an earlier revision", {
  skip_on_cran()
  install_if_needed()
  folder <- tempfile("rtika-revisions")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE))
  doc <- file.path(folder, "revision.txt")
  dest <- file.path(folder, "outputs")
  dir.create(dest)
  writeLines("first draft", doc)
  expect_equal(trimws(tika_text(doc, output_dir = dest)), "first draft")
  writeLines("revised draft", doc)
  text <- tika_text(doc, output_dir = dest, jar = tika_jar())
  expect_equal(trimws(text), "revised draft")
  writeLines("final draft", doc)
  expect_null(tika_text(doc, output_dir = dest, return = FALSE))

  paths <- list.files(dest, full.names = TRUE, recursive = TRUE)
  expect_setequal(basename(paths), c("revision.txt.txt", "revision.txt.1.txt",
                                     "revision.txt.2.txt"))
  read_output <- function(name) {
    trimws(paste(readLines(paths[basename(paths) == name], warn = FALSE),
                 collapse = " "))
  }
  expect_equal(read_output("revision.txt.txt"), "first draft")
  expect_equal(read_output("revision.txt.1.txt"), "revised draft")
  expect_equal(read_output("revision.txt.2.txt"), "final draft")

  expect_error(tika_text(doc, output_dir = dest, jar = file.path(folder, "absent.jar")),
               "Tika exited")
  expect_equal(list.files(dest, full.names = TRUE, recursive = TRUE), paths)
})
