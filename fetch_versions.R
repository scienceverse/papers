# Download every XML version of a corpus's papers that can be had, one folder per source:
#   <OUT>/xml/pmc/<id>.xml         PubMed Central, from NCBI E-utilities (JATS)
#   <OUT>/xml/europepmc/<id>.xml   PubMed Central, from Europe PMC (JATS, rewritten by Europe PMC)
#   <OUT>/xml/publisher/<id>.xml   the publisher's own XML (JATS, or Elsevier's or Wiley's format)
# The browser downloads (Wiley, SAGE, Taylor & Francis, AHA, Science, PNAS, MDPI, ...) are listed by
# the stage "browser_list" and done by fetch_browser_list.R. See downloading_articles.md,
# "How to download the XML of a corpus".
#
# Usage: Rscript fetch_versions.R <manifest.csv> <OUT> <stage>
#   stages: lookup pmc europepmc springer elsevier direct browser_list
# Keys from .Renviron: SPRINGER_OA_API_KEY, ELSEVIER_API_KEY.
# A file is kept only when it is the paper's article (its DOI is in it) and has text.
library(httr)
a <- commandArgs(TRUE)
MANIFEST <- a[1]; OUT <- a[2]; STAGE <- a[3]
UA  <- user_agent("corpus-build/0.1 (github.com/scienceverse/papers)")
BUA <- user_agent("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36")

m <- read.csv(MANIFEST, colClasses = "character", na.strings = c("", "NA"))
m$paper_id <- sub("[.]pdf$", "", basename(m$pdf_file))
m <- m[!is.na(m$doi), ]
m$prefix <- sub("/.*", "", m$doi)
dir.create(file.path(OUT, "xml"), showWarnings = FALSE, recursive = TRUE)
file_of <- function(src, id) file.path(OUT, "xml", src, paste0(id, ".xml"))

log_row <- function(id, doi, src, url, status, result) {
  f <- file.path(OUT, paste0("fetch_log_", STAGE, ".csv"))
  write.table(data.frame(paper_id = id, doi = doi, source = src, url = url, status = status, result = result,
                         time = format(Sys.time())), f, sep = ",", row.names = FALSE, qmethod = "double",
              col.names = !file.exists(f), append = file.exists(f))
}

# Is x (text) this paper's article with text? Returns "ok" or the reason it is not.
check_xml <- function(x, doi) {
  head <- substr(x, 1, 200000)
  if (!grepl("<(article|component|full-text-retrieval-response)[[:space:]>]", substr(x, 1, 20000)))
    return("not_article_xml")
  if (!grepl(tolower(doi), tolower(head), fixed = TRUE)) return("doi_not_in_file")
  if (!grepl("<body[[:space:]>]|<ce:sections[[:space:]>]|<ce:para[[:space:]>]", x)) return("no_text")
  "ok"
}
save_xml <- function(x, src, id) {
  f <- file_of(src, id); dir.create(dirname(f), showWarnings = FALSE, recursive = TRUE)
  if (!grepl("^<\\?xml", x)) x <- paste0('<?xml version="1.0" encoding="UTF-8"?>\n', x)
  con <- file(paste0(f, ".part"), "wb"); writeBin(charToRaw(enc2utf8(x)), con); close(con)
  file.rename(paste0(f, ".part"), f)
}
get <- function(url, ..., tries = 3) {
  for (i in seq_len(tries)) {
    r <- tryCatch(GET(url, ..., timeout(120)), error = function(e) NULL)
    if (!is.null(r) && !status_code(r) %in% c(429, 500, 502, 503, 504)) return(r)
    Sys.sleep(if (!is.null(r) && status_code(r) == 429) 60 else 10)
  }
  r
}
txt <- function(r) if (is.null(r)) "" else tryCatch(content(r, "text", encoding = "UTF-8"), error = function(e) "")
st  <- function(r) if (is.null(r)) NA_integer_ else status_code(r)
todo <- function(src) m[!file.exists(file_of(src, m$paper_id)), ]

# --- lookup: PMC ids for all DOIs ----------------------------------------------
if (STAGE == "lookup") {
  ids <- character(0)
  for (s in split(tolower(m$doi), ceiling(seq_along(m$doi) / 200))) {
    j <- jsonlite::fromJSON(txt(get("https://pmc.ncbi.nlm.nih.gov/tools/idconv/api/v1/articles/", UA,
          query = list(ids = paste(s, collapse = ","), format = "json", tool = "corpus-build"))), simplifyVector = FALSE)
    got <- vapply(j$records, function(z) z$pmcid %||% NA_character_, "")
    names(got) <- tolower(vapply(j$records, function(z) z$doi %||% z[["requested-id"]] %||% NA_character_, ""))
    ids <- c(ids, unname(got[s])); Sys.sleep(0.4)
  }
  write.csv(data.frame(paper_id = m$paper_id, doi = m$doi, pmcid = ids), file.path(OUT, "lookup.csv"), row.names = FALSE)
  message(sum(!is.na(ids)), " of ", nrow(m), " in PMC")
}
lk <- if (file.exists(file.path(OUT, "lookup.csv"))) read.csv(file.path(OUT, "lookup.csv"), colClasses = "character", na.strings = c("", "NA")) else NULL
m$pmcid <- if (is.null(lk)) NA else lk$pmcid[match(m$paper_id, lk$paper_id)]

# --- pmc: NCBI efetch, 20 per request, matched by PMC id -----------------------
if (STAGE == "pmc") {
  t <- todo("pmc"); t <- t[!is.na(t$pmcid), ]
  for (s in split(seq_len(nrow(t)), ceiling(seq_len(nrow(t)) / 20))) {
    r <- get("https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi", UA,
             query = list(db = "pmc", tool = "corpus-build", id = paste(sub("PMC", "", t$pmcid[s]), collapse = ",")))
    d <- tryCatch(xml2::read_xml(content(r, "raw")), error = function(e) NULL)
    arts <- if (is.null(d)) list() else xml2::xml_find_all(d, "/pmc-articleset/article")
    got <- vapply(arts, function(z) {
      v <- xml2::xml_text(xml2::xml_find_all(z, ".//front/article-meta/article-id[@pub-id-type='pmc' or @pub-id-type='pmcid']"))
      v <- sub("^PMC", "", v); if (length(v)) v[1] else NA_character_ }, "")
    for (i in s) {
      k <- match(sub("PMC", "", t$pmcid[i]), got)
      if (is.na(k)) { log_row(t$paper_id[i], t$doi[i], "pmc", t$pmcid[i], st(r), "not_returned"); next }
      x <- as.character(arts[[k]]); res <- check_xml(x, t$doi[i])
      if (res == "ok") save_xml(x, "pmc", t$paper_id[i])
      log_row(t$paper_id[i], t$doi[i], "pmc", t$pmcid[i], st(r), res)
    }
    Sys.sleep(0.4)
  }
}

# --- europepmc: fullTextXML by PMC id -------------------------------------------
if (STAGE == "europepmc") {
  t <- todo("europepmc"); t <- t[!is.na(t$pmcid), ]
  for (i in seq_len(nrow(t))) {
    u <- paste0("https://www.ebi.ac.uk/europepmc/webservices/rest/", t$pmcid[i], "/fullTextXML")
    r <- get(u, UA); x <- if (identical(st(r), 200L)) txt(r) else ""
    res <- if (nzchar(x)) check_xml(x, t$doi[i]) else "no_answer"
    if (res == "ok") save_xml(x, "europepmc", t$paper_id[i])
    log_row(t$paper_id[i], t$doi[i], "europepmc", u, st(r), res); Sys.sleep(1)
  }
}

# --- springer: Springer Nature Open Access API (open-access articles only) -------
if (STAGE == "springer") {
  t <- todo("publisher"); t <- t[t$prefix %in% c("10.1007", "10.1038", "10.1186", "10.3758", "10.1057", "10.1140", "10.1245"), ]
  for (i in seq_len(nrow(t))) {
    r <- get("https://api.springernature.com/openaccess/jats", query = list(q = paste0("doi:", t$doi[i]), api_key = Sys.getenv("SPRINGER_OA_API_KEY")))
    if (!identical(st(r), 200L)) {   # a daily limit or a refused key: stop, do not record it as "not open access"
      log_row(t$paper_id[i], t$doi[i], "springer_oa_api", t$doi[i], st(r), "refused")
      stop("Springer API answered ", st(r), " at ", t$doi[i], ": ", substr(txt(r), 1, 300))
    }
    x <- txt(r); d <- tryCatch(xml2::read_xml(x), error = function(e) NULL)
    art <- if (is.null(d)) NULL else xml2::xml_find_first(d, "//records/article")
    res <- if (is.null(art) || inherits(art, "xml_missing")) "not_open_access_or_not_found" else check_xml(x <- as.character(art), t$doi[i])
    if (res == "ok") save_xml(x, "publisher", t$paper_id[i])
    log_row(t$paper_id[i], t$doi[i], "springer_oa_api", t$doi[i], st(r), res); Sys.sleep(1.1)
  }
}

# --- elsevier: Elsevier article retrieval API (open access and TU/e subscriptions) --
if (STAGE == "elsevier") {
  t <- todo("publisher"); t <- t[t$prefix == "10.1016", ]
  for (i in seq_len(nrow(t))) {
    u <- paste0("https://api.elsevier.com/content/article/doi/", t$doi[i])
    r <- get(u, add_headers("X-ELS-APIKey" = Sys.getenv("ELSEVIER_API_KEY"), Accept = "text/xml"))
    x <- if (identical(st(r), 200L)) txt(r) else ""
    res <- if (nzchar(x)) check_xml(x, t$doi[i]) else "no_answer"
    if (res == "ok") save_xml(x, "publisher", t$paper_id[i])
    log_row(t$paper_id[i], t$doi[i], "elsevier_api", u, st(r), res); Sys.sleep(0.5)
  }
}

# --- direct: PLOS and Frontiers links, and the XML links publishers give Crossref --
if (STAGE == "direct") {
  plos <- c(pone = "plosone", pbio = "plosbiology", pmed = "plosmedicine", pcbi = "ploscompbiol", pgen = "plosgenetics",
            ppat = "plospathogens", pntd = "plosntds", pdig = "digitalhealth", pclm = "climate", pgph = "globalpublichealth",
            pwat = "water", pmen = "mentalhealth", pcsy = "complexsystems", pstr = "sustainabilitytransformation")
  skip <- c("10.1016", "10.1002", "10.1111", "10.1177", "10.1080", "10.1007", "10.1038", "10.1186", "10.3758", "10.1057",
            "10.1098", "10.1161", "10.1126", "10.1073", "10.1113", "10.3390")   # Elsevier, Springer, or the browser
  t <- todo("publisher"); t <- t[!t$prefix %in% skip, ]
  for (i in seq_len(nrow(t))) {
    doi <- t$doi[i]; urls <- character(0)
    if (t$prefix[i] == "10.1371") {
      j <- sub("^journal[.]([a-z]+)[.].*", "\\1", sub("^10.1371/", "", doi))
      if (!is.na(plos[j])) urls <- sprintf("https://journals.plos.org/%s/article/file?id=%s&type=manuscript", plos[[j]], doi)
    } else if (t$prefix[i] == "10.3389") {
      # the XML link needs the journal's name: take the page the DOI leads to
      r <- get(paste0("https://doi.org/", doi), BUA, tries = 2)
      page <- if (is.null(r)) "" else r$url
      if (grepl("/journals/[^/]+/articles/", page)) urls <- sub("/(full|abstract)([?#].*)?$", "/xml/nlm", page)
    } else {
      cr <- tryCatch(jsonlite::fromJSON(txt(get(paste0("https://api.crossref.org/works/", doi), UA)), simplifyVector = FALSE), error = function(e) NULL)
      l <- Filter(function(z) grepl("xml", z$`content-type` %||% ""), cr$message$link)
      urls <- unique(vapply(l, function(z) z$URL, ""))
      Sys.sleep(0.5)
    }
    if (!length(urls)) { log_row(t$paper_id[i], doi, "direct", NA, NA, "no_xml_link"); next }
    res <- "none"
    for (u in urls) {
      r <- get(u, BUA, tries = 2); x <- if (identical(st(r), 200L)) txt(r) else ""
      res <- if (nzchar(x)) check_xml(x, doi) else paste0("http_", st(r))
      log_row(t$paper_id[i], doi, "direct", u, st(r), res)
      if (res == "ok") { save_xml(x, "publisher", t$paper_id[i]); break }
      Sys.sleep(1)
    }
    Sys.sleep(1)
  }
}

# --- browser_list: the papers whose publisher XML needs the browser ---------------
if (STAGE == "browser_list") {
  # publishers on Atypon's platform serve <host>/doi/full-xml/<DOI>
  host <- c("10.1002" = "https://onlinelibrary.wiley.com/doi/full-xml/", "10.1111" = "https://onlinelibrary.wiley.com/doi/full-xml/",
            "10.1113" = "https://physoc.onlinelibrary.wiley.com/doi/full-xml/",
            "10.1177" = "https://journals.sagepub.com/doi/full-xml/", "10.1080" = "https://www.tandfonline.com/doi/full-xml/",
            "10.1098" = "https://royalsocietypublishing.org/doi/full-xml/", "10.1161" = "https://www.ahajournals.org/doi/full-xml/",
            "10.1126" = "https://www.science.org/doi/full-xml/", "10.1073" = "https://www.pnas.org/doi/full-xml/")
  t <- todo("publisher")
  b <- t[t$prefix %in% names(host), ]
  b$url <- paste0(host[b$prefix], b$doi)
  # MDPI: the article page (where the DOI leads) followed by /xml
  md <- t[t$prefix == "10.3390", ]
  md$url <- vapply(md$doi, function(d) { r <- get(paste0("https://doi.org/", d), BUA, tries = 2)
    if (is.null(r) || !grepl("mdpi.com/", r$url)) NA_character_ else paste0(sub("/$", "", r$url), "/xml") }, "")
  # links publishers gave Crossref that refused a plain request (Hindawi, PeerJ, ...)
  dl <- file.path(OUT, "fetch_log_direct.csv")
  rf <- if (file.exists(dl)) read.csv(dl, colClasses = "character") else data.frame(paper_id = character(0), url = character(0), result = character(0))
  rf <- rf[rf$result == "http_403" & !rf$paper_id %in% c(b$paper_id, md$paper_id), ]
  rf <- rf[!duplicated(rf$paper_id), ]
  cr <- t[match(rf$paper_id, t$paper_id), ]; cr$url <- rf$url
  all <- rbind(b[, c("paper_id", "doi", "url")], md[, c("paper_id", "doi", "url")], cr[!is.na(cr$paper_id), c("paper_id", "doi", "url")])
  all <- all[!is.na(all$url), ]
  # (an empty list still gets its file, with no rows)
  all$file <- if (nrow(all)) file_of("publisher", all$paper_id) else character(0)
  write.csv(all, file.path(OUT, "browser_list.csv"), row.names = FALSE)
  message(nrow(all), " papers for the browser")
}
message(STAGE, " done ", format(Sys.time()))
