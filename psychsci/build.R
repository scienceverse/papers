# Build script: Psychological Science corpus for
# scienceverse/papers
#
# Produces:
#   psychsci/pdf/           1937 PDF files 
#   psychsci/manifest.csv   one row per paper with provenance metadata
#   psychsci.rds             metacheck paperlist object (GitHub release asset)
#
# Requirements:
#   R packages: httr2, pdftools, metacheck (scienceverse/metacheck)
#   GROBID 0.82 instance (default)

#

# Download PDF files
library(rcrossref)
library(tidyverse)

results_1 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2014-01-01', until_pub_date='2015-01-01' ))

results_2 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2015-01-02', until_pub_date='2017-01-01' ))

results_3 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2017-01-02', until_pub_date='2019-01-01' ))

results_4 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2019-01-02', until_pub_date='2020-01-01' ))

results_5 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2020-01-02', until_pub_date='2021-01-01' ))

results_6 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2021-01-02', until_pub_date='2022-01-01' ))

results_7 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2022-01-02', until_pub_date='2023-01-01' ))

results_8 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2023-01-02', until_pub_date='2024-01-01' ))

results_9 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2024-01-02', until_pub_date='2025-01-01' ))

results_10 <- cr_journals(issn="1467-9280",
                         works=TRUE,
                         limit = 1000,
                         filter=c(from_pub_date='2025-01-02', until_pub_date='2026-01-01' ))

results_11 <- cr_journals(issn="1467-9280",
                          works=TRUE,
                          limit = 1000,
                          filter=c(from_pub_date='2026-01-02', until_pub_date='2026-07-09' ))



results <- bind_rows(results_1$data, results_2$data, results_3$data, results_4$data, results_5$data, results_6$data, results_7$data, results_8$data, results_9$data, results_10$data, results_11$data)
save(results, file = "psych_science_crossref_2014_2026.RData")

# Remove duplicates
results_clean <- results[!duplicated(results$doi), ]
# Identify duplicates
duplicates <- results_clean[duplicated(results_clean$doi) | duplicated(results_clean$doi, fromLast = TRUE), ]
# Print duplicates
print(duplicates)


save(results_clean, file = "psych_science_crossref_2014_2026.RData")

# --- Configuration ----------------------------------------------------------
# Make the folders below. Set your browser to download to the DOWNLOADS_DIR

DOWNLOADS_DIR <- "C:/Users/dlakens/Downloads/ps_downloads"   # your Downloads folder
OUT_DIR       <- "C:/Users/dlakens/Downloads/ps_downloads_renamed" # where renamed PDFs will go

# how long to wait for each file to complete (seconds)
DOWNLOAD_TIMEOUT <- 40
# how often to poll during waiting (seconds)
POLL_INTERVAL    <- 20
# how long to wait between different DOIs (seconds)
BETWEEN_DOWNLOADS_WAIT <- 20
# initial wait after opening the URL (seconds); browser needs a moment to start the download
INITIAL_WAIT <- 20

# --- Helpers ---------------------------------------------------------------

sanitize_filename <- function(x) {
  x <- gsub("[/\\\\:*?\"<>|]", "_", x, perl = TRUE) # illegal on Windows
  x <- gsub("\\s+", "_", x, perl = TRUE)
  x
}

list_completed_pdfs <- function(dir) {
  files <- list.files(dir, full.names = TRUE, recursive = FALSE)
  tmp_pat <- "\\.(crdownload|part|tmp)$"
  files <- files[!grepl(tmp_pat, files, ignore.case = TRUE)]
  files[grepl("\\.pdf$", files, ignore.case = TRUE)]
}

find_newest_pdf_after <- function(dir, after_time) {
  files <- list_completed_pdfs(dir)
  if (!length(files)) return(NULL)
  info <- file.info(files)
  ok <- !is.na(info$mtime) & info$mtime >= after_time
  if (!any(ok)) return(NULL)
  # the newest of the files changed after after_time (which.max counts within
  # those files only; files[which.max(...)] took a file by its place in the
  # whole folder, and saved 15 PDFs of 2025 under another article's DOI)
  recent <- files[ok]
  recent[which.max(info$mtime[ok])]
}

wait_until_stable <- function(path, timeout = DOWNLOAD_TIMEOUT, interval = POLL_INTERVAL) {
  t0 <- Sys.time()
  last_size <- -1
  repeat {
    if (file.exists(path)) {
      sz <- tryCatch(file.info(path)$size, error = function(e) NA_real_)
      if (!is.na(sz)) {
        if (identical(sz, last_size) && sz > 0) return(TRUE) # stable size
        last_size <- sz
      }
    }
    if (as.numeric(difftime(Sys.time(), t0, units = "secs")) > timeout) return(FALSE)
    Sys.sleep(interval)
  }
}

detect_new_pdf <- function(dir, t0, initial_wait = INITIAL_WAIT,
                           timeout = DOWNLOAD_TIMEOUT, interval = POLL_INTERVAL) {
  Sys.sleep(initial_wait)  # give the browser time to create the file
  t_start <- Sys.time()
  repeat {
    pdf_path <- find_newest_pdf_after(dir, after_time = t0)
    if (!is.null(pdf_path)) {
      ok <- wait_until_stable(pdf_path, timeout = timeout, interval = interval)
      if (ok) return(pdf_path)
      return(pdf_path) # even if not fully stable, return for caller to decide
    }
    if (as.numeric(difftime(Sys.time(), t_start, units = "secs")) > timeout) return(NULL)
    Sys.sleep(interval)
  }
}

# --- Main loop with resume support -----------------------------------------

download_and_rename_via_browser <- function(dois,
                                            downloads_dir = DOWNLOADS_DIR,
                                            out_dir = OUT_DIR,
                                            url_base = "https://journals-sagepub-com.dianus.libr.tue.nl/doi/pdf/",
                                            use_pdfplus_fallback = TRUE,
                                            start_at = 1,                # 1-based index to start from
                                            skip_existing = TRUE) {      # skip DOIs already saved
  if (!dir.exists(downloads_dir)) {
    stop("Downloads directory doesn't exist: ", downloads_dir)
  }
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

  n <- length(dois)
  if (start_at < 1 || start_at > n) {
    stop("start_at must be between 1 and ", n, ", got: ", start_at)
  }

  for (i in seq(from = start_at, to = n)) {
    doi <- dois[i]
    doi_safe <- sanitize_filename(doi)
    destfile <- file.path(out_dir, paste0(doi_safe, ".pdf"))

    # Skip if already done
    if (skip_existing && file.exists(destfile)) {
      message(sprintf("[skip %d/%d] Exists: %s", i, n, destfile))
      next
    }

    message(sprintf("\n[%d/%d] DOI: %s", i, n, doi))

    url1 <- paste0(url_base, doi, "?download=true")
    url2 <- sub("/pdf/", "/pdfplus/", url1, fixed = TRUE)

    t0 <- Sys.time()
    browseURL(url1, browser = getOption("browser"), encodeIfNeeded = FALSE)
    message("Opened: ", url1)

    pdf_path <- detect_new_pdf(downloads_dir, t0)

    if (is.null(pdf_path) && use_pdfplus_fallback) {
      message("No completed PDF detected — trying pdfplus…")
      t1 <- Sys.time()
      browseURL(url2, browser = getOption("browser"), encodeIfNeeded = FALSE)
      pdf_path <- detect_new_pdf(downloads_dir, t1)
    }

    if (is.null(pdf_path)) {
      warning("Could not detect a newly downloaded PDF for DOI: ", doi,
              "\nIncrease INITIAL_WAIT or DOWNLOAD_TIMEOUT, and verify the browser's download folder.")
      next
    }

    # keep a PDF only when its first page prints the DOI asked for
    first_page <- tryCatch(pdftools::pdf_text(pdf_path)[1], error = function(e) "")
    if (!grepl(tolower(doi), tolower(gsub("[[:space:]]", "", first_page)), fixed = TRUE)) {
      warning("The PDF downloaded for ", doi, " does not print that DOI on its first page; left in ",
              downloads_dir, " and not saved")
      next
    }

    ok <- tryCatch(file.rename(pdf_path, destfile), warning = function(w) FALSE, error = function(e) FALSE)
    if (!ok) {
      ok_copy <- tryCatch(file.copy(pdf_path, destfile, overwrite = TRUE), error = function(e) FALSE)
      if (ok_copy) unlink(pdf_path)
      ok <- ok_copy
    }

    if (ok) {
      message("Saved as: ", destfile)
    } else {
      warning("Failed to move/copy: ", pdf_path, " -> ", destfile,
              "\nYou can move it manually; file should exist at: ", pdf_path)
    }

    Sys.sleep(BETWEEN_DOWNLOADS_WAIT)
  }
}

download_and_rename_via_browser(
  dois = results$doi,
  downloads_dir = "C:/Users/dlakens/Downloads/ps_downloads",
  out_dir = "C:/Users/dlakens/Downloads/ps_downloads_renamed",
  start_at = 1,        # continue from row 137 (1-based)
  skip_existing = TRUE   # also skip any already processed files
)


# remove prefix
# Define the folder
folder <- "C:/Users/dlakens/Downloads/ps_downloads_renamed"

# List all PDF files
files <- list.files(folder, pattern = "\\.pdf$", full.names = TRUE)

# Remove the prefix "10.1177_" from the basename
new_names <- gsub("^10\\.1177_", "", basename(files))

# Build full paths for new names
new_paths <- file.path(folder, new_names)

# Rename the files
ok <- file.rename(files, new_paths)

# Check which files were renamed successfully
if (all(ok)) {
  message("All files renamed successfully.")
} else {
  warning("Some files could not be renamed.")
}


# Convert the json
library(metacheck)
convert_grobid(
  "C:\\Users\\dlakens\\OneDrive - TU Eindhoven\\R\\download_articles_code_and_data\\psych_science",
  save_path = "C:\\Users\\dlakens\\OneDrive - TU Eindhoven\\R\\download_articles_code_and_data\\psych_science_xml"
)

# Read in all papers and save

papers <- grobid_to_bibr(XML_DIR, save_path = NULL)
saveRDS(papers, RDS_OUT)
