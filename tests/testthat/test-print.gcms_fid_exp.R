mk_exp <- function(stage = NULL) {
  fid <- list(
    rt = c(0, 0.001),
    intensity = c(100, 150),
    metadata = list(sample_name = "test_sample")
  )
  ms <- list(
    data = matrix(c(0, 40, 100), nrow = 1, ncol = 3),
    rt = c(0, 0.5),
    tic = c(100, 80),
    metadata = list(sample_name = "test_sample")
  )
  alignment <- if (identical(stage, "aligned")) {
    list(
      delay = 0.0123,
      engine = "xcorr",
      score = 0.95,
      validated = FALSE,
      cross_check = list(engine = NA_character_, delay = NA_real_)
    )
  } else {
    list(delay = 0, engine = NULL, score = NA, validated = FALSE)
  }
  processing <- if (identical(stage, "aligned")) {
    list(align_detectors = list(engine = "xcorr"))
  } else {
    list()
  }
  exp <- .new_gcms_fid_exp(
    ms = ms,
    fid = fid,
    alignment = alignment,
    processing = processing
  )
  if (!is.null(stage)) {
    attr(exp, "stage") <- stage
  }
  exp
}

test_that("print.gcms_fid_exp() prints a raw experiment", {
  out <- capture_output(print(mk_exp()))
  expect_match(out, "GC-FID/MS Experiment \\(raw\\)", fixed = FALSE)
  expect_match(out, "test_sample", fixed = TRUE)
  expect_match(out, "FID points", fixed = TRUE)
  expect_match(out, "MS scans", fixed = TRUE)
})

test_that("print.gcms_fid_exp() reports an aligned experiment", {
  out <- capture_output(print(mk_exp(stage = "aligned")))
  expect_match(out, "GC-FID/MS Experiment \\(aligned\\)", fixed = FALSE)
  expect_match(out, "Alignment:", fixed = TRUE)
  expect_match(out, "xcorr", fixed = TRUE)
})

test_that("print.gcms_fid_exp() returns the object invisibly", {
  exp <- mk_exp()
  expect_invisible(print(exp))
  expect_identical(
    capture_output(res <- print(exp)),
    capture_output(print(exp))
  )
  expect_identical(res, exp)
})
