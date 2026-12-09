# Minimal two-target table: two levels each, one hydrocarbon, one oxygenate.
cal_csv <- c(
  "Target,Synonyms,Type,1000Conc,100Conc,0 Point,1000Resp,100Resp,0R Point,RT,RI,Carbon,Hydrogen,Oxygen",
  "n-heptane,heptane,hydrocarbon,1000,100,0,5000,500,0,3.284,700,7,16,",
  'phenol,,oxygenate,1000,100,0,8000,800,0,14.892,959,6,6,1'
)

test_that("read_calibration_table() returns targets and points tibbles", {
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  cal <- read_calibration_table(f)
  expect_type(cal, "list")
  expect_named(cal, c("targets", "points"))
  expect_s3_class(cal$targets, "tbl_df")
  expect_s3_class(cal$points, "tbl_df")
})

test_that("read_calibration_table() targets carry names, synonyms and metadata", {
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  cal <- read_calibration_table(f)
  expect_true(all(
    c(
      "target",
      "synonyms",
      "type",
      "rt",
      "ri",
      "carbon",
      "hydrogen",
      "oxygen"
    ) %in%
      names(cal$targets)
  ))
  expect_equal(cal$targets$target, c("n-heptane", "phenol"))
  expect_equal(cal$targets$type, c("hydrocarbon", "oxygenate"))
  expect_equal(cal$targets$carbon, c(7L, 6L))
  expect_equal(cal$targets$hydrogen, c(16L, 6L))
  expect_equal(cal$targets$oxygen, c(0L, 1L))
  expect_equal(cal$targets$ri, c(700, 959))
})

test_that("read_calibration_table() reshapes wide level columns to long points", {
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  cal <- read_calibration_table(f)
  expect_true(all(c("target", "level", "conc", "resp") %in% names(cal$points)))
  expect_equal(nrow(cal$points), 4L)
  expect_setequal(cal$points$level, c(100, 1000))
  hept <- cal$points[cal$points$target == "n-heptane", ]
  expect_equal(hept$conc[order(hept$level)], c(100, 1000))
  expect_equal(hept$resp[order(hept$level)], c(500, 5000))
})

test_that("read_calibration_table() excludes zero-concentration and zero-response points", {
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  cal <- read_calibration_table(f)
  expect_false(any(cal$points$conc == 0))
  expect_false(any(cal$points$resp == 0))
  expect_false(anyNA(cal$points$conc))
  expect_false(anyNA(cal$points$resp))
})

test_that("read_calibration_table() points match .fit_calibration() input shape", {
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  cal <- read_calibration_table(f)
  curves <- .fit_calibration(cal$points, "slope")
  expect_equal(nrow(curves), 2L)
  expect_true(all(!is.na(curves$slope)))
  # n-heptane: resp = 5 * conc, so conc = 0.2 * resp
  expect_equal(curves$slope[curves$target == "n-heptane"], 0.2)
})

test_that("read_calibration_table() handles quoted synonyms containing commas", {
  lines <- c(
    "Target,Synonyms,Type,1000Conc,0 Point,1000Resp,0R Point,RT,RI,Carbon,Hydrogen,Oxygen",
    'methylcyclohexane,"cyclohexane, methyl-",hydrocarbon,1000,0,5000,0,3.807,721,7,14,'
  )
  f <- withr::local_tempfile(lines = lines, fileext = ".csv")
  cal <- read_calibration_table(f)
  expect_equal(cal$targets$synonyms, "cyclohexane, methyl-")
})

test_that("read_calibration_table() aborts on a missing file", {
  expect_error(
    read_calibration_table(file.path(tempdir(), "nope.csv")),
    class = "moosaic-error-missing_file"
  )
})

test_that("read_calibration_table() aborts without conc/resp level columns", {
  lines <- c(
    "Target,Type,RT,RI,Carbon,Hydrogen,Oxygen",
    "n-heptane,hydrocarbon,3.284,700,7,16,"
  )
  f <- withr::local_tempfile(lines = lines, fileext = ".csv")
  expect_error(
    read_calibration_table(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that("read_calibration_table() aborts without required target columns", {
  lines <- c(
    "Target,1000Conc,1000Resp",
    "n-heptane,1000,5000"
  )
  f <- withr::local_tempfile(lines = lines, fileext = ".csv")
  expect_error(
    read_calibration_table(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that("read_calibration_table() aborts when Type is not hydrocarbon/oxygenate", {
  lines <- c(
    "Target,Synonyms,Type,1000Conc,1000Resp,RT,RI,Carbon,Hydrogen,Oxygen",
    "n-heptane,,aromatic,1000,5000,3.284,700,7,16,"
  )
  f <- withr::local_tempfile(lines = lines, fileext = ".csv")
  expect_error(
    read_calibration_table(f),
    class = "moosaic-error-bad_calibration"
  )
})

test_that("read_calibration_table() handles the dev/caltable.csv fixture when present", {
  skip_if_not(file.exists(test_path("..", "..", "dev", "caltable.csv")))
  cal <- read_calibration_table(test_path("..", "..", "dev", "caltable.csv"))
  expect_equal(nrow(cal$targets), 16L)
  expect_true(all(cal$targets$type %in% c("hydrocarbon", "oxygenate")))
  expect_true(nrow(cal$points) > 50L)
  # targets table is a drop-in for the built-in calibration_targets columns
  expect_true(all(
    c(
      "target",
      "synonyms",
      "type",
      "rt",
      "ri",
      "carbon",
      "hydrogen",
      "oxygen"
    ) %in%
      names(cal$targets)
  ))
})
