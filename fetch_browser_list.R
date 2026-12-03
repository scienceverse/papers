# Download publisher XML through a real browser (Vivaldi, own profile, remote debugging),
# for publishers behind Cloudflare: Wiley, SAGE, Taylor & Francis, AHA, Science, PNAS, MDPI.
# Usage: Rscript fetch_browser_list.R <list.csv> <log.csv> <port> <profile>
#   <port>: any free port for the browser's remote debugging (such as 9229); <profile>: a folder
#   for this run's own browser profile (made when missing). Run it on the institution's network.
#   The browser is Vivaldi unless BROWSER_EXE names another Chromium browser (Chrome, Edge).
#   list.csv has paper_id, doi, url, file (written by fetch_versions.R browser_list).
# One page every 15 seconds. A host is given up after 3 failures in a row; the run stops on 429.
# Publishers that send the XML as a file to download (MDPI) instead of a page: the browser
# saves downloads into <profile>_downloads without asking, and the script takes the file from there.
library(chromote)
a <- commandArgs(TRUE)
LIST <- a[1]; LOG <- a[2]; PORT <- as.integer(a[3]); PROFILE <- a[4]
DL <- paste0(PROFILE, "_downloads"); dir.create(DL, showWarnings = FALSE, recursive = TRUE)
DL_WAIT <- 30
WAIT <- 15; CHECK_WAIT <- 30; LOAD_WAIT <- 60
BROWSER <- Sys.getenv("BROWSER_EXE", file.path(Sys.getenv("LOCALAPPDATA"), "Vivaldi/Application/vivaldi.exe"))
m <- read.csv(LIST, colClasses = "character")
m$host <- sub("^https://([^/]+)/.*", "\\1", m$url)
set.seed(1); m <- m[sample(nrow(m)), ]   # mix the hosts, so no host gets many requests in a row

# Save downloads without asking: Chromium's download settings and Vivaldi's own
# "start downloads automatically", written into the profile while the browser is closed.
set_download_prefs <- function() {
  f <- file.path(PROFILE, "Default", "Preferences"); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  p <- if (file.exists(f)) jsonlite::read_json(f, simplifyVector = FALSE) else list()
  p$download$prompt_for_download <- FALSE
  p$download$default_directory <- normalizePath(DL, winslash = "\\")
  p$download$directory_upgrade <- TRUE
  p$savefile$default_directory <- normalizePath(DL, winslash = "\\")
  p$vivaldi$downloads$start_automatically <- TRUE
  jsonlite::write_json(p, f, auto_unbox = TRUE, null = "null", digits = NA)
}
tab_list <- function() tryCatch(jsonlite::fromJSON(sprintf("http://127.0.0.1:%d/json/list", PORT)), error = function(e) NULL)
start_browser <- function(url) {
  if (!is.null(tab_list())) return(invisible(FALSE))
  dir.create(PROFILE, showWarnings = FALSE, recursive = TRUE)
  set_download_prefs()
  system2(BROWSER, c(shQuote(paste0("--user-data-dir=", PROFILE)), paste0("--remote-debugging-port=", PORT),
                     "--no-first-run", "--no-default-browser-check", url), wait = FALSE)
  for (i in 1:30) { Sys.sleep(1); if (!is.null(tab_list())) break }
  Sys.sleep(10); invisible(TRUE)
}
options(chromote.timeout = 90)
last_doc <- new.env()
connect_browser <- function() {
  tabs <- tab_list(); tab <- tabs[tabs$type == "page", ]
  if (!nrow(tab)) stop("No page tab open on port ", PORT)
  cm <- Chromote$new(browser = ChromeRemote$new(host = "127.0.0.1", port = PORT))
  session <<- ChromoteSession$new(parent = cm, targetId = tab$id[1])
  invisible(session$Network$enable()); invisible(session$Page$enable())
  session$Network$responseReceived(callback_ = function(ev) {
    if (identical(ev$type, "Document")) { last_doc$id <- ev$requestId; last_doc$status <- ev$response$status }
  })
}
fetch_in_browser <- function(url, tries = 2) {
  last_doc$id <- NULL; last_doc$status <- NA_integer_
  loaded <- tryCatch({
    loaded <- session$Page$loadEventFired(wait_ = FALSE, timeout_ = LOAD_WAIT)
    nav <- session$Page$navigate(url, wait_ = FALSE); nav$catch(function(e) NULL); loaded
  }, error = function(e) NULL)
  if (is.null(loaded)) return(list(status = NA_integer_, text = ""))
  tryCatch(session$wait_for(loaded), error = function(e) NULL)
  if (is.null(last_doc$id)) { if (tries > 1) return(fetch_in_browser(url, tries - 1)); return(list(status = NA_integer_, text = "")) }
  if (!identical(as.integer(last_doc$status), 200L)) {   # a Cloudflare check page first, then the answer
    t0 <- Sys.time()
    while (!identical(as.integer(last_doc$status), 200L) && difftime(Sys.time(), t0, units = "secs") < CHECK_WAIT) later::run_now(1)
    if (identical(as.integer(last_doc$status), 200L)) later::run_now(2)
  }
  b <- NULL
  for (attempt in 1:3) { b <- tryCatch(session$Network$getResponseBody(requestId = last_doc$id), error = function(e) NULL); if (!is.null(b)) break; later::run_now(2) }
  if (is.null(b)) return(list(status = last_doc$status, text = ""))
  text <- if (isTRUE(b$base64Encoded)) rawToChar(jsonlite::base64_dec(b$body)) else b$body
  Encoding(text) <- "UTF-8"
  list(status = as.integer(last_doc$status), text = text)
}
check_xml <- function(x, doi) {
  if (!grepl("<(article|component)[[:space:]>]", substr(x, 1, 20000))) return("not_article_xml")
  if (!grepl(tolower(doi), tolower(substr(x, 1, 200000)), fixed = TRUE)) return("doi_not_in_file")
  if (!grepl("<body[[:space:]>]", x)) return("no_text")
  "ok"
}

todo <- which(!file.exists(m$file))
if (!length(todo)) { message("nothing to do"); quit("no") }
home <- function(u) sub("^(https://[^/]+/).*", "\\1", u)   # an XML link can start a download instead of a page
start_browser(home(m$url[todo[1]]))
connect_browser()
allow_downloads <- function() {
  p <- normalizePath(DL, winslash = "\\")
  ok <- tryCatch({ session$Browser$setDownloadBehavior(behavior = "allow", downloadPath = p); TRUE }, error = function(e) FALSE)
  if (!ok) ok <- tryCatch({ session$Page$setDownloadBehavior(behavior = "allow", downloadPath = p); TRUE },
                          error = function(e) { message("setDownloadBehavior failed: ", conditionMessage(e)); FALSE })
  invisible(ok)
}
allow_downloads()
# a file the browser saved since `before` (a listing of DL), once it is complete
new_download <- function(before) {
  t0 <- Sys.time()
  repeat {
    now <- list.files(DL, full.names = TRUE)
    f <- setdiff(now, before); f <- f[!grepl("[.](crdownload|tmp)$", f)]
    if (length(f) && !any(grepl("[.]crdownload$", setdiff(now, before)))) return(f[1])
    if (difftime(Sys.time(), t0, units = "secs") > DL_WAIT) return(NA_character_)
    Sys.sleep(1)
  }
}
fails <- setNames(integer(length(unique(m$host))), unique(m$host))
for (k in seq_along(todo)) {
  i <- todo[k]
  if (fails[[m$host[i]]] >= 3) next
  before <- list.files(DL, full.names = TRUE)
  res <- fetch_in_browser(m$url[i])
  if (is.na(res$status) || !nzchar(res$text)) {   # browser closed or tab lost: start again, once
    Sys.sleep(10); if (start_browser(home(m$url[i]))) Sys.sleep(WAIT)
    tryCatch({ connect_browser(); allow_downloads() }, error = function(e) message(conditionMessage(e)))
    res <- fetch_in_browser(m$url[i])
  }
  result <- if (identical(res$status, 200L)) check_xml(res$text, m$doi[i]) else paste0("http_", res$status)
  if (result != "ok") {   # the answer may have been a file to download
    f <- new_download(before)
    if (!is.na(f)) {
      x <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
      r2 <- check_xml(x, m$doi[i])
      if (r2 == "ok") { res <- list(status = 200L, text = x); result <- "ok"; file.rename(f, paste0(f, ".used")) }
      else result <- paste0("download_", r2)
    }
  }
  if (result == "ok") {
    dir.create(dirname(m$file[i]), showWarnings = FALSE, recursive = TRUE)
    x <- res$text; if (!grepl("^<\\?xml", x)) x <- paste0('<?xml version="1.0" encoding="UTF-8"?>\n', x)
    con <- file(paste0(m$file[i], ".part"), "wb"); writeBin(charToRaw(enc2utf8(x)), con); close(con)
    file.rename(paste0(m$file[i], ".part"), m$file[i])
  }
  fails[[m$host[i]]] <- if (result %in% c("ok", "no_text")) 0L else fails[[m$host[i]]] + 1L
  write.table(data.frame(paper_id = m$paper_id[i], doi = m$doi[i], url = m$url[i], status = res$status, result = result,
                         chars = nchar(res$text), time = format(Sys.time())), LOG, sep = ",", row.names = FALSE,
              col.names = !file.exists(LOG), append = file.exists(LOG))
  message(sprintf("[%d/%d] %s %s %s", k, length(todo), m$doi[i], res$status, result))
  if (identical(res$status, 429L)) stop("Stopped: 429 (too many requests) at ", m$doi[i])
  if (fails[[m$host[i]]] == 3) message("Giving up on ", m$host[i], " after 3 failures in a row")
  if (k < length(todo)) Sys.sleep(WAIT)
}
message("browser fetch done ", format(Sys.time()))
