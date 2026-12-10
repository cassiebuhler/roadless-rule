# Roadless Rule Rescission Data Explorer

[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.25070731.svg)](https://doi.org/10.5281/zenodo.25070731)

A map application with an LLM agent, built on [GLEN](https://github.com/SchmidtDSE/glen), for
examining the data behind USDA's 2026 proposal to rescind the 2001 Roadless Area Conservation Rule
(36 CFR 294, subpart B; 91 FR 53827). The map displays public datasets on roadless areas, roads,
trails, land cover, wildfire, Forest Service land, protected areas and ecoregions. The agent answers
questions by running SQL over the same data.

The proposed rule was published on 2026-08-20 and its comment period closed on 2026-10-06 (extended
by 91 FR 57841). As of 2026-12-10 no final rule has been published.

- Live app (Data Explorer: map and AI): <https://roadless-rule.nrp-nautilus.io>
- Dashboard (no LLM): <https://roadless-rule.nrp-nautilus.io/dashboard/>, see [dashboard/README.md](dashboard/README.md)
- Data sources, coverage and licenses: [DATA-SOURCES.md](DATA-SOURCES.md)
- GLEN documentation: <https://schmidtdse.github.io/glen/>

## Repository contents

| File | Purpose |
|---|---|
| `layers-input.json` | Datasets, layer grouping, map view and LLM settings |
| `system-prompt.md` | Instructions for the agent |
| `index.html` | Page shell; loads GLEN v4.12.1 from CDN |
| `docs.html` | About page, served at `/docs.html` |
| `DATA-SOURCES.md` | Publisher, coverage, vintage and license for every layer |
| `AGENTS.md` | Configuration notes for AI coding tools |
| `dashboard/` | The no-LLM dashboard (glen-charts): the proposal's figures recomputed, and context charts |
| `k8s/` | Kubernetes deployment |

The repository holds configuration only; the map, agent and query tools come from GLEN, and the
datasets are served from a public STAC catalog.

## Running

```bash
python -m http.server 8000
```

Open <http://localhost:8000> and enter an OpenRouter API key in the settings panel. A local copy
shows the map and can chat, but cannot run SQL: the query server requires a token, which only the
deployed app holds. Deployment notes for the Kubernetes cluster are in [AGENTS.md](AGENTS.md).

## Citation, license and disclosure

Cite this repository using [CITATION.cff](CITATION.cff) or its Zenodo DOI,
[10.5281/zenodo.25070731](https://doi.org/10.5281/zenodo.25070731), which always resolves to the
latest release. The code and documentation are released
under the [Apache License 2.0](LICENSE); each dataset keeps its own license, listed in
[DATA-SOURCES.md](DATA-SOURCES.md). Use of AI coding tools is described in
[DISCLOSURE.md](DISCLOSURE.md).
