#!/usr/bin/env bash
# Offline observation of the two existing business catalog engines, with no auth or device.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
work=$(mktemp -d)
ios=apps/collective-vision-ios/CollectiveVision/Inventory
android=apps/collective-vision-android/app/src/main/java/com/collective/vision/inventory
cat > "$work/catalog.json" <<'ROWS'
[
 {"id":"00000000-0000-0000-0000-000000000001","name":"River Pear Soda","sku":"PEAR","barcode":"200000000011"},
 {"id":"00000000-0000-0000-0000-000000000002","name":"River Pear Soda Six Pack","sku":"PACK","barcode":"200000000028"},
 {"id":"00000000-0000-0000-0000-000000000003","name":"River Lime Soda","sku":"LIME","barcode":"200000000035"}
]
ROWS
cat > "$work/main.swift" <<'SWIFT'
import Foundation
struct TenantMembership { let tenantId: UUID, role: String, active: Bool } // type stub only
let tenant = UUID(), other = UUID()
let scope = TenantContext(userId: UUID(), tenantId: tenant, role: .staff)
let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let bytes = MemoryTenantInventoryBytes(files: [BusinessCatalogPath.inventoryFile(tenantId: tenant): data])
let db = FileTenantBoundCatalog(bytes: bytes)
precondition(db.matchBarcode(rawValue: "200000000011", tenantId: other, context: scope).refused)
precondition(db.matchLabelLines(lines: ["River"], tenantId: tenant, context: nil).refused)
precondition(bytes.openedPaths.isEmpty)
print("Wrong company and missing context refused before file access")
for code in ["200000000011", "0200000000011", "200000000028", "0200000000028", "20000000001"] {
    let id = db.matchBarcode(rawValue: code, tenantId: tenant, context: scope).productId
    print(code, id.map { String($0.uuidString.suffix(1)) } ?? "miss")
}
for line in ["River", "River Pear Soda", "River Pear Soda Six Pack", "ZRX TXK VQ"] {
    let hits = db.matchLabelLines(lines: [line], tenantId: tenant, context: scope).candidates
    print(line, hits.map { String($0.productId.uuidString.suffix(1)) }.joined(separator: ","))
}
SWIFT
cat > "$work/Member.kt" <<'KOTLIN'
package com.collective.vision.auth
data class TenantMembership(val tenantId: String, val role: String, val active: Boolean)
KOTLIN
cat > "$work/Probe.kt" <<'KOTLIN'
package com.collective.vision.inventory
import java.util.UUID
import java.io.File
fun main(args: Array<String>) {
    fun id() = UUID.randomUUID().toString()
    val scope = TenantContext(id(), id(), TenantRole.STAFF)
    val tenant = scope.tenantId
    val bytes = MemoryTenantInventoryBytes()
    bytes.files[checkNotNull(BusinessCatalogPath.inventoryRelativePath(tenant))] = File(args.single()).readBytes()
    val db = FileTenantBoundCatalog(bytes)
    check(db.matchBarcode("200000000011",id(),scope).refused)
    check(db.matchLabelLines(listOf("River"),tenant,null).refused)
    check(bytes.openedPaths.isEmpty())
    println("Wrong company and missing context refused before file access")
    for (code in listOf("200000000011","0200000000011","200000000028","0200000000028","20000000001")) {
        val product = db.matchBarcode(code, tenant, scope).productId
        println(code + " " + (product?.takeLast(1) ?: "miss"))
    }
    for (line in listOf("River","River Pear Soda","River Pear Soda Six Pack","ZRX TXK VQ")) {
        val hits = db.matchLabelLines(listOf(line),tenant,scope).candidates
        println(line + " " + hits.joinToString(",") { it.productId.takeLast(1) })
    }
}
KOTLIN
swiftc -module-cache-path "$work/modules" "$ios/TenantBoundCatalog.swift" "$work/main.swift" -o "$work/ios"
"$work/ios" "$work/catalog.json" > "$work/ios.txt"
kotlinc "$android/TenantBoundCatalog.kt" "$work/Member.kt" "$work/Probe.kt" -jvm-target 17 -d "$work/probe.jar"
kotlin -classpath "$work/probe.jar" com.collective.vision.inventory.ProbeKt "$work/catalog.json" > "$work/android.txt"
diff -u "$work/ios.txt" "$work/android.txt"
sed 's/ $/ (none)/' "$work/ios.txt"
# Independent research trial. Only typed, full retail codes participate, never numeric SKUs.
python3 - "$work/catalog.json" <<'PYTHON'
import json, sys
with open(sys.argv[1]) as stream:
    rows = json.load(stream)

def key(barcode):
    if len(barcode) not in (12, 13, 14) or not barcode.isascii() or not barcode.isdigit():
        return None
    if not barcode.strip("0") or sum(int(c) * (3 if i % 2 else 1) for i,c in enumerate(barcode[::-1])) % 10:
        return None
    return barcode.zfill(14)

def trial(reads, products):
    # Input is two successive decoder results from one isolated target in one authorized catalog.
    a, b = map(key, reads)
    if not a or a != b:
        return "rescan"
    hits = [row for row in products if key(row["barcode"]) == a]
    if len(hits) != 1 or any(row["sku"] in reads and row != hits[0] for row in products):
        return "review"
    return hits[0]["name"]

single, pack = rows[0]["barcode"], rows[1]["barcode"]
tests = [
    ("single", (single, "0"+single), rows, "River Pear Soda"),
    ("pack", ("0"+pack, "00"+pack), rows, "River Pear Soda Six Pack"),
    ("mixed", (single, pack), rows, "rescan"),
    ("incomplete", (single[:-1], single[:-1]), rows, "rescan"),
    ("bad check digit", (single[:-1]+"2",)*2, rows, "rescan"),
    ("missing", ("", single), rows, "rescan"),
    ("unlisted", ("0200000000042",)*2, rows, "review"),
    ("duplicate alias", (single,)*2, rows+[dict(rows[2], barcode="0"+single)], "review"),
    ("conflicting SKU", (single,)*2, rows+[dict(rows[2], sku=single)], "review")
]
for name, pair, catalog, expected in tests:
    result = trial(pair, catalog)
    if result != expected:
        raise SystemExit((name, expected, result))
    print("Offline trial /", name, "/", result)
PYTHON
