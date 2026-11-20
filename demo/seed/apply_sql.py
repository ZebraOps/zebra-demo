"""把一份 .sql 文件整段交给 psycopg2 执行（用于容器内初始化种子）。

psycopg2 支持一次 execute 里带多条语句，所以不需要 psql 客户端。
连接参数沿用 RBAC/RAG 的环境变量：PG_SERVER / PG_USER / PG_PASSWORD / PG_DB。
"""
import os
import sys

import psycopg2

host, _, port = (os.environ.get("PG_SERVER") or "127.0.0.1:5432").partition(":")
dsn = (
    f"host={host} port={port or '5432'} dbname={os.environ.get('PG_DB', 'zebra_rbac')} "
    f"user={os.environ.get('PG_USER', 'demo')} password={os.environ.get('PG_PASSWORD', '')}"
)

path = sys.argv[1]
sql = open(path, encoding="utf-8").read()

with psycopg2.connect(dsn) as conn:
    conn.autocommit = True
    with conn.cursor() as cur:
        cur.execute(sql)
print(f"[seed] applied {path}")
