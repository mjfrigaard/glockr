scc_available <- nchar(Sys.which("scc")) > 0L

write_files <- function(root, files) {
  for (nm in names(files)) {
    dir.create(dirname(file.path(root, nm)), recursive = TRUE,
               showWarnings = FALSE)
    writeLines(files[[nm]], file.path(root, nm))
  }
  root
}

r_pkg <- function(imports = "jsonlite", env = parent.frame()) {
  write_files(withr::local_tempdir(.local_envir = env), list(
    "DESCRIPTION" = c("Package: toy", "Version: 0.0.1",
                      paste("Imports:", imports)),
    "R/add.R" = c("#' Add", "add <- function(x, y) {",
                  "  if (x > 0) x + y else y", "}",
                  "sub_one <- function(x) x - 1"),
    "tests/testthat/test-add.R" = c("test_that('add', {",
                                    "  expect_equal(add(1, 2), 3)", "})")
  ))
}

test_that("detect_project() reads R package types", {
  expect_equal(glockr:::detect_project(r_pkg())$type, "R pkg")
  expect_equal(glockr:::detect_project(r_pkg("shiny (>= 1.8),\n bslib"))$type,
               "R app-pkg")
  expect_equal(glockr:::detect_project(r_pkg("shinyjs"))$type, "R pkg")
})

test_that("detect_project() reads Python package types and layouts", {
  src <- write_files(withr::local_tempdir(), list(
    "pyproject.toml" = c("[project]", "dependencies = [\"shiny>=1.0\"]"),
    "src/toy/__init__.py" = ""
  ))
  p <- glockr:::detect_project(src)
  expect_equal(p$type, "Py app-pkg")
  expect_equal(p$src_re, "^src/")

  flat <- write_files(withr::local_tempdir(), list(
    "pyproject.toml" = c("[project]", "dependencies = [\"shinywidgets\"]"),
    "toy/__init__.py" = ""
  ))
  p <- glockr:::detect_project(flat)
  expect_equal(p$type, "Py pkg")
  expect_equal(p$src_re, "^(toy)/")
})

test_that("detect_project() stops outside a package", {
  expect_error(glockr:::detect_project(withr::local_tempdir()),
               "No DESCRIPTION or pyproject.toml")
})

test_that("defined_functions() finds top level R and Python definitions", {
  r <- withr::local_tempfile(fileext = ".R")
  writeLines(c("f <- function(x) x", "`g` = function() NULL",
               "Cls <- R6::R6Class('Cls')", "  inner <- function() 1",
               "h <- tryCatch(1, error = function(e) 2)"), r)
  expect_equal(glockr:::defined_functions(r, "R"), c("f", "g", "Cls"))

  py <- withr::local_tempfile(fileext = ".py")
  writeLines(c("def f():", "    def inner(): pass", "class C:",
               "    def __init__(self): pass", "async def g(): pass",
               "def __dunder__(): pass"), py)
  expect_equal(glockr:::defined_functions(py, "Python"), c("f", "C", "g"))
})

test_that("mentioned_in() matches whole names only", {
  expect_true(glockr:::mentioned_in("add", "add(1, 2)"))
  expect_true(glockr:::mentioned_in("add", "toy::add(1)"))
  expect_false(glockr:::mentioned_in("add", "add_one(1)"))
  expect_false(glockr:::mentioned_in("add", "x.add(1)"))
  expect_true(glockr:::mentioned_in("print.foo", "print.foo(x)"))
  expect_false(glockr:::mentioned_in("print.foo", "printxfoo(x)"))
})

test_that("glockr_report() summarises an R package", {
  skip_if_not(scc_available, "scc not on PATH")
  rep <- glockr_report(r_pkg())
  expect_s3_class(rep, "glockr_report")
  expect_s3_class(rep$summary, "tbl_df")
  expect_equal(nrow(rep$summary), 1L)
  expect_equal(rep$summary$type, "R pkg")
  expect_equal(rep$summary$src_files, 1L)
  expect_equal(rep$summary$fns, 2L)
  expect_equal(rep$untested, "sub_one")
  expect_match(rep$summary$flags, "untested functions")
  expect_named(rep$files, c("filename", "location", "code", "comments",
                            "complexity", "weighted_complexity", "dryness"))
})

test_that("glockr_report() summarises a Python package", {
  skip_if_not(scc_available, "scc not on PATH")
  root <- write_files(withr::local_tempdir(), list(
    "pyproject.toml" = c("[project]", "dependencies = []"),
    "src/toy/__init__.py" = "",
    "src/toy/core.py" = c("def add(x, y):", "    if x > 0:",
                          "        return x + y", "    return y"),
    "tests/test_core.py" = c("from toy.core import add", "",
                             "def test_add():", "    assert add(1, 2) == 3")
  ))
  rep <- glockr_report(root)
  expect_equal(rep$summary$type, "Py pkg")
  expect_equal(rep$summary$untested_fns, 0L)
  expect_gt(rep$summary$test_ratio, 0)
})

test_that("glockr_report() stops when there is no source", {
  skip_if_not(scc_available, "scc not on PATH")
  root <- write_files(withr::local_tempdir(),
                      list("DESCRIPTION" = c("Package: toy", "Version: 0.0.1")))
  expect_error(glockr_report(root), "No R source files")
})

test_that("print.glockr_report() prints the key lines", {
  skip_if_not(scc_available, "scc not on PATH")
  expect_output(print(glockr_report(r_pkg())),
                "<glockr_report> .* \\(R pkg\\)")
})
