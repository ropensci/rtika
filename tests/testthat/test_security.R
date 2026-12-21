test_that("installation rejects unsafe sources and missing checksums", {
  expect_error(install_tika(digest = ""), "SHA-512")
  expect_error(install_tika(digest = NA_character_), "SHA-512")
  expect_error(install_tika(url = "http://example.invalid/app.jar"), "HTTPS")
  expect_error(install_tika(mirrors = "http://example.invalid/"), "HTTPS")
  expect_true(is.na(tika_fetch("file:///invalid")))
})

test_that("failed verification preserves the previous JAR and version", {
  cache <- tempfile()
  dir.create(cache)
  on.exit(unlink(cache, recursive = TRUE))
  marker <- file.path(cache, "tika-app-version.txt")
  writeLines("previous", file.path(cache, "tika-app.jar"))
  writeLines("3.2.3", marker)
  local_mocked_bindings(
    R_user_dir = function(...) cache,
    tika_fetch = function(urls, download_dir, retries) {
      path <- file.path(download_dir, "download.jar")
      writeLines("unverified", path)
      path
    },
    .package = "rtika"
  )
  expect_error(install_tika(), "SHA-512")
  expect_equal(readLines(tika_jar()), "previous")
  expect_equal(readLines(marker), "3.2.3")
  expect_equal(sort(list.files(cache)), sort(c("tika-app.jar", basename(marker))))

  # Metadata is advisory. Explicit verification always checks file contents.
  writeLines("3.4.0", marker)
  expect_false(tika_check())
})

test_that("size checks work before launching Java", {
  doc <- system.file("extdata", "jsonlite.pdf", package = "rtika")
  expect_identical(tika(doc, jar = "unused", max_file_size = 1), NA_character_)
  for (limit in list(-1, 1.1, Inf, NA_real_, c(1, 2))) {
    expect_error(tika(doc, jar = "unused", max_file_size = limit), "max_file_size")
  }
})

test_that("batch file names cannot introduce extra lines", {
  skip_on_os("windows")
  path <- tempfile("line\nbreak")
  on.exit(unlink(path))
  writeLines("one document", path)
  expect_error(tika(path, jar = "unused"), "line breaks")
})

test_that("the HTTPS archive fallback installs a verified download", {
  cache <- tempfile()
  dir.create(cache)
  on.exit(unlink(cache, recursive = TRUE))
  urls_seen <- character()
  sample_file <- system.file("extdata", "no-ocr.xml", package = "rtika")
  checksum <- digest::digest(file = sample_file, algo = "sha512")
  local_mocked_bindings(
    R_user_dir = function(...) cache,
    tika_fetch = function(urls, download_dir, retries) {
      urls_seen <<- c(urls_seen, urls)
      if (length(urls_seen) == 1L) return(NA_character_)
      path <- file.path(download_dir, "download.jar")
      file.copy(sample_file, path)
      path
    },
    .package = "rtika"
  )
  expect_true(install_tika(digest = checksum))
  expect_length(urls_seen, 2L)
  expect_match(urls_seen[1], "^https://downloads[.]apache[.]org/")
  expect_match(urls_seen[2], "^https://archive[.]apache[.]org/")
  expect_true(tika_check(checksum))
  expect_false(tika_check())
})

test_that("version notices are advisory and never hash the JAR", {
  cache <- tempfile()
  dir.create(cache)
  on.exit(unlink(cache, recursive = TRUE))
  jar <- file.path(cache, "tika-app.jar")
  marker <- file.path(cache, "tika-app-version.txt")
  writeLines("custom", jar)
  local_mocked_bindings(
    R_user_dir = function(...) cache,
    tika_check = function(...) stop("unexpected checksum check"),
    .package = "rtika"
  )

  expect_message(check_tika_version(), "Could not determine")
  writeLines("3.2.3", marker)
  expect_warning(check_tika_version(), "3.2.3.*3.4.0")
  expect_warning(tika_text("absent-document"), "No files")
  writeLines("4.0.0", marker)
  expect_warning(check_tika_version(), "4.0.0.*3.4.0")
  writeLines("3.4.0", marker)
  expect_silent(check_tika_version())
  unlink(jar)
  expect_error(tika_text("absent-document"), "install_tika")
})
