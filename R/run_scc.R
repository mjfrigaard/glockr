#' Expand and validate paths passed to scc
#'
#' Expands `~` (scc receives arguments without a shell, so it never sees the
#' home directory) and stops if any path does not exist.
#'
#' @param path Character vector of file or directory paths.
#'
#' @return The expanded `path`.
#' @keywords internal
check_path <- function(path) {
  path    <- path.expand(path)
  missing <- path[!file.exists(path)]
  if (length(missing) > 0L) {
    stop("Path not found: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  path
}

#' Run the scc binary and stop on a non-zero exit status
#'
#' @param scc_bin Path to the `scc` executable.
#' @param args Character vector of arguments.
#'
#' @return The [processx::run()] result.
#' @keywords internal
scc_exec <- function(scc_bin, args) {
  res <- processx::run(scc_bin, args = args, error_on_status = FALSE)
  if (res$status != 0L) {
    msg <- trimws(res$stderr)
    if (!nzchar(msg)) msg <- trimws(res$stdout)
    if (!nzchar(msg)) msg <- "(no output)"
    stop(sprintf("scc failed (exit status %d):\n%s", res$status, msg),
         call. = FALSE)
  }
  res
}

# Arguments of scc() / scc_by_file() that are not CLI flags for the JSON run.
cocomo_arg_names <- c("avg_wage", "cocomo_project_type", "eaf", "overhead",
                      "currency_symbol", "sloccount_format")
wrapper_arg_names <- c("path", "cocomo", "auto_print_scc", "auto_print_cocomo",
                       cocomo_arg_names)

#' Shared body of scc() and scc_by_file()
#'
#' @param opts Named list of the caller's arguments
#'   (`as.list(environment())` in [scc()] or [scc_by_file()]).
#' @param by_file Logical. Per-file (`TRUE`) or per-language (`FALSE`) rows.
#'
#' @return See [scc()].
#' @keywords internal
run_scc <- function(opts, by_file) {
  path    <- check_path(opts$path)
  scc_bin <- find_scc()
  dryness <- isTRUE(opts$dryness)
  # dryness depends on uloc; auto-promote so the formula has the numerator
  if (dryness) opts$uloc <- TRUE

  flag_opts <- opts[setdiff(names(opts), wrapper_arg_names)]
  args      <- do.call(build_args, c(flag_opts, list(by_file = by_file)))
  res       <- scc_exec(scc_bin, c(args, path))
  scc_tbl   <- parse_scc_json(res$stdout, by_file = by_file, dryness = dryness)

  if (!isTRUE(opts$cocomo)) return(scc_tbl)

  if (isTRUE(opts$auto_print_scc)) print(scc_tbl)
  cocomo_tbl <- do.call(scc_cocomo, c(
    list(scc_bin = scc_bin, path = path, auto_print = opts$auto_print_cocomo),
    opts[cocomo_arg_names]
  ))
  if (!is.null(cocomo_tbl) && isTRUE(opts$auto_print_cocomo)) print(cocomo_tbl)
  invisible(list(scc = scc_tbl, cocomo = cocomo_tbl))
}
