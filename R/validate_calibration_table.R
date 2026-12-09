#' Validate a calibration table object
#'
#' @param cal_table `NULL` or a list with `targets` and `points` tibbles, as
#'   returned by [read_calibration_table()].
#' @param arg Argument name used in error messages.
#' @param call Call environment for errors.
#'
#' @return `cal_table`, invisibly. Aborts with class `moosaic-error-bad_calibration`
#'   when the structure does not match.
#'
#' @keywords internal
.validate_cal_table <- function(
  cal_table,
  arg = "cal_table",
  call = rlang::caller_env()
) {
  if (is.null(cal_table)) {
    return(invisible(NULL))
  }
  bad <- \(why) {
    .moosaic_abort(
      "{.arg {arg}} must be NULL or a calibration table from {.fn read_calibration_table}: {why}.",
      class = "bad_calibration",
      call = call
    )
  }
  if (
    !is.list(cal_table) ||
      !all(c("targets", "points") %in% names(cal_table)) ||
      !is.data.frame(cal_table$targets) ||
      !is.data.frame(cal_table$points)
  ) {
    bad(
      "it must be a list with {.field targets} and {.field points} data frames"
    )
  }
  if (
    !all(c("target", "type") %in% names(cal_table$targets)) ||
      !all(c("target", "conc", "resp") %in% names(cal_table$points))
  ) {
    bad(
      "{.field targets} needs {.field target}/{.field type} and {.field points} needs {.field target}/{.field conc}/{.field resp} columns"
    )
  }
  invisible(cal_table)
}
