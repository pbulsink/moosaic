test_that(".model_peak_spectrum() recovers a buried component's spectrum", {
  scan <- 1:40
  a <- exp(-0.5 * ((scan - 18) / 2)^2)
  b <- exp(-0.5 * ((scan - 21) / 2)^2)
  D <- cbind(100 * a + 5 * b, 50 * a, 30 * b, 15 * b)
  colnames(D) <- c(41, 43, 56, 84)
  s <- .model_peak_spectrum(D, apex = 21, model_ion = 56)
  expect_named(s, colnames(D))
  expect_equal(max(s), 1)
  expect_equal(unname(s[c("56", "84")]), c(1, 0.5), tolerance = 1e-6)
  expect_lt(s[["43"]], 0.2 * s[["84"]])
})

test_that(".model_peak_spectrum() removes a linear background", {
  scan <- 1:30
  a <- exp(-0.5 * ((scan - 15) / 2)^2)
  D <- cbind(10 * a + 0.5 * scan, 5 * a + 20)
  colnames(D) <- c(56, 70)
  s <- .model_peak_spectrum(D, apex = 15, model_ion = 56)
  expect_equal(unname(s), c(1, 0.5), tolerance = 0.02)
})

test_that(".model_peak_spectrum() clips negative coefficients to zero", {
  scan <- 1:30
  a <- exp(-0.5 * ((scan - 15) / 2)^2)
  D <- cbind(10 * a, 20 - 5 * a)
  colnames(D) <- c(56, 70)
  s <- .model_peak_spectrum(D, apex = 15, model_ion = 56)
  expect_equal(s[["70"]], 0)
})

test_that(".model_peak_spectrum() rejects an unknown model ion", {
  D <- matrix(1, 10, 2, dimnames = list(NULL, c("41", "43")))
  expect_error(
    .model_peak_spectrum(D, 5, 99),
    class = "moosaic-error-bad_argument"
  )
})
