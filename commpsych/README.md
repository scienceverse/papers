# Communications Psychology corpus, 2023-2026

A corpus of all 513 articles with full text published in *Communications Psychology* (Nature Portfolio) since the journal started in 2023, each as the full-text XML (JATS) that the publisher deposited in PubMed Central. The journal is fully open access.

## Contents

| File | Description |
|------|--------------|
| `manifest.csv` | One row per article: DOI, paper id, title, year, volume, issue, the XML's article type, licence, the number of sections and references, and the name of its XML file |
| `excluded.csv` | One row per item left out of the corpus, with the reason (see below) |
| `metadata.json` | Dublin Core metadata for this corpus |
| `commpsych_xml.zip` | The full-text XML (JATS), `<paper id>.xml` (GitHub Release asset) |
| `commpsych_xml.rds` | metacheck paperlist read from the XML (GitHub Release asset) |
| `commpsych_xml_read.csv` | One row per XML file: whether metacheck read it, and counts of what it read (GitHub Release asset) |

The paper id is the DOI with every character other than a letter or digit replaced by `_`. The scripts are in the repository root: `pmc_build.R` and `read_xml.R`.

## Coverage

- **Journal**: Communications Psychology (ISSN 2731-9121)
- **Publisher**: Springer Nature (Nature Portfolio)
- **Years**: 2023-2026
- **Papers**: 513 (433 research articles, 38 brief reports, 36 review articles, 6 editorials)
- **Licence**: All open access under a Creative Commons licence; check each article's licence (in its XML) before reuse
- **Source of the XML**: PubMed Central

## How this corpus was built

1. NCBI's E-utilities: every article of the journal (ISSN 2731-9121) in PubMed Central published from 2023 on: 541 articles (`pmc_build.R commpsych 2731-9121 list 2023`).
2. Their XML from PubMed Central, 20 articles a request (`... fetch`). All 541 were downloaded on 21 December 2026.
3. `... manifest` kept the articles with full text that are not notices, wrote `manifest.csv` and `excluded.csv`, and made the zip file. An item counts as full text when its XML has sections, or (without sections) at least 10 paragraphs.
4. The XML files were read with metacheck's `read()` (metacheck 0.6.1.2, `read_xml.R`), which made `commpsych_xml.rds`.

```
Rscript pmc_build.R commpsych 2731-9121 list 2023
Rscript pmc_build.R commpsych 2731-9121 fetch
Rscript pmc_build.R commpsych 2731-9121 manifest
Rscript read_xml.R --manifest commpsych/manifest.csv --xml ../commpsych_corpus/xml --out ../commpsych_corpus --name commpsych_xml
```

## Known gaps and data-quality notes

28 of the 541 items are left out (`excluded.csv`): 11 corrections, and 17 items without full text in the XML: 16 short research highlights of 2023-2025 (titles such as "Neuroscience: ..."; the journal's type "brief-report") and 1 editorial.

PubMed Central has every article of the journal (Crossref lists 47, 129, 198 and 155 articles for 2023-2026; PMC 47, 129, 198 and 167, counting by a slightly different date).

- **Reading.** All 513 files were read, all are valid against metacheck's paper format, and each gives its own DOI. The median article has 9988 words, 32 sections and 69 references.

## Read again on 2026-12-25

Release `commpsych-2026-12-25` replaces `commpsych-2026-12-21`. The XML files are the same; they were read again with metacheck 0.6.1.32 (branch dev, commit ab63aa0a) by `read_xml.R` (in the root of this repository), which made `commpsych_xml.rds` (513 papers). Where this README names another version of metacheck, it is that of the earlier releases.
