#' Format a number for report tables
#'
#' @param x A numeric vector.
#'
#' @return A character vector the length of `x`: values of 100 or more are
#'   rounded to whole numbers; smaller values get 3 significant figures with
#'   at most 3 decimal places (e.g. `16545`, `25.2`, `0.324`, `0.001`).
#'   Non-zero values below 0.001 render as `"<0.001"`; `NA` stays `NA`.
#'
#' @keywords internal
.report_format_num <- function(x) {
  vapply(
    x,
    \(v) {
      if (is.na(v)) {
        return(NA_character_)
      }
      if (v == 0) {
        return("0.000")
      }
      if (abs(v) >= 100) {
        return(sprintf("%.0f", v))
      }
      if (abs(v) <= 0.0005) {
        return("<0.001")
      }
      # Decimals for 3 significant figures, capped at 3 (log10 is rounded
      # to absorb float error on exact powers of 10)
      exponent <- floor(round(log10(abs(v)), 6L))
      n <- min(3L, max(3L - max(exponent + 1, 0), 0L))
      sprintf(paste0("%.", n, "f"), v)
    },
    character(1),
    USE.NAMES = FALSE
  )
}
