# Contributing a new corpus

This document describes exactly what a corpus release consists of, how the
metadata is organised, and the steps to build one from scratch. Read this
before adding a new journal corpus to the repository.

## What a release consists of

Each corpus has two parts that live in different places:

1. **Repository files** (small, text-based, committed to git) — live in
   `<corpus>/` in this repo.
2. **The compiled paperlist** (`<corpus>.rds`, can be large) — distributed
   as a **GitHub Release asset**, never committed to git.

PDFs and intermediate TEI-XML files are **build-time artifacts only**.
They are not committed to this repo and not distributed as release assets.
Anyone who wants to regenerate the PDFs/XML re-runs `build.R` (or
`download.R` + `convert.R` for larger corpora, see below) from the original
sources (CrossRef + Unpaywall/publisher + GROBID). This keeps the git repo
small (a few hundred KB) regardless of how large the underlying corpus is.

### Repository files (`<corpus>/`)

| File | Required | Description |
|------|----------|--------------|
| `README.md` | yes | Human-readable description: what the corpus is, coverage, how it was built, known gaps |
| `manifest.csv` | yes | One row per paper: DOI, title, year, filenames, provenance flags |
| `metadata.json` | yes | Dublin Core metadata describing the corpus as a dataset |
| `build.R` | yes (or `download.R` + `convert.R`) | Fully reproducible script(s) to regenerate the corpus from scratch |
| `sample.csv` | only for sampled corpora | The exact sampled DOIs, written once and re-used so downloads/conversion can resume after interruption (see below) |

A single `build.R` is sufficient for small, complete-corpus collections
(e.g. `collabra/`, `jdm/` — every paper the journal ever published, under
~1000 papers). For larger or sampled corpora, split into `download.R` and
`convert.R` (see `plosmed/` or `bmcmed/` for a worked example) so that:

- all PDF downloads can be verified complete before any GROBID conversion
  starts (conversion is the slowest, most failure-prone step — you don't
  want a partial download set silently feeding into it)
- a download failure or interruption can be resumed without re-running
  CrossRef queries or re-downloading already-fetched PDFs

### The release asset (`<corpus>.rds`)

- One `.rds` file per corpus: a `metacheck` `paperlist` object, the
  compiled result of running every PDF through GROBID and
  `metacheck::grobid_to_bibr()`.
- Uploaded as the sole asset of a GitHub Release.
- Release tag convention: `<corpus>-<YYYY-MM-DD>` (e.g. `collabra-2026-06-18`).
  If a corpus needs to be rebuilt and re-released (e.g. to fix a mistake in
  an older, now-immutable release), publish a **new** release with a new
  date in the tag — do not try to edit/replace assets on an existing
  release. `metacheck::papers_load()` automatically picks the most recently
  published release per corpus family (matching on the tag prefix before
  the date).

## Metadata: `metadata.json`

Dublin Core fields, as a `Dataset`. Copy an existing corpus's `metadata.json`
as a starting template (e.g. `collabra/metadata.json`) and adjust:

| Field | What goes here |
|-------|----------------|
| `dc:title` | `"<Journal Name> - <Complete\|Stratified Sample> Corpus (<years>)"` |
| `dc:creator` | Person who built the corpus |
| `dc:description` | One paragraph: what's in it, how many papers, how it was built, what it's for |
| `dc:date` | Date the corpus was finalised (`YYYY-MM-DD`) |
| `dc:identifier` | `https://github.com/scienceverse/papers/tree/main/<corpus>` |
| `dc:source` | `"<Journal Name>, ISSN <issn>, DOI prefix <prefix>"` |
| `dc:coverage` | `<start-date>/<end-date>` (ISO 8601 interval) |
| `dc:rights` | License, e.g. `"CC-BY 4.0 (https://creativecommons.org/licenses/by/4.0/)"` |
| `dc:provenance` | Free-form object recording exactly how the corpus was assembled — DOI source, sampling method (if any) with population/sample sizes, PDF source(s), GROBID version + endpoint, conversion date |

## Metadata: `manifest.csv`

One row per paper. Minimum columns:

- `doi`, `title`, `year`
- `pdf_file`, `xml_file` — relative paths (even though these directories
  aren't committed, the manifest documents where `build.R`/`download.R`
  would put them if re-run)
- `pdf_exists`, `xml_exists`, `in_rds` — booleans recording whether each
  pipeline stage actually succeeded for that paper, so gaps are visible
  without re-running anything
- `license`

For a **stratified sample** corpus, also keep `sample.csv` (the sampled
DOIs/titles/years only, written before downloading) — `manifest.csv` is
built from it after the pipeline finishes and adds the file-existence /
provenance columns.

## `README.md` structure

Follow this section order (see `plosmed/README.md` or `bmcmed/README.md`
for full worked examples):

1. Title + one-paragraph summary (journal, year range, paper count)
2. **Contents** table — what each file in the folder is
3. **Coverage** — journal name, ISSN, publisher, years, population vs.
   sample size if sampled, license
4. **Why a sample, not the complete corpus** (only if sampled) — explain
   why the full population wasn't used, the sampling method, and that the
   random seed is fixed and recorded so the sample is reproducible
5. **How papers were selected and processed** — numbered steps matching
   the actual `build.R`/`download.R`/`convert.R` logic
6. **Known gaps** — point to the manifest columns that reveal failures;
   note any manually-patched records
7. **Loading in R** — the two-line `papers_download()` / `papers_load()`
   snippet

## Choosing complete corpus vs. stratified sample

- If the journal has published **fewer than ~1,500 articles total** in the
  target period, just take all of them (complete corpus, single `build.R`).
- If it has published **far more**, use a **stratified random sample**
  instead of a simple random sample, so the corpus is evenly spread across
  the time range rather than skewed toward whichever years had the most
  output (publication volume is rarely flat over a decade). Concretely:
  for an N-year window and a target total sample size, sample
  `target / N` articles from each year independently
  (`set.seed(<fixed seed>)`, then per-year `sample.int()`). Record the seed
  in the script and in `metadata.json` so the sample is exactly
  reproducible from a fresh CrossRef query.
- Always exclude non-research notices that CrossRef still types as
  `journal-article`: filter out titles starting with `Correction:`,
  `Retraction:`, `Expression of Concern:`, `Erratum:`, or `Withdrawal:`
  (case-insensitive) before sampling.

## Build pipeline (the actual steps)

1. **DOI retrieval** — query CrossRef (`api.crossref.org`) for the
   journal's ISSN, `type:journal-article`, paginated by year (CrossRef
   caps `rows` at 500/request; loop with `offset` until exhausted).
2. **Filter + sample** — drop non-research notices (see above); if
   sampling, draw the stratified sample now and write `sample.csv`
   immediately, before downloading anything. This is the single most
   important resumability step: every later stage re-reads `sample.csv`
   instead of re-querying CrossRef, so an interrupted run picks up exactly
   where it left off without risking a different random sample on retry.
3. **PDF download** — resolve an open-access PDF URL via the Unpaywall API
   (`api.unpaywall.org/v2/<doi>?email=<email>`), falling back to the
   publisher's direct-download URL pattern if Unpaywall has no location
   (e.g. PLOS: `journals.plos.org/<journal>/article/file?id=<doi>&type=printable`;
   BioMed Central: `<journal>.biomedcentral.com/track/pdf/<doi>`). Skip
   files that already exist and are non-trivially sized, so the loop can
   be safely re-run after an interruption.
4. **GROBID conversion** — convert each PDF to TEI-XML via
   `metacheck::convert_grobid()` against a GROBID 0.9 server. Skip PDFs
   that already have a corresponding XML file.
5. **Paperlist assembly** — `metacheck::grobid_to_bibr(xml_dir, save_path = NULL)`
   reads all XML into one `paperlist`, then `saveRDS()` to `<corpus>.rds`.
6. **Manifest** — join the sample/population table against which files
   actually exist on disk and which DOIs made it into the final RDS, write
   `manifest.csv`.

### Network reliability notes (read this before a long unattended run)

Long-running download/conversion loops against external APIs are prone to
multi-minute stalls that plain `httr2::req_timeout()` does not reliably
catch, because `req_timeout()` only bounds the *total* request time and
leaves the *connection* phase (`connecttimeout`) unbounded by default. Set
both explicitly on every network call:

```r
httr2::request(url) |>
  httr2::req_timeout(20) |>
  httr2::req_options(connecttimeout = 10) |>
  ...
```

If you still see stalls that survive both timeouts, also try
`httr2::req_options(ssl_options = 2)` (`CURLSSLOPT_NO_REVOKE`), which
disables the OS-level certificate revocation check (OCSP/CRL) that some
Windows/Schannel curl builds perform per-connection and which is not
covered by either timeout above. This is a real (if narrow) security
trade-off — only use it for known, trusted academic/publisher/API hosts,
and only if simpler fixes haven't worked.

Running these build scripts as a backgrounded/detached process (rather
than in an interactive foreground session you actively wait on) has been
unreliable in at least one Windows environment, with no root cause fully
isolated — the same code reliably completes in the foreground but
intermittently stalls for many minutes when launched detached. If a
long-running download/conversion job seems stuck, check whether it's
making any progress at all (file counts in the output directory, not just
log file content, since log output itself can lag due to OS-level
buffering under redirection) before concluding it's truly hung.

## Releasing

1. Commit `README.md`, `manifest.csv`, `metadata.json`, and the build
   script(s)/`sample.csv` to a PR against this repo.
2. Once merged, create a GitHub Release with tag `<corpus>-<YYYY-MM-DD>`
   and upload `<corpus>.rds` as the sole asset.
3. Add a row to the **Available corpora** table in the root `README.md`.
4. Verify end-to-end with `metacheck::papers_available()` (should list the
   new corpus) and `metacheck::papers_load("<corpus>")`.
