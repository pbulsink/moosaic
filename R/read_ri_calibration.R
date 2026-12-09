#' Read an RI calibration file
#'
#' @param path Path to a whitespace-delimited `.CAL` file with no header and
#'   one reference compound per line: `rt RI col3 col4 name` (the name may
#'   contain spaces), or to a `.csv` export with `Time`, `RI` and `Type`
#'   columns.
#'
#' @return A tibble with `rt`, `ri` (numeric) and `name`; `.CAL` files also
#'   carry the numeric `col3` and `col4` columns.
#'
#' @details The format is chosen by file extension: `.csv` files are parsed
#'   by the CSV reader, anything else as a ChemStation `.CAL` file. Blank
#'   lines are ignored in the `.CAL` format. Aborts if the file is missing, a
#'   field is not numeric, or there are fewer than two references. The `.CAL`
#'   format additionally requires `rt` and `ri` to be strictly increasing;
#'   the CSV format may mix an alkane ladder with named targets and is sorted
#'   by retention time.
#'
#' @export
read_ri_calibration <- function(path) {
  call <- rlang::current_env()
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    .moosaic_abort(
      "RI calibration file {.path {path}} does not exist.",
      class = "missing_file",
      call = call
    )
  }
  if (grepl("\\.csv$", path, ignore.case = TRUE)) {
    return(.read_ri_cal_csv(path, call = call))
  }
  lines <- readLines(path, warn = FALSE)
  keep <- which(nzchar(trimws(lines)))
  tokens <- strsplit(trimws(lines[keep]), "[[:space:]]+")
  rows <- lapply(seq_along(tokens), \(i) {
    tk <- tokens[[i]]
    num <- if (length(tk) >= 4L) suppressWarnings(as.numeric(tk[1:4])) else NA
    if (length(tk) < 4L || anyNA(num)) {
      .moosaic_abort(
        "RI calibration line {keep[i]} must start with four numeric fields.",
        class = "bad_calibration",
        call = call
      )
    }
    list(num = num, name = paste(tk[-(1:4)], collapse = " "))
  })
  num <- do.call(rbind, lapply(rows, `[[`, "num"))
  cal <- tibble::tibble(
    rt = num[, 1],
    ri = num[, 2],
    col3 = num[, 3],
    col4 = num[, 4],
    name = vapply(rows, `[[`, "", "name")
  )
  if (nrow(cal) < 2L) {
    .moosaic_abort(
      "RI calibration needs at least 2 reference rows, found {nrow(cal)}.",
      class = "bad_calibration",
      call = call
    )
  }
  if (any(diff(cal$rt) <= 0) || any(diff(cal$ri) <= 0)) {
    .moosaic_abort(
      "RI calibration {.field rt} and {.field ri} must both be strictly increasing.",
      class = "bad_calibration",
      call = call
    )
  }
  cal
}
