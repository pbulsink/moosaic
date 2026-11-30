test_that("identify_components() annotates analytes in one search and skips background", {
  c1 <- mk_comp("w1_c1", 2, c(`78` = 1))
  c2 <- mk_comp("w1_c2", 8, c(`94` = 1))
  bg <- mk_comp("w1_c3", 5, c(`73` = 1))
  bg$is_background <- TRUE
  res <- structure(
    list(
      components = list(c1, c2, bg),
      windows = tibble::tibble(window_id = 1L)
    ),
    class = "moosaic_result"
  )
  calls <- 0L
  tbl <- list(
    w1_c1 = mk_hits(
      c("Benzene", "Odd"),
      c(900, 920),
      c("C6H6", "C6H6"),
      c(650, 900)
    ),
    w1_c2 = mk_hits("Phenol", 880, "C6H6O", 940)
  )
  inner <- mock_search(tbl)
  local_mocked_bindings(.run_mspepsearch = \(q) {
    calls <<- calls + 1L
    expect_equal(vapply(q, \(x) x$name, ""), c("w1_c1", "w1_c2"))
    inner(q)
  })
  withr::local_options(moosaic.min_match_factor = 600)
  out <- identify_components(res, ri_cal = cal)
  expect_equal(calls, 1L)
  expect_s3_class(out, "moosaic_result")
  expect_equal(
    vapply(out$components, \(x) x$name %||% NA_character_, ""),
    c("Benzene", "Phenol", NA)
  )
  expect_named(
    out$identifications,
    c(
      "component_id",
      "hit_rank",
      "name",
      "cas",
      "formula",
      "mw",
      "mf",
      "rmf",
      "prob",
      "library_ri",
      "observed_ri",
      "ri_penalty",
      "ri_missing",
      "element_penalty",
      "final",
      "final_rank"
    )
  )
})

test_that("identify_components() merges same-name duplicates within merge_gap", {
  res <- structure(
    list(
      components = list(
        mk_comp("w1_c1", 2, c(`78` = 1)),
        mk_comp("w1_c2", 2.02, c(`78` = 1))
      ),
      windows = tibble::tibble(window_id = 1L)
    ),
    class = "moosaic_result"
  )
  tbl <- list(
    w1_c1 = mk_hits("Benzene", 900, "C6H6", 650),
    w1_c2 = mk_hits("Benzene", 880, "C6H6", 650)
  )
  local_mocked_bindings(.run_mspepsearch = mock_search(tbl))
  withr::local_options(moosaic.duplicate_merge_gap = 0.05)
  out <- identify_components(res, ri_cal = cal)
  expect_length(out$components, 1L)
  expect_equal(out$components[[1]]$area_fid, 2)
  withr::local_options(moosaic.duplicate_merge_gap = 0)
  expect_length(identify_components(res, ri_cal = cal)$components, 2L)
})

test_that("identify_components() skips components with no searchable spectrum", {
  ok <- mk_comp("w1_c1", 2, c(`78` = 1))
  empty <- mk_comp("w1_c2", 8, c(`94` = 0, `95` = NA))
  res <- structure(
    list(
      components = list(ok, empty),
      windows = tibble::tibble(window_id = 1L)
    ),
    class = "moosaic_result"
  )
  inner <- mock_search(list(w1_c1 = mk_hits("Benzene", 900, "C6H6", 800)))
  local_mocked_bindings(.run_mspepsearch = \(q) {
    expect_equal(vapply(q, \(x) x$name, ""), "w1_c1")
    inner(q)
  })
  withr::local_options(moosaic.min_match_factor = 600)
  out <- identify_components(res, ri_cal = cal)
  expect_equal(out$components[[1]]$name, "Benzene")
  expect_true(is.na(out$components[[2]]$name))
  expect_equal(nrow(out$identifications), 1L)
})

test_that("identify_components() searches nothing when no spectrum is searchable", {
  res <- structure(
    list(
      components = list(
        mk_comp("w1_c1", 2, c(`78` = 0)),
        mk_comp("w1_c2", 8, c(`94` = NA))
      ),
      windows = tibble::tibble(window_id = 1L)
    ),
    class = "moosaic_result"
  )
  searched <- FALSE
  local_mocked_bindings(.run_mspepsearch = function(q) {
    searched <<- TRUE
    q
  })
  out <- identify_components(res, ri_cal = cal)
  expect_false(searched)
  expect_true(all(vapply(out$components, \(x) is.na(x$name), logical(1))))
  expect_equal(nrow(out$identifications), 0L)
})

test_that("identify_components() reads the calibration from the option when not given", {
  f <- withr::local_tempfile(
    lines = c("1 600 1 1 A", "5 800 1 1 B", "10 1000 1 1 C")
  )
  withr::local_options(moosaic.ri_calibration_path = f)
  res <- structure(
    list(components = list(mk_comp("w1_c1", 5, c(`78` = 1))), windows = NULL),
    class = "moosaic_result"
  )
  local_mocked_bindings(
    .run_mspepsearch = mock_search(list(
      w1_c1 = mk_hits("Benzene", 900, "C6H6", 800)
    ))
  )
  out <- identify_components(res)
  expect_equal(out$components[[1]]$ri, 800)
})

test_that("identify_components() rejects a bad result", {
  expect_error(
    identify_components(list()),
    class = "moosaic-error-bad_argument"
  )
})

test_that("identify_components() reports search counts and progress", {
  bg <- mk_comp("background", 5, c(`73` = 1))
  bg$is_background <- TRUE
  res <- structure(
    list(
      components = list(
        mk_comp("analyte", 2, c(`78` = 1)),
        mk_comp("empty", 8, c(`94` = 0)),
        bg
      )
    ),
    class = "moosaic_result"
  )
  local_mocked_bindings(.run_mspepsearch = \(q) list())
  expect_message(
    output <- capture.output(
      out <- suppressMessages(
        identify_components(res, cal, verbose = TRUE),
        classes = "moosaic-message-empty_spectrum"
      )
    ),
    "Searching library for 1 components"
  )
  expect_match(paste(output, collapse = ""), "100%", fixed = TRUE)
  expect_length(out$components, 3L)
})

test_that("identify_components() is quiet unless verbose is enabled", {
  res <- structure(
    list(components = list(mk_comp("analyte", 2, c(`78` = 1)))),
    class = "moosaic_result"
  )
  local_mocked_bindings(.run_mspepsearch = \(q) list())
  expect_silent(identify_components(res, cal))
  expect_silent(identify_components(res, cal, verbose = FALSE))
})

test_that("identify_components() skips progress when nothing is searchable", {
  for (components in list(list(), list(mk_comp("empty", 2, c(`78` = 0))))) {
    res <- structure(list(components = components), class = "moosaic_result")
    expect_silent(suppressMessages(
      identify_components(res, cal, verbose = TRUE),
      classes = "moosaic-message-empty_spectrum"
    ))
  }
})

test_that("identify_components() rejects invalid verbose values", {
  res <- structure(list(components = list()), class = "moosaic_result")
  for (verbose in list(NA, NULL, 1, "TRUE", c(TRUE, FALSE))) {
    expect_error(
      identify_components(res, cal, verbose = verbose),
      class = "moosaic-error-bad_argument"
    )
  }
})

test_that("identify_components() marks the result as identified", {
  skip_if_not_installed("mspepsearchr")
  comps <- list(mk_comp("c1", 2, c(`50` = 1)))
  res <- structure(
    list(components = comps, windows = NULL),
    class = "moosaic_result"
  )
  local_mocked_bindings(
    `.run_mspepsearch` = mock_search(list(
      c1 = mk_hits("hit", 900, "C7H16", 700)
    ))
  )
  out <- identify_components(res, cal)
  expect_identical(attr(out, "stage"), "identified")
})
