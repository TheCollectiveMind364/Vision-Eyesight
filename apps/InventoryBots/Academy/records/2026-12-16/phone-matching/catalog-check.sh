#!/usr/bin/env bash
# December 16, 2026. Repeat the catalog study with the shared phone lookup, synthetic data only.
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
swiftc -module-cache-path "$work/modules" apps/InventoryBots/App/Core/RetailCode.swift "$ios/TenantBoundCatalog.swift" "$work/main.swift" -o "$work/ios"
"$work/ios" "$work/catalog.json" > "$work/ios.txt"
kotlinc "$android/../counter/RetailCode.kt" "$android/TenantBoundCatalog.kt" "$work/Member.kt" "$work/Probe.kt" -jvm-target 17 -d "$work/probe.jar"
kotlin -classpath "$work/probe.jar" com.collective.vision.inventory.ProbeKt "$work/catalog.json" > "$work/android.txt"
diff -u "$work/ios.txt" "$work/android.txt"
sed 's/ $/ (none)/' "$work/ios.txt"
# Require the expected package IDs independently of platform agreement.
printf '%s\n' '200000000011 1' '0200000000011 1' '200000000028 2' '0200000000028 2' '20000000001 miss' > "$work/expected"
sed -n '2,6p' "$work/ios.txt" | diff -u "$work/expected" -
