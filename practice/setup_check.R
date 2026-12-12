# =====================================================================
# MUSA 5080 — Setup Check
#
# HOW TO USE:
#   1. Click the "Source" button at the top of this pane
#   2. Read the report that prints below
#   3. Screenshot the whole report and submit it to Canvas
#
# If anything says FAIL, the fix is printed right underneath it.
# =====================================================================

results <- list()

report <- function(label, passed, fix = NULL) {
  tag <- if (passed) "  PASS  " else "  FAIL  "
  cat(sprintf("[%s] %s\n", tag, label))
  if (!passed && !is.null(fix)) cat(sprintf("           -> FIX: %s\n", fix))
  results[[label]] <<- passed
  invisible(passed)
}

cat("\n")
cat("=====================================================\n")
cat("  MUSA 5080 SETUP CHECK\n")
cat("  ", format(Sys.time(), "%Y-%m-%d %H:%M"), "\n")
cat("=====================================================\n\n")


# --- 1. R version ----------------------------------------------------
cat("--- R & RStudio ---\n")

r_ok <- getRversion() >= "4.3.0"
report(
  sprintf("R version %s (need 4.3.0+)", getRversion()),
  r_ok,
  "Install the latest R from cran.r-project.org, then restart RStudio."
)

in_rstudio <- Sys.getenv("RSTUDIO") == "1"
report(
  "Running inside RStudio",
  in_rstudio,
  "Open this file in RStudio Desktop, not the plain R console."
)


# --- 2. Packages -----------------------------------------------------
cat("\n--- Required packages ---\n")

needed <- c("tidyverse", "tidycensus", "sf", "usethis")
missing <- needed[!sapply(needed, requireNamespace, quietly = TRUE)]

report(
  sprintf("Packages installed (%d of %d)", length(needed) - length(missing), length(needed)),
  length(missing) == 0,
  if (length(missing) > 0) {
    sprintf('Run: install.packages(c(%s))',
            paste0('"', missing, '"', collapse = ", "))
  }
)

if (length(missing) > 0) {
  cat(sprintf("           -> Missing: %s\n", paste(missing, collapse = ", ")))
}

# sf is the one most likely to fail on install — check it actually loads
if (!"sf" %in% missing) {
  sf_loads <- tryCatch({
    suppressMessages(library(sf, quietly = TRUE)); TRUE
  }, error = function(e) FALSE)
  report(
    "sf package loads correctly",
    sf_loads,
    "sf installed but won't load. Mac: run 'brew install gdal proj geos' in Terminal. Windows: reinstall sf. Post to Canvas if this persists."
  )
}


# --- 3. Quarto -------------------------------------------------------
cat("\n--- Quarto ---\n")

quarto_path <- Sys.which("quarto")
quarto_found <- nzchar(quarto_path)

quarto_version <- NA
if (quarto_found) {
  quarto_version <- tryCatch(
    system2("quarto", "--version", stdout = TRUE, stderr = FALSE)[1],
    error = function(e) NA
  )
}

report(
  if (quarto_found) sprintf("Quarto found (version %s)", quarto_version) else "Quarto found",
  quarto_found,
  "Install Quarto CLI from quarto.org/docs/get-started, then FULLY QUIT and reopen RStudio."
)


# --- 4. Git ----------------------------------------------------------
cat("\n--- Git ---\n")

git_found <- nzchar(Sys.which("git"))
report(
  "Git installed",
  git_found,
  "Install GitHub Desktop from desktop.github.com — it installs Git for you. Then restart RStudio."
)

cat("  [ MANUAL ] GitHub Desktop signed in?\n")
cat("           -> Open GitHub Desktop > File > Options > Accounts.\n")
cat("           -> Your username should appear there. This is NOT optional.\n")


# --- 5. Census API key -----------------------------------------------
cat("\n--- Census API key ---\n")

key <- Sys.getenv("CENSUS_API_KEY")
key_present <- nzchar(key)

report(
  "CENSUS_API_KEY found in .Renviron",
  key_present,
  "Run usethis::edit_r_environ(), add the line CENSUS_API_KEY=yourkey (no quotes), save, then Session > Restart R."
)

key_shape_ok <- key_present && nchar(key) >= 30 && !grepl("[\"']", key)
if (key_present) {
  report(
    "Key looks correctly formatted",
    key_shape_ok,
    "Key should be ~40 characters with no quotes around it. Re-check your .Renviron line."
  )
  cat(sprintf("           (key ends in ...%s — never share the full key)\n",
              substr(key, nchar(key) - 3, nchar(key))))
}

# Live test — only if everything above is in place
if (key_shape_ok && !"tidycensus" %in% missing) {
  cat("\n  Testing a live Census API call (needs internet, ~10 sec)...\n")
  api_ok <- tryCatch({
    suppressMessages(suppressWarnings(
      tidycensus::get_acs(
        geography = "state", variables = "B01003_001",
        state = "PA", year = 2022, progress_bar = FALSE
      )
    ))
    TRUE
  }, error = function(e) {
    cat(sprintf("           (error: %s)\n", conditionMessage(e)))
    FALSE
  })

  report(
    "Live Census API call succeeded",
    api_ok,
    "Most common cause: you never clicked the ACTIVATION LINK in the email from the Census Bureau. Check your inbox and spam folder."
  )
}


# --- Summary ---------------------------------------------------------
n_pass <- sum(unlist(results))
n_total <- length(results)

cat("\n=====================================================\n")
cat(sprintf("  RESULT: %d of %d automated checks passed\n", n_pass, n_total))
cat("=====================================================\n")

if (n_pass == n_total) {
  cat("\n  You are ready for Friday.\n")
  cat("  Screenshot this report and submit it to Canvas.\n")
  cat("  Don't forget the manual GitHub Desktop sign-in check above.\n\n")
} else {
  cat("\n  Some checks failed. Work through the FIX lines above.\n")
  cat("  Re-run this script (click Source) until everything passes.\n")
  cat("  STILL STUCK? Post this screenshot to the Canvas discussion\n")
  cat("  board by WEDNESDAY so we can sort it out before class.\n\n")
}
