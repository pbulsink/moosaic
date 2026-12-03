test_that(".report_format_num() gives 3 sig figs with at most 3 decimals", {
  expect_equal(
    .report_format_num(c(16545, 25.2, 0.324, 0.0012)),
    c("16545", "25.2", "0.324", "0.001")
  )
})

test_that(".report_format_num() marks non-zero values below 0.001", {
  expect_equal(.report_format_num(c(0.0005, 0.0001)), c("<0.001", "<0.001"))
})

test_that(".report_format_num() rounds values above 100 to whole numbers", {
  expect_equal(
    .report_format_num(c(100.4, 999.9, 123456.7)),
    c("100", "1000", "123457")
  )
  expect_equal(.report_format_num(69.86), "69.9")
})

test_that(".report_format_num() handles zero, NA and negatives", {
  expect_equal(.report_format_num(0), "0.000")
  expect_equal(.report_format_num(NA_real_), NA_character_)
  expect_equal(.report_format_num(-16545), "-16545")
})
