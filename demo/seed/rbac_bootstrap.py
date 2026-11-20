"""RBAC 容器启动引导：建表（create_all）后由 compose 继续灌演示数据。

为什么不能直接 `python -m app.db.init_db`：那个模块只 import 了 engine/Base，
没有 import 任何 model，SQLAlchemy 的 metadata 是空的 → create_all 一条表都不建，
而且**不报错**（下游灌数据才炸成「relation does not exist」）。
"""
import app.models  # noqa: F401  —— 必须先注册所有模型
from app.db.session import Base, engine

Base.metadata.create_all(bind=engine)

tables = sorted(Base.metadata.tables)
print(f"[rbac-bootstrap] 建表完成，共 {len(tables)} 张：{', '.join(tables[:8])} ...")
