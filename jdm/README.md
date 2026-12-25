# Judgment and Decision Making corpus

A complete corpus of 855 articles published in *Judgment and Decision Making*
from 2006 to 2022, assembled for validation of AI and text-mining tools.

## Coverage

- **Journal**: Judgment and Decision Making (ISSN 1930-2975)
- **Publisher**: Society for Judgment and Decision Making (independent, 2006-2022);
  Cambridge University Press (2023-)
- **Years**: 2006-2022 (independent era; CUP era not included as PDFs are paywalled)
- **Papers**: 855 (out of ~856 published; 1 excluded due to PDF size)
- **License**: CC-BY 4.0

## Contents

| File | Description |
|------|-------------|
| `manifest.csv` | One row per paper: DOI, title, filenames, provenance |
| `metadata.json` | Dublin Core metadata for this corpus |
| `build.R` | Fully reproducible build script |
| `pdf/jdm.jdmNNN*.pdf` | Original PDF files (855 files) |
| `jdm.rds` | Compiled metacheck paperlist (GitHub Release asset) |
| `jdm_tei.zip` | GROBID 0.9.1's conversion of each PDF (TEI XML), `<paper id>.xml` (855 files, GitHub Release asset) |

## How papers were processed

1. All issue pages on https://jbaron.org/journal/ scraped for PDF links
   (135 issues, volumes 1-17, 2006-2022)
2. PDFs downloaded; non-article files (appendices, supplements, data files)
   removed by filename pattern (kept only `jdm.jdmNNN*.pdf`)
3. PDFs converted to TEI-XML using GROBID 0.8 at
   `https://grobid.hti.ieis.tue.nl`
   - 1 paper excluded: `jdm200330` (29.6 MB, exceeded server payload limit)
   - 2 non-papers removed after conversion: `jdm9115AnnotatedPrograms`,
     `jdm9226s` (supplement)
4. XML files assembled into a metacheck paperlist using
   `metacheck::grobid_to_bibr()`
5. DOIs patched in two passes:
   - **Automated**: CrossRef title matching (ISSN filter 1930-2975); 803 papers
     matched at <=15% edit distance; 32 more matched with title+author at <=30%
   - **Manual**: 6 papers from Vol. 2 Issue 6 (December 2007) not indexed in
     CrossRef; DOIs verified manually from cambridge.org on 2026-06-17

See `build.R` for the complete reproducible pipeline.

## Known gaps

- `jdm200330` (2020-03-30): excluded — PDF too large (29.6 MB) for GROBID
- 2023+ papers (Cambridge era): not included — PDFs are paywalled
- 45 papers had DOIs that could not be automatically matched; 38 were resolved
  manually or via relaxed matching; 7 remain without a verified JDM DOI

## Converted again on 2026-12-23

Release `jdm-2026-12-25` replaces `jdm-2026-06-21`. All 855 PDFs were converted again with GROBID 0.9.1 (Docker image `grobid/grobid:0.9.1-crf`, without deep learning models) by `convert_tei.py`, from the original PDFs. On 2026-12-25, GROBID's files were read with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), and `finalize_rds.R` made `jdm.rds`. Where this README describes another conversion of the PDFs, it is that of the earlier releases.

- `jdm_tei.zip` holds GROBID's file (TEI XML) of each paper, named `<paper id>.xml`. After a change in metacheck, the papers can be read again from these files, without converting the PDFs again.
- The DOI of every paper is that of `manifest.csv`; GROBID found another one or none in 855 papers. The title is that of `manifest.csv` in 0 papers where GROBID found none or a wrong one.
- All papers are valid against metacheck's paper format. Reading `jdm.rds` needs metacheck 0.5.1 or later.
- Compared with the previous `jdm.rds`, both checked with metacheck 0.6.1.32: `stat_check` finds 5,107 t- and F-tests (was 4,947), `all_p_values` 16,359 p-values (was 13,596), and `stat_effect_size` looks at 6,026 tests (was 5,841). Of these p-values, 682 stand in the notes below tables (was 112), which metacheck now reads from GROBID's files. At least 485 of these 682 only explain significance stars (`* p < .05`) and are not the result of a test. Without the table notes, `all_p_values` finds 15,677 p-values (was 13,484).

```
python convert_tei.py <PDF folder> <TEI folder> --grobid http://localhost:8070
Rscript read_xml.R --manifest <manifest with one TEI file per row> --xml <TEI folder> --out <folder> --name jdm
Rscript finalize_rds.R <folder>/jdm.rds <previous jdm.rds> jdm/manifest.csv <new jdm.rds>
```

## Loading in R

```r
papers <- metacheck::papers_load('jdm')
```
