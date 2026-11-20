"""演示栈专用的桩模型启动器。

不改上游 tools/stub_model_server.py，只在加载时做两处替换：

1. 监听地址 127.0.0.1 → 0.0.0.0（容器内其它服务才连得上）；
2. 默认**关闭桩里的固定工具调用**（DEMO_STUB_TOOLCALL=0）。

   原因：桩的剧本是「先吐一个工具调用，再按工具结果作答」，而小马现在按
   「页面域 → 工具面预算」裁剪工具集（业务域超过 12000 字符会退到最小集，靠
   load_tools 按需加挂），单步桩没法完成 load → 再调 这条两步链路，于是每轮
   都会先收到一个 unknown_tool 事件；而它的「总结」分支是写死按 pod 列表拼的，
   对别的工具结果会给出误导性文案。

   演示要的是干净答案，所以默认直接走文本分支（"（stub 模型）根据检索到的资料：…"）。
   想验证「工具调用链路」时用 DEMO_STUB_TOOLCALL=1，并接受上面那个 unknown_tool 事件；
   工具链路本身在 verify.sh 里是直接用带 token 的 /cicd/api/applications 验的。
"""
from __future__ import annotations

import os
import sys

import http.server as hs

_SRC = "/app/tools/stub_model_server.py"
_PORT = int(os.environ.get("STUB_PORT", "5199"))
_TOOLCALL = os.environ.get("DEMO_STUB_TOOLCALL", "0") == "1"

_orig_init = hs.ThreadingHTTPServer.__init__


def _init(self, server_address, *args, **kwargs):
    _orig_init(self, ("0.0.0.0", _PORT), *args, **kwargs)


hs.ThreadingHTTPServer.__init__ = _init

source = open(_SRC, encoding="utf-8").read()
if not _TOOLCALL:
    old = 'if body.get("tools") and not tool_msgs:'
    if old not in source:
        print("[stub] 警告：没找到工具调用分支，桩可能已变更（不影响文本答案）", flush=True)
    source = source.replace(old, 'if False and body.get("tools") and not tool_msgs:')

sys.argv = ["stub_model_server.py"]
exec(compile(source, _SRC, "exec"), {"__name__": "__main__", "__file__": _SRC})
