seed_D <- function() {
  scan <- 1:40
  D <- cbind(
    100 * exp(-0.5 * ((scan - 15) / 2)^2),
    30 * exp(-0.5 * ((scan - 25) / 2)^2)
  )
  colnames(D) <- c(41, 56)
  D
}

perceived <- function(apex, ion) {
  tibble::tibble(
    apex = apex,
    rt = apex,
    n_ions = 3L,
    model_ion = ion,
    ions = as.list(ion)
  )
}

test_that(".add_ms_seeds() appends a model-ion profile for an unmatched component", {
  C0 <- matrix(exp(-0.5 * ((1:40 - 15) / 2)^2), ncol = 1)
  out <- .add_ms_seeds(C0, seed_D(), perceived(c(15, 25), c(41, 56)))
  expect_equal(ncol(out$C0), 2L)
  expect_equal(out$n_added, 1L)
  expect_equal(out$seeds$model_ion, 56)
  expect_equal(out$seeds$column, 2L)
  expect_equal(which.max(out$C0[, 2]), 25L)
  expect_equal(max(out$C0[, 2]), 1)
  expect_true(all(out$C0[1:15, 2] == 0))
})

test_that(".add_ms_seeds() keeps the background column last", {
  C0 <- cbind(exp(-0.5 * ((1:40 - 15) / 2)^2), 1)
  out <- .add_ms_seeds(
    C0,
    seed_D(),
    perceived(25, 56),
    background_col = 2L
  )
  expect_equal(ncol(out$C0), 3L)
  expect_equal(out$C0[, 3], rep(1, 40))
  expect_equal(which.max(out$C0[, 2]), 25L)
})

test_that(".add_ms_seeds() respects max_seeds and the scan tolerance", {
  C0 <- matrix(exp(-0.5 * ((1:40 - 15) / 2)^2), ncol = 1)
  none <- .add_ms_seeds(C0, seed_D(), perceived(16, 41), tolerance = 2)
  expect_equal(none$n_added, 0L)
  expect_equal(nrow(none$seeds), 0L)
  capped <- .add_ms_seeds(
    C0,
    seed_D(),
    perceived(25, 56),
    max_seeds = 0L
  )
  expect_equal(capped$n_added, 0L)
})
