# Full-text XML (JATS) of a journal's articles in PubMed Central (PMC),
# through NCBI's E-utilities: for journals whose publisher offers no XML
# route (APA) or none without a separate agreement (Springer). PMC holds a
# journal's open-access articles and the authors' accepted manuscripts
# deposited under funders' policies (such as the NIH's), not every article.
#
# Stages (run in this order; each can be run again, files already there are
# skipped):
#   list      NCBI esearch: every PMC article of the journal ("<abbreviation>"[journal])
#             -> OUT/pmc_ids.csv
#   fetch     NCBI efetch (db=pmc), 20 articles a request, at most 2 requests a
#             second -> OUT/xml/<id>.xml, one file per article. Log: OUT/fetch_log.csv
#   manifest  the article type, whether the XML has a body with sections or
#             paragraphs, and whether it is an author manuscript; writes
#             <name>/manifest.csv, <name>/excluded.csv and OUT/<name>_xml.zip
#
# id: the DOI with every character other than a letter or digit as "_" (the
# PMCID when the article has no DOI), as in the other corpora.
# OUT: <name>_corpus next to this repository (the XML is a release asset, not committed).
# Requirements: R packages httr, jsonlite, xml2, zip.
#
# Usage (from the repository root):
#   Rscript pmc_build.R <name> "<NLM journal abbreviation or ISSN>" list [from year]
#   Rscript pmc_build.R <name> "<NLM journal abbreviation>" fetch
#   Rscript pmc_build.R <name> "<NLM journal abbreviation>" manifest
# e.g. Rscript pmc_build.R jpsp "J Pers Soc Psychol" list
#
# Tried on 21 Dec 2026 for Psychonomic Bulletin & Review (1,129 full-text
# articles in PMC, a growing part of each year since 2008) and JPSP (227,
# almost all NIH author manuscripts, about 5% of the journal): too partial
# for a corpus, so not kept.

library(httr)
a <- commandArgs(TRUE)
NAME <- a[1]; JOURNAL <- a[2]; STAGE <- a[3]
FROM_YEAR <- if (length(a) >= 4) a[4] else NA   # list: only articles published from this year
OUT <- file.path("..", paste0(NAME, "_corpus"))
EU <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"
UA <- user_agent("corpus-build/0.1 (github.com/scienceverse/papers)")
TOOL <- "scienceverse_corpus_build"
dir.create(file.path(OUT, "xml"), showWarnings = FALSE, recursive = TRUE)
dir.create(NAME, showWarnings = FALSE)
id_of <- function(doi) gsub("[^A-Za-z0-9]", "_", doi)
`%||%` <- function(x, y) if (is.null(x) || !length(x)) y else x

if (STAGE == "list") {
  # JOURNAL: the NLM abbreviation, or an ISSN (then searched as [issn])
  term <- if (grepl("^[0-9]{4}-[0-9]{3}[0-9Xx]$", JOURNAL)) paste0(JOURNAL, "[issn]") else paste0('"', JOURNAL, '"[journal]')
  if (!is.na(FROM_YEAR)) term <- paste0(term, " AND ", FROM_YEAR, ":3000[pdat]")
  ids <- character(0); start <- 0
  repeat {
    r <- GET(paste0(EU, "esearch.fcgi"), UA,
             query = list(db = "pmc", term = term, retmode = "json", retmax = 5000, retstart = start, tool = TOOL))
    stop_for_status(r)
    j <- jsonlite::fromJSON(content(r, "text", encoding = "UTF-8"))$esearchresult
    ids <- c(ids, j$idlist); start <- start + 5000
    if (start >= as.integer(j$count)) break
    Sys.sleep(1)
  }
  write.csv(data.frame(pmcid = paste0("PMC", unique(ids))), file.path(OUT, "pmc_ids.csv"), row.names = FALSE)
  cat(length(unique(ids)), "articles in PMC for", term, "\n")
}

if (STAGE == "fetch") {
  library(xml2)
  ids <- read.csv(file.path(OUT, "pmc_ids.csv"), colClasses = "character")$pmcid
  log_file <- file.path(OUT, "fetch_log.csv")
  done <- if (file.exists(log_file)) read.csv(log_file, colClasses = "character")$pmcid else character(0)
  todo <- setdiff(ids, done)
  cat(length(todo), "articles to fetch\n")
  for (b in split(todo, ceiling(seq_along(todo) / 20))) {
    r <- tryCatch(GET(paste0(EU, "efetch.fcgi"), UA, timeout(120),
                      query = list(db = "pmc", id = paste(sub("^PMC", "", b), collapse = ","), retmode = "xml", tool = TOOL)),
                  error = function(e) NULL)
    if (is.null(r) || status_code(r) != 200) {
      cat("request failed:", if (is.null(r)) "no answer" else status_code(r), "; waiting\n"); Sys.sleep(30); next
    }
    doc <- read_xml(content(r, "raw"), options = c("NOERROR", "NOWARNING", "HUGE"))
    arts <- xml_find_all(doc, "/pmc-articleset/article")
    rows <- lapply(arts, function(art) {
      pmc <- xml_text(xml_find_first(art, "./front/article-meta/article-id[@pub-id-type='pmcid' or @pub-id-type='pmc']"))
      pmc <- if (is.na(pmc)) NA_character_ else if (grepl("^PMC", pmc)) pmc else paste0("PMC", pmc)
      doi <- tolower(xml_text(xml_find_first(art, "./front/article-meta/article-id[@pub-id-type='doi']")))
      id <- if (!is.na(doi)) id_of(doi) else pmc
      out <- read_xml(as.character(art))
      write_xml(out, file.path(OUT, "xml", paste0(id, ".xml")))
      data.frame(pmcid = pmc, doi = doi, id = id, result = "ok", time = format(Sys.time()))
    })
    got <- do.call(rbind, rows)
    miss <- setdiff(b, got$pmcid)   # articles PMC did not send in full (publisher's restriction)
    if (length(miss)) got <- rbind(got, data.frame(pmcid = miss, doi = NA, id = NA, result = "not_sent", time = format(Sys.time())))
    write.table(got, log_file, sep = ",", row.names = FALSE, col.names = !file.exists(log_file), append = file.exists(log_file))
    Sys.sleep(0.5)
  }
  lg <- read.csv(log_file, colClasses = "character"); print(table(lg$result))
}

if (STAGE == "manifest") {
  library(xml2)
  lg <- read.csv(file.path(OUT, "fetch_log.csv"), colClasses = "character")
  lg <- lg[lg$result == "ok" & !duplicated(lg$id), ]
  f <- file.path(OUT, "xml", paste0(lg$id, ".xml"))
  lg <- lg[file.exists(f), ]; f <- f[file.exists(f)]
  info <- do.call(rbind, lapply(f, function(p) {
    x <- read_xml(p, options = c("NOERROR", "NOWARNING", "HUGE"))
    t1 <- function(xp) { v <- xml_text(xml_find_first(x, xp)); if (is.na(v)) "" else v }
    body <- xml_find_first(x, "/article/body")
    data.frame(
      title = t1("/article/front/article-meta/title-group/article-title"),
      # the print date, else the first date given (an author manuscript's
      # dates can be those of its deposit)
      year = { y <- t1("(/article/front/article-meta/pub-date[@pub-type='ppub' or @publication-format='print']/year)[1]")
               if (nzchar(y)) y else t1("(/article/front/article-meta/pub-date/year)[1]") },
      volume = t1("/article/front/article-meta/volume"), issue = t1("/article/front/article-meta/issue"),
      article_type = xml_attr(x, "article-type") %||% "",
      # an accepted manuscript deposited under a funder's policy (NIHMS number)
      manuscript = length(xml_find_all(x, "/article/front/article-meta/article-id[@pub-id-type='manuscript-id']")) > 0,
      # a Creative Commons licence in the article's permissions
      open_access = grepl("creativecommons.org", as.character(xml_find_first(x, "/article/front/article-meta/permissions")), fixed = TRUE),
      sections = if (inherits(body, "xml_missing")) 0L else length(xml_find_all(body, ".//sec")),
      paras = if (inherits(body, "xml_missing")) 0L else length(xml_find_all(body, ".//p")),
      refs = length(xml_find_all(x, "/article/back//ref")))
  }))
  cr <- cbind(lg[, c("doi", "id", "pmcid")], info, stringsAsFactors = FALSE)
  notice <- cr$article_type %in% c("correction", "retraction", "expression-of-concern", "addendum", "announcement", "index")
  nofull <- cr$sections == 0 & cr$paras < 10
  cr$xml_file <- paste0(cr$id, ".xml")
  keep <- !notice & !nofull
  ex <- cr[!keep, ]; ex$reason <- ifelse(notice[!keep], paste("notice:", ex$article_type), "no full text in the XML")
  write.csv(cr[keep, c("doi", "id", "pmcid", "title", "year", "volume", "issue", "article_type", "manuscript", "open_access", "sections", "refs", "xml_file")],
            file.path(NAME, "manifest.csv"), row.names = FALSE)
  write.csv(ex[, c("doi", "pmcid", "title", "year", "article_type", "reason")], file.path(NAME, "excluded.csv"), row.names = FALSE)
  zip::zip(normalizePath(file.path(OUT, paste0(NAME, "_xml.zip")), mustWork = FALSE), cr$xml_file[keep], root = file.path(OUT, "xml"))
  cat(sum(keep), "articles in the manifest,", nrow(ex), "excluded;", sum(cr$manuscript[keep]), "author manuscripts,",
      sum(cr$open_access[keep]), "with a CC licence\n")
  print(table(year = cr$year[keep], type = ifelse(cr$manuscript[keep], "manuscript", ifelse(cr$open_access[keep], "open access", "other"))))
  cat("excluded:\n"); print(table(ex$reason))
  print(table(cr$year[keep]))
}
