# Read every XML file of a corpus with metacheck's read(), into one paper
# list, and record for each file whether it was read and what metacheck found
# in it. Made for the publisher XML corpus (the defaults); other corpora give
# their folders and name (--xml, --out, --name, --manifest), as
# psychsci/README.md shows.
#
# Produces, in OUT (NAME is "publisher_xml" by default):
#   read_parts/<xml file>.rds   one result per file (the run can be stopped
#                               and started again; files already read are
#                               skipped)
#   NAME_read.csv               one row per file: read or not, the error and
#                               warnings, the format, and counts of what was
#                               read (words, sections, references, ...)
#   NAME.rds                    metacheck paper list of the files that were
#                               read
#
# Requirements: the XML files and a manifest with a column `doi` and the file
# names in `xml_file` (or `pdf_file`, the XML file named like the PDF), such
# as publisher_xml/manifest.csv (build.R, stages fetch, europepmc and
# manifest); papers of the manifest without an XML file are left out; metacheck 0.5.1 or later, whose read()
# reads publisher XML, installed or as a source folder (--metacheck).
#
# Usage (from the repository root):
#   Rscript publisher_xml/read_xml.R                      # all files
#   Rscript publisher_xml/read_xml.R --n 40               # 40 random files, to try
#   Rscript publisher_xml/read_xml.R --metacheck PATH     # metacheck's source folder
# Optional: --workers N (default 2); --manifest FILE (default publisher_xml/manifest.csv);
# --xml DIR (default OUT/xml); --out DIR (default E:/publisher_xml); --name NAME.

args <- commandArgs(TRUE)
arg_value <- function(flag, default) {
  i <- match(flag, args)
  if (is.na(i)) default else args[i + 1]
}
OUT       <- arg_value("--out", "E:/publisher_xml")
XML_DIR   <- arg_value("--xml", file.path(OUT, "xml"))
NAME      <- arg_value("--name", "publisher_xml")
PARTS     <- file.path(OUT, "read_parts")
MANIFEST  <- arg_value("--manifest", "publisher_xml/manifest.csv")
SOURCE    <- arg_value("--metacheck", NA)
N_WORKERS <- as.integer(arg_value("--workers", 2))
N_MAX     <- as.integer(arg_value("--n", NA))

load_metacheck <- function(source) {
  if (is.na(source)) {
    suppressMessages(library(metacheck))
  } else {
    suppressMessages(pkgload::load_all(source, quiet = TRUE, export_all = FALSE))
  }
}
load_metacheck(SOURCE)
if (utils::compareVersion(as.character(utils::packageVersion("metacheck")), "0.5.1") < 0) {
  stop("metacheck ", utils::packageVersion("metacheck"), " cannot read publisher XML; use --metacheck")
}
dir.create(PARTS, showWarnings = FALSE, recursive = TRUE)

manifest <- read.csv(MANIFEST, colClasses = "character")
if (!"xml_file" %in% names(manifest)) manifest$xml_file <- sub("[.]pdf$", ".xml", manifest$pdf_file)
present <- file.exists(file.path(XML_DIR, manifest$xml_file))
if (any(!present)) message(sum(!present), " papers of the manifest have no XML file and are left out")
manifest <- manifest[present, ]
files <- manifest$xml_file
if (!is.na(N_MAX)) {
  set.seed(1)
  files <- sample(files, min(N_MAX, length(files)))
}
todo <- files[!file.exists(file.path(PARTS, paste0(files, ".rds")))]
message(length(files) - length(todo), " of ", length(files), " files already read")

# Reads one file and saves its result. read() turns an error into a warning
# and returns an empty paper list, so warnings are kept as well.
read_one <- function(file, xml_dir, parts) {
  warns <- character(0)
  t0 <- Sys.time()
  p <- withCallingHandlers(
    tryCatch(metacheck::read(file.path(xml_dir, file)),
             error = function(e) structure(conditionMessage(e), class = "failed")),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) invokeRestart("muffleMessage"))
  ok <- inherits(p, "scivrs_paper")
  count <- function(x) if (is.null(x)) 0L else NROW(x)
  row <- data.frame(
    xml_file = file,
    read = ok,
    error = if (inherits(p, "failed")) as.character(p) else if (!ok) "no paper returned" else NA_character_,
    warnings = if (length(warns)) paste(unique(warns), collapse = " | ") else NA_character_,
    seconds = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 2),
    format = if (ok) p$extraction$producer$name %||% NA_character_ else NA_character_,
    format_version = if (ok) p$extraction$producer$version %||% NA_character_ else NA_character_,
    valid = if (ok) isTRUE(tryCatch(metacheck::paper_validate(p), error = function(e) FALSE)) else NA,
    paper_id = if (ok) p$paper_id else NA_character_,
    doi = if (ok) p$info$doi %||% NA_character_ else NA_character_,
    title = if (ok) !is.na(p$info$title %||% NA) && nzchar(p$info$title %||% "") else NA,
    abstract = if (ok) !is.na(p$info$abstract %||% NA) && nzchar(p$info$abstract %||% "") else NA,
    language = if (ok) p$info$language %||% NA_character_ else NA_character_,
    words = if (ok) sum(lengths(strsplit(p$text$text, "\\s+"))) else NA,
    sections = if (ok) count(p$section) else NA,
    authors = if (ok) count(p$author) else NA,
    references = if (ok) count(p$bib) else NA,
    figures = if (ok) count(p$figure) else NA,
    tables = if (ok) count(p$table) else NA,
    stringsAsFactors = FALSE)
  saveRDS(list(row = row, paper = if (ok) p else NULL), file.path(parts, paste0(file, ".rds")))
  row$read
}

if (length(todo)) {
  t0 <- Sys.time()
  cl <- parallel::makeCluster(N_WORKERS)
  parallel::clusterCall(cl, load_metacheck, SOURCE)
  done <- parallel::parLapplyLB(cl, todo, read_one, xml_dir = XML_DIR, parts = PARTS)
  parallel::stopCluster(cl)
  message(sprintf("Read %d files in %.1f minutes", length(todo),
                  as.numeric(difftime(Sys.time(), t0, units = "mins"))))
}

# --- Combine ----------------------------------------------------------------

parts <- lapply(file.path(PARTS, paste0(files, ".rds")), readRDS)
rows <- do.call(rbind, lapply(parts, `[[`, "row"))
keep <- intersect(c("xml_file", "doi", "title", "source", "publisher", "journal", "year"), names(manifest))
rows <- merge(manifest[, keep],
              rows, by = "xml_file", suffixes = c("", "_read"), sort = FALSE)
# many small publishers leave the DOI out of their XML: then the paper has none
rows$doi_missing <- rows$read & is.na(rows$doi_read)
rows$doi_differs <- rows$read & !is.na(rows$doi_read) & tolower(rows$doi_read) != tolower(rows$doi)
suffix <- if (is.na(N_MAX)) "" else "_try"
write.csv(rows, file.path(OUT, paste0(NAME, "_read", suffix, ".csv")), row.names = FALSE)
message(sprintf("%d of %d files read (%d not valid against the paper schema); %d not read; %d without a DOI in the XML; %d with another DOI",
                sum(rows$read), nrow(rows), sum(rows$read & !rows$valid), sum(!rows$read), sum(rows$doi_missing), sum(rows$doi_differs)))

if (is.na(N_MAX)) {
  papers <- lapply(parts, `[[`, "paper")
  rm(parts)
  papers <- do.call(metacheck::paperlist, papers[!vapply(papers, is.null, logical(1))])
  out <- file.path(OUT, paste0(NAME, ".rds"))
  saveRDS(papers, out)
  message(sprintf("Saved %s (%.1f MB), %d papers, metacheck %s", out, file.size(out) / 1e6,
                  length(papers), utils::packageVersion("metacheck")))
}
