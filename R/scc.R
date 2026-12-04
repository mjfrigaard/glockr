#' Count lines of code by language
#'
#' Runs `scc` on one or more paths and returns a per-language summary.
#'
#' @param path Character vector of file/directory paths to analyse.
#'   Defaults to the current working directory (`"."`).
#' @inheritParams build_args
#'
#' @param cocomo Logical. When `TRUE`, also runs `scc` in tabular mode to
#'   extract its COCOMO cost / effort estimate and returns a list with both
#'   the per-language tibble (`$scc`) and a COCOMO tibble (`$cocomo`,
#'   columns `metric`, `project_type`, `value`). Defaults to `FALSE`, in
#'   which case the per-language tibble is returned directly and the
#'   COCOMO-related arguments (`avg_wage`, `cocomo_project_type`, `eaf`,
#'   `overhead`, `currency_symbol`, `sloccount_format`) have no effect.
#' @param auto_print_scc Logical. When `TRUE` (default) and `cocomo = TRUE`,
#'   prints the per-language tibble to the console as a side effect. Has no
#'   effect when `cocomo = FALSE` (the visible tibble auto-prints under
#'   normal R rules).
#' @param auto_print_cocomo Logical. When `TRUE` (default) and
#'   `cocomo = TRUE`, prints the COCOMO tibble (or the raw SLOCCount block
#'   when `sloccount_format = TRUE`) to the console as a side effect.
#'
#' @return When `cocomo = FALSE` (default), a [tibble::tibble()] with one
#'   row per language. When `cocomo = TRUE`, a list (returned invisibly)
#'   with two elements: `scc` (the per-language tibble) and `cocomo` (the
#'   COCOMO tibble, or `NULL` when `sloccount_format = TRUE`).
#'
#'   Per-language tibble columns:
#'   \describe{
#'     \item{language}{Programming language name.}
#'     \item{files}{Number of files (integer).}
#'     \item{lines}{Total line count (integer).}
#'     \item{code}{Lines of code (integer).}
#'     \item{comments}{Lines of comments (integer).}
#'     \item{blanks}{Blank lines (integer).}
#'     \item{complexity}{Total cyclomatic complexity score (integer).}
#'     \item{weighted_complexity}{Complexity per 100 lines of code, computed
#'       as `(complexity / code) * 100` (double; `0` when `code == 0`).
#'       Matches the formula used by `scc` for its per-record weighted
#'       complexity.}
#'     \item{bytes}{File size in bytes (integer).}
#'     \item{uloc}{Unique lines of code (integer). Populated by default
#'       (`uloc = TRUE`); set `uloc = FALSE` to skip the calculation, in
#'       which case the column is `0`.}
#'     \item{dryness}{**Only present when `dryness = TRUE`** (default
#'       `FALSE`). DRYness ratio for the row, computed locally as
#'       `uloc / lines` (double; `0` when `lines == 0`). Matches the
#'       formula `scc` uses for its tabular `DRYness %` line, applied per
#'       language instead of project-wide. Passing `dryness = TRUE`
#'       auto-promotes `uloc` to `TRUE` since the formula needs it.}
#'   }
#'
#' @export
#'
#' @examples
#' \dontrun{
#' scc()
#' scc("~/myproject", sort = "lines", no_complexity = TRUE)
#' scc(".", uloc = TRUE, exclude_dir = c("tests", "vignettes"))
#' scc(".", no_gen = TRUE, no_min = TRUE, no_duplicates = TRUE)
#' }
scc <- function(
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

  run_scc(as.list(environment()), by_file = FALSE)
}
