package com.collective.vision.inventory

import com.collective.vision.auth.TenantMembership
import java.io.File
import com.collective.vision.counter.RetailCode

/**
 * Matching interface from Privacy Guardian draft PR #103
 * (docs/privacy/LOCAL_TENANT_BINDING_PLAN.md section 8). That plan is not on main.
 * These types match its signatures so issue #68 can call them. When #103 is
 * implemented, keep this file aligned with it rather than growing a second contract.
 *
 * Reads only Shops/business-<lowercase-uuid>/collective-inventory.json.
 * A nil context, or a tenant id that is not the context's tenant, is refused
 * and does not open a directory. The legacy device-global store is never read.
 * Neither method writes a file, inserts a product, or changes a quantity.
 * Smith's seed catalog is not consulted.
 */
enum class TenantRole { STAFF, MANAGER, OWNER }

data class TenantContext(
    val userId: String,
    val tenantId: String,
    val role: TenantRole,
)

data class BarcodeCatalogMatch(val productId: String?, val refused: Boolean)

data class LabelCatalogCandidate(val productId: String, val score: Double)

data class LabelCatalogMatch(val candidates: List<LabelCatalogCandidate>, val refused: Boolean)

interface TenantBoundCatalog {
    fun matchBarcode(rawValue: String, tenantId: String, context: TenantContext?): BarcodeCatalogMatch
    fun matchDecoded(code: String, retail: Boolean, tenantId: String, context: TenantContext?): BarcodeCatalogMatch =
        matchBarcode(code, tenantId, context)
    fun matchLabelLines(lines: List<String>, tenantId: String, context: TenantContext?): LabelCatalogMatch
}

object BusinessCatalogPath {
    private val lowercaseUuid =
        Regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
    private val inventoryFile =
        Regex("^Shops/business-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/collective-inventory\\.json$")

    fun isLowercaseUuid(value: String): Boolean = lowercaseUuid.matches(value)

    fun inventoryRelativePath(tenantId: String): String? {
        if (!isLowercaseUuid(tenantId)) return null
        return "Shops/business-$tenantId/collective-inventory.json"
    }

    fun isBusinessInventoryFile(relativePath: String): Boolean {
        if (relativePath.contains("..") || relativePath.contains('\\')) return false
        return inventoryFile.matches(relativePath)
    }
}

fun tenantContext(userId: String, membership: TenantMembership): TenantContext? {
    if (!membership.active) return null
    val user = userId.trim().lowercase()
    val tenant = membership.tenantId.trim().lowercase()
    if (!BusinessCatalogPath.isLowercaseUuid(user) || !BusinessCatalogPath.isLowercaseUuid(tenant)) return null
    val role = when (membership.role.trim().lowercase()) {
        "staff" -> TenantRole.STAFF
        "manager" -> TenantRole.MANAGER
        "owner" -> TenantRole.OWNER
        else -> return null
    }
    return TenantContext(userId = user, tenantId = tenant, role = role)
}

interface TenantInventoryBytes {
    /** Return file bytes, or null when the path is not a business inventory file or is missing. */
    fun readIfPresent(relativePath: String): ByteArray?
}

/**
 * In-memory stand-in for tests. Records every path the catalog asks to open.
 * It has no write method.
 */
class MemoryTenantInventoryBytes : TenantInventoryBytes {
    val files = linkedMapOf<String, ByteArray>()
    val openedPaths = mutableListOf<String>()
    val rejectedPaths = mutableListOf<String>()

    override fun readIfPresent(relativePath: String): ByteArray? {
        if (!BusinessCatalogPath.isBusinessInventoryFile(relativePath)) {
            rejectedPaths += relativePath
            return null
        }
        openedPaths += relativePath
        return files[relativePath]
    }
}

/** Reads only an allowed relative path under [root]. Does not create directories. */
class RootedTenantInventoryBytes(private val root: File) : TenantInventoryBytes {
    val openedPaths = mutableListOf<String>()
    val rejectedPaths = mutableListOf<String>()

    override fun readIfPresent(relativePath: String): ByteArray? {
        if (!BusinessCatalogPath.isBusinessInventoryFile(relativePath)) {
            rejectedPaths += relativePath
            return null
        }
        val file = File(root, relativePath)
        val canonical = file.canonicalFile
        val rootCanonical = root.canonicalFile
        val rootPrefix = rootCanonical.path + File.separator
        if (!canonical.path.startsWith(rootPrefix)) {
            rejectedPaths += relativePath
            return null
        }
        openedPaths += relativePath
        if (!canonical.isFile) return null
        return canonical.readBytes()
    }
}

class FileTenantBoundCatalog(private val bytes: TenantInventoryBytes) : TenantBoundCatalog {
    override fun matchBarcode(rawValue: String, tenantId: String, context: TenantContext?): BarcodeCatalogMatch {
        return matchDecoded(rawValue, true, tenantId, context)
    }

    override fun matchDecoded(code: String, retail: Boolean, tenantId: String, context: TenantContext?): BarcodeCatalogMatch {
        if (!gateAllows(tenantId, context)) return BarcodeCatalogMatch(productId = null, refused = true)
        val needle = code.trim()
        if (needle.isEmpty()) return BarcodeCatalogMatch(productId = null, refused = false)
        return BarcodeCatalogMatch(productId = uniqueBarcodeOrSku(readProducts(tenantId), needle, retail), refused = false)
    }

    override fun matchLabelLines(lines: List<String>, tenantId: String, context: TenantContext?): LabelCatalogMatch {
        if (!gateAllows(tenantId, context)) return LabelCatalogMatch(candidates = emptyList(), refused = true)
        val usable = lines.map { it.trim() }.filter { it.isNotEmpty() }
        if (usable.isEmpty()) return LabelCatalogMatch(candidates = emptyList(), refused = false)
        val ranked = rankLabelLines(readProducts(tenantId), usable)
        return LabelCatalogMatch(candidates = ranked, refused = false)
    }

    /** Names for a review list. Refuses without opening a directory. */
    fun matchedName(code: String, context: TenantContext): String? {
        if (!gateAllows(context.tenantId, context) || RetailCode.key(code) == null) return null
        val products = readProducts(context.tenantId)
        val hit = RetailCode.unique(products, code, barcode = { it.barcode }, sku = { it.sku }) ?: return null
        return hit.name.takeIf { it.length in 1..100 && it.none(Char::isISOControl) }
    }

    fun productLabels(tenantId: String, context: TenantContext?): Map<String, String> {
        if (!gateAllows(tenantId, context)) return emptyMap()
        return readProducts(tenantId).associate { it.id to it.name }
    }

    private fun gateAllows(tenantId: String, context: TenantContext?): Boolean {
        if (context == null) return false
        if (!BusinessCatalogPath.isLowercaseUuid(tenantId)) return false
        return context.tenantId == tenantId
    }

    private fun readProducts(tenantId: String): List<CatalogProduct> {
        val relative = BusinessCatalogPath.inventoryRelativePath(tenantId) ?: return emptyList()
        val bytes = bytes.readIfPresent(relative) ?: return emptyList()
        return catalogProducts(bytes.toString(Charsets.UTF_8))
    }
}

internal data class CatalogProduct(
    val id: String,
    val name: String,
    val sku: String,
    val barcode: String?,
)

internal fun uniqueBarcodeOrSku(products: List<CatalogProduct>, rawValue: String, allowAliases: Boolean = true): String? =
    RetailCode.unique(products, rawValue, allowAliases, { it.barcode }, { it.sku })?.id

internal fun rankLabelLines(products: List<CatalogProduct>, lines: List<String>): List<LabelCatalogCandidate> {
    return products.mapNotNull { product ->
        val score = labelMatchScore(lines, product)
        if (score < LABEL_SCORE_FLOOR) null else LabelCatalogCandidate(product.id, score)
    }.sortedWith(compareByDescending<LabelCatalogCandidate> { it.score }.thenBy { it.productId })
}

internal const val LABEL_SCORE_FLOOR = 0.45

/** OCR evidence only. The score never reaches 1, which is reserved for a unique barcode hit. */
internal fun labelMatchScore(lines: List<String>, product: CatalogProduct): Double {
    var best = 0.0
    val name = product.name.trim().lowercase()
    val sku = product.sku.trim().lowercase()
    val barcode = product.barcode?.trim()?.lowercase().orEmpty()
    for (raw in lines) {
        val line = raw.trim().lowercase().replace(Regex("\\s+"), " ")
        if (line.length < 3) continue
        val score = when {
            name.length >= 3 && line == name -> 0.92
            sku.length >= 2 && line == sku -> 0.90
            barcode.length >= 4 && line == barcode -> 0.88
            name.length >= 3 && line.length >= 4 && (name.contains(line) || line.contains(name)) ->
                minOf(0.90, 0.55 + (line.length.toDouble() / name.length.toDouble()) * 0.35)
            else -> {
                val textTokens = line.split(" ").filter { it.length > 2 }.toSet()
                val nameTokens = name.split(" ").filter { it.length > 2 }.toSet()
                val overlap = textTokens.intersect(nameTokens).size
                if (overlap > 0) minOf(0.85, 0.35 + overlap * 0.18) else 0.0
            }
        }
        if (score > best) best = score
    }
    return best
}

internal fun catalogProducts(json: String): List<CatalogProduct> {
    val root = JsonParser(json).parse() ?: return emptyList()
    val rows = when (root) {
        is Json.Arr -> root.items
        is Json.Obj -> (root.fields["products"] as? Json.Arr)?.items ?: return emptyList()
        else -> return emptyList()
    }
    return rows.mapNotNull { item ->
        val obj = item as? Json.Obj ?: return@mapNotNull null
        if ((obj.fields["isArchived"] as? Json.Bool)?.value == true) return@mapNotNull null
        val id = (obj.fields["id"] as? Json.Str)?.value?.trim().orEmpty()
        val name = (obj.fields["name"] as? Json.Str)?.value?.trim().orEmpty()
        val sku = (obj.fields["sku"] as? Json.Str)?.value?.trim().orEmpty()
        if (id.isEmpty() || name.isEmpty() || sku.isEmpty()) return@mapNotNull null
        val barcode = (obj.fields["barcode"] as? Json.Str)?.value?.trim()?.takeIf { it.isNotEmpty() }
        CatalogProduct(id, name, sku, barcode)
    }
}

internal sealed class Json {
    data class Obj(val fields: Map<String, Json>) : Json()
    data class Arr(val items: List<Json>) : Json()
    data class Str(val value: String) : Json()
    data class Bool(val value: Boolean) : Json()
    data object Null : Json()
    data class Num(val value: String) : Json()
}

internal class JsonParser(private val text: String) {
    private var index = 0

    fun parse(): Json? {
        return try {
            val value = parseValue()
            skip()
            if (index != text.length) null else value
        } catch (_: RuntimeException) {
            null
        }
    }

    private fun parseValue(): Json {
        skip()
        if (index >= text.length) error("end")
        return when (text[index]) {
            '{' -> parseObject()
            '[' -> parseArray()
            '"' -> Json.Str(parseString())
            't' -> { expect("true"); Json.Bool(true) }
            'f' -> { expect("false"); Json.Bool(false) }
            'n' -> { expect("null"); Json.Null }
            else -> Json.Num(parseNumber())
        }
    }

    private fun parseObject(): Json.Obj {
        index++
        val fields = linkedMapOf<String, Json>()
        skip()
        if (peek('}')) {
            index++
            return Json.Obj(fields)
        }
        while (index < text.length) {
            skip()
            if (text.getOrNull(index) != '"') error("key")
            val key = parseString()
            skip()
            if (text.getOrNull(index) != ':') error("colon")
            index++
            fields[key] = parseValue()
            skip()
            when (text.getOrNull(index)) {
                ',' -> index++
                '}' -> {
                    index++
                    return Json.Obj(fields)
                }
                else -> error("object")
            }
        }
        error("object")
    }

    private fun parseArray(): Json.Arr {
        index++
        val items = mutableListOf<Json>()
        skip()
        if (peek(']')) {
            index++
            return Json.Arr(items)
        }
        while (index < text.length) {
            items += parseValue()
            skip()
            when (text.getOrNull(index)) {
                ',' -> index++
                ']' -> {
                    index++
                    return Json.Arr(items)
                }
                else -> error("array")
            }
        }
        error("array")
    }

    private fun parseString(): String {
        if (text.getOrNull(index) != '"') error("string")
        index++
        val out = StringBuilder()
        while (index < text.length) {
            val char = text[index]
            index++
            when (char) {
                '"' -> return out.toString()
                '\\' -> {
                    val escaped = text.getOrNull(index) ?: error("escape")
                    index++
                    when (escaped) {
                        '"', '\\', '/' -> out.append(escaped)
                        'b' -> out.append('\b')
                        'f' -> out.append('\u000C')
                        'n' -> out.append('\n')
                        'r' -> out.append('\r')
                        't' -> out.append('\t')
                        'u' -> {
                            val hex = text.substring(index, (index + 4).coerceAtMost(text.length))
                            if (hex.length != 4) error("unicode")
                            out.append(hex.toInt(16).toChar())
                            index += 4
                        }
                        else -> error("escape")
                    }
                }
                else -> out.append(char)
            }
        }
        error("string")
    }

    private fun parseNumber(): String {
        val start = index
        if (peek('-')) index++
        while (index < text.length && (text[index].isDigit() || text[index] == '.' || text[index] == 'e' || text[index] == 'E' || text[index] == '+' || text[index] == '-')) {
            index++
        }
        if (index == start) error("number")
        return text.substring(start, index)
    }

    private fun expect(literal: String) {
        if (!text.startsWith(literal, index)) error(literal)
        index += literal.length
    }

    private fun peek(char: Char): Boolean = index < text.length && text[index] == char

    private fun skip() {
        while (index < text.length && text[index].isWhitespace()) index++
    }
}
