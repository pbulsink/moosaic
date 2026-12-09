cal_csv <- c(
  "Target,Synonyms,Type,1000Conc,100Conc,0 Point,1000Resp,100Resp,0R Point,RT,RI,Carbon,Hydrogen,Oxygen",
  "n-heptane,heptane,hydrocarbon,1000,100,0,5000,500,0,3.284,700,7,16,",
  'phenol,,oxygenate,1000,100,0,8000,800,0,14.892,959,6,6,1'
)

test_that("specify_calibration_table() sets the option to the parsed table and returns it invisibly", {
  withr::local_options(moosaic.calibration_table = NULL)
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  out <- specify_calibration_table(f)
  opt <- getOption("moosaic.calibration_table")
  expect_named(opt, c("targets", "points"))
  expect_equal(out, opt)
  expect_equal(opt$targets$target, c("n-heptane", "phenol"))
})

test_that("specify_calibration_table() validates by parsing the file", {
  withr::local_options(moosaic.calibration_table = NULL)
  f <- withr::local_tempfile(lines = cal_csv, fileext = ".csv")
  expect_no_error(specify_calibration_table(f))
  bad <- withr::local_tempfile(
    lines = c("Target,Type", "n-heptane,hydrocarbon"),
    fileext = ".csv"
  )
  expect_error(
    specify_calibration_table(bad),
    class = "moosaic-error-bad_calibration"
  )
})

test_that("specify_calibration_table() aborts on a missing file", {
  withr::local_options(moosaic.calibration_table = NULL)
  expect_error(
    specify_calibration_table(file.path(tempdir(), "nope.csv")),
    class = "moosaic-error-missing_file"
  )
})
