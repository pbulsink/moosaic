#' Read a CSV-format RI calibration file
#'
#' Parses the CSV export of a column RI calibration: a header row followed by
#' one reference per row with columns `Carbon`, `Hydrogen`, `Oxygen`, `Time`
#' (retention time, min), `RI` and `Type` (compound name). Extra columns,
#' including a `Curve:` polynomial row embedded in the header, are ignored.
#'
#' @param path Path to the `.csv` file.
#'
#' @return A tibble with `rt` and `ri` (numeric) and `name`.
#'
#' @details Rows with missing or non-numeric `Time` or `RI` are dropped. The
#'   result is sorted by retention time. Aborts when the required columns are
#'   absent, no `Time`/`RI` value is numeric, or fewer than two usable rows
#'   remain.
#'
#' @keywords internal
.read_ri_cal_csv <- function(path, call = rlang::caller_env()) {
  raw <- utils::read.csv(
    path,
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    colClasses = "character",
    na.strings = ""
  )
  nms <- tolower(trimws(names(raw)))
  names(raw) <- nms
  if (!all(c("time", "ri") %in% nms)) {
    .moosaic_abort(
      "RI calibration CSV {.path {path}} needs {.field Time} and {.field RI} columns.",
      class = "bad_calibration",
      call = call
    )
  }
  name_col <- if ("type" %in% nms) "type" else NA_character_
  rt <- suppressWarnings(as.numeric(trimws(raw[["time"]])))
  ri <- suppressWarnings(as.numeric(trimws(raw[["ri"]])))
  if (all(is.na(rt)) || all(is.na(ri))) {
    .moosaic_abort(
      "RI calibration CSV {.path {path}} has no numeric {.field Time} or {.field RI} values.",
      class = "bad_calibration",
      call = call
    )
  }
  keep <- which(!is.na(rt) & !is.na(ri))
  cal <- tibble::tibble(
    rt = rt[keep],
    ri = ri[keep],
    name = if (is.na(name_col)) {
      rep(NA_character_, length(keep))
    } else {
      trimws(raw[[name_col]][keep])
    }
  )
  if (nrow(cal) < 2L) {
    .moosaic_abort(
      "RI calibration CSV {.path {path}} needs at least 2 rows with numeric {.field Time} and {.field RI}, found {nrow(cal)}.",
      class = "bad_calibration",
      call = call
    )
  }
  cal[order(cal$rt), ]
}
