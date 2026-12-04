#' Count lines of code per file
#'
#' Runs `scc` on one or more paths with the `--by-file` flag and returns
#' one row per source file.
#'
#' @inheritParams scc
#'
#' @inheritParams scc
#'
#' @return When `cocomo = FALSE` (default), a [tibble::tibble()] with one
#'   row per file. When `cocomo = TRUE`, a list (returned invisibly) with
#'   two elements: `scc` (the per-file tibble) and `cocomo` (the COCOMO
#'   tibble, or `NULL` when `sloccount_format = TRUE`).
#'
#'   Per-file tibble columns:
#'   \describe{
#'     \item{language}{Programming language name.}
#'     \item{filename}{File name (basename).}
#'     \item{location}{Full file path.}
#'     \item{lines}{Total line count (integer).}
#'     \item{code}{Lines of code (integer).}
#'     \item{comments}{Lines of comments (integer).}
#'     \item{blanks}{Blank lines (integer).}
#'     \item{complexity}{Cyclomatic complexity score (integer).}
#'     \item{weighted_complexity}{Complexity per 100 lines of code, computed
#'       as `(complexity / code) * 100` (double; `0` when `code == 0`).
#'       Matches the formula used by `scc` for its per-file weighted
#'       complexity.}
#'     \item{bytes}{File size in bytes (integer).}
#'     \item{uloc}{Unique lines of code (integer). Populated by default
#'       (`uloc = TRUE`); set `uloc = FALSE` to skip the calculation, in
#'       which case the column is `0`.}
#'     \item{dryness}{**Only present when `dryness = TRUE`** (default
#'       `FALSE`). DRYness ratio for the file, computed locally as
#'       `uloc / lines` (double; `0` when `lines == 0`). Matches the
#'       formula `scc` uses for its tabular `DRYness %` line, applied per
#'       file instead of project-wide. Passing `dryness = TRUE`
#'       auto-promotes `uloc` to `TRUE` since the formula needs it.}
#'     \item{generated}{`TRUE` if file is auto-generated (logical).}
#'     \item{minified}{`TRUE` if file is minified (logical).}
#'   }
#'
#' @export
#'
#' @examples
#' \dontrun{
#' scc_by_file()
#' scc_by_file("~/myproject", include_ext = "R")
#' scc_by_file(".", no_gen = TRUE, no_min = TRUE)
#' }
scc_by_file <- function(
    path                         = ".",
    sort                         = "code",
    no_complexity                = FALSE,
    uloc                         = TRUE,
    dryness                      = FALSE,
    character                    = FALSE,
    percent                      = FALSE,
    size_unit                    = NULL,
    verbose                      = FALSE,
    debug                        = FALSE,
    no_duplicates                = FALSE,
    binary                       = FALSE,
    gen                          = FALSE,
    no_gen                       = FALSE,
    min                          = FALSE,
    no_min                       = FALSE,
    min_gen                      = FALSE,
    no_min_gen                   = FALSE,
    min_gen_line_length          = NULL,
    generated_markers            = NULL,
    include_ext                  = NULL,
    exclude_ext                  = NULL,
    exclude_dir                  = NULL,
    exclude_file                 = NULL,
    not_match                    = NULL,
    count_as                     = NULL,
    remap_all                    = NULL,
    remap_unknown                = NULL,
    include_symlinks             = FALSE,
    no_large                     = FALSE,
    large_byte_count             = NULL,
    large_line_count             = NULL,
    count_ignore                 = FALSE,
    no_gitignore                 = FALSE,
    no_gitmodule                 = FALSE,
    no_ignore                    = FALSE,
    no_scc_ignore                = FALSE,
    no_hborder                   = FALSE,
    no_size                      = FALSE,
    cocomo                       = FALSE,
    auto_print_scc               = TRUE,
    auto_print_cocomo            = TRUE,
    avg_wage                     = NULL,
    cocomo_project_type          = NULL,
    eaf                          = NULL,
    overhead                     = NULL,
    currency_symbol              = NULL,
    sloccount_format             = FALSE,
    directory_walker_job_workers = NULL,
    file_gc_count                = NULL,
    file_list_queue_size         = NULL,
    file_process_job_workers     = NULL,
    file_summary_job_queue_size  = NULL) {

  run_scc(as.list(environment()), by_file = TRUE)
}
