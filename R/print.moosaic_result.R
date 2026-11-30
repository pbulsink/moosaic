#' Print a moosaic_result object
#'
#' @param x A `moosaic_result` object, at any stage of the pipeline.
#' @param ... Additional arguments (unused).
#'
#' @return Invisibly, x.
#'
#' @details The header reflects the furthest completed pipeline stage, tracked
#'   in the `stage` attribute: `deconvolved` (after [deconvolve_run()]),
#'   `identified` (after [identify_components()]), `quantified` (after
#'   [quantify()]) and `summarised` (after [summarize_report()]). Later stages
#'   add their own section of headline numbers.
#'
#' @keywords internal
#' @export
print.moosaic_result <- function(x, ...) {
  stage <- attr(x, "stage") %||% .infer_result_stage(x)
  cat(cli::rule(left = paste0("moosaic result (", stage, ")")), "\n", sep = "")

  comps <- x$components %||% list()
  n_comp <- length(comps)
  n_bg <- sum(vapply(comps, \(c) isTRUE(c$is_background), logical(1)))
  cat("Components:   ", n_comp, " (", n_bg, " background)\n", sep = "")
  n_windows <- if (is.null(x$windows)) NA_integer_ else nrow(x$windows)
  if (!is.na(n_windows)) {
    cat("Windows:      ", n_windows, "\n", sep = "")
  }

  if (!is.null(x$identifications)) {
    ids <- x$identifications
    analyte <- n_comp - n_bg
    named <- sum(vapply(
      comps,
      \(c) !is.null(c$name) && !is.na(c$name),
      logical(1)
    ))
    good <- 0L
    if (nrow(ids) > 0L && all(c("final_rank", "final") %in% names(ids))) {
      best <- ids[ids$final_rank == 1L, , drop = FALSE]
      good <- sum(best$final >= 800, na.rm = TRUE)
    }
    cat(
      "Identified:   ",
      named,
      " of ",
      analyte,
      " analyte component(s); ",
      good,
      " with score >= 800\n",
      sep = ""
    )
  }

  if (!is.null(x$peaks)) {
    peaks <- x$peaks
    cat("Peaks:        ", nrow(peaks), "\n", sep = "")
    cat(
      "Quantified:   total ",
      signif(sum(peaks$wt_pct, na.rm = TRUE), 4),
      " wt% (",
      x$quant$style %||% "unknown",
      " style)\n",
      sep = ""
    )
    ref <- x$quant$reference_peak
    if (!is.null(ref) && !is.na(ref)) {
      cat("Reference:    ", ref, "\n", sep = "")
    }
  }

  if (!is.null(x$summary)) {
    totals <- x$summary$totals
    cat(
      "GC recovery:  ",
      signif(totals$gc_recovery, 4),
      " wt% (total ",
      signif(totals$total, 4),
      " wt%)\n",
      sep = ""
    )
  }
  invisible(x)
}

#' Infer the pipeline stage of a moosaic_result from its contents
#'
#' @param x A `moosaic_result` object.
#'
#' @return A single string: `"summarised"`, `"quantified"`, `"identified"` or
#'   `"deconvolved"`.
#'
#' @keywords internal
.infer_result_stage <- function(x) {
  if (!is.null(x$summary)) {
    return("summarised")
  }
  if (!is.null(x$peaks)) {
    return("quantified")
  }
  if (!is.null(x$identifications)) {
    return("identified")
  }
  "deconvolved"
}
