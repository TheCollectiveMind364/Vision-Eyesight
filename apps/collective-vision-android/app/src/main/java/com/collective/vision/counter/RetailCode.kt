package com.collective.vision.counter

/** Match complete retail identifiers. Never expand UPC-E, pad SKUs or repair missing digits. */
internal object RetailCode {
    fun key(value: String): String? {
        if (value.length !in 12..14 || value.any { it !in '0'..'9' } || value.all { it == '0' }) return null
        var sum = 0
        value.reversed().forEachIndexed { i, c -> sum += (c - '0') * if (i % 2 == 0) 1 else 3 }
        return if (sum % 10 == 0) value.padStart(14, '0') else null
    }

    fun equivalent(a: String, b: String): Boolean {
        if (a == b) return true
        val k = key(a) ?: return false
        return k == key(b)
    }

    fun <Row : Any> unique(rows: List<Row>, value: String, allowAliases: Boolean = true,
                           barcode: (Row) -> String?, sku: (Row) -> String): Row? {
        val code = value.trim().takeIf { it.isNotEmpty() } ?: return null
        val alias = if (allowAliases) key(code) else null
        return rows.singleOrNull {
            val raw = barcode(it)?.trim().orEmpty()
            raw.equals(code, ignoreCase = true) || sku(it).trim().equals(code, ignoreCase = true) ||
                (alias != null && key(raw) == alias)
        }
    }
}

/** A text guess can ask a question but cannot emit an ID. */
internal object LabelCue {
    private val keep = setOf("BBQ", "IPA", "UHT", "USA", "GMO", "DNA", "BPA")
    fun display(name: String) = name.split(' ').filter { it.isNotEmpty() }.joinToString(" ") {
        if (it.length >= 3 && it.all(Char::isLetter) && it == it.uppercase() && it !in keep)
            it.lowercase().replaceFirstChar { first -> first.uppercaseChar() }
        else it
    }
    private val boundary = Regex("""[^\p{L}\p{N}]+""")
    private fun tokens(line: String) = line.lowercase().split(boundary).filter { it.isNotEmpty() }

    fun prompt(lines: List<String>, names: List<String>): String? {
        val words = tokens(lines.joinToString(" "))
        if (words.size !in 2..12 || words.distinct().size < 2 ||
            words.none { it.length >= 4 && it.any(Char::isLetter) }) return null
        val hits = names.filter { tokens(it).take(words.size) == words }
        if (hits.size > 1) {
            val tails = hits.map { tokens(it).drop(words.size) }
            if (tails.any { it.isEmpty() } && tails.all {
                it.isEmpty() || it.last() in listOf("pack", "pk", "case", "packs")
            }) return "Is that one item or a multipack? Show the package barcode."
            return "Which version is it? Show the flavor, size or barcode."
        }
        val hit = hits.singleOrNull()?.takeIf { tokens(it) == words } ?: return null
        return "Could this be " + display(hit) + "? Show the barcode to check."
    }
}

/** One instance per stream, one sample per distinct released frame. */
internal class RepeatedCode {
    private var previous: String? = null
    private var time = 0L
    fun read(code: String?, now: Long): Boolean {
        val key = code?.let(RetailCode::key)
        val confirmed = key != null && key == previous && now > time && now - time < 2500
        previous = key
        time = now
        return confirmed
    }
}
