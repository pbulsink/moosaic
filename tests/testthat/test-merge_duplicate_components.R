dup_comp <- function(id, rt, name, area, window_id = 1L, final = 800) {
  x <- mk_comp(id, rt, c(`94` = 1, `66` = 0.3))
  x$window_id <- window_id
  x$name <- name
  x$area_fid <- area
  x$area_ms <- area / 2
  x$hits <- data.frame(name = name, final = final)
  x
}

dup_result <- function(comps) {
  structure(
    list(components = comps, windows = tibble::tibble(window_id = 1L)),
    class = "moosaic_result"
  )
}

test_that(".merge_duplicate_components() merges same-name neighbours and sums areas", {
  res <- dup_result(list(
    dup_comp("w1_c1", 14.651, "Phenol", 10, final = 700),
    dup_comp("w1_c2", 14.687, "Phenol", 30, final = 857),
    dup_comp("w1_c3", 14.900, "Toluene", 5)
  ))
  out <- .merge_duplicate_components(res, max_gap = 0.05)
  expect_length(out$components, 2L)
  ph <- out$components[[1]]
  expect_equal(ph$id, "w1_c2")
  expect_equal(ph$rt, 14.687)
  expect_equal(ph$area_fid, 40)
  expect_equal(ph$area_ms, 20)
  expect_equal(ph$fid_ms_ratio, 2)
  expect_equal(ph$merged_ids, c("w1_c2", "w1_c1"))
  expect_equal(out$components[[2]]$name, "Toluene")
})

test_that(".merge_duplicate_components() keeps same-name peaks farther apart than max_gap", {
  res <- dup_result(list(
    dup_comp("w1_c1", 14.60, "Phenol", 10),
    dup_comp("w1_c2", 14.70, "Phenol", 30)
  ))
  expect_length(.merge_duplicate_components(res, 0.05)$components, 2L)
})

test_that(".merge_duplicate_components() chains through a run of duplicates", {
  res <- dup_result(list(
    dup_comp("w1_c1", 18.417, "Phenol, 2-methyl-", 1),
    dup_comp("w1_c2", 18.453, "Phenol, 2-methyl-", 5),
    dup_comp("w1_c3", 18.480, "Phenol, 2-methyl-", 2)
  ))
  out <- .merge_duplicate_components(res, 0.04)
  expect_length(out$components, 1L)
  expect_equal(out$components[[1]]$area_fid, 8)
})

test_that(".merge_duplicate_components() merges across windows but not background or unnamed", {
  bg <- dup_comp("w1_c9", 14.66, NA_character_, 3)
  bg$is_background <- TRUE
  un1 <- dup_comp("w1_c4", 15.00, NA_character_, 1)
  un2 <- dup_comp("w1_c5", 15.01, NA_character_, 1)
  res <- dup_result(list(
    dup_comp("w1_c1", 14.65, "Phenol", 10),
    bg,
    dup_comp("w2_c1", 14.67, "Phenol", 30, window_id = 2L),
    un1,
    un2
  ))
  out <- .merge_duplicate_components(res, 0.05)
  expect_length(out$components, 4L)
  expect_equal(out$components[[1]]$area_fid, 40)
  expect_true(out$components[[2]]$is_background)
})

test_that(".merge_duplicate_components() does nothing when max_gap is 0", {
  res <- dup_result(list(
    dup_comp("w1_c1", 14.651, "Phenol", 10),
    dup_comp("w1_c2", 14.687, "Phenol", 30)
  ))
  expect_identical(.merge_duplicate_components(res, 0), res)
})
