# AGENTS.md — roadless-rule

Configuration notes for AI coding tools working on this repository.

## What this repo is

A client app for [GLEN](https://github.com/SchmidtDSE/glen), created from
[SchmidtDSE/glen-template](https://github.com/SchmidtDSE/glen-template). The map, chat, agent and
tools load from CDN; this repo holds configuration only. Do not add or edit JavaScript here.

| File | Purpose |
|---|---|
| `layers-input.json` | Datasets, layer groups, styling, map view, welcome text |
| `system-prompt.md` | Instructions for the in-app agent |
| `index.html` | Page shell; pins the GLEN release |
| `docs.html` | About page served at `/docs.html` |
| `DATA-SOURCES.md` | Provenance and caveats for every layer |
| `dashboard/` | No-LLM dashboard on [glen-charts](https://github.com/SchmidtDSE/glen-charts), served at `/dashboard/` |
| `k8s/` | Kubernetes manifests |

GLEN documentation, including the full `layers-input.json` reference:
<https://schmidtdse.github.io/glen/>. If anything here conflicts with it, the GLEN docs win.

## The dashboard (`dashboard/`)

A second app, with no LLM: fixed SQL per section over the same catalog, precomputed into
`dashboard/data/`. It loads glen-charts from the CDN like GLEN, so the JavaScript rule above holds
for it too; its `index.html` only calls `createExplorer()`. Read `dashboard/README.md` before
changing it. In short:

- Edit a query's one-area file (`<name>.sql`), then run `python3 dashboard/scripts/make_all_sql.py`
  to regenerate its `-all.sql`. Never edit an `-all.sql` by hand.
- After changing SQL, re-run the glen-charts precompute (`statewide`, `results`), or the page
  serves stale numbers for every precomputed area.
- The USDA figures each headline is checked against are in `dashboard/data/agency.json`, each
  with its source. They show on the all-roadless-areas view only.
- The same base rules apply as everywhere here: name the base for every share, and never total
  `h3_cell_area()` for acres.

## The system prompt

Keep `system-prompt.md` short. The agent gets dataset descriptions, column schemas, coded values and
S3 paths at runtime from `list_datasets` and `get_schema`, so the prompt should not repeat them.

It should contain only what the tools cannot supply: framing and attribution rules, the acreage
bases, cross-dataset pitfalls (which datasets must never be added together), and map-versus-SQL
guidance. No column listings, S3 paths or hardcoded SQL.

## Editing `layers-input.json`

- **`collection_id` must equal the STAC collection's `"id"`** exactly, or the layer silently does
  not appear. Check it from the collection JSON; never guess.
- **Nested collections**: GLEN only reads direct children of the root catalog. For a child of a
  parent collection (for example the EPA ecoregions), set `collection_url` to the child's JSON as
  well as `collection_id`.
- **PMTiles fields**: tiles carry only some parquet columns. Before using a field in
  `tooltip_fields` or a filter, confirm it in the PMTiles metadata (`vector_layers[].fields`), and
  confirm the STAC asset has `vector:layers`.
- **Polygon outlines**: use `outline_style` with `fill-opacity: 0`. Never `"layer_type": "line"` on
  polygon tiles; it renders nothing. Use `layer_type` only for true line or point data.
- **Filters**: use `["match", ["get", "COL"], [values], true, false]`. The legacy `["in", ...]`
  form is silently ignored.
- **`legend_label` on a continuous raster is a unit**, printed after each end of the ramp. Keep it
  to a word or two ("WHP index", "years"); put explanations in `DATA-SOURCES.md`.
- **Raster legends cannot be overridden.** For COG layers GLEN builds the legend and colormap from
  STAC `classification:classes` and ignores `legend_classes`. Junk classes in the STAC will paint,
  and a large class list makes tile URLs too long for the tile server (this is why LANDFIRE EVT has
  no map layer). Check the class count before adding a categorical raster.
- **Check that a dataset is live before adding it**: its `stac-collection.json` must exist. A bucket
  prefix or a merged ingest PR is not enough.

## Layer panel conventions

Group order is set by the order of `collections` in `layers-input.json`: a group appears where its
first collection appears. Only the first collection's `collapsed` flag counts. The order is
deliberate:

| # | Group | Reason for position |
|---:|---|---|
| 1 | Roadless areas | the subject; the only group open at start |
| 2 | Roads | what 36 CFR 294 regulates |
| 3 | Trails & recreation access | roadless does not mean inaccessible |
| 4 | Land cover & modification | what the land is and how it has changed |
| 5 | Fire history | observed record |
| 6 | Fire risk & fuels | modelled hazard, condition, treatment |
| 7 | National Forest System extent | the Forest Service land base |
| 8 | Existing protections | the DEIS Table 12 deduction |
| 9 | Ecological classification | stratification; the only one covering Alaska |

- Keep Roads and Trails separate (a trail is never a road under 36 CFR 294.11), and keep Fire
  history separate from Fire risk & fuels (observed versus modelled).
- Prefer one layer coloured by a category over several filtered toggles. CONUS/Alaska pairs share
  one panel row via `toggle_group`.
- Labels read `what it is · PUBLISHER vintage`, with no counts or acreages. Put counts and coverage
  limits in the legend.
- The roadless layer is one layer coloured by `STATE` (`["match", ["get","STATE"], ["ID","CO"],
  <grey-blue>, <green>]`). If a second view of the same data needs its own toggle, use `alias`
  rather than duplicating the collection.
- Group names appear in `layers-input.json`, `docs.html` and `DATA-SOURCES.md`. Change all three
  together.

## Facts to keep consistent

- Do not write a percentage anywhere without naming its base. The bases are 58,419,694 (all IRA),
  44,701,002 (rule-affected, `STATE NOT IN ('ID','CO')`), ~44.3M (on NFS lands), 40,049,537 (PAE,
  DEIS Table 12), and 193,174,461 (Forest Service surface ownership).
- The proposal (91 FR 53827) is not enacted; the comment period closed 2026-10-06. Copy uses the
  conditional ("would remove"), and legal status belongs in the legend, not the layer name.
- `CATEGORY` on the roadless layer is pre-rule forest-plan direction, not rule status. Never style or
  filter on it as if it were.
- The NFS extent layers have no state column. Per-state figures need a hex or clipped join.

## Adding a dataset

Datasets are ingested in [SchmidtDSE/geo-workflows](https://github.com/SchmidtDSE/geo-workflows)
(issues labelled `roadless`, tracking issue #594). Once the STAC collection is live:

1. Add the collection to `layers-input.json` in the right group.
2. Add a row to `DATA-SOURCES.md` and a line to `docs.html`.
3. Add a line to `system-prompt.md` only if the dataset brings a pitfall the agent cannot learn
   from `get_schema`.

## Deployment

The pod clones `main` at startup and copies `index.html`, `docs.html`, `layers-input.json` and
`system-prompt.md`. Whatever is on `main` is production.

```bash
git push                                         # then:
kubectl rollout restart -f k8s/deployment.yaml   # config changes
kubectl apply -f k8s/deployment.yaml             # any change under k8s/ (rolls on its own)
kubectl rollout status  -f k8s/deployment.yaml
```

- `rollout restart` never reads `k8s/`. A new file in the init container's `cp` list needs
  `kubectl apply`; otherwise nginx serves `index.html` for that URL with HTTP 200. Diagnose by
  response size, not status code.
- `kubectl` needs `/home/jovyan/bin` on `PATH` (the credential plugin calls `kubectl` itself).
- The GLEN release tag appears in `index.html` (`core/main.js`) and in every plugin URL in
  `layers-input.json`; bump them together, and confirm jsDelivr serves the new tag before merging
  to `main`.
- Namespace `schmidtdse`; host `roadless-rule.nrp-nautilus.io`.
- The nginx sidecar proxies `/api/llm/` to `open-llm-proxy.schmidtdse.svc.cluster.local:8002` and
  `/api/mcp` and `/tiles/` to `duckdb-mcp.schmidtdse.svc.cluster.local:8000`, adding credentials
  from Secrets `open-llm-proxy-namespace-keys` (key `public`) and `duckdb-mcp-tokens` (key
  `roadless-rule`). Keep these in-namespace ClusterIP upstreams (public hostnames gave 502/504s, and
  NRP blocks cross-namespace traffic) and keep `worker_processes 2` (OOM on high-core nodes).
- If you lack credentials for `kubectl` or `git push`, give the user the commands instead.
