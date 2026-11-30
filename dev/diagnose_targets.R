# Per-target diagnostics for the real phenols run (plan step 1).
# For each AMDIS-confirmed target: window coverage, rank votes, components
# near the RT, and spectral similarity to the AMDIS component spectrum.
devtools::load_all(quiet = TRUE)

real_dir <- "tests/testthat/fixtures/real_run"
targets <- data.frame(
  name = c(
    "phenol",
    "2-methylphenol",
    "1-octanol",
    "2-methoxyphenol",
    "ethylphenol"
  ),
  rt = c(14.6992, 18.4643, 19.4954, 19.9791, 22.6577),
  ions = I(list(
    c(94, 66, 65),
    c(108, 107, 79),
    c(56, 43, 41, 55, 70, 84),
    c(109, 124, 81),
    c(107, 77, 122)
  ))
)

exp <- read_experiment(
  file.path(real_dir, "data.ms"),
  file.path(real_dir, "FID1A.ch")
) |>
  align_detectors()
windows <- detect_fid_windows(exp)

cosine <- function(a, b) sum(a * b) / sqrt(sum(a^2) * sum(b^2))

diag_one <- function(i) {
  t <- targets[i, ]
  w <- windows[windows$start_rt <= t$rt & windows$end_rt >= t$rt, ]
  if (nrow(w) == 0L) {
    return(data.frame(
      target = t$name,
      window = NA,
      rank = NA,
      votes = NA,
      n_comp = 0,
      best_dt = NA,
      best_ion_frac = NA
    ))
  }
  w <- w[1, ]
  mm <- extract_ms_matrix(exp, w)
  fid_det <- .extract_fid_window(exp, w)
  rk <- estimate_rank(mm$D, fid_det, force_pa = isTRUE(w$has_shoulder))
  comps <- process_window(w, exp)
  info <- lapply(comps, \(cp) {
    s <- cp$spectrum
    mz <- as.numeric(names(s) %||% rownames(s) %||% mm$mz)
    frac <- sum(s[mz %in% unlist(t$ions)]) / sum(s)
    data.frame(apex = cp$rt, ion_frac = frac)
  }) |>
    do.call(what = rbind)
  best <- which.min(abs(info$apex - t$rt))
  data.frame(
    target = t$name,
    window = w$window_id,
    width = round(w$end_rt - w$start_rt, 3),
    rank = rk$rank,
    votes = paste(unlist(rk$votes), collapse = "/"),
    n_comp = length(comps),
    best_dt = round(info$apex[best] - t$rt, 3),
    best_ion_frac = round(info$ion_frac[best], 3)
  )
}

res <- do.call(rbind, lapply(seq_len(nrow(targets)), diag_one))
res
