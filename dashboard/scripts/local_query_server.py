"""A local stand-in for the duckdb-geo MCP server's `query` tool, for running
glen-charts' precompute CLI and testing the dashboard without cluster credentials.

Speaks only what glen-charts' McpQueryClient sends: one JSON-RPC tools/call
POST per query, answered with a single text content block.

    python3 dashboard/scripts/local_query_server.py [port]
"""
import json
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import duckdb

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
base = duckdb.connect()
for ext in ("httpfs", "spatial", "h3"):
    base.execute(f"LOAD {ext}")
base.execute("CREATE SECRET s (TYPE S3, ENDPOINT 's3-west.nrp-nautilus.io', URL_STYLE 'path', USE_SSL true, KEY_ID '', SECRET '')")
base.execute("SET threads=16; SET memory_limit='40GB'; SET preserve_insertion_order=false")
lock = threading.Semaphore(2)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        sql = req["params"]["arguments"]["sql"]
        t = time.time()
        with lock:
            try:
                rows = base.cursor().execute(sql).fetchall()
                text = "\n".join(str(r[0]) for r in rows if r[0] is not None)
                result = {"content": [{"type": "text", "text": text}]}
                status = "ok"
            except Exception as e:  # report SQL errors the way the server does
                result = {"content": [{"type": "text", "text": f"SQL Error: {e}"}], "isError": True}
                status = f"ERR {str(e)[:200]}"
        print(f"[{time.time() - t:6.1f}s] {status} :: {' '.join(sql.split())[60:200]}", flush=True)
        body = json.dumps({"jsonrpc": "2.0", "id": req.get("id"), "result": result}).encode()
        self.send_response(200)
        self._cors()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
