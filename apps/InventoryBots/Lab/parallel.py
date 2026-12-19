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
    return f"{kind}0000000-0000-0000-0000-{n:012d}"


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


def wave(admin, clients):
    # Same barcode, independent company, person, site and stock for each session.
    ids = list(range(3, 3 + len(clients)))
    assert len(set(c.get_backend_pid() for c in clients)) == len(ids)
    for n in ids:
        c, u, s, p = [uid(k, n) for k in range(1, 5)]
        query(admin, "insert into inventory.tenants(id,name) values (%s,'Fixture')", (c,))
        query(admin, "insert into inventory.memberships(tenant_id,user_id,role) values (%s,%s,'manager')", (c,u))
        query(admin, "insert into inventory.locations(tenant_id,id,name) values (%s,%s,'Shelf')", (c,s))
        query(admin, "insert into inventory.products(tenant_id,location_id,id,name,sku,barcode) "
                     "values (%s,%s,%s,'Bottle','A7','007')", (c,s,p))
        query(admin, "update inventory.stock_levels set on_hand=%s where product_id=%s", (100+n,p))
        query(admin, "insert into job_private.access values (%s,%s,%s)", (c,u,s))

    tickets = [issue(conn,n) for conn,n in zip(clients,ids)]

    def worker(i):
        conn, n = clients[i], ids[i]
        assert attempt(conn,n,tickets[(i+1) % len(ids)]) == "denied"
        with conn:
            result = lookup(conn,n,tickets[i])
            # Hold the successful lookup open until every backend has reached this point.
            query(conn, "select pg_advisory_xact_lock_shared(7129)")
        return result

    with ThreadPoolExecutor(max_workers=len(ids)) as pool:
        query(admin, "select pg_advisory_lock(7129)")
        try:
            pending = [pool.submit(worker,i) for i in range(len(ids))]
            deadline = time.monotonic() + 7
            while time.monotonic() < deadline:
                for f in pending:
                    if f.done():
                        f.result()
                waiting = query(admin, "select pid from pg_locks where locktype='advisory' "
                                       "and objid=7129 and not granted")
                if {r[0] for r in waiting} == {c.get_backend_pid() for c in clients}:
                    break
                time.sleep(0.025)
            else:
                raise AssertionError("Not all transactions overlapped")
        finally:
            query(admin, "select pg_advisory_unlock(7129)")
        for n,f in zip(ids,pending):
            assert f.result() == [(uid(4,n),100+n)]
    assert query(admin, "select count(*) from job_private.lookup") == [(0,)]
    print("PASS", len(ids), "overlapping company transactions, all swaps denied, all product IDs and balances exact, no tickets left")


def seed(admin):
    admin.autocommit = True
    for path in [SERVICE / "tests/supabase_shim.sql",
                 *sorted((SERVICE / "migrations").glob("*.sql")),
                 LAB / "seed.sql"]:
        with admin.cursor() as cur:
            cur.execute(path.read_text())


def test(admin, north, duplicate, south):
    assert len({c.get_backend_pid() for c in (admin, north, duplicate, south)}) == 4
    seed(admin)
    with admin.cursor() as cur:
        cur.execute((LAB / "authorization.sql").read_text())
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
        def connect(user="lab", database="postgres"):
            return stack.enter_context(closing(psycopg2.connect(
                host=socket, user=user, dbname=database, connect_timeout=3)))

        observer = connect()
        test(observer, connect(), connect(), connect())
        wave(observer, [connect() for _ in range(32)])

        # Fresh database without the Lab's deny-all worker policies. Use actual
        # non-superuser connections, not SET SESSION AUTHORIZATION on admin.
        from worker_scope import check_workers
        query(observer, "create database worker_lab")
        admin = connect(database="worker_lab")
        seed(admin)
        check_workers(admin, lambda name: connect(name, "worker_lab"), query, uid)
