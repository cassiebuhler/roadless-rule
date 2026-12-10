"""Write each theme query's "all" file from its one-area file.

A query's one-area file (`<name>.sql`) selects the roadless cells in view with one line
marked `-- @cells`. Its all-areas file (`<name>-all.sql`, run by `glen-charts precompute
results`) is the same SQL with that line replaced by one that labels every cell with the
id of its area for the area type in {{KIND}}, so the rest of the query, already grouped by
`id`, computes every area at once. Keeping one source means the two cannot drift apart.

    python3 dashboard/scripts/make_all_sql.py          # write the -all.sql files
    python3 dashboard/scripts/make_all_sql.py --check  # fail if any is out of date
"""
import pathlib
import sys

THEMES = pathlib.Path(__file__).resolve().parent.parent / "config" / "themes"
ONE = "cells AS (SELECT 'area' AS id, i.* FROM ira i SEMI JOIN ({{AOI10}}) a USING (h0, h8, h10))"
ALL = (
    "cells AS (SELECT CASE '{{KIND}}' WHEN 'usstate' THEN STATE"
    " WHEN 'forest' THEN replace(FOREST, '&', 'and')"
    " ELSE CAST(REGION AS VARCHAR) END AS id, i.* FROM ira i)"
)
HEADER = "-- Generated from {name} by dashboard/scripts/make_all_sql.py; edit that file, not this one.\n"


def build(src: pathlib.Path) -> str:
    lines = src.read_text().splitlines(keepends=True)
    marked = [i for i, line in enumerate(lines) if line.rstrip().endswith("-- @cells")]
    if len(marked) != 1 or ONE not in lines[marked[0]]:
        raise SystemExit(f"{src}: expected exactly one '-- @cells' line containing the one-area cells CTE")
    i = marked[0]
    lines[i] = lines[i].replace(ONE, ALL).replace(" -- @cells", "")
    return HEADER.format(name=src.name) + "".join(lines)


def main() -> None:
    check = "--check" in sys.argv
    stale = []
    for src in sorted(THEMES.glob("*/*.sql")):
        if src.stem.endswith("-all"):
            continue
        out = src.with_name(f"{src.stem}-all.sql")
        text = build(src)
        if check:
            if not out.exists() or out.read_text() != text:
                stale.append(out)
        else:
            out.write_text(text)
    if stale:
        raise SystemExit("Out of date: " + ", ".join(str(p) for p in stale))


if __name__ == "__main__":
    main()
