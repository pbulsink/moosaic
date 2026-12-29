#' Default moosaic options
#'
#' Single source of all moosaic configuration defaults.
#'
#' @return A named list of defaults (not assigned to `options()`).
#' @keywords internal
#' @examples
#' .moosaic_default_options()
#' @export
.moosaic_default_options <- function() {
  list(
    # Library and search
    moosaic.library_path = NULL,
    moosaic.search_function = "identity",
    moosaic.search_hits = 10L,
    moosaic.search_threads = 1L,
    moosaic.ri_column_type = "semi-standard non-polar",
    moosaic.min_match_factor = 600,
    moosaic.ri_calibration_path = NULL,
    moosaic.ri_extrapolate = FALSE,
    # Matrix building
    moosaic.mz_min = 35,
    moosaic.mz_max = 500,
    moosaic.mz_bin = 1,
    # Alignment
    moosaic.align_engine = "xcorr",
    moosaic.max_delay = 0.2,
    moosaic.align_step = 0.001,
    # FID processing
    moosaic.fid_smooth_window = 7L,
    moosaic.fid_baseline_method = "rolling_min",
    moosaic.fid_integration_method = "vertical_drop",
    moosaic.peak_min_height_snr = 5,
    # Windows
    moosaic.window_padding = 0.02,
    moosaic.window_merge_gap = 0.01,
    moosaic.window_max_width = 0.5,
    moosaic.window_max_peaks = 4L,
    moosaic.min_scans_per_window = 8L,
    moosaic.window_split_extra = 0L,
    moosaic.duplicate_merge_gap = 0.05,
    # Rank estimation
    moosaic.rank_methods = c("fid", "svd", "bic", "pfr", "pa"),
    moosaic.rank_max = 6L,
    moosaic.svd_var_threshold = 0.99,
    moosaic.pfr_cutoff = 0.95,
    moosaic.pa_iterations = 50L,
    # MS-driven component perception
    moosaic.peak_detection_signals = "fid-only",
    moosaic.ms_perception_snr = 10,
    moosaic.ms_perception_min_ions = 3L,
    moosaic.ms_perception_tolerance = 1.5,
    moosaic.ms_perception_min_shape = 0.7,
    moosaic.ms_perception_max_seeds = 3L,
    # ALS
    moosaic.background_component = TRUE,
    moosaic.als_maxiter = 100L,
    moosaic.als_thresh = 0.001,
    moosaic.als_unimodal = TRUE,
    # RI and element penalties
    moosaic.ri_grace = 10,
    moosaic.ri_penalty_per_unit = 1,
    moosaic.element_penalties = c(
      N = 50,
      S = 50,
      Cl = 100,
      Br = 100,
      Si = 25,
      P = 100
    ),
    moosaic.allowed_elements = c("C", "H", "O", "N", "S"),
    moosaic.disallowed_element_penalty = 100,
    # Quantification
    moosaic.quant_style = "internal",
    moosaic.calibration_table = NULL
  )
}
