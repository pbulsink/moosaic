drop_components <- function(rt, profiles, apexes) {
  lapply(seq_along(apexes), function(k) {
    list(
      rt = apexes[k],
      chromatogram = list(rt = rt, intensity = profiles[, k]),
      area_ms = 2,
      is_background = FALSE
    )
  })
}

test_that(".integrate_fid_components() drops from elevated valleys to zero", {
  fid <- list(rt = 0:6, intensity = c(8, 3, 10, 4, 8, 2, 6))
  peaks <- tibble::tibble(
    apex_rt = c(2, 4),
    start_rt = c(1, 3),
    end_rt = c(3, 5)
  )
  comps <- drop_components(0:6, cbind(rep(1, 7), rep(3, 7)), c(2, 4))
  out <- .integrate_fid_components(comps, fid, peaks)
  expect_equal(vapply(out, \(x) x$area_fid, 1), c(13.5, 11))
  expect_equal(vapply(out, \(x) x$fid_ms_ratio, 1), c(6.75, 5.5))
  expect_equal(sum(vapply(out, \(x) x$area_fid, 1)), 24.5)
  expect_identical(fid$intensity, c(8, 3, 10, 4, 8, 2, 6))
})

test_that(".integrate_fid_components() uses original FID points and interpolated boundaries", {
  fid <- list(rt = 0:4, intensity = c(0, 4, 20, 4, 0))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 0.5, end_rt = 3.5)
  comps <- drop_components(c(1, 3), matrix(1, 2, 1), 2)
  out <- .integrate_fid_components(comps, fid, peaks)
  expect_equal(out[[1]]$area_fid, 27)
})

test_that(".integrate_fid_components() shares an unresolved peak without losing zero-profile tails", {
  fid <- list(rt = 0:4, intensity = c(2, 4, 10, 4, 2))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 0, end_rt = 4)
  profiles <- cbind(c(0, 1, 1, 1, 0), c(0, 3, 3, 3, 0))
  comps <- drop_components(0:4, profiles, c(1.8, 2.2))
  out <- .integrate_fid_components(comps, fid, peaks)
  expect_equal(vapply(out, \(x) x$area_fid, 1), c(5, 15))
  expect_equal(sum(vapply(out, \(x) x$area_fid, 1)), 20)
})

test_that(".integrate_fid_components() excludes background and handles empty components", {
  fid <- list(rt = 0:4, intensity = c(0, 4, 10, 4, 0))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 0, end_rt = 4)
  comps <- drop_components(0:4, matrix(1, 5, 1), 2)
  bg <- list(is_background = TRUE, area_fid = NA_real_, fid_ms_ratio = NA_real_)
  out <- .integrate_fid_components(c(comps, list(bg)), fid, peaks)
  expect_equal(out[[1]]$area_fid, 18)
  expect_identical(out[[2]], bg)
  expect_identical(.integrate_fid_components(list(bg), fid), list(bg))
  expect_identical(.integrate_fid_components(list(), fid), list())
})

test_that(".integrate_fid_components() rejects invalid traces and unallocatable profiles", {
  fid <- list(rt = 0:4, intensity = c(0, 4, 10, 4, 0))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 0, end_rt = 4)
  comps <- drop_components(0:4, matrix(0, 5, 2), c(1.8, 2.2))
  expect_error(
    .integrate_fid_components(comps, fid, peaks),
    class = "moosaic-error-fid_allocation"
  )
  for (bad in list(
    list(rt = c(0, 0), intensity = c(1, 2)),
    list(rt = 0:4, intensity = c(0, NA, 10, 4, 0)),
    list(rt = 0:4, intensity = 1)
  )) {
    expect_error(
      .integrate_fid_components(comps, bad, peaks),
      class = "moosaic-error-bad_argument"
    )
  }
  expect_error(
    .integrate_fid_components(comps, fid, peaks[FALSE, ]),
    class = "moosaic-error-no_fid_peaks"
  )
})

test_that(".integrate_fid_components() detects resolved valleys on a synthetic trace", {
  rt <- seq(0, 1, by = 0.001)
  fid <- list(
    rt = rt,
    intensity = 100 * dnorm(rt, 0.4, 0.06) + 80 * dnorm(rt, 0.6, 0.06)
  )
  peaks <- detect_peaks(fid, include_shoulders = FALSE)
  expect_equal(nrow(peaks), 2L)
  profiles <- cbind(dnorm(rt, 0.4, 0.06), dnorm(rt, 0.6, 0.06))
  out <- .integrate_fid_components(
    drop_components(rt, profiles, c(0.4, 0.6)),
    fid
  )
  expect_equal(
    sum(vapply(out, \(x) x$area_fid, 1)),
    180,
    tolerance = 0.001
  )
})

test_that(".integrate_fid_components() partitions overlapping bounds at the shared valley", {
  rt <- seq(0, 1, by = 0.001)
  fid <- list(
    rt = rt,
    intensity = 100 * dnorm(rt, 0.4, 0.04) + 100 * dnorm(rt, 0.6, 0.04)
  )
  peaks <- tibble::tibble(
    apex_rt = c(0.4, 0.6),
    start_rt = c(0.2, 0.45),
    end_rt = c(0.55, 0.8)
  )
  comps <- drop_components(rt, matrix(1, length(rt), 2), c(0.4, 0.6))
  out <- .integrate_fid_components(comps, fid, peaks)
  inside <- rt >= 0.2 & rt <= 0.8
  area <- .integrate_trapezoid(rt[inside], fid$intensity[inside])
  expect_equal(
    vapply(out, \(x) x$area_fid, 1),
    rep(area / 2, 2),
    tolerance = 1e-8
  )
})

test_that(".integrate_fid_components() extends a single supported share to both tails", {
  fid <- list(rt = 0:2, intensity = c(2, 4, 2))
  peaks <- tibble::tibble(apex_rt = 1, start_rt = 0, end_rt = 2)
  comps <- drop_components(0:2, cbind(c(0, 1, 0), c(0, 3, 0)), c(0.8, 1.2))
  out <- .integrate_fid_components(comps, fid, peaks)
  expect_equal(vapply(out, \(x) x$area_fid, 1), c(1.5, 4.5))
})

test_that(".integrate_fid_components() rejects invalid bounds and fitted profiles", {
  fid <- list(rt = 0:4, intensity = c(0, 4, 10, 4, 0))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 0, end_rt = 4)
  comps <- drop_components(0:4, matrix(1, 5, 2), c(1.8, 2.2))
  for (bad in list(
    peaks["apex_rt"],
    tibble::tibble(apex_rt = NA_real_, start_rt = 0, end_rt = 4),
    tibble::tibble(apex_rt = 2, start_rt = 3, end_rt = 4),
    tibble::tibble(apex_rt = 2, start_rt = 2, end_rt = 2),
    tibble::tibble(apex_rt = 2, start_rt = -1, end_rt = 4)
  )) {
    expect_error(
      .integrate_fid_components(comps, fid, bad),
      class = "moosaic-error-bad_argument"
    )
  }
  for (bad in list(
    list(rt = 1, intensity = 1),
    list(rt = 0:4, intensity = 1),
    list(rt = c(0, 0), intensity = c(1, 1)),
    list(rt = c(0, Inf), intensity = c(1, 1)),
    list(rt = 0:4, intensity = c(1, NA, 1, 1, 1)),
    list(rt = 0:4, intensity = c(1, -1, 1, 1, 1))
  )) {
    comps[[1]]$chromatogram <- bad
    expect_error(
      .integrate_fid_components(comps, fid, peaks),
      class = "moosaic-error-bad_argument"
    )
  }
})

test_that(".integrate_fid_components() assigns an outlying apex to the nearest resolved peak", {
  fid <- list(rt = 0:4, intensity = c(0, 4, 10, 4, 0))
  peaks <- tibble::tibble(apex_rt = 2, start_rt = 1, end_rt = 3)
  comps <- drop_components(0:4, matrix(1, 5, 1), 0.9)
  expect_equal(.integrate_fid_components(comps, fid, peaks)[[1]]$area_fid, 14)
})

test_that(".fid_integration_method() validates explicit and configured methods", {
  withr::local_options(moosaic.fid_integration_method = "vertical_drop")
  expect_identical(.fid_integration_method(), "vertical_drop")
  expect_identical(.fid_integration_method("als_share"), "als_share")
  for (bad in list(
    "skim",
    NA_character_,
    1,
    character(),
    c("vertical_drop", "als_share")
  )) {
    expect_error(
      .fid_integration_method(bad),
      class = "moosaic-error-bad_argument"
    )
  }
  withr::local_options(moosaic.fid_integration_method = "skim")
  expect_error(.fid_integration_method(), class = "moosaic-error-bad_argument")
})

test_that(".integrate_fid_components() conserves a real FID region across an elevated valley", {
  path <- test_path("fixtures", "real_run", "FID1A.ch")
  skip_if_not(file.exists(path))
  fid <- .standardize_fid(chromConverter::read_chemstation_ch(
    path,
    scale = TRUE
  ))
  inside <- fid$rt >= 14.4 & fid$rt <= 15.2
  fid <- list(rt = fid$rt[inside], intensity = fid$intensity[inside])
  peaks <- detect_peaks(fid, include_shoulders = FALSE)
  expect_gte(nrow(peaks), 2L)
  apexes <- sort(peaks$apex_rt[order(peaks$height, decreasing = TRUE)[1:2]])
  between <- which(fid$rt >= apexes[1] & fid$rt <= apexes[2])
  valley <- between[which.min(fid$intensity[between])]
  expect_gt(fid$intensity[valley], 0)
  bounds <- tibble::tibble(
    apex_rt = apexes,
    start_rt = c(min(fid$rt), fid$rt[valley]),
    end_rt = c(fid$rt[valley], max(fid$rt))
  )
  comps <- drop_components(fid$rt, matrix(1, length(fid$rt), 2), apexes)
  out <- .integrate_fid_components(comps, fid, bounds)
  expect_equal(
    vapply(out, \(x) x$area_fid, 1),
    c(
      .integrate_trapezoid(
        fid$rt[seq_len(valley)],
        fid$intensity[seq_len(valley)]
      ),
      .integrate_trapezoid(
        fid$rt[valley:length(fid$rt)],
        fid$intensity[valley:length(fid$rt)]
      )
    ),
    tolerance = 1e-10
  )
  expect_equal(
    sum(vapply(out, \(x) x$area_fid, 1)),
    .integrate_trapezoid(fid$rt, fid$intensity),
    tolerance = 1e-10
  )
})
