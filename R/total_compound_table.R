#' Total compound table
#'
#' @param x A `moosaic_result` after [quantify()].
#'
#' @return A tibble with one row per peak and columns `Peak No.`,
#'   `Compound Name`, `Retention Time` (text, minutes, 3 decimal places),
#'   `Compound Formula`, `Compound Molar Mass` (text, 1 decimal place),
#'   `Area (FID)` (text, 3
#'   significant figures with at most 3 decimals), `Amount (ug/mL)` (text,
#'   same format),
#'   `Target or Relative`, `MS Match Score`, `Area (MS)`, `FID/MS Ratio`,
#'   `Rank Confidence`, `RI Delta` (observed minus library) and `Final Score`
#'   (match factor less RI and element penalties). Scores are `NA` for
#'   unidentified peaks.
#'
#' @examples
#' \dontrun{
#' total_compound_table(quantify(identified, sample_info("S1")))
#' }
#'
#' @export
total_compound_table <- function(x) {
  .require_quantified(x)
  p <- x$peaks
  tibble::tibble(
    `Peak No.` = seq_len(nrow(p)),
    `Compound Name` = p$name,
    `Retention Time` = sprintf("%.3f", p$rt),
    `Compound Formula` = p$formula,
    `Compound Molar Mass` = sprintf("%.1f", p$mw),
    `Area (FID)` = .report_format_num(p$area),
    `Amount (ug/mL)` = .report_format_num(p$amount_ug_ml),
    `Target or Relative` = p$quant_basis,
    `MS Match Score` = p$score,
    `Area (MS)` = p$area_ms,
    `FID/MS Ratio` = p$fid_ms_ratio,
    `Rank Confidence` = p$rank_confidence,
    `RI Delta` = p$ri_delta,
    `Final Score` = p$final_score
  )
}
