#' Integrate FID components with vertical drops at resolved peak boundaries
#'
#' @param components List of fitted `moosaic_component` objects.
#' @param fid Original, unsmoothed FID trace with numeric `rt` and `intensity`.
#' @param peaks Resolved peak table with `apex_rt`, `start_rt` and `end_rt`.
#'   `NULL` detects peaks on the whole FID without splitting shoulders.
#' @param call Call environment for errors.
#'
#' @return `components` with updated `area_fid` and `fid_ms_ratio`. Background
#'   components are unchanged.
#'
#' @details Integration uses the original FID sampling grid and a zero
#'   baseline, not a line joining elevated valleys or a tangent skim.
#'   Overlapping resolved intervals share the lowest detection-copy point
#'   between their apexes. Component apexes are assigned to the nearest
#'   resolved apex within a containing interval, or the nearest resolved apex
#'   if none contains them. Only peaks with assigned components are integrated.
#'   Multiple components within a resolved peak share its entire area using
#'   interpolated fitted-profile proportions. At points where every profile
#'   is zero, proportions are interpolated from supported points and extended
#'   constantly at the tails; a wholly unsupported allocation aborts.
#'   Fit ownership cores do not limit the integration interval. The input FID
#'   is never changed; any instrument offset or drift must be corrected
#'   separately before processing.
#'   Automatically detected bounds are refined on a smoothed copy with a
#'   whole-trace morphological opening removed. This envelope is used only
#'   to locate bounds, avoiding broad-peak erosion by the short detection
#'   baseline window; it is never subtracted from integrated intensities.
#'
#' @keywords internal
.integrate_fid_components <- function(
  components,
  fid,
  peaks = NULL,
  call = rlang::caller_env()
) {
  analyte <- which(
    !vapply(components, \(x) isTRUE(x$is_background), logical(1))
  )
  if (length(analyte) == 0L) {
    return(components)
  }
  if (
    !is.list(fid) ||
      !is.numeric(fid$rt) ||
      !is.numeric(fid$intensity) ||
      length(fid$rt) < 2L ||
      length(fid$rt) != length(fid$intensity) ||
      any(!is.finite(fid$rt)) ||
      any(!is.finite(fid$intensity)) ||
      any(diff(fid$rt) <= 0)
  ) {
    .moosaic_abort(
      "{.fn .integrate_fid_components}: {.arg fid} needs equal-length finite numeric vectors and strictly increasing retention times.",
      class = "bad_argument",
      call = call
    )
  }
  detected <- is.null(peaks)
  peaks <- peaks %||% detect_peaks(fid, include_shoulders = FALSE)
  if (nrow(peaks) == 0L) {
    .moosaic_abort(
      "{.fn .integrate_fid_components}: no resolved FID peaks were found for the fitted components.",
      class = "no_fid_peaks",
      call = call
    )
  }
  fields <- c("apex_rt", "start_rt", "end_rt")
  if (
    !all(fields %in% names(peaks)) ||
      !all(vapply(
        peaks[fields],
        \(x) is.numeric(x) && all(is.finite(x)),
        logical(1)
      )) ||
      any(peaks$start_rt > peaks$apex_rt | peaks$end_rt < peaks$apex_rt) ||
      any(peaks$start_rt >= peaks$end_rt) ||
      any(peaks$start_rt < min(fid$rt) | peaks$end_rt > max(fid$rt))
  ) {
    .moosaic_abort(
      "{.fn .integrate_fid_components}: {.arg peaks} must contain finite apexes and positive-width bounds within the FID trace.",
      class = "bad_argument",
      call = call
    )
  }
  peaks <- peaks[order(peaks$apex_rt), ]
  detection <- NULL
  if (detected) {
    smooth <- .smooth_signal(
      fid$intensity,
      .get_moosaic_option("fid_smooth_window")
    )
    width <- 2L * ((length(smooth) - 1L) %/% 2L) + 1L
    envelope <- -.running_min(-.running_min(smooth, width), width)
    detection <- smooth - envelope
    noise <- max(
      .estimate_noise(fid$intensity),
      1e-6 * max(abs(detection), 1e-12)
    )
    for (j in seq_len(nrow(peaks))) {
      apex <- which.min(abs(fid$rt - peaks$apex_rt[j]))
      bounds <- .find_peak_bounds(
        detection,
        apex,
        floor = noise,
        tol = 3 * noise
      )
      peaks$start_rt[j] <- fid$rt[bounds[["start"]]]
      peaks$end_rt[j] <- fid$rt[bounds[["end"]]]
    }
  }
  overlap <- which(
    utils::head(peaks$end_rt, -1L) > utils::tail(peaks$start_rt, -1L)
  )
  if (length(overlap) > 0L) {
    detection <- detection %||%
      .smooth_signal(fid$intensity, .get_moosaic_option("fid_smooth_window"))
    for (j in overlap) {
      between <- which(
        fid$rt >= peaks$apex_rt[j] & fid$rt <= peaks$apex_rt[j + 1L]
      )
      valley <- fid$rt[between[which.min(detection[between])]]
      peaks$end_rt[j] <- valley
      peaks$start_rt[j + 1L] <- valley
    }
  }
  assignment <- vapply(
    analyte,
    function(k) {
      apex <- components[[k]]$rt
      containing <- which(apex >= peaks$start_rt & apex <= peaks$end_rt)
      candidates <- if (length(containing) > 0L) {
        containing
      } else {
        seq_len(nrow(peaks))
      }
      candidates[which.min(abs(peaks$apex_rt[candidates] - apex))]
    },
    integer(1)
  )
  for (j in unique(assignment)) {
    members <- analyte[assignment == j]
    first <- max(1L, findInterval(peaks$start_rt[j], fid$rt))
    last <- min(length(fid$rt), findInterval(peaks$end_rt[j], fid$rt) + 1L)
    local_rt <- fid$rt[first:last]
    rt <- sort(unique(c(
      peaks$start_rt[j],
      local_rt[local_rt > peaks$start_rt[j] & local_rt < peaks$end_rt[j]],
      peaks$end_rt[j]
    )))
    intensity <- stats::approx(local_rt, fid$intensity[first:last], rt)$y
    shares <- matrix(1, length(rt), length(members))
    if (length(members) > 1L) {
      profiles <- vapply(
        members,
        function(k) {
          trace <- components[[k]]$chromatogram
          if (
            length(trace$rt) < 2L ||
              length(trace$rt) != length(trace$intensity) ||
              any(!is.finite(trace$rt)) ||
              any(diff(trace$rt) <= 0) ||
              any(!is.finite(trace$intensity)) ||
              any(trace$intensity < 0)
          ) {
            .moosaic_abort(
              "{.fn .integrate_fid_components}: fitted profiles must be finite, non-negative and have strictly increasing retention times.",
              class = "bad_argument",
              call = call
            )
          }
          stats::approx(trace$rt, trace$intensity, rt, rule = 2)$y
        },
        numeric(length(rt))
      )
      total <- rowSums(profiles)
      supported <- total > 0
      if (!any(supported)) {
        .moosaic_abort(
          "{.fn .integrate_fid_components}: fitted profiles have no signal in FID peak {j}; its area cannot be allocated.",
          class = "fid_allocation",
          call = call
        )
      }
      shares[supported, ] <- profiles[supported, , drop = FALSE] /
        total[supported]
      for (k in seq_along(members)) {
        shares[, k] <- if (sum(supported) == 1L) {
          rep(shares[supported, k], length(rt))
        } else {
          stats::approx(rt[supported], shares[supported, k], rt, rule = 2)$y
        }
      }
    }
    for (k in seq_along(members)) {
      area <- .integrate_trapezoid(rt, intensity * shares[, k], call = call)
      components[[members[k]]]$area_fid <- area
      components[[members[k]]]$fid_ms_ratio <- area /
        components[[members[k]]]$area_ms
    }
  }
  components
}

#' Resolve the configured FID integration method
#'
#' @param method `"vertical_drop"` or `"als_share"`; `NULL` uses
#'   `moosaic.fid_integration_method`.
#' @param call Call environment for errors.
#' @return A single validated method name.
#' @details The default is vertical-drop integration; ALS scan shares retain
#'   the previous core-only integration behaviour.
#' @keywords internal
.fid_integration_method <- function(method = NULL, call = rlang::caller_env()) {
  method <- method %||% .get_moosaic_option("fid_integration_method")
  if (
    !is.character(method) ||
      length(method) != 1L ||
      is.na(method) ||
      !method %in% c("vertical_drop", "als_share")
  ) {
    .moosaic_abort(
      "{.fn .fid_integration_method}: the FID integration method must be {.val vertical_drop} or {.val als_share}.",
      class = "bad_argument",
      call = call
    )
  }
  method
}
