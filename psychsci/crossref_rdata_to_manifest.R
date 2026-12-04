# Manifest builder from Crossref RData + local PDF filenames.

load("psych_science_crossref_2014_2026.RData")
output_csv <- "manifest_from_crossref.csv"
pdf_dir <- "pdf"

clean_title <- function(x) {
  x <- gsub("<br>", " ", x)
  x <- gsub("&lt;/?i&gt;|</?i>", "", x)
  x <- gsub("\\s+", " ", x)
  trimws(x)
}

pdf_files <- list.files("pdf", pattern = "\\.[Pp][Dd][Ff]$", full.names = FALSE)
pdf_ids <- sub("\\.pdf$", "", pdf_files)
pdf_map <- setNames(pdf_files, pdf_ids)

manifest <- data.frame(
  doi = as.character(results$doi),
  title = as.character(clean_title(results$title)),
  year = as.character(substr(results$published.online, 1, 4)),
  conversion_date = rep(format(Sys.Date(), "%Y-%m-%d"), nrow(results)),
  pdf_file = pdf_map
)

write.csv(manifest, "manifest.csv", row.names = FALSE, na = "")

