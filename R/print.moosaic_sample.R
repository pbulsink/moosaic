#' Print a moosaic_sample object
#'
#' @param x A `moosaic_sample` object from [sample_info()].
#' @param ... Additional arguments (unused).
#'
#' @return Invisibly, x.
#'
#' @keywords internal
#' @export
print.moosaic_sample <- function(x, ...) {
  cat(cli::rule(left = "Sample metadata"), "\n", sep = "")
  cat("ID:           ", x$sample_id, "\n", sep = "")
  if (nzchar(x$sample_name)) {
    cat("Name:         ", x$sample_name, "\n", sep = "")
  }
  if (nzchar(x$project_code)) {
    cat("Project:      ", x$project_code, "\n", sep = "")
  }
  if (nzchar(x$analyst)) {
    cat("Analyst:      ", x$analyst, "\n", sep = "")
  }
  cat("Density:      ", x$density, " g/mL\n", sep = "")
  cat("Dilution:     ", x$dilution, "\n", sep = "")
  cat("Methanol:     ", x$methanol_wt_pct, " wt%\n", sep = "")
  cat("Water:        ", x$water_wt_pct, " wt%\n", sep = "")
  cat("Report date:  ", format(x$report_date), "\n", sep = "")
  invisible(x)
}
