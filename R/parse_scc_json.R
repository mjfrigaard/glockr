#' Parse JSON output from scc into a tibble
#'
#' Converts the raw JSON written to stdout by `scc --format json` into a
#' [tibble::tibble()]. Handles empty or blank output by returning a zero-row
#' tibble with the correct column schema via [empty_scc_tibble()].
#'
#' @param json_text Character scalar: raw stdout captured from `scc`.
#' @param by_file Logical. When `TRUE` unpacks the per-file `Files` array
#'   inside each language block; when `FALSE` (default) returns one row per
#'   language.
#' @param dryness Logical. When `TRUE` the returned tibble includes a
#'   `dryness` column (`uloc / lines`); when `FALSE` (default) the column
#'   is omitted.
#'
#' @return A [tibble::tibble()]. Column layout matches [scc()] when
#'   `by_file = FALSE` and [scc_by_file()] when `by_file = TRUE`.
#'
#' @examples
#' \dontrun{
#' json <- processx::run("scc", c("--format", "json", "."))$stdout
#' parse_scc_json(json)
#'
#' json_by_file <- processx::run("scc", c("--format", "json", "--by-file", "."))$stdout
#' parse_scc_json(json_by_file, by_file = TRUE)
#' }
#' @keywords internal
parse_scc_json <- function(json_text, by_file = FALSE, dryness = FALSE) {
  if (!nzchar(trimws(json_text)))
    return(empty_scc_tibble(by_file, dryness = dryness))

  # scc --debug writes diagnostic lines (e.g. "DEBUG ...") to stdout; strip them
  lines     <- strsplit(json_text, "\n", fixed = TRUE)[[1L]]
  json_text <- paste(lines[!grepl("^(DEBUG|VERBOSE)\\s", lines)], collapse = "\n")
  if (!nzchar(trimws(json_text)))
    return(empty_scc_tibble(by_file, dryness = dryness))

  raw <- jsonlite::fromJSON(json_text, simplifyVector = FALSE)

  # One record per language, or (by_file) one per file tagged with its language
  recs <- if (by_file) {
    unlist(lapply(raw, function(lang) {
      lapply(lang$Files, function(f) c(f, list(LanguageName = lang$Name)))
    }), recursive = FALSE)
  } else {
    raw
  }
  if (length(recs) == 0L)
    return(empty_scc_tibble(by_file, dryness = dryness))

  int <- function(field) {
    vapply(recs, function(r) as.integer(r[[field]] %||% 0L), integer(1L))
  }
  chr <- function(field) {
    vapply(recs, function(r) as.character(r[[field]] %||% NA_character_),
           character(1L))
  }
  lgl <- function(field) vapply(recs, function(r) isTRUE(r[[field]]), logical(1L))

  lines      <- int("Lines")
  code       <- int("Code")
  complexity <- int("Complexity")
  uloc       <- int(if (by_file) "Uloc" else "ULOC")
  # weighted complexity matches scc's per-record formula; DRYness matches
  # scc's tabular ULOC / Lines (formatters_tabular.go), applied per record
  weighted   <- ifelse(code == 0L, 0, complexity / code * 100)
  dry        <- ifelse(lines == 0L, 0, uloc / lines)

  result <- if (by_file) {
    tibble::tibble(
      language            = chr("LanguageName"),
      filename            = chr("Filename"),
      location            = chr("Location"),
      lines               = lines,
      code                = code,
      comments            = int("Comment"),
      blanks              = int("Blank"),
      complexity          = complexity,
      weighted_complexity = weighted,
      bytes               = int("Bytes"),
      uloc                = uloc,
      dryness             = dry,
      generated           = lgl("Generated"),
      minified            = lgl("Minified")
    )
  } else {
    tibble::tibble(
      language            = chr("Name"),
      files               = int("Count"),
      lines               = lines,
      code                = code,
      comments            = int("Comment"),
      blanks              = int("Blank"),
      complexity          = complexity,
      weighted_complexity = weighted,
      bytes               = int("Bytes"),
      uloc                = uloc,
      dryness             = dry
    )
  }

  if (!isTRUE(dryness)) result$dryness <- NULL
  result
}
