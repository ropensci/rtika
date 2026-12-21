# https://downloads.apache.org/tika/3.4.0/tika-app-3.4.0.jar.sha512
.tika_version <- "3.4.0"
.tika_sha512 <- paste0(
  "023e7cd72f8e07a44e8dd49a168b5ae44ad9eaf1d4178319803c35057becad7b",
  "21f3cbcb35df5f7f5df1e111322c7a3bab077d122e5790d0c4ff7d6a30857e81"
)

#' Install or Update the Apache Tika \code{jar}
#'
#' This downloads and installs the Tika App \code{jar} (~65 MB) into a user directory,
#' and verifies the integrity of the file using a checksum.
#' The default settings should work fine.
#'
#' @param version The declared Tika version
#' @param digest Required SHA-512 checksum from a trusted source. Defaults to the
#'   checksum published by Apache for the supported version.
#' @param mirrors A vector of HTTPS mirror sites. One is picked randomly.
#' @param retries The number of times to try the download.
#' @param url Optional HTTPS URL for the JAR. Overrides mirrors and archive fallback.
#'
#' @return Logical if the installation was successful.
#' @examples
#' \donttest{
#' if (interactive()) {
#'   install_tika()
#' }
#' }
#' @section Details:
#' The default settings of \code{install_tika()} should typically be left as they are.
#'
#' This function will download the version of the Tika \code{jar} tested to work
#' with this package, and verify the download before replacing the installed JAR.
#' To install another release, supply its version and trusted SHA-512.
#' For a custom build, also provide its HTTPS URL. To use an existing
#' local JAR without changing the installation, pass its path as
#' \code{jar} to \code{tika()}.
#'
#' It will normally download from a random Apache mirror.
#' If the mirror fails,
#' it tries the archive at \code{https://archive.apache.org/dist/tika/}.
#' You can also enter a value for \code{url} directly to override this.
#'
#' It will download into a directory determined
#' by \code{tools::R_user_dir("rtika", which = "data")},
#' specific to the operating system.
#'
#' If \code{tika()} is stopping with an error complaining about the \code{jar},
#' try running \code{install_tika()} again.
#'
#' @section Uninstalling:
#' If you are uninstalling the entire \code{rtika} package
#' and want to remove the Tika App \code{jar} also,
#' run:
#'
#'  \code{unlink(tools::R_user_dir("rtika", which = "data"), recursive = TRUE)}
#'
#' Alternately, navigate to the install folder and delete it manually.
#' It is the file path returned by 
#' \code{tools::R_user_dir("rtika", which = "data")}.
#' The path is OS specific.
#' 
#' @section Distribution:
#' Tika is distributed under the Apache License Version 2.0,
#' which generally permits distribution of the code "Object" without the "Source".
#' The master copy of the Apache Tika source code is held in GIT. 
#' You can fetch (clone) the large source from GitHub ( https://github.com/apache/tika ).
#'
#' @export

install_tika <- function(version = .tika_version,
                         digest = .tika_sha512,
                         mirrors = "https://downloads.apache.org/tika/",
                         retries = 2,
                         url = character()) {
  if (!is.character(digest) || length(digest) != 1L ||
      !grepl("^[0-9a-fA-F]{128}$", digest)) {
    stop("Provide a trusted SHA-512 checksum (128 hexadecimal characters).")
  }
  stopifnot(is.character(version), length(version) == 1L,
            grepl("^[0-9][0-9A-Za-z.-]*$", version),
            is.character(url), length(url) <= 1L, !anyNA(url))

  if (!length(url) || !nzchar(url)) {
    suffix <- paste0(version, "/tika-app-", version, ".jar")
    url <- paste0(c(sample(mirrors, 1), "https://archive.apache.org/dist/tika/"),
                  suffix)
  }
  if (!all(grepl("^https://", url, ignore.case = TRUE))) {
    stop("Tika JAR downloads require HTTPS.")
  }

  user_data_dir <- R_user_dir("rtika", which = "data")
  if (!dir.exists(user_data_dir)) {
    dir.create(user_data_dir, recursive = TRUE, mode = "0700", showWarnings = FALSE)
    if (!dir.exists(user_data_dir)) {
      stop("Could not create the rtika data directory.")
    }
  }

  # Stage on the same filesystem so a failed verification leaves the
  # installed JAR and version untouched.
  stage <- tempfile("install-", tmpdir = user_data_dir)
  if (!dir.create(stage, mode = "0700")) {
    stop("Could not create a temporary installation directory.")
  }
  on.exit(unlink(stage, recursive = TRUE, expand = FALSE))

  message("Downloading Apache Tika ", version, " (~65 MB).")
  for (source in url) {
    download <- tika_fetch(source, download_dir = stage, retries = retries)
    if (!is.na(download)) break
  }
  if (is.na(download)) {
    stop("Could not download the Tika JAR. Try install_tika() again.")
  }
  if (!tika_check(tolower(digest), jar = download)) {
    stop("Tika JAR failed SHA-512 verification. Installation cancelled.")
  }

  marker <- "tika-app-version.txt"
  writeLines(version, file.path(stage, marker))
  if (!file.rename(download, file.path(user_data_dir, "tika-app.jar"))) {
    stop("Could not install the verified Tika JAR.")
  }
  if (!file.rename(file.path(stage, marker), file.path(user_data_dir, marker))) {
    warning("Installed the verified JAR but could not update its version file.")
  }
  message("Verified and installed Apache Tika ", version, ".")
  invisible(TRUE)
}
