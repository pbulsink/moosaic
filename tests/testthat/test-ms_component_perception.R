gauss <- function(scan, mu, sd = 2) exp(-0.5 * ((scan - mu) / sd)^2)

two_comp_D <- function() {
  scan <- 1:40
  a <- gauss(scan, 15)
  b <- gauss(scan, 22)
  D <- cbind(100 * a, 60 * a, 40 * a, 30 * b, 20 * b, 10 * b)
  colnames(D) <- c(41, 43, 57, 56, 70, 84)
  D
}

test_that(".ms_component_perception() finds one component per co-apexing ion group", {
  D <- two_comp_D()
  out <- .ms_component_perception(D, rt = seq_len(40) / 100, min_ions = 3L)
  expect_s3_class(out, "tbl_df")
  expect_equal(nrow(out), 2L)
  expect_equal(out$apex, c(15, 22), tolerance = 0.05)
  expect_equal(out$rt, c(0.15, 0.22), tolerance = 1e-3)
  expect_equal(out$n_ions, c(3L, 3L))
  expect_equal(out$model_ion, c(41, 56))
  expect_setequal(out$ions[[2]], c(56, 70, 84))
})

test_that(".ms_component_perception() drops groups with too few ions", {
  out <- .ms_component_perception(two_comp_D(), seq_len(40), min_ions = 4L)
  expect_equal(nrow(out), 0L)
  expect_named(out, c("apex", "rt", "n_ions", "model_ion", "ions"))
})

test_that(".ms_component_perception() ignores apexes below the noise threshold", {
  set.seed(3907)
  D <- two_comp_D()
  D[, 4:6] <- D[, 4:6] / 1000
  D <- D + matrix(abs(rnorm(length(D), sd = 0.5)), nrow(D))
  out <- .ms_component_perception(D, seq_len(40), min_ions = 3L, snr = 10)
  expect_equal(nrow(out), 1L)
  expect_equal(out$model_ion, 41)
})

test_that(".ms_component_perception() leaves out a co-apexing ion with a different shape", {
  D <- two_comp_D()
  broad <- c(rep(0, 12), 10 * c(0.2, 0.2, 1, 0.2, 0.2), rep(0, 23))
  D <- cbind(D, `91` = broad)
  out <- .ms_component_perception(D, seq_len(40), min_ions = 3L)
  expect_false(91 %in% out$ions[[1]])
})

test_that(".ms_component_perception() validates input", {
  expect_error(
    .ms_component_perception(1:3, 1:3),
    class = "moosaic-error-bad_argument"
  )
  expect_error(
    .ms_component_perception(two_comp_D(), 1:3),
    class = "moosaic-error-bad_argument"
  )
})
