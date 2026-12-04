scc_available <- nchar(Sys.which("scc")) > 0L

# --- check_path() -------------------------------------------------------------

test_that("check_path() expands ~", {
  expect_equal(glockr:::check_path("~"), path.expand("~"))
})

test_that("check_path() stops on missing paths and names them", {
  expect_error(glockr:::check_path(c(".", "no/such/dir")), "no/such/dir")
})

test_that("scc() accepts a path that starts with ~", {
  skip_on_cran()
  skip_if_not(scc_available, "scc not on PATH")
  home_dir <- withr::local_tempdir(tmpdir = path.expand("~"))
  writeLines("x <- 1", file.path(home_dir, "a.R"))
  tilde <- file.path("~", basename(home_dir))
  expect_equal(scc(tilde)$language, "R")
  expect_equal(scc_by_file(tilde)$filename, "a.R")
})

# --- scc_exec() ---------------------------------------------------------------

test_that("scc_exec() reports the exit status and stderr", {
  skip_if_not(scc_available, "scc not on PATH")
  expect_error(
    glockr:::scc_exec(glockr:::find_scc(), "--no-such-flag"),
    "scc failed \\(exit status [0-9]+\\)"
  )
})

# --- find_scc() ---------------------------------------------------------------

test_that("find_scc() uses the glockr.scc_path option", {
  fake <- withr::local_tempfile()
  writeLines("", fake)
  withr::local_options(glockr.scc_path = fake)
  expect_equal(glockr:::find_scc(), fake)
})

test_that("find_scc() stops when glockr.scc_path does not exist", {
  withr::local_options(glockr.scc_path = "/no/such/scc")
  expect_error(glockr:::find_scc(), "glockr.scc_path")
})

test_that("find_scc() falls back to $GOPATH/bin", {
  skip_on_os("windows")
  gopath <- withr::local_tempdir()
  dir.create(file.path(gopath, "bin"))
  writeLines("", file.path(gopath, "bin", "scc"))
  withr::local_options(glockr.scc_path = NULL)
  withr::local_envvar(PATH = "", GOPATH = gopath)
  expect_equal(glockr:::find_scc(), file.path(gopath, "bin", "scc"))
})

# --- cocomo_args() / scc_cocomo() --------------------------------------------

test_that("cocomo_args() is empty by default and builds flags in order", {
  expect_equal(glockr:::cocomo_args(), character())
  expect_equal(
    glockr:::cocomo_args(avg_wage = 1L, eaf = 2, sloccount_format = TRUE),
    c("--avg-wage", "1", "--eaf", "2", "--sloccount-format")
  )
})

test_that("scc_cocomo() returns a 3-row metric tibble", {
  skip_if_not(scc_available, "scc not on PATH")
  dir <- withr::local_tempdir()
  writeLines(c("x <- 1", "y <- 2"), file.path(dir, "a.R"))
  res <- glockr:::scc_cocomo(glockr:::find_scc(), dir)
  expect_named(res, c("metric", "project_type", "value"))
  expect_equal(nrow(res), 3L)
})

test_that("scc_cocomo() returns NULL when scc fails", {
  local_mocked_bindings(
    run = function(...) list(status = 1L, stdout = "", stderr = "boom"),
    .package = "processx"
  )
  expect_null(glockr:::scc_cocomo("scc", "."))
})

test_that("scc_cocomo() prints and returns NULL for sloccount_format", {
  skip_if_not(scc_available, "scc not on PATH")
  dir <- withr::local_tempdir()
  writeLines("x <- 1", file.path(dir, "a.R"))
  expect_output(
    res <- glockr:::scc_cocomo(glockr:::find_scc(), dir, sloccount_format = TRUE)
  )
  expect_null(res)
})

# --- fetch_rlang_source() / has_internet() -----------------------------------

test_that("fetch_rlang_source() returns the cached directory", {
  cache <- file.path(tempdir(), "rlang-0.0.0-test")
  dir.create(cache)
  withr::defer(unlink(cache, recursive = TRUE))
  expect_equal(glockr:::fetch_rlang_source("0.0.0-test"), cache)
})

test_that("fetch_rlang_source() returns NA when offline", {
  local_mocked_bindings(has_internet = function(...) FALSE)
  expect_identical(glockr:::fetch_rlang_source("0.0.0-offline"), NA_character_)
})

test_that("has_internet() returns FALSE for an unreachable host", {
  expect_false(glockr:::has_internet("http://127.0.0.1:9", timeout = 2L))
})
