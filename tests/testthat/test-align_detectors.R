spec <- function(mz) {
  setNames(rep(1, length(mz)), mz)
}

mk_exp <- function(delay) {
  make_synthetic_run(
    n_comp = 4,
    centers = c(5, 10, 15, 20),
    widths = rep(0.04, 4),
    spectra = list(
      spec(c(40, 41)),
      spec(c(50, 51)),
      spec(c(60, 61)),
      spec(c(70, 71))
    ),
    carbons = 1:4,
    delay = delay
  )
}

test_that("align_detectors() recovers synthetic delays of 0 and 0.05 with both engines", {
  for (delay in c(0, 0.05)) {
    exp <- mk_exp(delay)
    scan <- stats::median(diff(exp$ms$rt))
    engines <- c("xcorr", if (rlang::is_installed("GCalignR")) "gcalignr")
    for (eng in engines) {
      out <- align_detectors(exp, engine = eng)
      expect_lt(abs(out$alignment$delay - delay), scan)
      expect_equal(out$alignment$engine, eng)
    }
  }
})

test_that("align_detectors() with xcorr skips GCalignR and leaves raw data unchanged", {
  exp <- mk_exp(0.05)
  local_mocked_bindings(
    .estimate_delay_gcalignr = \(...) stop("GCalignR should not run")
  )
  out <- align_detectors(exp, engine = "xcorr")
  expect_identical(out$fid, exp$fid)
  expect_identical(out$ms$rt, exp$ms$rt)
  expect_true(is.na(out$alignment$cross_check$engine))
  expect_true(is.na(out$alignment$cross_check$delay))
  expect_false(out$alignment$validated)
  expect_gt(out$alignment$score, 0.9)
  expect_named(out$processing$align_detectors, c("engine", "max_delay", "step"))
})

test_that("align_detectors() with gcalignr records an xcorr cross-check", {
  skip_if_not_installed("GCalignR")
  out <- align_detectors(mk_exp(0.05), engine = "gcalignr")
  expect_equal(out$alignment$cross_check$engine, "xcorr")
  expect_gt(out$alignment$score, 0.9)
})

test_that("align_detectors() defaults to the xcorr engine", {
  expect_equal(.moosaic_default_options()$moosaic.align_engine, "xcorr")
  withr::local_options(moosaic.align_engine = "xcorr")
  expect_equal(align_detectors(mk_exp(0))$alignment$engine, "xcorr")
})

test_that("align_detectors() warns when the engines disagree by more than a scan", {
  skip_if_not_installed("GCalignR")
  exp <- mk_exp(0.05)
  local_mocked_bindings(
    .estimate_delay_gcalignr = \(...) 0.15
  )
  expect_warning(
    align_detectors(exp, engine = "gcalignr"),
    class = "moosaic-warning-engine_disagreement"
  )
})

test_that("align_detectors() falls back to xcorr when GCalignR has too few peaks", {
  skip_if_not_installed("GCalignR")
  exp <- make_synthetic_run(
    n_comp = 1,
    centers = 5,
    widths = 0.04,
    spectra = list(spec(c(40, 41))),
    carbons = 1,
    delay = 0.05
  )
  expect_warning(
    out <- align_detectors(exp, engine = "gcalignr"),
    class = "moosaic-warning-engine_fallback"
  )
  expect_equal(out$alignment$engine, "xcorr")
  expect_true(is.na(out$alignment$cross_check$engine))
  expect_true(is.na(out$alignment$cross_check$delay))
})

test_that("align_detectors() rejects non-experiments", {
  expect_error(align_detectors(list()), class = "moosaic-error-bad_argument")
})

test_that("align_detectors() marks the result as aligned", {
  fid <- list(
    rt = seq(0, 5, length.out = 200),
    intensity = dnorm(seq(0, 5, length.out = 200), 2.5, 0.5) * 100
  )
  ms <- list(
    data = cbind(rt = c(1, 2, 3), mz = 50, intensity = 1),
    rt = c(1, 2, 3),
    tic = c(10, 20, 10),
    metadata = list()
  )
  exp <- .new_gcms_fid_exp(
    ms = ms,
    fid = fid,
    alignment = list(delay = 0, engine = NULL, score = NA, validated = FALSE),
    processing = list()
  )
  out <- suppressWarnings(align_detectors(exp, engine = "xcorr"))
  expect_identical(attr(out, "stage"), "aligned")
})
