#' Print a gcms_fid_exp object
#'
#' @param x A `gcms_fid_exp` object.
#' @param ... Additional arguments (unused).
#'
#' @return Invisibly, x.
#'
#' @details The header reflects the processing stage: a freshly read experiment
#'   reports "raw", and one passed through [align_detectors()] reports
#'   "aligned" with the estimated detector delay, engine and score.
#'
#' @keywords internal
#' @export
print.gcms_fid_exp <- function(x, ...) {
  stage <- attr(x, "stage") %||% "raw"
  aligned <- identical(stage, "aligned") ||
    isTRUE(!is.null(x$alignment$engine) && !is.na(x$alignment$engine))
  label <- if (aligned) "aligned" else "raw"
  cat(
    cli::rule(left = paste0("GC-FID/MS Experiment (", label, ")")),
    "\n",
    sep = ""
  )
  cat(
    "Sample:       ",
    x$ms$metadata$sample_name %||% "unknown",
    "\n",
    sep = ""
  )
  cat("FID points:   ", length(x$fid$rt), "\n", sep = "")
  cat("MS scans:     ", length(x$ms$rt), "\n", sep = "")
  cat(
    "RT range:     ",
    sprintf("%.2f", min(x$ms$rt)),
    " - ",
    sprintf("%.2f", max(x$ms$rt)),
    " min\n",
    sep = ""
  )
  if (aligned) {
    cat(
      "Alignment:    ",
      sprintf("%.5f", x$alignment$delay),
      " min (",
      x$alignment$engine,
      ", score ",
      signif(x$alignment$score %||% NA_real_, 3),
      ")\n",
      sep = ""
    )
  }
  cat("Processing:   ", length(x$processing), " step(s)\n", sep = "")
  invisible(x)
}
