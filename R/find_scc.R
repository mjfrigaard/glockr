#' Find the scc binary
#'
#' Locates the `scc` executable and stops with an informative error if it
#' cannot be found. Checked in order:
#'
#' 1. The `glockr.scc_path` option, e.g.
#'    `options(glockr.scc_path = "/opt/bin/scc")`.
#' 2. The system `PATH`.
#' 3. `$GOPATH/bin` (default `~/go/bin`), where `go install` puts `scc`. R
#'    sessions started from a desktop launcher often lack this on `PATH`.
#'
#' @return Invisible character string: the resolved path to `scc`.
#'
#' @examples
#' \dontrun{
#' find_scc()
#' }
#' @keywords internal
find_scc <- function() {
  opt <- getOption("glockr.scc_path")
  if (!is.null(opt)) {
    if (!file.exists(opt))
      stop("Option 'glockr.scc_path' points to a missing file: ", opt,
           call. = FALSE)
    return(invisible(unname(opt)))
  }

  exe    <- if (.Platform$OS.type == "windows") "scc.exe" else "scc"
  gopath <- strsplit(Sys.getenv("GOPATH", "~/go"), .Platform$path.sep)[[1L]][1L]
  path   <- c(Sys.which("scc"), file.path(path.expand(gopath), "bin", exe))
  path   <- path[nzchar(path) & file.exists(path)]
  if (length(path) == 0L) {
    go_path <- Sys.which("go")
    go_msg  <- if (nchar(go_path) > 0L) {
      go_ver <- tryCatch(
        trimws(system2("go", "version", stdout = TRUE, stderr = FALSE)),
        error = function(e) "go (version unknown)"
      )
      paste0("Go is installed (", go_ver, "). Install scc with:\n",
             "  go install github.com/boyter/scc/v3@latest\n",
             "Then ensure ~/go/bin is on your PATH.")
    } else {
      paste0("Go was not found on your PATH. Install Go from ",
             "https://go.dev/dl/, then run:\n",
             "  go install github.com/boyter/scc/v3@latest")
    }
    stop(
      "Cannot find 'scc' (https://github.com/boyter/scc).\n",
      go_msg,
      call. = FALSE
    )
  }
  invisible(unname(path[1L]))
}
