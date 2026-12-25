# Journal of Sports Science and Medicine (JSSM) corpus

A random sample of 1,000 open-access articles published in the *Journal
of Sports Science and Medicine* (JSSM) from 2014 to 2026, assembled for
validation of AI and text-mining tools.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per paper: DOI (where available), title, year, volume, start page, filenames, provenance, title source |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/jssm.<id>.pdf` | Original PDF files (1,000 files) |
| `jssm.rds` | Compiled metacheck paperlist (GitHub Release asset) |
| `jssm_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (1,000 files, GitHub Release asset) |

## Coverage

- **Journal**: Journal of Sports Science and Medicine (ISSN 1303-2968)
- **Years**: 2014-2026 (volumes 13-25)
- **Papers**: 1,000 (random sample from ~1,132 articles found on the
  journal's own site across this volume range)
- **License**: CC-BY 4.0 or CC-BY-NC-ND 4.0, depending on the article --
  check each paper's own license before reuse

## Why this corpus was built differently from the others in this repo

CrossRef's index for this journal is unusually sparse: only 470 DOIs
total, and almost none before ~2021 (e.g. 0 indexed articles for 2014,
2015, 2016, 2018, 2019, or 2020; 1 for 2017). The journal's own
"browse archive" page (`jssm.org/newarchives.php`) is a client-rendered
single-page app with no server-side content reachable by a plain HTTP
request, so it could not be scraped directly either.

Instead, this corpus was built by:

1. Discovering the site's real article-PDF location directly:
   `jssm.org/volume{N}/iss{1-4}/cap/` is a plain Apache/LiteSpeed
   directory listing of PDFs named `jssm-{N}-{startpage}.pdf`. This path
   only exists for volume 10 onward (volumes 1-9, i.e. 2002-2010, redirect
   to the homepage and were not reachable this way).
2. Crawling volumes 13-25 (2014-2026) this way to find every article PDF
   (~1,132 found, after excluding the issue's "page 0" cover/front-matter
   file).
3. Reconstructing each article's likely DOI from its volume (volume =
   year - 2001, confirmed against known examples) and start page (DOI
   pattern: `10.52082/jssm.{year}.{startpage}`), then querying CrossRef
   for each reconstructed DOI to get a verified title where available.
   This matched 434 of the ~1,132 candidates (the rest predate CrossRef's
   coverage for this journal).
4. Randomly sampling 1,000 of the ~1,132 candidates, downloading all
   their PDFs, and converting with GROBID. For the ~566 papers with no
   CrossRef match, **title and authors come entirely from GROBID's own
   extraction from the PDF**, not from CrossRef -- see `title_source` in
   `manifest.csv` (`"crossref"` or `"grobid"`).

See `build.R` for the complete reproducible pipeline.

## Known gaps and data-quality notes

- **DOI coverage**: only 434 of the 1,000 papers have a verified CrossRef
  DOI. The other 566 have an empty `doi` field in `jssm.rds` and
  `manifest.csv` -- their title and author metadata comes from GROBID's
  own PDF header extraction, which is somewhat less reliable than
  CrossRef's bibliographic record. Check `title_source` in `manifest.csv`
  before relying on a paper's title/DOI for citation purposes.
- **Pre-2014 articles are not included**: volumes 1-9 (2002-2010) are not
  reachable at the directory-listing path used to discover articles, and
  CrossRef has only 4 indexed articles for that period. This corpus
  starts at volume 13 (2014).
- 23 articles from the initial random sample were excluded after the
  fact (1 retraction notice; 22 where GROBID failed to extract a usable
  title even though most had substantial body text) and replaced with
  fresh draws from the same candidate pool.
- Volume 25 (2026) is the current, still-publishing volume and is
  under-represented relative to complete volumes.

## Converted again on 2026-12-23

Release `jssm-2026-12-25` replaces `jssm-2026-06-20`. All 1,000 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `jssm.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `jssm_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 7 papers. The title is that of `manifest.csv` in 5 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `jssm.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `jssm.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 800 t- and F-tests (was 758), `all_p_values` 23,276 p-values (was 22,149), and `stat_effect_size` looks at 1,415 tests (was 1,157). Of these p-values, 156 stand in the notes below tables (was 65), which metacheck now reads from GROBID's files. At least 66 of these 156 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 23,120 p-values (was 22,084).

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name jssm
Rscript finalize_rds.R <folder>/jssm.rds <previous jssm.rds> jssm/manifest.csv <new jssm.rds>
```

## Loading in R

```r
metacheck::papers_load('jssm')
papers <- metacheck::papers_load('jssm')
```