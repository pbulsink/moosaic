#' Specify a response calibration table
#'
#' Sets `moosaic.calibration_table` so that [quantify()] and
#' [process_sample()] use an external, compound-type-matched calibration by
#' default. Validates the file by parsing it with
#' [read_calibration_table()].
#'
#' @param path Character; path to the calibration `.csv` file.
#'
#' @return Invisibly, the new path setting.
#'
#' @examples
#' \dontrun{
#'   specify_calibration_table("caltable.csv")
#' }
#'
#' @export
specify_calibration_table <- function(path) {
  call <- rlang::current_env()
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    .moosaic_abort(
      "Calibration table {.path {path}} does not exist.",
      class = "missing_file",
      call = call
    )
  }
  cal <- read_calibration_table(path)

  set_moosaic_options(calibration_table = cal)
  invisible(getOption("moosaic.calibration_table"))
}
