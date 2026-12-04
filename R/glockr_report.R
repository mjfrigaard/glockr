#' Summarise a package's code health
#'
#' Runs [scc_by_file()] once on an R package, R Shiny app-package, Python
#' package, or Python Shiny app-package and returns metrics a reviewer can
#' act on: size, comments, tests, complexity, large files, and duplication.
#'
#' The project type comes from the root folder:
#'
#' * `DESCRIPTION`: an R package; `shiny` in `Imports` or `Depends` makes it
#'   an R app-package. Source is `R/`.
#' * `pyproject.toml`: a Python package; a `shiny` dependency makes it a
#'   Python app-package. Source is `src/` or, in a flat layout, each top
#'   level folder with an `__init__.py`.
#'
#' Tests are the files under `tests/` in the same language. Only source and
#' test files in the package language are counted.
#'
#' @param path Character. Root folder of the package. Defaults to `"."`.
#'
#' @return An object of class `glockr_report`: a list with
#'   \describe{
#'     \item{summary}{One-row [tibble::tibble()]: `package`, `type`,
#'       `src_files`, `sloc` (source code lines), `comment_pct`
#'       (comments / code x 100), `test_ratio` (test code / source code),
#'       `fns`, `untested_fns` (top level functions and classes whose name
#'       never appears in a test file), `cx_per_100` (complexity per 100 code
#'       lines), `cx_top20_pct` (share of complexity in the most complex 20%
#'       of files), `max_cx_file`, `max_cx`, `big_files` (files over 300
#'       code lines), `dryness` (unique lines / lines), and `flags`.}
#'     \item{files}{Per-file [tibble::tibble()] of source files, most
#'       complex first.}
#'     \item{untested}{Character vector of untested function names.}
#'     \item{flags}{Character vector of flags raised.}
#'   }
#'
#'   Flags are raised when `test_ratio < 0.5` (thin tests), more than 30% of
#'   functions are untested, a file has complexity above 60 (complexity
#'   hotspot), any file is over 300 code lines (split large files),
#'   `dryness < 0.6` (duplication), or `comment_pct < 15` (low docs).
#'
#'   "Untested" is a name match, not coverage: use `covr` for line coverage.
#'   `scc` counts Python docstrings as code, so `comment_pct` reads low for
#'   Python.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' glockr_report()
#'
#' # one row per package
#' paths <- c("~/pkgs/pkg1", "~/pkgs/pkg2")
#' do.call(rbind, lapply(paths, function(p) glockr_report(p)$summary))
#' }
glockr_report <- function(path = ".") {
  path <- normalizePath(check_path(path), mustWork = TRUE)
  proj <- detect_project(path)

  f <- scc_by_file(
    path,
    dryness     = TRUE,
    exclude_dir = c(".git", ".hg", ".svn", "renv", "docs", "_site", ".venv",
                    "node_modules", "pkgdown", "man")
  )
  rel <- substring(normalizePath(f$location), nchar(path) + 2L)
  src <- f[grepl(proj$src_re, rel) & f$language == proj$language, ]
  tst <- f[grepl("^tests/", rel) & f$language == proj$language, ]
  if (nrow(src) == 0L)
    stop("No ", proj$language, " source files found in ", path, call. = FALSE)

  fns      <- defined_functions(src$location, proj$language)
  tst_txt  <- paste(unlist(lapply(tst$location, readLines, warn = FALSE)),
                    collapse = "\n")
  untested <- fns[!vapply(fns, mentioned_in, logical(1L), text = tst_txt)]

  src  <- src[order(-src$complexity, -src$code), ]
  code <- max(sum(src$code), 1L)
  cx   <- sum(src$complexity)
  n20  <- ceiling(0.2 * nrow(src))

  summary <- tibble::tibble(
    package      = basename(path),
    type         = proj$type,
    src_files    = nrow(src),
    sloc         = sum(src$code),
    comment_pct  = round(100 * sum(src$comments) / code),
    test_ratio   = round(sum(tst$code) / code, 2),
    fns          = length(fns),
    untested_fns = length(untested),
    cx_per_100   = round(100 * cx / code, 1),
    cx_top20_pct = if (cx > 0) round(100 * sum(src$complexity[seq_len(n20)]) / cx) else NA_real_,
    max_cx_file  = src$filename[1L],
    max_cx       = src$complexity[1L],
    big_files    = sum(src$code > 300L),
    dryness      = round(sum(src$uloc) / max(sum(src$lines), 1L), 2)
  )

  flags <- c(
    if (summary$test_ratio < 0.5) "thin tests",
    if (length(untested) > 0.3 * length(fns)) "untested functions",
    if (summary$max_cx > 60L) "complexity hotspot",
    if (summary$big_files > 0L) "split large files",
    if (summary$dryness < 0.6) "duplication",
    if (summary$comment_pct < 15) "low docs"
  )
  summary$flags <- if (length(flags)) paste(flags, collapse = "; ") else "none"

  structure(
    list(
      summary  = summary,
      files    = src[, c("filename", "location", "code", "comments",
                         "complexity", "weighted_complexity", "dryness")],
      untested = untested,
      flags    = flags
    ),
    class = "glockr_report"
  )
}

#' @export
print.glockr_report <- function(x, ...) {
  s   <- x$summary
  big <- x$files[x$files$code > 300L, ]
  cat("<glockr_report> ", s$package, " (", s$type, ")\n", sep = "")
  cat("Source:     ", s$src_files, " files, ", s$sloc, " SLOC, ",
      s$comment_pct, "% comments\n", sep = "")
  cat("Tests:      test:code ", s$test_ratio, ", ", s$untested_fns, "/",
      s$fns, " functions never named in tests\n", sep = "")
  cat("Complexity: ", s$cx_per_100, " per 100 SLOC; top 20% of files hold ",
      s$cx_top20_pct, "%\n", sep = "")
  cat("Hotspot:    ", s$max_cx_file, " (", s$max_cx, ")\n", sep = "")
  if (nrow(big) > 0L)
    cat("Large:      ", paste0(big$filename, " (", big$code, ")", collapse = ", "),
        "\n", sep = "")
  cat("DRYness:    ", s$dryness, "\n", sep = "")
  if (length(x$untested) > 0L)
    cat("Untested:   ", paste(x$untested, collapse = ", "), "\n", sep = "")
  cat("Flags:      ", s$flags, "\n", sep = "")
  invisible(x)
}

#' Detect the project type of a package folder
#'
#' @param path Normalized package root.
#'
#' @return A list with `type`, `language`, and `src_re` (regex matched
#'   against paths relative to `path`).
#' @keywords internal
detect_project <- function(path) {
  desc   <- file.path(path, "DESCRIPTION")
  pyproj <- file.path(path, "pyproject.toml")

  if (file.exists(desc)) {
    d    <- read.dcf(desc)
    deps <- d[, intersect(c("Imports", "Depends"), colnames(d)), drop = TRUE]
    deps <- trimws(sub("\\(.*", "", unlist(strsplit(deps, ","))))
    return(list(
      type     = if ("shiny" %in% deps) "R app-pkg" else "R pkg",
      language = "R",
      src_re   = "^R/"
    ))
  }

  if (file.exists(pyproj)) {
    toml  <- readLines(pyproj, warn = FALSE)
    shiny <- any(grepl("[\"']shiny([^A-Za-z0-9_.-]|$)", toml))
    pkgs  <- basename(dirname(Sys.glob(file.path(path, "*", "__init__.py"))))
    pkgs  <- setdiff(pkgs, c("tests", "test"))
    src_re <- if (dir.exists(file.path(path, "src")) || length(pkgs) == 0L) {
      "^src/"
    } else {
      paste0("^(", paste(pkgs, collapse = "|"), ")/")
    }
    return(list(
      type     = if (shiny) "Py app-pkg" else "Py pkg",
      language = "Python",
      src_re   = src_re
    ))
  }

  stop("No DESCRIPTION or pyproject.toml in ", path, call. = FALSE)
}

#' Names of top level functions and classes defined in source files
#'
#' R: `name <- function`, `name = function`, and `name <- R6::R6Class`.
#' Python: `def name` and `class name` at column 0. Dunder names and infix
#' operators are dropped.
#'
#' @param files Character vector of file paths.
#' @param language `"R"` or `"Python"`.
#'
#' @return Unique character vector of names.
#' @keywords internal
defined_functions <- function(files, language) {
  re <- if (language == "R") {
    "^`?([A-Za-z.][A-Za-z0-9._]*)`?\\s*(<-|=)\\s*(function|(R6::)?R6Class)\\b"
  } else {
    "^(?:async\\s+)?(?:def|class)\\s+([A-Za-z_][A-Za-z0-9_]*)"
  }
  txt <- unlist(lapply(files, readLines, warn = FALSE))
  m   <- regmatches(txt, regexec(re, txt, perl = TRUE))
  fns <- unique(vapply(Filter(length, m), `[[`, character(1L), 2L))
  fns[!grepl("^__", fns)]
}

#' Is a name mentioned as a whole word in text?
#' @param name Character scalar.
#' @param text Character scalar.
#' @return Logical scalar.
#' @keywords internal
mentioned_in <- function(name, text) {
  escaped <- gsub("([.])", "\\\\\\1", name)
  grepl(paste0("(?<![A-Za-z0-9._])", escaped, "(?![A-Za-z0-9_])"), text,
        perl = TRUE)
}
