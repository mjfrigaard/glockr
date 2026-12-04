# glockr 0.2.0

## New features

* `glockr_report()` summarises the code health of an R package, R Shiny
  app-package, Python package, or Python Shiny app-package: size, comments,
  test-to-code ratio, functions never named in tests, complexity hotspots,
  large files, and DRYness, with flags for what to act on.
* `find_scc()` now checks the `glockr.scc_path` option and `$GOPATH/bin`
  (default `~/go/bin`) after the system `PATH`, so R sessions started from a
  desktop launcher find a `go install`ed `scc`.

## Bug fixes

* `scc()` and `scc_by_file()` expand `~` in `path` (`scc("~/myproject")`
  failed before) and stop with a clear message when a path does not exist.
* `scc` errors now report the exit status and fall back to stdout when
  stderr is empty, instead of an empty `scc failed:` message.
* `scc_version()` and `scc_languages()` stop when `scc` exits with an error.

## Internal

* `scc()` and `scc_by_file()` share one runner, `run_scc()`.
* COCOMO flags are built in one place, `cocomo_args()`. The unused
  `no_cocomo` argument of `build_args()` was removed.
* `parse_scc_json()` builds columns with `vapply()` and creates one tibble,
  which is faster on large repositories.
* Internal helpers are marked `@keywords internal`.
