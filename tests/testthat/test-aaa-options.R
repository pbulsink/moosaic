test_that(".moosaic_default_options() returns a named list with all expected keys", {
  opts <- .moosaic_default_options()
  expect_type(opts, "list")
  expect_named(opts)

  # Check a sample of keys exist
  expected_keys <- c(
    "moosaic.library_path",
    "moosaic.search_function",
    "moosaic.rank_max",
    "moosaic.als_thresh"
  )
  expect_true(all(expected_keys %in% names(opts)))
})

test_that("window splitting and duplicate merging have conservative defaults", {
  opts <- .moosaic_default_options()
  expect_equal(opts$moosaic.window_split_extra, 0L)
  expect_equal(opts$moosaic.duplicate_merge_gap, 0.05)
})

test_that("MS-driven perception is off by default", {
  opts <- .moosaic_default_options()
  expect_equal(opts$moosaic.peak_detection_signals, "fid-only")
  expect_equal(opts$moosaic.ms_perception_snr, 10)
  expect_equal(opts$moosaic.ms_perception_min_ions, 3L)
  expect_equal(opts$moosaic.ms_perception_tolerance, 1.5)
  expect_equal(opts$moosaic.ms_perception_min_shape, 0.7)
  expect_equal(opts$moosaic.ms_perception_max_seeds, 3L)
})
