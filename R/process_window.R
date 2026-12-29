#' Deconvolve one window
#'
#' Extracts the window's MS matrix and FID, estimates the rank, builds FID
#' constraints, fits by MCR-ALS and assembles components.
#'
#' @param window A one-row data frame such as a row of [detect_fid_windows()],
#'   or a list with `start_rt`, `end_rt` and optional `window_id` and
#'   `has_shoulder`. When `has_shoulder` is `TRUE`, [estimate_rank()] always runs
#'   parallel analysis, since an unresolved shoulder is easily outvoted by
#'   the cheaper rank methods.
#' @param exp A `gcms_fid_exp` object, ideally after [align_detectors()].
#' @param fid_integration `"vertical_drop"` (integrate the original FID
#'   between resolved boundaries down to zero, sharing unresolved peaks by
#'   fitted profiles) or `"als_share"` (legacy scan-share integration within
#'   the window's ownership core). `NULL` uses `moosaic.fid_integration_method`.
#'
#' @return A list of `moosaic_component` objects. A flat background component
#'   is added last when `moosaic.background_component` is `TRUE`. Windows too
#'   degenerate to fit yield an empty list instead of an error: no MS signal
#'   inside the `moosaic.mz_min`/`moosaic.mz_max` range (message of class
#'   `no_signal`), or fewer scans or m/z columns than the rank the fit needs
#'   (class `degenerate_window`; `ALS::als()` cannot handle the exact-zero
#'   residuals such fits produce).
#'
#' @details The number of FID-seeded columns is capped at the number of
#'   resolvable FID peaks (`.rank_fid()`), plus one when the window has a
#'   flagged shoulder, plus `moosaic.window_split_extra` (default 0). This
#'   stops the FID being cut at arbitrary midpoints to reach a high rank vote,
#'   which produced same-compound duplicates. Set the option to `NULL` to
#'   restore the uncapped behaviour.
#'
#'   When `moosaic.peak_detection_signals` is `"both"`, components are
#'   also perceived from co-apexing ion chromatograms
#'   (`.ms_component_perception()`). Those not explained by an FID-derived
#'   column are added as extra ALS columns seeded with their model-ion
#'   chromatogram (`.add_ms_seeds()`, at most
#'   `moosaic.ms_perception_max_seeds`), and their spectra are taken from the
#'   model-ion peak shape (`.model_peak_spectrum()`). Their FID area is
#'   apportioned by ALS scan shares like any other component. With
#'   `"fid-only"` (default) only FID-derived columns are fitted.
#'
#'   Vertical-drop areas use the whole resolved FID peak even when its bounds
#'   extend beyond the fitting interval. No valley-connecting baseline or
#'   tangent skim is subtracted. Any instrument baseline offset or drift must
#'   be corrected separately. [deconvolve_run()] assigns areas after all
#'   windows are fitted so unresolved components across cores share area once.
#'
#' @examples
#' \dontrun{
#' process_window(list(start_rt = 5, end_rt = 5.2), exp)
#' }
#'
#' @export
process_window <- function(window, exp, fid_integration = NULL) {
  call <- rlang::current_env()
  fid_integration <- .fid_integration_method(fid_integration, call = call)
  if (!is_gcms_fid_exp(exp)) {
    .moosaic_abort(
      "{.arg exp} must be a {.cls gcms_fid_exp} object.",
      class = "bad_argument",
      call = call
    )
  }
  bg <- isTRUE(.get_moosaic_option("background_component"))
  signals <- .get_moosaic_option("peak_detection_signals")
  if (!identical(signals, "both") && !identical(signals, "fid-only")) {
    .moosaic_abort(
      "{.fn process_window}: option {.code moosaic.peak_detection_signals} must be {.val both} or {.val fid-only}.",
      class = "bad_option",
      call = call
    )
  }
  mm <- extract_ms_matrix(exp, window)
  fid_det <- .extract_fid_window(exp, window, call = call)
  if (ncol(mm$D) < 1L) {
    w <- .parse_window(window, call = call)
    .moosaic_inform(
      "{.fn process_window}: window {w$window_id} ({w$start_rt}-{w$end_rt} min) has no MS signal inside the m/z range; skipping.",
      class = "no_signal"
    )
    return(list())
  }
  # Degenerate windows (fewer scans, m/z or numerical rank than the rank the
  # fit needs) make ALS hit exact-zero residuals, which ALS::als() cannot
  # handle (division by a zero RSS gives NaN in its convergence test).
  rank_min <- 1L + bg
  if (min(dim(mm$D)) < rank_min || qr(mm$D)$rank < rank_min) {
    w <- .parse_window(window, call = call)
    .moosaic_inform(
      "{.fn process_window}: window {w$window_id} ({w$start_rt}-{w$end_rt} min) is degenerate ({nrow(mm$D)} scans x {ncol(mm$D)} m/z, matrix rank {qr(mm$D)$rank}) for rank {rank_min}; skipping.",
      class = "degenerate_window"
    )
    return(list())
  }
  rk <- estimate_rank(
    mm$D,
    fid_det,
    force_pa = isTRUE(window[["has_shoulder"]])
  )
  # The background column also needs a degree of freedom in tiny windows
  limit <- min(dim(mm$D)) - bg
  rank <- max(1L, min(rk$rank, limit, .fid_rank_cap(fid_det, window, call)))
  cons <- build_constraints(fid_det, rank, background = bg)
  seeds <- NULL
  if (signals == "both" && rank < limit) {
    perceived <- .ms_component_perception(
      mm$D,
      mm$rt,
      min_ions = .get_moosaic_option("ms_perception_min_ions"),
      snr = .get_moosaic_option("ms_perception_snr"),
      tolerance = .get_moosaic_option("ms_perception_tolerance"),
      min_shape = .get_moosaic_option("ms_perception_min_shape"),
      call = call
    )
    seeded <- .add_ms_seeds(
      cons$C0,
      mm$D,
      perceived,
      background_col = cons$background_col,
      tolerance = .get_moosaic_option("ms_perception_tolerance"),
      max_seeds = min(
        .get_moosaic_option("ms_perception_max_seeds"),
        limit - rank
      )
    )
    cons$C0 <- seeded$C0
    rank <- rank + seeded$n_added
    seeds <- seeded$seeds
  }
  fit <- fit_window(mm$D, rank, cons$C0, background = bg)
  # ALS blends a trace seed with its neighbours; take its spectrum from the
  # model-ion peak shape instead (AMDIS-style), at the ALS spectrum's scale.
  for (i in seq_len(NROW(seeds))) {
    k <- seeds$column[i]
    s <- .model_peak_spectrum(
      mm$D,
      seeds$apex[i],
      seeds$model_ion[i],
      call = call
    )
    fit$spectra[, k] <- s * max(fit$spectra[, k])
  }
  fid_raw <- .extract_fid_window(exp, window, raw = TRUE, call = call)
  components <- .build_components(
    fit,
    fid_raw,
    window,
    background = bg,
    call = call
  )
  if (fid_integration == "vertical_drop") {
    components <- .integrate_fid_components(components, exp$fid, call = call)
  }
  components
}

# Upper bound on FID-seeded columns: resolvable FID peaks, one more for a
# flagged shoulder, plus `moosaic.window_split_extra`. NULL disables the cap.
.fid_rank_cap <- function(fid_det, window, call = rlang::caller_env()) {
  extra <- .get_moosaic_option("window_split_extra")
  if (is.null(extra)) {
    return(Inf)
  }
  peaks <- .rank_fid(fid_det, call = call)
  if (is.na(peaks)) {
    return(Inf)
  }
  max(1L, peaks) + isTRUE(window[["has_shoulder"]]) + as.integer(extra)
}
