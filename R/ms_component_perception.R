#' Perceive components from co-apexing ion chromatograms
#'
#' AMDIS-style component perception: every m/z chromatogram in a window is
#' scanned for apexes above its own noise level, and ions whose apexes
#' coincide (within `tolerance` scans) and share a peak shape are grouped into
#' one component.
#'
#' @param D Numeric matrix, scans x m/z, with m/z column names (see
#'   [extract_ms_matrix()]).
#' @param rt Numeric vector of scan retention times, one per row of `D`.
#' @param min_ions Integer; minimum number of ions a group needs to count as a
#'   component.
#' @param snr Numeric; an ion apex must reach `snr` times that ion's noise
#'   (see `.estimate_noise()`).
#' @param tolerance Numeric; maximum apex spread within a group, in scans.
#' @param min_shape Numeric in 0 to 1; minimum correlation between an ion's
#'   profile and the model ion's profile around the apex. Ions shared with a
#'   neighbouring component fail this test and are left out of the group.
#' @param smooth Odd integer; Savitzky-Golay (quadratic) smoothing window in
#'   scans applied to each ion chromatogram before apex detection, so that
#'   scan-to-scan jitter does not scatter co-eluting apexes. Values below 3
#'   disable smoothing.
#' @param call Call environment for errors.
#'
#' @return A tibble with one row per perceived component, ordered by apex:
#'   `apex` (fractional scan index), `rt` (interpolated retention time),
#'   `n_ions`, `model_ion` (the most intense ion in the group, as m/z) and
#'   `ions` (list column of the grouped m/z values).
#'
#' @details Apex positions are refined to a fraction of a scan by parabolic
#'   interpolation. Groups are formed around the most intense unassigned apex
#'   in turn, taking every unassigned apex within `tolerance` scans of it. The
#'   shape test uses the model ion profile over +/- 3 scans of its apex.
#'
#' @keywords internal
.ms_component_perception <- function(
  D,
  rt,
  min_ions = 3L,
  snr = 10,
  tolerance = 1,
  min_shape = 0.9,
  smooth = 5L,
  call = rlang::caller_env()
) {
  if (!is.matrix(D) || !is.numeric(D) || is.null(colnames(D))) {
    .moosaic_abort(
      "{.arg D} must be a numeric matrix with m/z column names.",
      class = "bad_argument",
      call = call
    )
  }
  if (!is.numeric(rt) || length(rt) != nrow(D)) {
    .moosaic_abort(
      "{.arg rt} must have one value per row of {.arg D} ({nrow(D)}).",
      class = "bad_argument",
      call = call
    )
  }
  empty <- tibble::tibble(
    apex = numeric(),
    rt = numeric(),
    n_ions = integer(),
    model_ion = numeric(),
    ions = list()
  )
  mz <- as.numeric(colnames(D))
  n <- nrow(D)

  found <- lapply(seq_len(ncol(D)), \(j) {
    x <- D[, j]
    if (smooth >= 3L && n >= smooth) {
      x <- .smooth_signal(x, smooth, order = 2L, call = call)
    }
    thr <- max(snr * .estimate_noise(x), 0)
    i <- .find_local_maxima(x, thr)
    i <- i[x[i] > 0]
    if (length(i) == 0L) {
      return(NULL)
    }
    den <- x[i - 1L] - 2 * x[i] + x[i + 1L]
    shift <- ifelse(den < 0, 0.5 * (x[i - 1L] - x[i + 1L]) / den, 0)
    data.frame(col = j, scan = i, apex = i + shift, height = x[i])
  })
  pk <- do.call(rbind, found)
  if (is.null(pk) || nrow(pk) == 0L) {
    return(empty)
  }
  # Anchor each group on the strongest unassigned apex (AMDIS model peak)
  pk <- pk[order(-pk$height), ]
  group <- integer(nrow(pk))
  g <- 0L
  for (k in seq_len(nrow(pk))) {
    if (group[k] > 0L) {
      next
    }
    g <- g + 1L
    near <- group == 0L & abs(pk$apex - pk$apex[k]) <= tolerance
    group[near] <- g
  }

  shape_ok <- function(a, b) {
    if (stats::sd(a) == 0 || stats::sd(b) == 0) {
      return(FALSE)
    }
    stats::cor(a, b) >= min_shape
  }

  out <- lapply(split(pk, group), \(grp) {
    grp <- grp[order(-grp$height), ]
    grp <- grp[!duplicated(grp$col), ]
    model <- grp[1, ]
    idx <- max(1L, model$scan - 3L):min(n, model$scan + 3L)
    ref <- D[idx, model$col]
    keep <- vapply(grp$col, \(j) shape_ok(D[idx, j], ref), logical(1))
    keep[1] <- TRUE
    grp <- grp[keep, ]
    if (nrow(grp) < min_ions) {
      return(NULL)
    }
    tibble::tibble(
      apex = model$apex,
      rt = stats::approx(seq_len(n), rt, model$apex, rule = 2)$y,
      n_ions = nrow(grp),
      model_ion = mz[model$col],
      ions = list(mz[grp$col])
    )
  })
  out <- do.call(rbind, out)
  if (is.null(out)) {
    return(empty)
  }
  out[order(out$apex), ]
}
