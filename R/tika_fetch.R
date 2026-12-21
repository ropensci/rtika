
#' Fetch Files with the Content-Type Preserved in the File Extension
#'
#' On the Internet, Content-Type information is mainly communicated via the server's headers.
#' This is an issue if a file is saved to disk without examining the headers.
#' The file can have a missing or incorrect file extension.
#' For example, a URL ending in a slash (\code{/}) can produce file with the Content-Type of  \code{text/html}.
#' The same URL might also produce a \code{image/jpeg} or \code{application/pdf} file.
#' URLs ending in \code{.php}, \code{.cfm} can produce any Content-Type.
#' The downloaded file will lose the server's declared Content-Type unless its appended as a file extension.
#' \code{tika_fetch()} gets a file from the URL, examines the server headers,
#' and appends the matching file extension
#' from Tika's database.
#'
#' @param urls Character vector of HTTP, HTTPS or FTP URLs. HTTPS downloads
#'   follow only HTTPS redirects.
#' @param download_dir Character vector of length one describing the path to the directory to save the results.
#' @param ssl_verifypeer Verify the server's TLS certificate. Leave this
#'   enabled to protect downloads against interception.
#' @param retries Maximum number of attempts per URL.
#' @param quiet Suppress download warnings. Defaults to TRUE.
#' @param max_file_size Optional maximum file size in bytes. Oversized files
#'   are discarded. Some versions of libcurl may finish the transfer first.
#' @return Character vector of the same length and order as input with the paths describing the locations of the downloaded files. Errors are returned as NA.
#' @examples
#' \donttest{
#' tika_fetch('https://tika.apache.org/')
#' # a unique file name with .html appended to it
#' }
#' @export
tika_fetch <- function(urls,
                       download_dir = tempdir(),
                       ssl_verifypeer = TRUE,
                       retries = 1,
                       quiet = TRUE,
                       max_file_size = integer()) {
  check_file_limit(max_file_size)
  stopifnot(is.numeric(retries), length(retries) == 1L, is.finite(retries),
            retries >= 1, retries == floor(retries))
  download_dir <- normalizePath(download_dir, winslash = "/", mustWork = TRUE)
  out <- rep(NA_character_, length(urls))
  for (i in seq_along(urls)) {
    if (!grepl("^(https?|ftp)://", urls[i], ignore.case = TRUE)) next

    # libcurl protocol masks: HTTP = 1, HTTPS = 2, FTP = 4.
    protocols <- if (grepl("^https://", urls[i], ignore.case = TRUE)) 2L else 7L
    handle <- curl::new_handle(
      ssl_verifypeer = ssl_verifypeer,
      protocols = protocols, redir_protocols = protocols
    )
    if (length(max_file_size)) {
      curl::handle_setopt(handle, maxfilesize_large = max_file_size)
    }

    file_name <- tempfile("rtika_file", tmpdir = download_dir)
    for (attempt in seq_len(retries)) {
      req <- tryCatch(
        curl::curl_fetch_disk(urls[i], file_name, handle = handle),
        error = function(e) NULL
      )
      if (is.null(req) || !req$status_code %in% c(200, 203, 206, 207, 226)) {
        unlink(file_name, expand = FALSE)
        next
      }
      if (length(max_file_size) && file.size(file_name) > max_file_size) {
        unlink(file_name, expand = FALSE)
        break
      }

      # Use the final response type and only extensions from the package.
      if (length(req$type)) {
        type <- tolower(trimws(sub(";.*", "", req$type)))
        index <- match(type, tika_mimetype$type)
        if (!is.na(index)) {
          dest <- paste0(file_name, tika_mimetype$file_extension[index])
          if (file.rename(file_name, dest)) file_name <- dest
        }
      }
      out[i] <- file_name
      break
    }
    if (!quiet && is.na(out[i])) warning("Could not download URL ", i, ".")
  }
  out
}

check_file_limit <- function(limit) {
  if (!is.numeric(limit) || length(limit) > 1L ||
      (length(limit) && (!is.finite(limit) || limit < 0 ||
                         limit != floor(limit) || limit > 2^53 - 1))) {
    stop("max_file_size must be a non-negative whole number of bytes.")
  }
}
