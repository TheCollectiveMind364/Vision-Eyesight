"""Disposable Linux PostgreSQL 16+ only. No connection URL or hosted credentials."""
import os
import subprocess
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from contextlib import ExitStack, closing
from pathlib import Path

import psycopg2

LAB = Path(__file__).resolve().parent
SERVICE = LAB.parents[2] / "inventory_service"
def postgres_bin():
    versions = [p.parent for p in Path("/usr/lib/postgresql").glob("*/bin/initdb")
                if p.parents[1].name.isdigit() and int(p.parents[1].name) >= 16]
    return max(versions, key=lambda p: int(p.parent.name))


def uid(kind, n):
    return f"{kind}0000000-0000-0000-0000-00000000000{n}"


def query(conn, sql, args=()):
    with conn.cursor() as cur:
        cur.execute(sql, args)
        return cur.fetchall() if cur.description else []


def login(conn, n):
    query(conn, "set local role authenticated")
    query(conn, "select set_config('request.jwt.claim.sub',%s,true)", (uid(2, n),))


def issue(conn, n):
    with conn:
        login(conn, n)
        return query(conn, "select inventory.request_lookup(%s,%s,'007')",
                     (uid(1, n), uid(3, n)))[0][0]


def lookup(conn, n, ticket):
    login(conn, n)
    return query(conn, "select * from inventory.consume_lookup(%s,%s,%s)",
                 (uid(1, n), uid(3, n), ticket))


def attempt(conn, n, ticket):
    try:
        with conn:
            return lookup(conn, n, ticket)
    except psycopg2.errors.InsufficientPrivilege:
        return "denied"


def blocked(observer, waiter, holder):
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if query(observer, "select %s = any(pg_blocking_pids(%s))",
                 (holder.get_backend_pid(), waiter.get_backend_pid()))[0][0]:
            return
        time.sleep(0.025)
    raise AssertionError("No verified database lock overlap")


def test(admin, north, duplicate, south):
    assert len({c.get_backend_pid() for c in (admin, north, duplicate, south)}) == 4
    admin.autocommit = True
    for path in [SERVICE / "tests/supabase_shim.sql",
                 *sorted((SERVICE / "migrations").glob("*.sql")),
                 LAB / "seed.sql", LAB / "authorization.sql"]:
        with admin.cursor() as cur:
            cur.execute(path.read_text())
    query(admin, "insert into job_private.access select tenant_id,user_id,location_id "
                 "from inventory.memberships join inventory.products using(tenant_id)")
    with ThreadPoolExecutor(max_workers=2) as pool:
        for commit in (True, False):
            a, b = issue(north, 1), issue(south, 2)
            assert attempt(south, 2, a) == attempt(north, 1, b) == "denied"
            try:
                assert lookup(north, 1, a) == [(uid(4, 1), 14)]
                second = pool.submit(attempt, duplicate, 1, a)
                blocked(admin, duplicate, north)
                assert pool.submit(attempt, south, 2, b).result(5) == [(uid(4, 2), 7)]
                blocked(admin, duplicate, north)
                if commit:
                    north.commit()
            finally:
                north.rollback()
            assert second.result(5) == ("denied" if commit else [(uid(4, 1), 14)])
            assert attempt(north, 1, a) == "denied"
            print("PASS", "commit" if commit else "rollback",
                  "North 14, South 7 during verified lock wait, ticket swaps and replay denied")
        a, b = issue(north, 1), issue(south, 2)
        try:
            query(north, "update inventory.memberships set active=false where tenant_id=%s", (uid(1, 1),))
            waiting = pool.submit(attempt, duplicate, 1, a)
            blocked(admin, duplicate, north)
            assert attempt(south, 2, b) == [(uid(4, 2), 7)]
            north.commit()
        finally:
            north.rollback()
        assert waiting.result(5) == "denied"
        assert query(admin, "select count(*) from job_private.lookup") == [(0,)]
        print("PASS concurrent revocation denied North, South 7, zero tickets remain")


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Assertions required")
    for key in list(os.environ):
        if key.startswith("PG") or key == "DATABASE_URL":
            del os.environ[key]
    with tempfile.TemporaryDirectory(dir="/tmp") as socket, ExitStack() as stack:
        BIN = postgres_bin()
        subprocess.run([BIN / "postgres", "--version"], check=True)
        data = socket + "/data"
        subprocess.run([BIN / "initdb", "-D", data, "-U", "lab", "--auth-local=trust",
                        "--auth-host=reject", "--no-locale", "-E", "UTF8"], check=True)
        ctl = [BIN / "pg_ctl", "-D", data]
        subprocess.run(ctl + ["-l", socket + "/log", "-o",
                              f"-h '' -k {socket} -c statement_timeout=12000", "start"], check=True)
        stack.callback(subprocess.run, ctl + ["-m", "fast", "stop"], check=True)
        test(*(stack.enter_context(closing(psycopg2.connect(
            host=socket, user="lab", dbname="postgres", connect_timeout=3))) for _ in range(4)))
