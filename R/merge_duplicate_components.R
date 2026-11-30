#' Merge same-name duplicate components
#'
#' After identification, neighbouring analyte components that received the
#' same compound name and whose apexes are within `max_gap` minutes of each
#' other are treated as one compound split by the deconvolution.
#'
#' @param result An identified `moosaic_result` (see [identify_components()]).
#' @param max_gap Numeric; maximum retention-time gap (min) between
#'   consecutive same-name apexes for them to merge. `0` disables merging.
#'
#' @return `result` with merged `components`. Each merged component keeps the
#'   identity, spectrum, retention time and hits of its best-scoring member
#'   (highest top `final` score, ties broken by FID area), with `area_fid` and
#'   `area_ms` summed, `fid_ms_ratio` recomputed, and `merged_ids` listing
#'   the member ids (kept member first). Component order is otherwise kept.
#'
#' @details Background and unnamed components never merge. Runs chain: each
#'   apex need only lie within `max_gap` of the previous one with the same
#'   name, so window boundaries do not prevent merging.
#'
#' @keywords internal
.merge_duplicate_components <- function(result, max_gap) {
  comps <- result$components
  if (max_gap <= 0 || length(comps) < 2L) {
    return(result)
  }
  nm <- vapply(comps, \(x) x$name %||% NA_character_, "")
  rt <- vapply(comps, \(x) x$rt, numeric(1))
  bg <- vapply(comps, \(x) isTRUE(x$is_background), logical(1))
  ok <- which(!bg & !is.na(nm))

  group <- seq_along(comps)
  for (n in unique(nm[ok])) {
    idx <- ok[nm[ok] == n]
    idx <- idx[order(rt[idx])]
    for (k in seq_along(idx)[-1]) {
      if (rt[idx[k]] - rt[idx[k - 1L]] <= max_gap) {
        group[idx[k]] <- group[idx[k - 1L]]
      }
    }
  }
  if (!anyDuplicated(group)) {
    return(result)
  }

  score <- vapply(
    comps,
    \(x) {
      h <- x$hits
      if (is.null(h) || NROW(h) == 0L) -Inf else h$final[1]
    },
    numeric(1)
  )
  area <- vapply(comps, \(x) x$area_fid %||% 0, numeric(1))
  keep <- !duplicated(group)
  for (g in unique(group[duplicated(group)])) {
    members <- which(group == g)
    best <- members[order(-score[members], -area[members])][1]
    x <- comps[[best]]
    x$area_fid <- sum(area[members])
    x$area_ms <- sum(vapply(comps[members], \(y) y$area_ms, numeric(1)))
    x$fid_ms_ratio <- x$area_fid / x$area_ms
    x$merged_ids <- c(
      x$id,
      setdiff(
        vapply(comps[members], \(y) y$id, ""),
        x$id
      )
    )
    comps[[members[1]]] <- x
  }
  result$components <- comps[keep]
  result
}
