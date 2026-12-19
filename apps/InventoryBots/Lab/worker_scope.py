"""Synthetic worker sessions in parallel.py's disposable, Unix-socket-only cluster."""
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier

import psycopg2


def check_workers(admin, connect, query, uid):
    """Exercise the migration policies without the Lab's extra lockdown."""
    names = ("lab_worker_a", "lab_worker_b", "lab_unbound")
    query(admin, "create role lab_worker_a login; create role lab_worker_b login; "
                 "create role lab_unbound login; "
                 "grant count_assist to lab_worker_a, lab_worker_b, lab_unbound")
    for n in (1, 2):
        query(admin, "insert into inventory.count_worker_bindings(worker_oid,worker_name,tenant_id) "
                     "select oid,rolname,%s from pg_roles where rolname=%s", (uid(1, n), names[n-1]))
    a, b, unbound = [connect(name) for name in names]
    pids = [c.get_backend_pid() for c in (a, b)]
    assert len(set(pids + [admin.get_backend_pid(), unbound.get_backend_pid()])) == 4
    products = "select tenant_id,id from inventory.products where sku='A7' and barcode='007'"
    suggestions = "select tenant_id,product_id,suggested_quantity from inventory.suggestions"
    suggest = ("insert into inventory.suggestions(tenant_id,product_id,suggested_quantity,"
               "confidence,model_ref,prompt_version) values (%s,%s,%s,0.9,'fixture','v1')")
    draft = "insert into inventory.count_sessions(tenant_id) values (%s)"
    line = "insert into inventory.count_lines(tenant_id,session_id,product_id) values (%s,%s,%s)"

    def denied(conn, sql, args=()):
        try:
            with conn:
                query(conn, sql, args)
        except psycopg2.errors.InsufficientPrivilege:
            return
        raise AssertionError("Worker operation did not fail with SQLSTATE 42501")

    def no_access(conn, n):
        with conn:
            assert query(conn, products) == query(conn, suggestions) == []
        denied(conn, suggest, (uid(1, n), uid(4, n), 99))
        denied(conn, draft, (uid(1, n),))

    no_access(unbound, 1)
    # Workers wait with uncommitted inserts. The observer checks both actual
    # PostgreSQL backends have live write transactions before allowing commit.
    barrier = Barrier(3, timeout=7)

    def write(conn, n):
        with conn:
            assert query(conn, "select session_user,current_user") == [(names[n-1], names[n-1])]
            query(conn, "set local role count_assist")
            query(conn, "select set_config('app.tenant_id',%s,true)", (uid(1, 3-n),))
            assert query(conn, products) == [(uid(1, n), uid(4, n))]
            query(conn, suggest, (uid(1, n), uid(4, n), 20+n))
            query(conn, "insert into inventory.count_sessions(id,tenant_id) values (%s,%s)",
                  (uid(5, n), uid(1, n)))
            query(conn, line, (uid(1, n), uid(5, n), uid(4, n)))
            barrier.wait()
            barrier.wait()

    with ThreadPoolExecutor(max_workers=2) as pool:
        jobs = [pool.submit(write, conn, n) for n, conn in enumerate((a, b), 1)]
        try:
            barrier.wait()
            assert query(admin, "select count(*) from pg_stat_activity where pid = any(%s) "
                         "and datname=current_database() and backend_xid is not null", (pids,)) == [(2,)]
            assert query(admin, suggestions) == []
            barrier.wait()
        except Exception:
            barrier.abort()
            for job in jobs:
                job.result()
            raise
        for job in jobs:
            job.result()

    for n, conn in enumerate((a, b), 1):
        other = 3 - n
        with conn:
            assert query(conn, suggestions) == [(uid(1, n), uid(4, n), 20+n)]
            assert query(conn, products) == [(uid(1, n), uid(4, n))]
        denied(conn, suggest, (uid(1, other), uid(4, other), 99))
        denied(conn, draft, (uid(1, other),))
        denied(conn, line, (uid(1, other), uid(5, other), uid(4, other)))
        denied(conn, "select on_hand from inventory.stock_levels")
    assert query(admin, "select tenant_id,product_id from inventory.count_lines order by tenant_id") == [
        (uid(1, n), uid(4, n)) for n in (1, 2)]
    assert query(admin, "select on_hand from inventory.stock_levels order by tenant_id") == [(14,), (7,)]
    print("PASS two overlapping worker logins, same SKU and barcode, distinct suggestions and drafts,"
          " foreign writes denied both ways, stock unchanged")

    query(admin, "delete from inventory.count_worker_bindings where worker_name=%s", (names[0],))
    no_access(a, 1)
    with b:
        assert query(b, suggestions) == [(uid(1, 2), uid(4, 2), 22)]
    b.close()
    query(admin, "drop role lab_worker_b; create role lab_worker_b login; grant count_assist to lab_worker_b")
    no_access(connect(names[1]), 2)
    print("PASS unbound login, revoked live session at next transaction, and same-name replacement denied")
