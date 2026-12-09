test_that("print.moosaic_sample() shows the metadata", {
  s <- sample_info(
    "S1",
    sample_name = "Oil",
    project_code = "P9",
    analyst = c("A", "B"),
    density = 0.8,
    methanol_wt_pct = 2,
    water_wt_pct = 1,
    report_date = "2026-02-03"
  )
  out <- capture_output(print(s))
  expect_match(out, "Sample metadata", fixed = TRUE)
  expect_match(out, "S1", fixed = TRUE)
  expect_match(out, "Oil", fixed = TRUE)
  expect_match(out, "A/B", fixed = TRUE)
  expect_match(out, "0.8", fixed = TRUE)
})

test_that("print.moosaic_sample() omits empty optional fields", {
  s <- sample_info("S2")
  out <- capture_output(print(s))
  expect_match(out, "S2", fixed = TRUE)
  expect_false(grepl("Name:", out, fixed = TRUE))
  expect_false(grepl("Project:", out, fixed = TRUE))
  # analyst defaults to the current system user, so Analyst: is shown
  expect_match(out, "Analyst:", fixed = TRUE)
})

test_that("print.moosaic_sample() returns the object invisibly", {
  s <- sample_info("S3")
  expect_invisible(print(s))
})
