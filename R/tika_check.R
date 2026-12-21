#' Check Tika against a checksum
#'
#' This is used by \code{install_tika()} internally, 
#' or can be called directly on a \code{jar} file.
#' The latest \code{jar} files and checksums are at https://tika.apache.org/download.html.
#'
#' Parsing does not repeat this check. For older or custom builds, supply
#' the expected checksum for that build. A different release normally
#' returns \code{FALSE} when compared with the default checksum.
#'
#' @param digest Target checksum. Defaults to Apache's SHA-512 for the
#'   supported Tika JAR.
#' @param jar Optional alternative path to a Tika \code{jar} file.
#' @param algo Optional algorithm used to create checksum. Defaults to SHA512. 
#' @return logical if the \code{jar} checksum matches \code{digest}.
#' @export
tika_check <- function(digest = .tika_sha512, jar = tika_jar(), algo = "sha512") {
  stopifnot(is.character(digest), length(digest) == 1L, !is.na(digest))
  if (is.na(jar) || !file.exists(jar)) return(FALSE)
  digest::digest(jar, file = TRUE, algo = algo) == tolower(digest)
}
