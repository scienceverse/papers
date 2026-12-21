# Full-text XML (JATS) of every open-access article of a Springer Nature
# journal (Springer, Nature Portfolio, BMC, Palgrave), from the Springer Nature
# Open Access API, queried by the journal's ISSN, 25 articles a request.
# For journals that PubMed Central holds only in part (see pmc_build.R for
# those it holds completely).
#
# Stages (run in this order; each can be run again):
#   fetch     api.springernature.com/openaccess/jats?q=issn:<ISSN>, 25 records a
#             request, one request a second -> OUT/xml/<id>.xml, one file per
#             article. Log: OUT/fetch_log.csv (one row per request). The free
#             key allows about 500 requests a day (starts again at midnight
#             UTC): the stage stops at the limit, and continues where it
#             stopped when it is run again.
#   manifest  the article type, whether the XML has a body with sections or
#             paragraphs, and the licence; writes <name>/manifest.csv,
#             <name>/excluded.csv and OUT/<name>_xml.zip
# Then read the files with metacheck:
#   Rscript read_xml.R ... (see downloading_articles.md)
#
# id: the DOI with every character other than a letter or digit as "_".
# OUT: <name>_corpus next to this repository (the XML is a release asset, not
# committed). Requirements: SPRINGER_OA_API_KEY in .Renviron; R packages httr,
# xml2, zip.
#
# Usage (from the repository root):
#   Rscript springer_oa_build.R <name> <ISSN> fetch [from year]
#   Rscript springer_oa_build.R <name> <ISSN> manifest [from year]
# e.g. Rscript springer_oa_build.R hssc 2662-9992 fetch

library(httr); library(xml2)
a <- commandArgs(TRUE)
NAME <- a[1]; ISSN <- a[2]; STAGE <- a[3]
FROM_YEAR <- if (length(a) >= 4) as.integer(a[4]) else NA
OUT <- file.path("..", paste0(NAME, "_corpus"))
UA <- user_agent("corpus-build/0.1 (github.com/scienceverse/papers)")
PAGE <- 25
dir.create(file.path(OUT, "xml"), showWarnings = FALSE, recursive = TRUE)
dir.create(NAME, showWarnings = FALSE)
id_of <- function(doi) gsub("[^A-Za-z0-9]", "_", doi)
`%||%` <- function(x, y) if (is.null(x) || !length(x)) y else x

if (STAGE == "fetch") {
  key <- Sys.getenv("SPRINGER_OA_API_KEY"); if (!nzchar(key)) stop("no SPRINGER_OA_API_KEY")
  log_file <- file.path(OUT, "fetch_log.csv")
  done <- if (file.exists(log_file)) { l <- read.csv(log_file); l$start[l$result == "ok"] } else integer(0)
  start <- 1; total <- Inf
  q <- paste0("issn:", ISSN, if (!is.na(FROM_YEAR)) paste0(" AND onlinedatefrom:", FROM_YEAR, "-01-01"))
  while (start <= total) {
    if (start %in% done && is.finite(total)) { start <- start + PAGE; next }
    r <- tryCatch(GET("https://api.springernature.com/openaccess/jats", UA, timeout(180),
                      query = list(q = q, s = start, p = PAGE, api_key = key)), error = function(e) NULL)
    st <- if (is.null(r)) NA else status_code(r)
    if (is.null(r) || st != 200) {
      msg <- if (is.null(r)) "no answer" else substr(content(r, "text", encoding = "UTF-8"), 1, 200)
      write.table(data.frame(start = start, status = st, n = 0, result = "failed", time = format(Sys.time())), log_file,
                  sep = ",", row.names = FALSE, col.names = !file.exists(log_file), append = file.exists(log_file))
      # 403/429: the day's requests are used up (the key itself was checked by the first request)
      if (identical(st, 429L) || identical(st, 403L)) stop("Springer's limit at record ", start, " (", msg, "); run again tomorrow")
      message("request failed at ", start, ": ", st, " ", msg); Sys.sleep(30); next
    }
    doc <- read_xml(content(r, "raw"), options = c("NOERROR", "NOWARNING", "HUGE"))
    total <- as.integer(xml_text(xml_find_first(doc, "//result/total")))
    arts <- xml_find_all(doc, "//records/article")
    for (art in arts) {
      doi <- tolower(xml_text(xml_find_first(art, "./front/article-meta/article-id[@pub-id-type='doi']")))
      if (is.na(doi) || !length(xml_find_all(art, "./body"))) next
      write_xml(read_xml(as.character(art)), file.path(OUT, "xml", paste0(id_of(doi), ".xml")))
    }
    write.table(data.frame(start = start, status = st, n = length(arts), result = "ok", time = format(Sys.time())), log_file,
                sep = ",", row.names = FALSE, col.names = !file.exists(log_file), append = file.exists(log_file))
    if (start %% 500 == 1) message(format(Sys.time(), "%H:%M:%S"), " ", start, " of ", total)
    start <- start + PAGE; Sys.sleep(1)
  }
  message(length(list.files(file.path(OUT, "xml"))), " files")
}

if (STAGE == "manifest") {
  f <- list.files(file.path(OUT, "xml"), full.names = TRUE, pattern = "[.]xml$")
  info <- do.call(rbind, lapply(f, function(p) {
    x <- read_xml(p, options = c("NOERROR", "NOWARNING", "HUGE"))
    t1 <- function(xp) { v <- xml_text(xml_find_first(x, xp)); if (is.na(v)) "" else v }
    body <- xml_find_first(x, "/article/body")
    data.frame(
      doi = tolower(t1("/article/front/article-meta/article-id[@pub-id-type='doi']")),
      title = t1("/article/front/article-meta/title-group/article-title"),
      year = { y <- t1("(/article/front/article-meta/pub-date[@publication-format='print' or @pub-type='ppub']/year)[1]")
               if (nzchar(y)) y else t1("(/article/front/article-meta/pub-date/year)[1]") },
      volume = t1("/article/front/article-meta/volume"), issue = t1("/article/front/article-meta/issue"),
      article_type = xml_attr(x, "article-type") %||% "",
      license = sub(".*/licenses/([a-z-]+)/([0-9.]+).*", "CC-\\1 \\2",
                    xml_attr(xml_find_first(x, "/article/front/article-meta/permissions/license"), "href") %||% ""),
      sections = if (inherits(body, "xml_missing")) 0L else length(xml_find_all(body, ".//sec")),
      paras = if (inherits(body, "xml_missing")) 0L else length(xml_find_all(body, ".//p")),
      refs = length(xml_find_all(x, "/article/back//ref")),
      xml_file = basename(p))
  }))
  info$id <- id_of(info$doi)
  if (!is.na(FROM_YEAR)) info <- info[suppressWarnings(as.integer(info$year)) >= FROM_YEAR, ]
  notice <- info$article_type %in% c("correction", "retraction", "expression-of-concern", "addendum", "announcement", "index")
  nofull <- info$sections == 0 & info$paras < 10
  keep <- !notice & !nofull
  ex <- info[!keep, ]; ex$reason <- ifelse(notice[!keep], paste("notice:", ex$article_type), "no full text in the XML")
  write.csv(info[keep, c("doi", "id", "title", "year", "volume", "issue", "article_type", "license", "sections", "refs", "xml_file")],
            file.path(NAME, "manifest.csv"), row.names = FALSE)
  write.csv(ex[, c("doi", "title", "year", "article_type", "reason")], file.path(NAME, "excluded.csv"), row.names = FALSE)
  zip::zip(normalizePath(file.path(OUT, paste0(NAME, "_xml.zip")), mustWork = FALSE), info$xml_file[keep], root = file.path(OUT, "xml"))
  cat(sum(keep), "articles in the manifest,", nrow(ex), "excluded\n"); print(table(info$year[keep]))
  print(table(ex$reason))
}
