#' Spectrum of a component from its model-ion peak shape
#'
#' AMDIS-style spectrum extraction: around the apex, every ion chromatogram is
#' regressed on the model-ion profile plus a linear background, and the
#' coefficient on the model profile is that ion's abundance in the component.
#'
#' @param D Numeric matrix, scans x m/z, with m/z column names.
#' @param apex Numeric; apex position as a (fractional) scan index.
#' @param model_ion Numeric; m/z of the model ion (must be a column of `D`).
#' @param half_width Integer; scans either side of the apex to use.
#' @param call Call environment for errors.
#'
#' @return Named numeric vector, one value per column of `D`, non-negative
#'   with a maximum of 1.
#'
#' @details Ions that rise and fall with the model ion receive their share of
#'   abundance; ions from an overlapping component with a shifted apex
#'   correlate poorly with the model shape and fall towards zero, and
#'   constant or sloping signals are absorbed by the background terms.
#'
#' @keywords internal
.model_peak_spectrum <- function(
  D,
  apex,
  model_ion,
  half_width = 4L,
  call = rlang::caller_env()
) {
  col <- match(model_ion, as.numeric(colnames(D)))
  if (is.na(col)) {
    .moosaic_abort(
      "{.arg model_ion} ({model_ion}) is not a column of {.arg D}.",
      class = "bad_argument",
      call = call
    )
  }
  a <- min(max(round(apex), 1L), nrow(D))
  idx <- max(1L, a - half_width):min(nrow(D), a + half_width)
  m <- D[idx, col]
  X <- cbind(m / max(m), 1, seq_along(idx))
  q <- qr(X)
  s <- pmax(qr.coef(q, D[idx, , drop = FALSE])[1, ], 0)
  s[is.na(s)] <- 0
  stats::setNames(s / max(s), colnames(D))
}
