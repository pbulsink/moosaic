test_that("print.moosaic_result() reports a deconvolved result", {
  comps <- list(
    mk_comp("w1_c1", 1, c(`50` = 1)),
    mk_comp("w1_c2", 2, c(`58` = 1))
  )
  comps[[2]]$is_background <- TRUE
  res <- structure(
    list(components = comps, windows = NULL),
    class = "moosaic_result",
    stage = "deconvolved"
  )
  out <- capture_output(print(res))
  expect_match(out, "moosaic result \\(deconvolved\\)", fixed = FALSE)
  expect_match(out, "Components:", fixed = TRUE)
  expect_match(out, "1 background", fixed = TRUE)
})

test_that("print.moosaic_result() reports an identified result", {
  res <- mk_quantified()
  res$peaks <- NULL
  res$quant <- NULL
  res$summary <- NULL
  attr(res, "stage") <- "identified"
  out <- capture_output(print(res))
  expect_match(out, "moosaic result \\(identified\\)", fixed = FALSE)
  expect_match(out, "Identified:", fixed = TRUE)
})

test_that("print.moosaic_result() reports a quantified result", {
  res <- mk_quantified()
  res$summary <- NULL
  attr(res, "stage") <- "quantified"
  out <- capture_output(print(res))
  expect_match(out, "moosaic result \\(quantified\\)", fixed = FALSE)
  expect_match(out, "Quantified:", fixed = TRUE)
  expect_match(out, "Peaks:", fixed = TRUE)
})

test_that("print.moosaic_result() reports a summarised result", {
  res <- mk_quantified()
  attr(res, "stage") <- "summarised"
  out <- capture_output(print(res))
  expect_match(out, "moosaic result \\(summarised\\)", fixed = FALSE)
  expect_match(out, "GC recovery:", fixed = TRUE)
})

test_that(".infer_result_stage() recovers the stage from contents", {
  res <- mk_quantified()
  expect_identical(.infer_result_stage(res), "summarised")
  res$summary <- NULL
  expect_identical(.infer_result_stage(res), "quantified")
  res$peaks <- NULL
  expect_identical(.infer_result_stage(res), "identified")
  res$identifications <- NULL
  expect_identical(.infer_result_stage(res), "deconvolved")
})

test_that("print.moosaic_result() infers stage when attribute is absent", {
  res <- mk_quantified()
  attr(res, "stage") <- NULL
  out <- capture_output(print(res))
  expect_match(out, "moosaic result \\(summarised\\)", fixed = FALSE)
})

test_that("print.moosaic_result() reports the window count when present", {
  res <- mk_quantified()
  res$windows <- tibble::tibble(window_id = 1:3)
  out <- capture_output(print(res))
  expect_match(out, "Windows:      3", fixed = TRUE)
})
