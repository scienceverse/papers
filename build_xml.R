# Add the publisher's full-text XML (JATS) to a corpus of this repository
#
# For each paper of the corpus's paper list (<corpus>.rds), the XML is taken
# from:
#   1. PubMed Central, which holds the XML that the publisher deposited, from
#      NCBI's E-utilities. Papers are found with NCBI's id converter by DOI,
#      or, for papers without a DOI, by title among the journal's articles in
#      PubMed Central (found by the journal's ISSN).
#   2. otherwise the publisher's website, where the publisher gives an XML
#      link: a known address (PLOS, Frontiers; see FALLBACK below), the link
#      registered with Crossref, or the link on the article page (Ubiquity
#      Press; see PAGE_XML below); last, Europe PMC's version of the PMC XML.
# Each file is kept only when it is JATS, gives the paper's DOI (or, for papers
# without a DOI, the paper's title) and has a body.
#
# Produces, in OUT/<corpus>:
#   lookup.csv                    the PMC id of each paper
#   fetch_log.csv                 one row per download attempt
#   jats/<paper id>.xml           one file per paper, named like the PDFs
#   <corpus>_xml.zip              these files (GitHub Release asset)
#   <corpus>_xml_missing.csv      papers without XML, and why
#   read_manifest.csv             manifest for read_xml.R (xml_file = the JATS file)
# and adds the columns jats_file and jats_source to <corpus>/manifest.csv.
#
# Then the paper list <corpus>_xml.rds is made with read_xml.R, with metacheck
# 0.5.1 or later:
#   Rscript read_xml.R --manifest OUT/<corpus>/read_manifest.csv --xml OUT/<corpus>/jats --out OUT/<corpus> --name <corpus>_xml
#
# Usage (from the repository root); each stage skips what is done, so it can
# be run again after a stop:
#   Rscript build_xml.R <corpus> --out <folder> lookup   # find the papers in PubMed Central
#   Rscript build_xml.R <corpus> --out <folder> fetch    # download the XML
#   Rscript build_xml.R <corpus> --out <folder> finish   # zip, missing list, manifest
#   Rscript build_xml.R <corpus> --out <folder>          # all three
#
# Requirements: R packages httr, jsonlite, zip; the corpus's paper list in
# metacheck's cache (metacheck::papers_download("<corpus>")), for the paper ids.

library(httr)

args <- commandArgs(TRUE)
CORPUS <- args[1]
i <- match("--out", args)
if (is.na(CORPUS) || is.na(i)) stop("Usage: Rscript build_xml.R <corpus> --out <folder> [lookup|fetch|finish]")
OUT   <- file.path(args[i + 1], CORPUS)
STAGE <- setdiff(args[-c(1, i, i + 1)], "")
if (!length(STAGE)) STAGE <- c("lookup", "fetch", "finish")

MANIFEST <- file.path(CORPUS, "manifest.csv")
JATS_DIR <- file.path(OUT, "jats")
EPMC     <- "https://www.ebi.ac.uk/europepmc/webservices/rest/"
UA       <- user_agent("corpus-build/0.1 (github.com/scienceverse/papers)")
WAIT     <- 0.3   # seconds between requests

# ISSN of journals with papers without a DOI (found by title instead)
ISSN <- c(jssm = "1303-2968")

# Publisher addresses of the XML, for papers PubMed Central does not have
FALLBACK <- list(
  plosone   = "https://journals.plos.org/plosone/article/file?id=%s&type=manuscript",
  plosbio   = "https://journals.plos.org/plosbiology/article/file?id=%s&type=manuscript",
  plosmed   = "https://journals.plos.org/plosmedicine/article/file?id=%s&type=manuscript",
  frontiers = "https://www.frontiersin.org/journals/psychology/articles/%s/xml/nlm"
)

# Publishers whose article page (where the DOI leads) links the XML, for papers
# that neither PubMed Central nor Crossref has: the pattern of that link.
# Ubiquity Press (Journal of Cognition) links a proof, not the final version
# (see downloading_articles.md), so it is used only when PMC lacks the paper.
PAGE_XML <- list(
  joc = 'href="([^"]+/files/[^"]+[.]xml)"'
)

dir.create(JATS_DIR, showWarnings = FALSE, recursive = TRUE)
lookup_file <- file.path(OUT, "lookup.csv")
log_file    <- file.path(OUT, "fetch_log.csv")

append_csv <- function(row, file) {
  write.table(row, file, sep = ",", row.names = FALSE, qmethod = "double",
              col.names = !file.exists(file), append = file.exists(file))
}

get_json <- function(url, query = NULL, tries = 3) {
  for (k in seq_len(tries)) {
    r <- tryCatch(GET(url, UA, timeout(120), query = query), error = function(e) NULL)
    if (!is.null(r) && status_code(r) == 200) {
      return(jsonlite::fromJSON(content(r, "text", encoding = "UTF-8"), simplifyVector = FALSE))
    }
    Sys.sleep(if (!is.null(r) && status_code(r) == 429) 60 else 10)
  }
  NULL
}

norm_title <- function(x) gsub("[^a-z0-9]", "", tolower(x))

# --- Papers -------------------------------------------------------------------

manifest <- read.csv(MANIFEST, colClasses = "character", encoding = "UTF-8", na.strings = c("", "NA"))
manifest$paper_id <- sub("[.]pdf$", "", basename(manifest$pdf_file))
rds <- file.path(metacheck:::.papers_cache_dir(), paste0(CORPUS, ".rds"))
if (!file.exists(rds)) stop("Run metacheck::papers_download('", CORPUS, "') first")
in_list <- manifest$paper_id %in% names(readRDS(rds))
message(sum(in_list), " of ", nrow(manifest), " papers of the manifest are in ", CORPUS, ".rds")
papers <- manifest[in_list, c("paper_id", "doi", "title")]
papers$doi <- tolower(papers$doi)
papers$file <- file.path(JATS_DIR, paste0(papers$paper_id, ".xml"))

# --- lookup: PMC ids from NCBI ---------------------------------------------------
# (Europe PMC's search gives the same ids, but on 2026-12-03 it took 20 seconds
# or more per query and failed repeatedly.)

NCBI <- "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/"

if ("lookup" %in% STAGE) {
  done <- if (file.exists(lookup_file)) read.csv(lookup_file, colClasses = "character")$paper_id else character(0)
  todo <- papers[!papers$paper_id %in% done, ]
  # by DOI: NCBI's id converter, 200 DOIs per request
  with_doi <- todo[!is.na(todo$doi), ]
  for (s in split(seq_len(nrow(with_doi)), ceiling(seq_len(nrow(with_doi)) / 200))) {
    b <- with_doi[s, ]
    j <- get_json("https://pmc.ncbi.nlm.nih.gov/tools/idconv/api/v1/articles/",
                  list(ids = paste(b$doi, collapse = ","), format = "json", tool = "corpus-build"))
    if (is.null(j)) stop("NCBI id converter failed")
    found <- vapply(j$records, function(z) tolower(z$`requested-id` %||% z$doi %||% NA), "")
    pmc <- vapply(j$records, function(z) z$pmcid %||% NA_character_, "")
    append_csv(data.frame(paper_id = b$paper_id, pmcid = pmc[match(b$doi, found)]), lookup_file)
    Sys.sleep(0.4)
  }
  # without DOI: all of the journal's PMC articles (by ISSN) and their titles;
  # a paper gets a PMC id only when exactly one article has the same title
  no_doi <- todo[is.na(todo$doi), ]
  if (nrow(no_doi)) {
    if (is.na(ISSN[CORPUS])) stop(nrow(no_doi), " papers without DOI and no ISSN for ", CORPUS)
    j <- get_json(paste0(NCBI, "esearch.fcgi"), list(db = "pmc", term = paste0(ISSN[CORPUS], "[issn]"),
                                                     retmax = "10000", retmode = "json", tool = "corpus-build"))
    uids <- unlist(j$esearchresult$idlist)
    message(length(uids), " articles of ISSN ", ISSN[CORPUS], " in PMC")
    titles <- character(0)
    for (s in split(uids, ceiling(seq_along(uids) / 200))) {
      js <- get_json(paste0(NCBI, "esummary.fcgi"), list(db = "pmc", id = paste(s, collapse = ","),
                                                         retmode = "json", tool = "corpus-build"))
      if (is.null(js)) stop("NCBI esummary failed")
      titles <- c(titles, vapply(s, function(u) js$result[[u]]$title %||% NA_character_, ""))
      Sys.sleep(0.4)
    }
    nt <- norm_title(gsub("<[^>]+>", "", titles))
    pmc <- vapply(norm_title(no_doi$title), function(t) {
      hit <- which(nt == t)
      if (length(hit) == 1) paste0("PMC", uids[hit]) else NA_character_
    }, "")
    append_csv(data.frame(paper_id = no_doi$paper_id, pmcid = unname(pmc)), lookup_file)
  }
  lk <- read.csv(lookup_file, colClasses = "character")
  message(sum(!is.na(lk$pmcid)), " of ", nrow(lk), " papers are in PubMed Central")
}

# --- fetch ----------------------------------------------------------------------

# Is this the JATS full text of the paper asked for?
check_xml <- function(x, doi, title) {
  if (!grepl("<article[\\s>]", x, perl = TRUE)) return("not_jats")
  if (!is.na(doi)) {
    # only the article's own DOI, not DOIs in its reference list
    ids <- regmatches(x, gregexpr('<article-id[^>]*pub-id-type="doi"[^>]*>[^<]+<', x, perl = TRUE))[[1]]
    ids <- tolower(trimws(gsub("^.*>|<$", "", ids)))
    if (!doi %in% ids) return("wrong_doi")
  } else {
    t <- regmatches(x, regexpr("<article-title[^>]*>.*?</article-title>", x, perl = TRUE))
    if (!length(t) || norm_title(gsub("<[^>]+>", "", t)) != norm_title(title)) return("wrong_title")
  }
  if (!grepl("<body[\\s>]", x, perl = TRUE)) return("no_body")
  "ok"
}

fetch_one <- function(url) {
  r <- tryCatch(GET(url, UA, timeout(120)), error = function(e) NULL)
  status <- if (is.null(r)) NA_integer_ else status_code(r)
  raw <- if (identical(status, 200L)) content(r, "raw") else raw(0)
  text <- tryCatch(rawToChar(raw), error = function(e) "")
  list(status = status, raw = raw, text = text)
}

crossref_xml_link <- function(doi) {
  j <- get_json(paste0("https://api.crossref.org/works/", doi), tries = 1)
  l <- Filter(function(z) grepl("xml", z$`content-type` %||% ""), j$message$link)
  if (length(l)) l[[1]]$URL else NA_character_
}

page_xml_link <- function(doi, pattern) {
  r <- tryCatch(GET(paste0("https://doi.org/", doi), UA, timeout(120)), error = function(e) NULL)
  if (is.null(r) || status_code(r) != 200) return(NA_character_)
  html <- content(r, "text", encoding = "UTF-8")
  m <- regmatches(html, regexec(pattern, html))[[1]]
  if (length(m) < 2) return(NA_character_)
  link <- m[2]
  if (startsWith(link, "/")) link <- paste0(sub("^(https?://[^/]+).*$", "\\1", r$url), link)
  link
}

save_xml <- function(raw, file) {
  writeBin(raw, paste0(file, ".part"))
  file.rename(paste0(file, ".part"), file)
}

if ("fetch" %in% STAGE) {
  lk <- read.csv(lookup_file, colClasses = "character")
  papers$pmcid <- lk$pmcid[match(papers$paper_id, lk$paper_id)]
  tried <- if (file.exists(log_file)) unique(read.csv(log_file, colClasses = "character")$paper_id) else character(0)

  # 1. PubMed Central through NCBI's E-utilities, 20 articles per request.
  # (Europe PMC gives the same articles, but rewritten: it adds sections of its
  # own, such as "Associated Data" and the keywords, and splits equations from
  # their sentences; it also answered in 15 seconds or more per article.)
  # NCBI's answer wraps the articles in <pmc-articleset>; each <article> is
  # saved as its own document. Namespaces are declared inside the articles.
  todo <- which(!file.exists(papers$file) & !papers$paper_id %in% tried & !is.na(papers$pmcid))
  message(length(todo), " papers to fetch from PubMed Central")
  for (s in split(todo, ceiling(seq_along(todo) / 20))) {
    pmc_num <- sub("^PMC", "", papers$pmcid[s])
    url <- paste0("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&tool=corpus-build&id=",
                  paste(pmc_num, collapse = ","))
    res <- NULL
    for (attempt in 1:3) {
      res <- fetch_one(url)
      if (identical(res$status, 200L)) break
      Sys.sleep(if (identical(res$status, 429L)) 60 else 10)
    }
    arts <- if (identical(res$status, 200L)) {
      tryCatch(xml2::xml_find_all(xml2::read_xml(res$raw), "/pmc-articleset/article"),
               error = function(e) list())
    } else list()
    art_text <- vapply(arts, as.character, "")
    # which article is which: by the PMC number among its article ids
    art_ids <- lapply(arts, function(a) sub("^PMC", "", xml2::xml_text(xml2::xml_find_all(a, "./front/article-meta/article-id"))))
    for (j in seq_along(s)) {
      k <- s[j]
      a <- which(vapply(art_ids, function(ids) pmc_num[j] %in% ids, TRUE))
      x <- if (length(a) == 1) paste0('<?xml version="1.0" encoding="UTF-8"?>\n', art_text[a]) else ""
      result <- if (!identical(res$status, 200L)) "http_error" else if (!nzchar(x)) "not_returned" else
        check_xml(x, papers$doi[k], papers$title[k])
      append_csv(data.frame(paper_id = papers$paper_id[k], doi = papers$doi[k], source = "pmc",
                            url = url, status = res$status, result = result,
                            chars = nchar(x, type = "bytes"), time = format(Sys.time())), log_file)
      if (result == "ok") save_xml(charToRaw(enc2utf8(x)), papers$file[k])
    }
    message(sprintf("PMC %s: %d files", format(Sys.time(), "%H:%M:%S"), sum(file.exists(papers$file))))
    Sys.sleep(0.4)  # NCBI allows 3 requests a second without a key
  }

  # 2. Papers still without XML: the publisher, Crossref's XML link, Europe PMC
  tried <- if (file.exists(log_file)) read.csv(log_file, colClasses = "character") else data.frame(paper_id = character(0), source = character(0))
  tried <- unique(tried$paper_id[tried$source != "pmc"])
  todo <- which(!file.exists(papers$file) & !papers$paper_id %in% tried)
  message(length(todo), " papers to try at the publisher")
  for (n in seq_along(todo)) {
    k <- todo[n]
    urls <- c(
      publisher = if (!is.null(FALLBACK[[CORPUS]]) && !is.na(papers$doi[k])) sprintf(FALLBACK[[CORPUS]], papers$doi[k]) else NA,
      crossref = NA,
      page = NA,
      europepmc = if (!is.na(papers$pmcid[k])) paste0(EPMC, papers$pmcid[k], "/fullTextXML") else NA)
    for (src in names(urls)) {
      if (src == "crossref") {
        if (is.na(papers$doi[k])) next
        urls[src] <- crossref_xml_link(papers$doi[k])
      }
      if (src == "page") {
        if (is.null(PAGE_XML[[CORPUS]]) || is.na(papers$doi[k])) next
        urls[src] <- page_xml_link(papers$doi[k], PAGE_XML[[CORPUS]])
      }
      if (is.na(urls[src])) next
      res <- fetch_one(urls[src])
      result <- if (identical(res$status, 200L)) check_xml(res$text, papers$doi[k], papers$title[k]) else "http_error"
      append_csv(data.frame(paper_id = papers$paper_id[k], doi = papers$doi[k], source = src,
                            url = urls[src], status = res$status, result = result,
                            chars = nchar(res$text, type = "bytes"), time = format(Sys.time())), log_file)
      Sys.sleep(WAIT)
      if (result == "ok") {
        save_xml(res$raw, papers$file[k])
        break
      }
      if (identical(res$status, 429L)) stop("Refused with 429 by ", urls[src], "; wait and run again")
    }
    if (n %% 50 == 0) message(sprintf("[%d/%d] %s, %d files", n, length(todo),
                                      format(Sys.time(), "%H:%M"), sum(file.exists(papers$file))))
  }
}

# --- finish: zip, missing list, manifest ----------------------------------------

# Adds columns to the manifest without rewriting the rest of it: each record
# (one line, or more when a title holds a line break) gets the new values at
# its end, so quoting, encoding and line endings stay as they were.
add_columns <- function(path, values) {
  raw <- readBin(path, "raw", file.size(path))
  txt <- rawToChar(raw)
  Encoding(txt) <- "UTF-8"
  eol <- if (grepl("\r\n", txt, fixed = TRUE)) "\r\n" else "\n"
  ends_with_eol <- endsWith(txt, eol)
  lines <- strsplit(txt, eol, fixed = TRUE)[[1]]
  quotes <- cumsum(lengths(regmatches(lines, gregexpr('"', lines, fixed = TRUE))))
  last_of_record <- which(quotes %% 2 == 0)
  stopifnot(length(last_of_record) == nrow(values) + 1)
  q <- function(x) ifelse(is.na(x), "", paste0('"', x, '"'))
  add <- c(paste0(",", paste(q(names(values)), collapse = ",")),
           do.call(paste, c(lapply(values, function(v) paste0(",", q(v))), sep = "")))
  lines[last_of_record] <- paste0(lines[last_of_record], add)
  out <- paste0(paste(lines, collapse = eol), if (ends_with_eol) eol else "")
  writeBin(charToRaw(enc2utf8(out)), path)
}

if ("finish" %in% STAGE) {
  have <- file.exists(papers$file)
  # no log when no paper was in PubMed Central and no publisher gave a link
  log <- if (file.exists(log_file)) read.csv(log_file, colClasses = "character") else
    data.frame(paper_id = character(0), source = character(0), status = character(0), result = character(0))
  ok_src <- log[log$result == "ok", ]
  papers$source <- ifelse(have, ok_src$source[match(papers$paper_id, ok_src$paper_id)], NA)

  why <- vapply(papers$paper_id[!have], function(id) {
    l <- log[log$paper_id == id, ]
    if (!nrow(l)) return("not in PubMed Central; no publisher XML link")
    paste(paste0(l$source, ": ", ifelse(l$result == "http_error", paste("HTTP", l$status), l$result)), collapse = "; ")
  }, "")
  write.csv(data.frame(paper_id = papers$paper_id[!have], doi = papers$doi[!have], reason = why),
            file.path(OUT, paste0(CORPUS, "_xml_missing.csv")), row.names = FALSE)
  # no XML at all: no zip, no manifest columns, no paper list
  if (!any(have)) {
    message(CORPUS, ": no paper has XML; see ", CORPUS, "_xml_missing.csv")
    quit(save = "no", status = 0)
  }

  zip_out <- file.path(OUT, paste0(CORPUS, "_xml.zip"))
  if (file.exists(zip_out)) unlink(zip_out)
  zip::zip(zip_out, files = basename(papers$file[have]), root = JATS_DIR)
  stopifnot(setequal(zip::zip_list(zip_out)$filename, basename(papers$file[have])))

  write.csv(data.frame(doi = ifelse(is.na(papers$doi), "", papers$doi)[have],
                       xml_file = basename(papers$file[have])),
            file.path(OUT, "read_manifest.csv"), row.names = FALSE)

  m <- match(manifest$paper_id, papers$paper_id[have])
  if (!"jats_file" %in% names(manifest)) {
    add_columns(MANIFEST, data.frame(
      jats_file = ifelse(is.na(m), NA, paste0("jats/", basename(papers$file[have])[m])),
      jats_source = papers$source[have][m]))
  }
  message(sprintf("%s: %d of %d papers have XML (%s); %d without. Wrote %s",
                  CORPUS, sum(have), nrow(papers),
                  paste(names(table(papers$source)), table(papers$source), sep = " ", collapse = ", "),
                  sum(!have), zip_out))
}
