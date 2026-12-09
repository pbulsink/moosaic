csv_lines <- c(
  "Carbon,Hydrogen,Oxygen,Time,RI,Type,,,Curve:,,,,,,",
  "6,14,0,2.209,600,alkane,,,-2.58738E-07,6.3674E-05,-0.006072582,0.290079272,-7.011398097,96.411896,405.8097578",
  "7,16,0,3.284,700,alkane,,,,,,,,,",
  "8,18,0,6.097,800,alkane,,,,,,,,,",
  "10,22,0,16.031,1000,alkane,,,,,,,,,",
  "12,26,0,26.199,1200,alkane,,,,,,,,,",
  "6,6,0,2.779,654,benzene,,,,,,,,,",
  '9,12,0,16.880,1020,"1,2,3-trimethylbenzene",,,,,,,,,',
  "6,6,1,14.892,959,phenol,,,,,,,,,",
  ",,,,,,,,,,,,,,"
)

test_that(".read_ri_cal_csv() parses Time/RI/Type and ignores extra columns", {
  f <- withr::local_tempfile(lines = csv_lines, fileext = ".csv")
  cal <- .read_ri_cal_csv(f)
  expect_s3_class(cal, "tbl_df")
  expect_named(cal, c("rt", "ri", "name"))
  expect_type(cal$rt, "double")
  expect_type(cal$ri, "double")
  expect_type(cal$name, "character")
  expect_equal(nrow(cal), 8L)
  # sorted by rt
  expect_equal(cal$rt, sort(cal$rt))
  expect_equal(cal$ri, c(600, 654, 700, 800, 959, 1000, 1020, 1200))
})

test_that(".read_ri_cal_csv() keeps quoted names containing commas", {
  f <- withr::local_tempfile(lines = csv_lines, fileext = ".csv")
  cal <- .read_ri_cal_csv(f)
  expect_true("1,2,3-trimethylbenzene" %in% cal$name)
  expect_true("phenol" %in% cal$name)
})

test_that(".read_ri_cal_csv() ignores the Curve polynomial in the header row", {
  f <- withr::local_tempfile(lines = csv_lines, fileext = ".csv")
  cal <- .read_ri_cal_csv(f)
  # no coefficient values leak into rt/ri
  expect_true(all(cal$rt > 0))
  expect_true(all(cal$ri >= 379))
  expect_false(any(cal$ri == 96.411896))
})

test_that(".read_ri_cal_csv() drops blank and incomplete rows", {
  f <- withr::local_tempfile(
    lines = c(
      "Carbon,Hydrogen,Oxygen,Time,RI,Type",
      "6,14,0,2.209,600,alkane",
      "7,16,0,3.284,700,alkane",
      ",,,,,",
      "8,18,,,",
      ",,,,"
    ),
    fileext = ".csv"
  )
  cal <- .read_ri_cal_csv(f)
  expect_equal(nrow(cal), 2L)
  expect_equal(cal$ri, c(600, 700))
})

test_that(".read_ri_cal_csv() needs at least two usable rows", {
  f <- withr::local_tempfile(
    lines = c(
      "Carbon,Hydrogen,Oxygen,Time,RI,Type",
      "6,14,0,2.209,600,alkane",
      ",,,,,"
    ),
    fileext = ".csv"
  )
  expect_error(
    .read_ri_cal_csv(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that(".read_ri_cal_csv() aborts when required columns are missing", {
  f <- withr::local_tempfile(
    lines = c("Carbon,Hydrogen,Type", "6,14,alkane", "7,16,alkane"),
    fileext = ".csv"
  )
  expect_error(
    .read_ri_cal_csv(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that(".read_ri_cal_csv() aborts when Time or RI are not numeric", {
  f <- withr::local_tempfile(
    lines = c(
      "Carbon,Hydrogen,Oxygen,Time,RI,Type",
      "6,14,0,fast,600,alkane",
      "7,16,0,3.284,700,alkane"
    ),
    fileext = ".csv"
  )
  expect_error(
    .read_ri_cal_csv(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that("read_ri_calibration() dispatches to the CSV reader by extension", {
  f <- withr::local_tempfile(lines = csv_lines, fileext = ".csv")
  cal <- read_ri_calibration(f)
  expect_s3_class(cal, "tbl_df")
  expect_equal(nrow(cal), 8L)
  expect_equal(cal$rt, sort(cal$rt))
  # .CAL parser would fail on this content, so success implies dispatch
})

test_that("read_ri_calibration() still parses .CAL files after CSV support", {
  f <- withr::local_tempfile(
    lines = c("1.0 100.0 100 100 A", "2.0 200.0 100 100 B"),
    fileext = ".CAL"
  )
  cal <- read_ri_calibration(f)
  expect_named(cal, c("rt", "ri", "col3", "col4", "name"))
  expect_equal(cal$ri, c(100, 200))
})

test_that("read_ri_calibration() accepts a mixed ladder plus target list", {
  f <- withr::local_tempfile(lines = csv_lines, fileext = ".csv")
  cal <- read_ri_calibration(f)
  # rt need not be globally increasing here: interpolation is piecewise per
  # bracket, and .compute_ri() sorts by rt
  expect_true(all(!is.na(cal$rt)))
  expect_true(all(!is.na(cal$ri)))
})

test_that(".read_ri_cal_csv() handles the dev/rical.csv fixture when present", {
  skip_if_not(file.exists(test_path("..", "..", "dev", "rical.csv")))
  cal <- read_ri_calibration(test_path("..", "..", "dev", "rical.csv"))
  expect_true(nrow(cal) >= 20L)
  expect_true(all(c("rt", "ri") %in% names(cal)))
})
