# Roadless Rule Dashboard (no LLM)

A map and dashboard for USDA's 2026 proposal to rescind the 2001 Roadless Area Conservation Rule,
for all roadless areas or any Forest Service region, state or national forest. It does two things:

- **Checking the claims.** It recomputes the figures USDA cited for the proposal and shows how each
  changes with the choices behind it: the acreage base, whether Alaska is included, which roads
  count, which treatments count. On the all-roadless-areas view each headline shows USDA's figure
  beside it.
- **Context.** It compares roadless areas with other Forest Service land in the same regions on
  questions the claims leave out: buildings and the wildland-urban interface, fuels treatments
  completed under the 2001 rule, ignitions by cause, and vegetation departure.

Every number comes from a fixed SQL file in `config/themes/`, shown under *Method & SQL* in the
page and in the exported report. There is no AI model in the loop. It is built on
[glen-charts](https://github.com/SchmidtDSE/glen-charts) v0.27.1, loaded from jsDelivr, and served
by the same pod as the GLEN app, at `/dashboard/`.

## Sections

| Section | Claim or question | USDA | Here (all roadless areas) |
|---|---|---:|---:|
| The acreage bases | PAE (DEIS Table 12) | 40,049,537 ac | 39.96M ac |
| | "More than 95%" in 10 Western states | >95% | 95.6% of rule-affected; 73.2% of all |
| Claim: >40% high wildfire hazard | WHP High + Very High, PAE without Alaska | 41.8% | 42.3% |
| Claim: 11.3M acres near roads | within 0.5 mile, PAE | 11.3M (28.3%) | 8.5M–13.8M by road set |
| Claim: 5% treated since 2014 | FACTS FY2014–2024, PAE | ~5% | 1.1%–19.6% by code set and counting |
| Context: buildings and the WUI | roadless vs other Forest Service land | | |
| Context: treatments under the 2001 rule | " | | |
| Context: roads and ignitions | " | | |
| Context: vegetation departure | " | | |

Not covered: the 18.2M acres where plans allow roads and the 4.8M operable acres (they need
forest-plan and operability data that are not published), the HFRA WUI (not public), and
recreation settings (the Recreation Opportunity Spectrum is not in the catalog yet).

## Layout

```
index.html                 header + glen-charts from CDN (no build step, no app JavaScript)
config/app.json            area types, map, the whole-country view, the USDA reference values
config/about.html          the About tab
config/themes/<id>/        theme.json (tiles, charts, method) + SQL
data/agency.json           USDA's published figures, each with its source
data/lists/                area pick lists           (precompute lists)
data/statewide.json        every query for all roadless areas   (precompute statewide)
data/results/              every query for every area, by type  (precompute results)
data/sources.json          STAC records for the citations       (precompute sources)
scripts/make_all_sql.py    writes each query's -all.sql from its one-area file
scripts/local_query_server.py   a local stand-in for the query server, for precompute
```

## SQL conventions

- **Acres.** Each roadless polygon's published `ACRES` is spread evenly over its own H3
  resolution-10 cells (`w`), so any set of cells adds up to published acres (58,419,694 over every
  polygon, 44,701,002 outside Idaho and Colorado). Never total `h3_cell_area()` for acres.
- **PAE.** Rule-affected cells on Forest Service surface ownership, less PAD-US 4.1 `Des_Tp IN
  ('WA', 'WSA', 'WSR')`: 39.96M acres against the DEIS's 40,049,537 (−0.2%).
- **Roads** use `ira-road-proximity`, true-geometry buffers, not hex adjacency.
- **Context** compares roadless cells with Forest Service-owned cells outside every roadless area,
  in the same Forest Service regions. Both sides use H3 cell area, so these are rates and shares,
  not acreages.
- **One-area and all-areas files.** Each query has a one-area file (`<name>.sql`, run live or for
  the whole country) whose cells come from one line marked `-- @cells`, and an all-areas file
  (`<name>-all.sql`) that groups by area id so `precompute results` computes every region, state
  and forest in one run. Edit only the one-area file, then regenerate:

  ```bash
  python3 dashboard/scripts/make_all_sql.py           # or --check to verify
  ```

- Area type ids are `region`, `usstate` and `forest` (`state` is glen-charts' whole-region kind).
  Forest ids replace `&` with `and` (glen-charts allows no `&` in ids), so the map cannot select
  Lewis & Clark by clicking; it can still be picked from the list.

## Precompute

After changing SQL or `app.json`, rebuild `data/` with the glen-charts CLI, from the repository
root. Either against the cluster's query server with this app's token:

```bash
MCP_URL=<query server URL> MCP_BEARER=<token> npx github:SchmidtDSE/glen-charts#v0.27.1 precompute --site dashboard
```

or locally, with no credentials, against public S3 (the whole run takes about half an hour on 16
cores and needs about 40 GB of memory):

```bash
python3 dashboard/scripts/local_query_server.py 8765 &      # needs duckdb with httpfs, spatial, h3
export MCP_URL=http://127.0.0.1:8765 MCP_TIMEOUT_MS=1800000
npx github:SchmidtDSE/glen-charts#v0.27.1 precompute --site dashboard lists
npx github:SchmidtDSE/glen-charts#v0.27.1 precompute --site dashboard statewide
npx github:SchmidtDSE/glen-charts#v0.27.1 precompute --site dashboard results
npx github:SchmidtDSE/glen-charts#v0.27.1 precompute --site dashboard sources
```

Both run the same SQL through the same DuckDB extensions as the browser, so a precomputed number
is the number a live query gives.

## Running locally

```bash
python3 -m http.server 8000      # from the repository root
```

Open <http://localhost:8000/dashboard/>. Precomputed areas load from `data/`. Live queries go to
`/api/mcp`, which only the deployed pod proxies; to try them locally, add an
`dashboard/config.json` with `{"mcp_server_url": "http://127.0.0.1:8765"}` and run the local
query server (do not commit that file).

## Deploying

The pod's init container copies `dashboard/` to `/usr/share/nginx/html/dashboard/`. The first
deploy changes `k8s/deployment.yaml`, so it needs `kubectl apply -f k8s/deployment.yaml`; after
that, `kubectl rollout restart -f k8s/deployment.yaml` as for the rest of the app.
