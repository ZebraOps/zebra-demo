"""演示栈里的慢端点：每次请求 sleep 一下再回 200。

用途：让「并发组」的价值可以被**量出来**，而不是只写在文档里。
ZebraJob 的任务步骤指向这里，串行跑 N 步就是 N×sleep，并发组只花 1×sleep。

参数走环境变量：SLOW_PORT（默认 5133）、SLOW_DELAY（秒，默认 1.0）。
"""
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(os.getenv("SLOW_PORT", "5133"))
DELAY = float(os.getenv("SLOW_DELAY", "1.0"))


class Handler(BaseHTTPRequestHandler):
    def _ok(self, with_body: bool):
        time.sleep(DELAY)
        body = b'{"ok":true}' if with_body else b""
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if with_body:
            self.wfile.write(body)

    def do_GET(self):  # noqa: N802
        self._ok(True)

    def do_POST(self):  # noqa: N802
        self._ok(True)

    def do_HEAD(self):  # noqa: N802
        self._ok(False)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    srv = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print(f"slow endpoint on :{PORT}, delay={DELAY}s", flush=True)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    while True:
        time.sleep(3600)
