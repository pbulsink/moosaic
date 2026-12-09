#' Read a response calibration table
#'
#' Reads the wide CSV calibration export used by the method: one row per
#' calibration target with `Target`, `Synonyms`, `Type`, `RT`, `RI`, `Carbon`,
#' `Hydrogen`, `Oxygen` columns plus, per concentration level, a `{level}Conc`
#' and `{level}Resp` column pair (e.g. `1000Conc`/`1000Resp`). Zero-level
#' columns may be named `0 Point` and `0R Point`.
#'
#' @param path Path to the `.csv` file.
#'
#' @return A list with two tibbles. `targets` has one row per target:
#'   `target`, `synonyms`, `type` (`"hydrocarbon"` or `"oxygenate"`), `rt`,
#'   `ri`, `carbon`, `hydrogen` and `oxygen`, in the same shape as the
#'   built-in `calibration_targets` table. `points` is the long-form
#'   concentration/response table with `target`, `level`, `conc` and `resp`,
#'   one row per non-zero calibration point, ready for the calibration-curve
#'   fitter used by [quantify()].
#'
#' @details Points with a zero, missing or non-positive concentration or
#'   response are treated as below detection and excluded. Aborts when the
#'   file is missing, required columns are absent, or no `{level}Conc` /
#'   `{level}Resp` column pairs are found.
#'
#' @seealso [quantify()] for how the table is used; the table is passed to
#'   [process_sample()] or [quantify()] as `cal_table`, or registered
#'   session-wide with [specify_calibration_table()].
#'
#' @examples
#' \dontrun{
#' cal <- read_calibration_table("caltable.csv")
#' res <- process_sample("run.ms", "run.ch", info, cal_table = cal)
#' }
#'
#' @export
read_calibration_table <- function(path) {
  call <- rlang::current_env()
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    .moosaic_abort(
      "Calibration table {.path {path}} does not exist.",
      class = "missing_file",
      call = call
    )
  }
  raw <- utils::read.csv(
    path,
    header = TRUE,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = ""
  )
  nms <- names(raw)
  need <- c("Target", "Type", "Carbon", "Hydrogen", "Oxygen")
  if (!all(need %in% nms)) {
    .moosaic_abort(
      "Calibration table {.path {path}} needs {.field {need}} columns.",
      class = "bad_calibration",
      call = call
    )
  }
  get <- \(nm) if (nm %in% nms) raw[[nm]] else rep(NA_character_, nrow(raw))
  # as.integer on a character column reads "" as NA; a trailing empty field
  # therefore becomes NA rather than failing. Empty/NA counts become 0.
  as_int <- \(x) {
    out <- suppressWarnings(as.integer(ifelse(
      is.na(x) | !nzchar(trimws(x)),
      "0",
      x
    )))
    out
  }
  targets <- tibble::tibble(
    target = trimws(raw[["Target"]]),
    synonyms = {
      s <- trimws(get("Synonyms"))
      ifelse(is.na(s) | !nzchar(s), NA_character_, s)
    },
    type = tolower(trimws(raw[["Type"]])),
    rt = suppressWarnings(as.numeric(get("RT"))),
    ri = suppressWarnings(as.numeric(get("RI"))),
    carbon = as_int(get("Carbon")),
    hydrogen = as_int(get("Hydrogen")),
    oxygen = as_int(get("Oxygen"))
  )
  if (anyNA(targets$target) || any(!nzchar(targets$target))) {
    .moosaic_abort(
      "Calibration table {.path {path}} has rows without a {.field Target} name.",
      class = "bad_calibration",
      call = call
    )
  }
  if (
    anyNA(targets$type) || any(!targets$type %in% c("hydrocarbon", "oxygenate"))
  ) {
    .moosaic_abort(
      "Calibration table {.path {path}} {.field Type} must be {.val hydrocarbon} or {.val oxygenate}.",
      class = "bad_calibration",
      call = call
    )
  }

  zero_conc <- which(nms == "0 Point")
  zero_resp <- which(nms == "0R Point")
  conc_cols <- grep("Conc$", nms)
  resp_cols <- grep("Resp$", nms)
  level_of <- \(cols, suffix) {
    suppressWarnings(as.numeric(sub(paste0(suffix, "$"), "", nms[cols])))
  }
  levels <- level_of(conc_cols, "Conc")
  keep_pair <- !is.na(levels)
  conc_cols <- conc_cols[keep_pair]
  levels <- levels[keep_pair]
  resp_match <- match(levels, level_of(resp_cols, "Resp"))
  resp_cols <- resp_cols[resp_match]
  conc_cols <- conc_cols[!is.na(resp_match)]
  levels <- levels[!is.na(resp_match)]
  if (length(conc_cols) == 0L && length(zero_conc) == 0L) {
    .moosaic_abort(
      "Calibration table {.path {path}} has no {.val Conc}/{.val Resp} level column pairs.",
      class = "bad_calibration",
      call = call
    )
  }

  one_level <- \(cc, rc, lvl) {
    tibble::tibble(
      target = targets$target,
      level = lvl,
      conc = suppressWarnings(as.numeric(raw[[cc]])),
      resp = suppressWarnings(as.numeric(raw[[rc]]))
    )
  }
  points <- do.call(
    rbind,
    Map(one_level, conc_cols, resp_cols, levels)
  )
  if (length(zero_conc) && length(zero_resp)) {
    points <- rbind(
      points,
      one_level(zero_conc[1], zero_resp[1], 0)
    )
  }
  points <- tibble::as_tibble(points)
  ok <- !is.na(points$conc) &
    !is.na(points$resp) &
    points$conc > 0 &
    points$resp > 0
  points <- points[ok, ]
  if (nrow(points) == 0L) {
    .moosaic_abort(
      "Calibration table {.path {path}} has no usable calibration points.",
      class = "bad_calibration",
      call = call
    )
  }
  list(targets = targets, points = points)
}
