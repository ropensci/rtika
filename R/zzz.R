.onAttach <- function(libname, pkgname) {
  # Check if Java is there -------------------
  
  if (.Platform$OS.type == "windows") {
      response <- tryCatch(
          rawToChar(
              sys::exec_internal(
                  shQuote(rtika::java()),
                  "-version"
              )$stderr
          ),
          error = function(e) {
              return(as.character(NA))
          }
      )[1]
  } else {
      response <- tryCatch(
          rawToChar(
              sys::exec_internal(
                  rtika::java(),
                  "-version"
              )$stderr
          ),
          error = function(e) {
              return(as.character(NA))
          }
      )[1]
  }
 
  if(is.na(response)) {
      packageStartupMessage("Could not find Java.
Type ?tika for Java installation tips.")
  } else {
    # Check the Java version  -------------------
    # Open-JDK dropped the initial 1 since version 9
    # See http://openjdk.java.net/projects/jdk9/
    # See http://openjdk.java.net/jeps/223
     # now at https://openjdk.org/
   
      
    extract_major <- function(x) {
      match <- regmatches(x, regexpr('version "[0-9]+(\\.[0-9]+)?', x))
      if (!length(match)) {
        return(NA_integer_)
      }
      ver <- sub('version "', '', match)
      ver <- sub('"$', '', ver)
      parts <- strsplit(ver, '\\.')[[1]]
      major <- suppressWarnings(as.integer(parts[1]))
      if (!length(parts)) {
        return(NA_integer_)
      }
      if (!is.na(major) && major == 1 && length(parts) > 1) {
        major <- suppressWarnings(as.integer(parts[2]))
      }
      major
    }

    java_major <- extract_major(response)
    java_version_ok <- (!is.na(java_major) && java_major >= 11)

    if (!java_version_ok) {
        packageStartupMessage("Found Java, but not the correct version.
Type ?tika for Java installation tips (Java 11 or later is required).")
    }
  }

  check_tika_version()
}

# Inspect metadata without launching Java or hashing the full JAR. Older
# distributions may only have the version recorded by install_tika().
tika_jar_version <- function(jar) {
  con <- unz(jar, "META-INF/MANIFEST.MF", open = "r")
  on.exit(close(con))
  lines <- readLines(con, n = 100L, warn = FALSE)
  version <- grep("^Implementation-Version:", lines, value = TRUE)[1L]
  trimws(sub("^Implementation-Version:", "", version))
}

check_tika_version <- function() {
  jar <- tika_jar()
  if (is.na(jar)) {
    packageStartupMessage("To finish installing rtika, run rtika::install_tika().")
    return(invisible(NULL))
  }

  version <- tryCatch(suppressWarnings(tika_jar_version(jar)),
                      error = function(e) NA_character_)
  if (is.na(version) || !nzchar(version)) {
    marker <- file.path(dirname(jar), "tika-app-version.txt")
    version <- tryCatch(suppressWarnings(readLines(marker, n = 1L, warn = FALSE))[1L],
                        error = function(e) NA_character_)
  }
  if (is.na(version) || !nzchar(version)) {
    packageStartupMessage("Could not determine the installed Apache Tika version.")
  } else if (version != .tika_version) {
    warning("Installed Apache Tika ", version, " differs from the version ",
            "tested with rtika (", .tika_version, "). You can keep using it ",
            "or run rtika::install_tika() to switch.", call. = FALSE)
  }
}

.onLoad <- function(libname, pkgname) {
    backports::import(pkgname, c("R_user_dir"), force = TRUE)
}
