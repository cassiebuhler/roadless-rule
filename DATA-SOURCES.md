# Data sources

Every layer comes from a published government or academic dataset. The app does no modelling: the
only processing is format conversion (GeoParquet, PMTiles, H3 hex), plus display filters where
noted. Layers are served from the public STAC catalog at
[`s3-west.nrp-nautilus.io/public-data/stac/catalog.json`](https://s3-west.nrp-nautilus.io/public-data/stac/catalog.json)
and ingested with [SchmidtDSE/geo-workflows](https://github.com/SchmidtDSE/geo-workflows). Each
catalog entry carries the full schema and provenance, and the agent reads it at runtime.

Labels read `what it is · PUBLISHER vintage`. Every dataset is a fixed release or snapshot. Map
filters apply to the map only; the agent can query the full data.

## Layers

| Group | Layer | Publisher | Coverage | Vintage | License | Collection |
|---|---|---|---|---|---|---|
| Roadless areas | Roadless areas · USFS 2001 | USDA Forest Service | 38 states + PR | 2001 | Public domain | `roadless-areas-2001` |
| | Roadless protection status · Manley 2026 | K. Manley, CIRES, CU Boulder ([doi:10.5281/zenodo.23105982](https://doi.org/10.5281/zenodo.23105982)) | NFS lands | v1.0, 2026 | CC-BY-4.0 | `roadless-land-status` |
| Roads | Forest Service roads · USFS 2025 | USDA Forest Service (NRM) | National | 2025-05 | Public domain | `roadcore-fs` |
| | Roads & paths · TIGER 2025 | US Census Bureau | National | 2025-09 | Public domain | `census-2025/roads` |
| Trails & recreation access | Federal trails · USFS, NPS, BLM 2026 | USFS, NPS, BLM | National | 2026-05 | Public domain | `federal-trails-2026` |
| | Outstanding rivers · NPS 2024 | National Park Service (NRI) | National | 2024 | Public domain | `american-rivers-nri-2024` |
| Land cover & modification | Land cover · NLCD | MRLC / USGS | CONUS | 2001, 2024 | Public domain | `nlcd` |
| | Forest to grass/shrub · Ilangakoon 2026 | N. Ilangakoon, from USGS LCMAP ([doi:10.5281/zenodo.23045000](https://doi.org/10.5281/zenodo.23045000)) | Western US | 2001–2012 change years | CC-BY-4.0 | `forest-to-grass-shrub` |
| | Human modification · Theobald 2016 | Theobald et al. ([doi:10.6084/m9.figshare.7283087](https://doi.org/10.6084/m9.figshare.7283087)) | Global, ~1 km | c. 2016 | CC-BY-4.0 | `global-human-modification` |
| Fire history | Ignitions · FPA-FOD 1992–2024 | USFS, Short 7th ed. ([doi:10.2737/RDS-2013-0009.7](https://doi.org/10.2737/RDS-2013-0009.7)) | National | 1992–2024 | Public domain | `fpa-fod-1992-2024` |
| | Suppression strategy · ICS-209-PLUS 1999–2020 | St. Denis et al., Earth Lab ([doi:10.6084/m9.figshare.19858927.v3](https://doi.org/10.6084/m9.figshare.19858927.v3)) | National | 1999–2020 | CC-BY-4.0 | `ics-209-plus-1999-2020-wf-incidents` |
| | Fire perimeters · MTBS 1984–2024 | MTBS (USGS / USFS) | National | 1984–2024 | Public domain | `mtbs-perimeters-1984-2024` |
| | Burn severity · MTBS 1984–2024 | MTBS (USGS / USFS) | CONUS; Alaska | 1984–2024 | Public domain | `mtbs-severity-1984-2024-{conus,ak}` |
| | Fire growth · FIRED 2000–2021 | Earth Lab, CU Boulder ([doi:10.3390/rs12213498](https://doi.org/10.3390/rs12213498)) | CONUS + Alaska | 2000–2021 | CC-BY-4.0 | `fired-events-2001-2021` |
| | Historical fire perimeters · USGS 1835–2020 | US Geological Survey | National | 2021 release | Public domain | `usgs-fires-2021-combined` |
| Fire risk & fuels | Wildfire hazard · WHP 2023 | USFS, Dillon 4th ed. ([doi:10.2737/RDS-2015-0047-4](https://doi.org/10.2737/RDS-2015-0047-4)) | CONUS; Alaska | 2023, 270 m | Public domain | `whp-2023-continuous-{conus,ak}` |
| | Risk to structures · WRC 2024 | USFS, Scott et al. 2nd ed. ([doi:10.2737/RDS-2020-0016-2](https://doi.org/10.2737/RDS-2020-0016-2)) | CONUS; Alaska | v2, 30 m | Public domain | `wrc-2-rps-{conus,ak}` |
| | Burn probability · WRC 2024 | USFS, Scott et al. 2nd ed. ([doi:10.2737/RDS-2020-0016-2](https://doi.org/10.2737/RDS-2020-0016-2)) | CONUS; Alaska | v2, 30 m (landscape as of 2014) | Public domain | `wrc-2-bp-{conus,ak}` |
| | Vegetation condition · LANDFIRE 2024 | LANDFIRE (USGS / USFS) | CONUS | LF 2.5.0, 30 m | Public domain | `landfire-2024-vcc` |
| | Insect & disease damage · USFS 1997–2025 | USDA Forest Service, Insect and Disease Detection Survey | US incl. Alaska | 1997–2025 | Public domain | `ids-damage-1997-2025` |
| | Completed treatments · USFS FACTS 2026 | USDA Forest Service | NFS lands | 2026-06 | Public domain | `facts-common-attributes-2026-06` |
| | Interagency treatments · TWIG 2026 | Southwest Ecological Restoration Institutes, TWIG | US | 2026-08 | CC-BY-4.0 | `twig-treatment-index-2026-08` |
| | Wildland-urban interface · SILVIS 2020 | SILVIS Lab, UW–Madison | National | 2020 | CC-BY-4.0 | `silvis-wui-2020` |
| National Forest System extent | Forest Service ownership; proclaimed, administrative and ranger-district boundaries · USFS 2025 | USDA Forest Service (EDW) | National | 2025-06 | Public domain | `nfs-surface-ownership`, `proclaimed-forest`, `administrative-forest`, `ranger-district` |
| Existing protections | Protected designations · PAD-US 4.1 | USGS GAP ([doi:10.5066/P96WBCHS](https://doi.org/10.5066/P96WBCHS)) | National | 4.1, 2025 | Public domain | `pad-us-4.1-combined` |
| Ecological classification | Ecoregions · EPA Omernik | US EPA (Omernik & Griffith); Levels I–II from CEC | CONUS + Alaska | 2012–2013 | Public domain | `epa-ecoregions-l3`, `epa-ecoregions-l4` |

The agent can also query any other collection in the catalog. Those most relevant here, with no
map layer yet:

- **Fuels and vegetation:** LANDFIRE 2024 existing vegetation cover, height and type, canopy
  metrics, and fire behavior fuel models (FBFM13, FBFM40); WHP classified classes.
- **Forest health:** USFS Insect and Disease Detection Survey flown extent (the denominator for
  damage rates).
- **Wildfire Risk to Communities v2:** conditional flame length, exposure type and the
  populated-area metrics.
- **Invasive plants and water:** INHABIT v4 (fire-promoting invasive plants), Mesic Analysis
  Platform (sagebrush biome).
- **Connectivity:** TNC Resilient and Connected Network.
- **Other:** PAD-US fee and easement, `copernicus-glo90` (slope), `usgs-wbd-hu12` (watersheds),
  `census-2024` boundaries, `epa-sab-v3-cws` (drinking-water source areas).

## Caveats that change a number

**Roadless areas.** The layer is coloured by `STATE`: rule-affected in green, Idaho and Colorado
(state rules, superseded 2001 boundaries) in grey-blue. `CATEGORY` is pre-rule forest-plan
direction, not rule status. USFS notes that source scales vary, so treat buffer and adjacency results
as approximate. In the Manley layer, `R3` (24.0M ac) is land exposed to the rescission and `R2`
(15.0M ac) rests on historical forest plans; neither is an agency base.

**Roads.** RoadCore covers Forest Service roads only; TIGER covers every jurisdiction. The two
overlap (87% of RoadCore segments in a Bitterroot NF sample lie within 25 m of a TIGER line), so
never add them. Maintenance level 1 roads are closed and stored, 28.2% of NFS road miles. TIGER has
no length column. Walkways, stairways, bike and bridle paths are not roads under 36 CFR 294.11 and
are excluded from road figures; private service roads (`S1740`) and Census-internal roads
(`S1750`) are judgment calls. No layer includes temporary roads.

**Trails and rivers.** A trail is never a road. National Trails System segments are already counted
within agency trail miles. Only `admin_agency` and `nts_designation` are harmonized across agencies.
NRI rivers are an inventory of eligible segments, not a protection.

**Alaska.** NLCD, LANDFIRE and the Ilangakoon layers do not cover Alaska, which holds 14.8M roadless
acres (33.1% of the rule-affected base). EPA ecoregions are the only classification here that does.

**Forest to grass/shrub (Ilangakoon).** Western US only (east edge about 96.6°W). A pixel qualifies if it was Tree Cover in 2001 and later held Grass/Shrub
for at least 10 consecutive years in LCMAP 2001–2021, so the change year can only be 2002–2012. No
year before 2001 is required to be forest. In the `binary` raster, 0 means either "did not qualify"
or "no valid data" (including outside the mapped area), so 0 is not "stayed forest". The author
confirmed these points.

**Fire.** FPA-FOD counts ignitions; locations have a ~1 km precision floor. ICS-209-PLUS covers only
incidents that escalated, ends in 2020, and joins to FPA-FOD with a LEFT join (94.4% of pre-2021 ids
match); 443 records have defective coordinates and are filtered out. MTBS severity is missing CONUS
2004 and 2017 and Alaska 1987, 1995, 2001, 2013 and 2024; use the fractional-coverage hex for
shares. A FIRED "fast fire" is peak daily growth above 1,620 ha (Balch et al. 2024), not average
spread rate. FIRED and MTBS counts are not comparable. USGS historical perimeters are not an annual
record.

**Fire risk and fuels.** WHP is hazard, not risk to people; WRC measures risk to structures. WHP
CONUS and Alaska classes use different breaks and cannot be pooled; WRC is on one national scale.
Alaska's high/very-high WHP acreage is 0. WHP 2023 is built on LANDFIRE 2020 fuels, not LANDFIRE
2024. In LANDFIRE VCC, codes 111, 112, 120, 132 and 180 are unrated and leave the denominator; the
legend still shows fill codes that GLEN cannot hide. FACTS covers all completed activity types since
FY2014, not only fuels treatments. TWIG includes 737,013 FACTS records, so never add TWIG to FACTS;
the TWIG layer shows completed records only (the data also hold planned work), and acres repeat
where the same ground is treated again. Insect and disease survey flights under-sample remote and
roadless terrain, so damage rates need the survey extent as the denominator, and polygons repeat
across years. WRC burn probability reflects the 2014 landscape. Map colour ramps saturate at the WHP Very High break
(1,985 CONUS, 8,912 Alaska), the WRC risk 95th percentile (0.72 CONUS, 0.79 Alaska) and a 2% annual
burn probability. SILVIS WUI is not the HFRA WUI used
in the DEIS.

**Forest Service land.** Only surface ownership (193,174,461 ac) is land the agency owns; the
proclaimed (225.1M), administrative (236.8M) and ranger-district (237.1M) boundaries include
inholdings. None of the four layers has a state column.

**Protections.** The PAD-US layer shows wilderness, wilderness study areas and designated wild W&SR
segments for all managers, so no class equals its Table 12 deduction, and classes overlap. PAD-US
also carries its own roadless records; never add them to the USFS layer. Four antimeridian-crossing
FWS units are left off the map.

**Ecoregions.** Group by code, not name. Summing `h3_cell_area()` over the roadless hex overstates
acreage by 28%; assign each roadless polygon to its majority ecoregion and sum `ACRES`. 114,895 ac
(small Alaskan islands, Puerto Rico, Michigan) match no ecoregion.

## Reproducing the agency's numbers

Rulemaking: 91 FR 53827 (2026-08-20), RIN 0596-AD66, docket FS-2025-0001. The comment period,
extended by 91 FR 57841, closed 2026-10-06; as of 2026-12-10 no final rule has been published.
Notice of intent: 90 FR 42179 (2025-08-29). The 2001 rule is at 66 FR 3244; eCFR's §§ 294.10–294.18
is the 2005 State Petitions Rule.

The Federal Register notice, Draft EIS Volume I and Economic Analysis were archived on the
publication date at
[`catalog/usfs/roadless-rule-2026/`](https://github.com/SchmidtDSE/geo-workflows/tree/c10fca4b9fa6efcbd1713216dfe7380aa07fbe9c/catalog/usfs/roadless-rule-2026)
in SchmidtDSE/geo-workflows, with origin URLs and SHA-256 hashes in `sources.tsv`.

| Step | Acres | Source |
|---|---:|---|
| All inventoried roadless areas | 58,419,694 | roadless layer |
| less Idaho (9,285,370) and Colorado (4,433,322) | 44,701,002 | `STATE NOT IN ('ID','CO')` |
| less land not in the NFS | ~44,300,000 | DEIS Vol I p. 30 fn. 9 |
| less wilderness, WSAs and W&SR wild segments | 40,049,537 | DEIS Vol I Table 12 (PAE) |
| Forest Service surface ownership (separate base) | 193,174,461 | `nfs-surface-ownership` |

| Claim | Agency method | Result here |
|---|---|---|
| More than 44 million acres | rule-affected base | 44,701,002 |
| More than 95% in 10 Western states | rule-affected base | 95.61%; 73.16% of all IRA |
| >40% high or very high wildfire hazard | 11,479,564 ac ÷ PAE (DEIS Table 22) | 41.8% excluding Alaska, 28.7% including it |
| Only 5% treated since 2014 | FACTS completed, FY2014–2024 ÷ PAE (DEIS p. 94); codes unpublished | reproducible only up to the code choice |
| 11.3M ac within 0.5 mi of roads | NFS and other public roads (28.3% of PAE); Economic Analysis gives 13.3M | depends on ML1 roads and TIGER classes |
| Nearly 60% of Montana Forest Service land (Gov. Gianforte) | none published | Montana IRA is ~37% of Montana Forest Service ownership |

The 2001 rule already permits small-diameter cutting to reduce wildfire risk (§ 294.13(b)(1)(ii)),
and the DEIS states the rule "does not prohibit … hazardous fuels reduction."
