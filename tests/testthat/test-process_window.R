spec <- function(mz) {
  setNames(rep(1, length(mz)), mz)
}

mk_pair <- function() {
  make_synthetic_run(
    n_comp = 2,
    centers = c(10, 10.07),
    widths = c(0.04, 0.04),
    spectra = list(spec(c(40, 41, 42)), spec(c(50, 51, 52))),
    carbons = 1:2
  )
}

pair_window <- list(window_id = 1L, start_rt = 9.85, end_rt = 10.22)

test_that("process_window() recovers an overlapping synthetic pair", {
  withr::local_options(
    moosaic.background_component = FALSE,
    moosaic.als_thresh = 0.3
  )
  set.seed(7321)
  comps <- suppressMessages(process_window(pair_window, mk_pair()))
  expect_length(comps, 2L)
  scan <- 0.27 / 60
  rts <- vapply(comps, \(x) x$rt, numeric(1))
  expect_lt(abs(min(rts) - 10), scan * 1.5)
  expect_lt(abs(max(rts) - 10.07), scan * 1.5)
  expect_false(any(vapply(comps, \(x) x$is_background, logical(1))))
  expect_true(all(vapply(comps, \(x) x$area_fid > 0, logical(1))))
})

test_that("process_window() adds an optional background component", {
  withr::local_options(
    moosaic.background_component = TRUE,
    moosaic.als_thresh = 0.3
  )
  set.seed(7322)
  comps <- suppressMessages(process_window(pair_window, mk_pair()))
  expect_length(comps, 3L)
  expect_true(comps[[3]]$is_background)
})

test_that("process_window() integrates the full FID peak beyond its fitting interval", {
  withr::local_options(
    moosaic.background_component = FALSE,
    moosaic.rank_methods = "svd",
    moosaic.fid_integration_method = "vertical_drop"
  )
  exp <- make_synthetic_run(
    1,
    0.5,
    0.05,
    list(spec(c(40, 41, 42))),
    1,
    duration = 1
  )
  exp$fid$intensity <- exp$fid$intensity - 5 - 0.02 * exp$fid$rt
  win <- list(window_id = 1L, start_rt = 0.49, end_rt = 0.51)
  out <- suppressMessages(process_window(win, exp))
  expect_length(out, 1L)
  sigma <- 0.05 / (2 * sqrt(2 * log(2)))
  expect_equal(out[[1]]$area_fid, 100 * sqrt(2 * pi) * sigma, tolerance = 0.02)
  legacy <- suppressMessages(process_window(
    win,
    exp,
    fid_integration = "als_share"
  ))
  expect_gt(out[[1]]$area_fid, 2 * legacy[[1]]$area_fid)
  expect_error(
    process_window(win, exp, fid_integration = "skim"),
    class = "moosaic-error-bad_argument"
  )
})

test_that("process_window() forces parallel analysis only for shoulder windows", {
  withr::local_options(moosaic.background_component = FALSE)
  seen <- logical()
  local_mocked_bindings(
    estimate_rank = \(D, fid, force_pa = FALSE, ...) {
      seen <<- c(seen, force_pa)
      list(rank = 1L, confidence = 1, votes = c(svd = 1L))
    },
    fit_window = \(...) stop("stop after rank")
  )
  exp <- mk_pair()
  expect_error(
    process_window(c(pair_window, has_shoulder = TRUE), exp),
    "stop after rank"
  )
  expect_error(process_window(pair_window, exp), "stop after rank")
  expect_equal(seen, c(TRUE, FALSE))
})

mk_hidden <- function() {
  # Analyte buried in the FID under a larger neighbour
  make_synthetic_run(
    n_comp = 2,
    centers = c(10, 10.03),
    widths = c(0.04, 0.04),
    spectra = list(spec(c(40, 41, 42)), spec(c(55, 56, 70))),
    carbons = c(10, 8)
  )
}

test_that("process_window() adds an MS-only component when signals are 'both'", {
  local_mocked_bindings(
    estimate_rank = \(...) list(rank = 1L, confidence = 1, votes = c(fid = 1L))
  )
  withr::local_options(
    moosaic.background_component = FALSE,
    moosaic.als_thresh = 0.3
  )
  exp <- mk_hidden()
  win <- list(window_id = 1L, start_rt = 9.85, end_rt = 10.2)

  withr::local_options(moosaic.peak_detection_signals = "fid-only")
  expect_length(suppressMessages(process_window(win, exp)), 1L)

  withr::local_options(moosaic.peak_detection_signals = "both")
  comps <- suppressMessages(process_window(win, exp))
  expect_length(comps, 2L)
  rts <- sort(vapply(comps, \(x) x$rt, numeric(1)))
  scan <- 0.27 / 60
  expect_lt(abs(rts[2] - 10.03), scan * 2)
  hidden <- comps[[which.max(vapply(comps, \(x) x$rt, numeric(1)))]]
  top <- names(sort(hidden$spectrum, decreasing = TRUE))[1:3]
  expect_setequal(top, c("55", "56", "70"))
  expect_true(all(vapply(comps, \(x) x$area_fid > 0, logical(1))))
})

test_that("process_window() rejects an unknown peak_detection_signals value", {
  withr::local_options(moosaic.peak_detection_signals = "ms")
  expect_error(
    process_window(pair_window, mk_pair()),
    class = "moosaic-error-bad_option"
  )
})

test_that("process_window() caps the rank at the resolvable FID peaks", {
  withr::local_options(
    moosaic.background_component = FALSE,
    moosaic.window_split_extra = 0L
  )
  seen <- integer()
  local_mocked_bindings(
    estimate_rank = \(...) list(rank = 6L, confidence = 1, votes = c(svd = 6L)),
    fit_window = \(D, rank, ...) {
      seen <<- c(seen, rank)
      stop("stop after rank")
    }
  )
  exp <- mk_pair()
  expect_error(process_window(pair_window, exp), "stop after rank")
  expect_error(
    process_window(c(pair_window, has_shoulder = TRUE), exp),
    "stop after rank"
  )
  withr::local_options(moosaic.window_split_extra = NULL)
  expect_error(process_window(pair_window, exp), "stop after rank")
  expect_equal(seen, c(2L, 3L, 6L))
})

test_that("process_window() rejects a bad exp", {
  expect_error(
    process_window(pair_window, 1),
    class = "moosaic-error-bad_argument"
  )
})

test_that("process_window() copes with a window of only a few scans", {
  withr::local_options(moosaic.background_component = TRUE)
  tiny <- list(window_id = 1L, start_rt = 10, end_rt = 10 + 3.5 * 0.27 / 60)
  comps <- suppressMessages(suppressWarnings(process_window(tiny, mk_pair())))
  expect_true(length(comps) >= 1L)
})

test_that("process_window() skips a window whose m/z are all below mz_min", {
  exp <- mk_pair()
  withr::local_options(moosaic.mz_min = 60) # analytes sit at 40-52
  win <- list(window_id = 3L, start_rt = 9.85, end_rt = 10.22)
  expect_message(
    comps <- process_window(win, exp),
    class = "moosaic-message-no_signal"
  )
  expect_identical(comps, list())
})

test_that("process_window() skips a window too small for the required rank", {
  exp <- mk_pair()
  # Two scans with the background on: the fit needs rank 2 but
  # min(dim(D)) = 2 m/z... force degeneracy with a single m/z instead.
  withr::local_options(
    moosaic.background_component = TRUE,
    moosaic.mz_min = 40,
    moosaic.mz_max = 40.5 # keeps only m/z 40 of the 40-52 analyte ions
  )
  win <- list(window_id = 4L, start_rt = 9.95, end_rt = 10.15)
  expect_message(
    comps <- process_window(win, exp),
    class = "moosaic-message-degenerate_window"
  )
  expect_identical(comps, list())
})

test_that("process_window() skips windows below the fit's matrix rank", {
  exp <- mk_pair()
  # Signal on a single scan and proportional m/z columns: matrix rank 1,
  # while the background fit needs rank 2 (ALS would hit zero residuals).
  local_mocked_bindings(
    extract_ms_matrix = \(exp, window, ...) {
      w <- .parse_window(window)
      list(
        D = matrix(
          c(0, 0, 146, 0, 0, 0, 0, 150, 0, 0),
          nrow = 5,
          dimnames = list(NULL, c("40", "44"))
        ),
        rt = seq(w$start_rt, w$end_rt, length.out = 5),
        mz = c(40, 44),
        window_id = w$window_id
      )
    }
  )
  win <- list(window_id = 5L, start_rt = 9.95, end_rt = 10.15)
  expect_message(
    comps <- process_window(win, exp),
    class = "moosaic-message-degenerate_window"
  )
  expect_identical(comps, list())
})
