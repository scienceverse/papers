# Give every paper of a corpus read from GROBID's files the DOI of the corpus's
# manifest (GROBID takes the DOI from the PDF, and sometimes finds none or that
# of another article), and the manifest's title where GROBID found no title or
# where the previous version of the corpus had the manifest's title as a
# correction of GROBID's.
# Usage: Rscript finalize_rds.R <new.rds> <previous.rds> <manifest.csv> <out.rds>
a <- commandArgs(TRUE); suppressMessages(library(metacheck))
N <- readRDS(a[1]); O <- readRDS(a[2]); m <- read.csv(a[3], colClasses = "character", fileEncoding = "UTF-8-BOM")
id <- function(L) vapply(seq_along(L), function(i) as.character(L[[i]]$paper_id), "")
stem <- function(L) vapply(seq_along(L), function(i) tools::file_path_sans_ext(basename(as.character(L[[i]]$info$file_name)[1])), "")
ms <- sub("[.]pdf$", "", basename(m$pdf_file)); ni <- id(N); oi <- id(O); if (!any(oi %in% ni)) oi <- stem(O)
nz <- function(x) { x <- as.character(unlist(x)); x <- x[!is.na(x)]; if (length(x)) x[1] else "" }
sq <- function(x) tolower(gsub("[^[:alnum:]]+", "", x)); doi <- ti <- 0L; seen <- NULL
for (i in seq_along(N)) {
  r <- match(ni[i], ms); if (is.na(r)) { seen <- c(seen, ni[i]); next }
  if (nzchar(nz(m$doi[r])) && tolower(nz(N[[i]]$info$doi)) != tolower(m$doi[r])) { N[[i]]$info$doi <- m$doi[r]; doi <- doi + 1L }
  t <- nz(m$title[r]); if (!nzchar(t)) next
  old <- match(ni[i], oi); old <- if (is.na(old)) "" else nz(O[[old]]$info$title); new <- nz(N[[i]]$info$title)
  if (!nzchar(new) || (identical(old, t) && sq(new) != sq(t))) { N[[i]]$info$title <- t; ti <- ti + 1L }
}
saveRDS(N, a[4])
g <- function(L, f) sum(vapply(seq_along(L), function(i) nzchar(nz(L[[i]]$info[[f]])), NA))
cat(basename(a[4]), length(N), "papers; previous", length(O), "| not in new:", length(setdiff(oi, ni)), "not in previous:", length(setdiff(ni, oi)), "| not in manifest:", length(seen), "| DOI set:", doi, "title set:", ti,
    "| valid:", sum(vapply(seq_along(N), function(i) isTRUE(tryCatch(paper_validate(N[[i]]), error = function(e) FALSE)), NA)), "| title old/new:", g(O, "title"), g(N, "title"), "abstract:", g(O, "abstract"), g(N, "abstract"), "keywords:", g(O, "keywords"), g(N, "keywords"), "MB", round(file.size(a[4]) / 1e6, 1), "\n")
