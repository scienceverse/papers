# Add SAGE's full-text XML (JATS) to the psychsci_oa corpus
#
# All 270 articles of this corpus are also in the larger Psychological Science
# corpus of the private repository scienceverse/papers_private (release
# psychsci-2026-11-29), whose psychsci_xml.zip holds SAGE's XML of each
# article, downloaded from journals.sagepub.com/doi/full-xml/<DOI> (see
# psychsci/build_xml.R there). This script takes this corpus's articles from
# that zip; nothing is downloaded from SAGE again.
#
# Produces:
#   OUT/jats/psychsci_oa.<article_id>.xml  one file per article, named like the PDFs
#   OUT/psychsci_oa_xml.zip                these files (GitHub Release asset)
#   OUT/read_manifest.csv                  manifest for read_xml.R (xml_file = the JATS file)
#   psychsci_oa/manifest.csv               gets the column jats_file
#
# Then the paper list psychsci_oa_xml.rds is made with read_xml.R (in the
# root of this repository), with metacheck 0.5.1 or later:
#   Rscript read_xml.R --manifest OUT/read_manifest.csv --xml OUT/jats --out OUT --name psychsci_oa_xml
#
# Usage (from the repository root):
#   Rscript psychsci_oa/build_xml.R --zip <path to psychsci_xml.zip> --out <folder>
#
# Requirements: R package zip

args <- commandArgs(TRUE)
arg_value <- function(flag) {
  i <- match(flag, args)
  if (is.na(i)) stop("give ", flag)
  args[i + 1]
}
ZIP_IN   <- arg_value("--zip")
OUT      <- arg_value("--out")
MANIFEST <- "psychsci_oa/manifest.csv"
JATS_DIR <- file.path(OUT, "jats")
ZIP_OUT  <- file.path(OUT, "psychsci_oa_xml.zip")

# All columns as text (article_id keeps its leading zero); in_rds is the one
# column written without quotes, so it is read back as TRUE/FALSE
manifest <- read.csv(MANIFEST, colClasses = "character", encoding = "UTF-8",
                     na.strings = character(0))
manifest$in_rds <- as.logical(manifest$in_rds)

# The private zip names each file by the DOI after 10.1177/
src_name <- paste0(sub("^10[.]1177/", "", manifest$doi), ".xml")
in_zip <- zip::zip_list(ZIP_IN)$filename
missing <- !src_name %in% in_zip
if (any(missing)) message(sum(missing), " articles are not in ", ZIP_IN, ": ",
                          paste(manifest$doi[missing], collapse = ", "))

tmp <- file.path(OUT, "unzipped")
dir.create(tmp, showWarnings = FALSE, recursive = TRUE)
dir.create(JATS_DIR, showWarnings = FALSE, recursive = TRUE)
zip::unzip(ZIP_IN, files = src_name[!missing], exdir = tmp)

# Is this the JATS full text of the article asked for? (as in
# papers_private/psychsci/build_xml.R)
check_xml <- function(file, doi) {
  x <- paste(readLines(file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  if (!grepl("<article[\\s>]", x, perl = TRUE)) return("not_jats")
  ids <- regmatches(x, gregexpr('<article-id[^>]*pub-id-type="doi"[^>]*>[^<]+<', x, perl = TRUE))[[1]]
  ids <- tolower(trimws(gsub("^.*>|<$", "", ids)))
  if (!tolower(doi) %in% ids) return("wrong_doi")
  if (!grepl("<body[\\s>]", x, perl = TRUE)) return("no_body")
  "ok"
}
check <- rep("not_in_zip", nrow(manifest))
check[!missing] <- mapply(check_xml, file.path(tmp, src_name[!missing]), manifest$doi[!missing])
print(table(check))

ok <- check == "ok"
jats_name <- paste0("psychsci_oa.", manifest$article_id, ".xml")
stopifnot(all(file.copy(file.path(tmp, src_name[ok]), file.path(JATS_DIR, jats_name[ok]),
                        overwrite = TRUE)))
unlink(tmp, recursive = TRUE)

# Zip, built from the manifest, never from whatever is in the folder
if (file.exists(ZIP_OUT)) unlink(ZIP_OUT)
zip::zip(ZIP_OUT, files = jats_name[ok], root = JATS_DIR)
stopifnot(setequal(zip::zip_list(ZIP_OUT)$filename, jats_name[ok]))
message("Wrote ", ZIP_OUT, " with ", sum(ok), " files")

write.csv(data.frame(doi = manifest$doi[ok], xml_file = jats_name[ok]),
          file.path(OUT, "read_manifest.csv"), row.names = FALSE)

manifest$jats_file <- ifelse(ok, paste0("jats/", jats_name), NA)
# binary connection: keeps the file's "\n" line endings on Windows
con <- file(MANIFEST, "wb")
write.csv(manifest, con, row.names = FALSE, na = "")
close(con)
