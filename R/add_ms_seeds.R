#' Add MS-perceived components to FID-derived initial profiles
#'
#' Components found by `.ms_component_perception()` that no FID-derived column
#' already accounts for are added to `C0`, seeded with their model-ion
#' chromatogram.
#'
#' @param C0 Numeric matrix, scans x columns, from [build_constraints()].
#' @param D Numeric matrix, scans x m/z, with m/z column names.
#' @param perceived Tibble from `.ms_component_perception()`.
#' @param background_col Integer index of the background column in `C0`, or
#'   `NA` when there is none.
#' @param tolerance Numeric; a perceived apex within this many scans of an
#'   existing column apex counts as explained.
#' @param max_seeds Maximum number of columns to add.
#'
#' @return A list with `C0` (the input with added columns, columns max 1,
#'   background column still last), `n_added` (integer) and `seeds` (the added
#'   rows of `perceived`, with their `column` index in the new `C0`).
#'
#' @details Within each existing column's half-maximum span, the perceived
#'   component nearest that column's apex is taken to be the one it models; the
#'   others in the span are unexplained. Unexplained components are added in
#'   order of model-ion intensity. A seed is the model-ion chromatogram,
#'   trimmed to the contiguous region around its apex that stays above 1% of
#'   the apex height.
#'
#' @keywords internal
.add_ms_seeds <- function(
  C0,
  D,
  perceived,
  background_col = NA_integer_,
  tolerance = 1,
  max_seeds = Inf
) {
  has_bg <- !is.na(background_col)
  analyte <- setdiff(seq_len(ncol(C0)), if (has_bg) background_col)
  none <- list(C0 = C0, n_added = 0L, seeds = perceived[0, ])
  if (nrow(perceived) == 0L || max_seeds < 1) {
    return(none)
  }

  explained <- rep(FALSE, nrow(perceived))
  for (k in analyte) {
    col <- C0[, k]
    top <- which.max(col)
    d <- abs(perceived$apex - top)
    explained <- explained | d <= tolerance
    span <- which(col >= 0.5 * max(col))
    inside <- which(perceived$apex >= min(span) & perceived$apex <= max(span))
    if (length(inside) > 0L) {
      explained[inside[which.min(d[inside])]] <- TRUE
    }
  }
  new <- perceived[!explained, ]
  if (nrow(new) == 0L) {
    return(none)
  }

  cols <- match(new$model_ion, as.numeric(colnames(D)))
  strength <- vapply(
    seq_len(nrow(new)),
    \(i) D[round(new$apex[i]), cols[i]],
    numeric(1)
  )
  ord <- order(-strength)[seq_len(min(nrow(new), max_seeds))]

  seeds <- vapply(
    ord,
    \(i) {
      x <- pmax(D[, cols[i]], 0)
      a <- round(new$apex[i])
      low <- x < 0.01 * x[a]
      left <- max(c(0L, which(low[seq_len(a)])))
      right <- min(c(length(x) + 1L, a - 1L + which(low[a:length(x)])))
      s <- numeric(length(x))
      s[(left + 1L):(right - 1L)] <- x[(left + 1L):(right - 1L)]
      s / max(s)
    },
    numeric(nrow(C0))
  )
  seeds <- matrix(seeds, nrow(C0))
  out <- cbind(C0[, analyte, drop = FALSE], seeds)
  if (has_bg) {
    out <- cbind(out, C0[, background_col])
  }
  added <- new[ord, ]
  added$column <- length(analyte) + seq_len(nrow(added))
  list(C0 = out, n_added = ncol(seeds), seeds = added)
}
