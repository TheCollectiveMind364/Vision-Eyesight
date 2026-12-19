package com.collective.vision.counter

import java.io.File
import java.nio.file.Files
import java.nio.file.StandardCopyOption

/** Reviewed practice evidence only. No catalog, photo, full OCR transcript or stock quantity. */
internal data class PracticeProfile(val code: String, val name: String, val size: String, val kind: String) {
    val summary get() = listOf(name, size, if (kind.isEmpty()) "" else "Possible $kind")
        .filter(String::isNotEmpty).joinToString(" · ")
    val savedAnswer get() = "Saved on this phone · $summary\nBarcode · $code"
    val row get() = listOf(code, name, size, kind).joinToString("\t")
    fun valid(): Boolean {
        val checked = Observation(listOf(Candidate(name, 1f), Candidate(size, 1f)), listOf(code), emptyList())
        return checked.single == code && checked.front == listOf(name) && checked.profileSize == size &&
            name.toByteArray().size <= 160 && row.none { it == '\n' || it == '\r' } && '\t' !in name &&
            (kind.isEmpty() || kind in packages)
    }
}

internal data class PracticeReview(val profile: PracticeProfile, val view: Any)
private val packages = setOf("can","bottle","carton","box","package","jar","bag","cup","mug")
internal val Observation.profileNames: List<String> get() {
    if (unverifiedCode) return emptyList()
    val lines = front.filter { it.toByteArray().size <= 160 }.toMutableList()
    if (lines.size == 2) {
        val joined = lines.joinToString(" ")
        if (joined.length <= 64 && joined.toByteArray().size <= 160) lines.add(0, joined)
    }
    return lines.take(4)
}

internal fun Observation.profile(code: String, name: String): PracticeProfile? {
    if (codes.isNotEmpty() || name !in profileNames) return null
    return PracticeProfile(code, name, profileSize, kind?.takeIf { it in packages }.orEmpty())
        .takeIf { it.valid() }
}

/** Open only in standalone practice. Every operation rechecks the host scope. */
internal class PracticeShelf(private val directory: File, private val allowed: () -> Boolean) {
    private val file = File(directory, "practice-v1.tsv")
    private var records = load()
    val available get() = allowed()
    val count get() = if (available) records.size else 0
    operator fun get(code: String) = if (available)
        RetailCode.unique(records.values.toList(), code, barcode = { it.code }, sku = { "" }) else null
    fun contains(code: String) = available && records.keys.any { RetailCode.equivalent(it, code) }

    fun question(obs: Observation): String? {
        if (!available || records.isEmpty() || obs.codes.isNotEmpty() || obs.unverifiedCode ||
            obs.barcodeFailed || (obs.hasMeasure && obs.profileSize.isEmpty())) return null
        val size = obs.profileSize
        val names = records.values.filter {
            (size.isEmpty() || it.size.isEmpty() || it.size == size) &&
                (it.kind.isEmpty() || obs.kind == null || obs.kind == it.kind)
        }.map { it.name }
        return LabelCue.prompt(obs.readingOrder.filter { it in obs.front }, names)
    }
    private fun load(): Map<String, PracticeProfile> {
        check(allowed())
        if (!file.exists()) return emptyMap()
        require(file.isFile && file.length() <= 32768)
        val rows = file.readBytes().decodeToString(throwOnInvalidSequence = true).split('\n')
        require(rows.first() == HEADER && rows.size <= 129)
        val items = mutableMapOf<String, PracticeProfile>()
        for (row in rows.drop(1)) {
            val fields = row.split('\t')
            require(fields.size == 4)
            val card = PracticeProfile(fields[0], fields[1], fields[2], fields[3])
            require(card.valid() && items.put(card.code, card) == null)
        }
        return items
    }

    fun change(card: PracticeProfile, forget: Boolean): Boolean = synchronized(lock) {
        try {
            if (!available || !card.valid() || records != load()) return false
            val next = records.toMutableMap()
            if (forget) {
                if (next.remove(card.code) != card) return false
            } else {
                if (next.size >= 128 || contains(card.code) || next.put(card.code, card) != null) return false
            }
            val temp = File.createTempFile("profile", ".part", directory)
            try {
                temp.writeText((listOf(HEADER) + next.values.map { it.row }.sorted()).joinToString("\n"))
                if (!available) return false
                Files.move(temp.toPath(), file.toPath(), StandardCopyOption.ATOMIC_MOVE,
                    StandardCopyOption.REPLACE_EXISTING)
                records = next
                true
            } finally { temp.delete() }
        } catch (_: Exception) { false }
    }

    fun suggestion(obs: Observation): String? {
        if (!available || records.isEmpty() || obs.codes.isNotEmpty() || obs.unverifiedCode || obs.barcodeFailed) return null
        val size = obs.profileSize
        // A shared brand by itself cannot stand in for a different flavor.
        if (size.isEmpty() || obs.front.size !in 1..2) return null
        val title = obs.front.joinToString(" ")
        if (records.values.any { it.name.startsWith("$title ", ignoreCase = true) }) return null
        val card = records.values.singleOrNull {
            it.size == size && it.name == title && (it.kind.isEmpty() || obs.kind == null || obs.kind == it.kind)
        } ?: return null
        return "Possible match · ${card.name} · $size\nShow the barcode to check."
    }

    private companion object {
        const val HEADER = "CounterPractice/1"
        val lock = Any()
    }
}

/** Stable review of one accepted front. All names, measurements and hints come from that front. */
internal class FrontDraft private constructor(
    val code: String, val source: Any, val captured: Long, val size: String, val kind: String,
    val lines: List<String>, val choices: List<String>, val incomplete: Boolean
) {
    val proposedName get() = LabelCue.display(choices.first())
    fun improves(first: FrontDraft): Boolean {
        if (completes(first)) return true
        val anchor = first.lines.first().lowercase()
        if (incomplete || code != first.code || first.conflicts(size) ||
            (first.kind.isNotEmpty() && kind.isNotEmpty() && first.kind != kind) ||
            anchor.length < 4 || first.lines.size != 1 || lines.first().lowercase() != anchor || lines.size <= 1) return false
        fun supported(item: FrontDraft) = item.choices.first().lowercase().split(' ').count { it in words }
        return supported(this) > supported(first)
    }
    fun completes(first: FrontDraft): Boolean {
        if (incomplete || !first.incomplete || code != first.code ||
            (first.kind.isNotEmpty() && kind.isNotEmpty() && first.kind != kind) ||
            first.conflicts(size)) return false
        val original = first.lines.joinToString(" ").lowercase().split(' ').filter { it.isNotEmpty() }
        val next = lines.joinToString(" ").lowercase().split(' ').filter { it.isNotEmpty() }
        return next.size > original.size && original.isNotEmpty() && next.windowed(original.size).contains(original)
    }
    fun conflicts(other: String) = size.isNotEmpty() && other.isNotEmpty() &&
        size.lowercase().filterNot { it.isWhitespace() } != other.lowercase().filterNot { it.isWhitespace() }


    fun profile(name: String): PracticeProfile? {
        val trimmed = name.trim(' ')
        if (name.toByteArray().size > 160 || trimmed.length > 64) return null
        return PracticeProfile(code, trimmed, size, kind).takeIf { it.valid() }
    }
    companion object {
        private fun fragment(line: String): Boolean {
            val tokens = line.lowercase().split(' ').filter { it.isNotEmpty() }
            return tokens.size >= 3 && tokens.all { it.length <= 3 && it.all(Char::isLetter) && it !in words }
        }
        private val maker = Regex("""(?i)\b(?:brewing|bottling|distilling|roasting|packing|beverages?|foods?|baking|trading)\s+(?:company|co|corporation|corp|ltd|inc|llc)\b|\b(?:brewed|packed|bottled|canned|produced|roasted|made|packaged|imported|marketed)(?: and (?:packed|bottled|canned))?\s+(?:by|for)\b|\b(?:llc|inc|ltd|corp|corporation)\.?$""")
        private val modifiers = setOf("hard", "dry", "fresh", "organic", "original", "classic", "natural", "premium", "extra", "light", "sparkling")
        private val noise = Regex("""(?i)\([0-9]+\)|\b(best served|serve chilled|shake well|keep refrigerated|please drink|enjoy responsibly|return for|scan here)\b""")
        fun create(obs: Observation, code: String, source: Any, now: Long): FrontDraft? {
            if (obs.codes.isNotEmpty() || obs.barcodeFailed || obs.unverifiedCode) return null
            // Keep producer text readable without offering it as a product name.
            val names = obs.front.filterNot { fragment(it) || maker.containsMatchIn(it) }
            val prominent = names.filter { it.toByteArray().size <= 160 && !noise.containsMatchIn(it) }.take(3)
            val printed = obs.readingOrder.filter { it in prominent }
            val raw = printed.dropLastWhile { it.lowercase() in modifiers }
            if (raw.isEmpty()) return null
            val incomplete = printed.size != raw.size || (raw.size == 1 &&
                (names.size < obs.front.size || (' ' !in raw[0] && obs.profileSize.isEmpty())))
            val whole = raw.joinToString(" ")
            val options = mutableListOf(spelling(whole))
            if (raw.size == 3) options.add(spelling(raw.takeLast(2).joinToString(" ")))
            options.addAll(listOf(spelling(raw.last()), whole) + raw)
            val choices = options.distinctBy { it.lowercase() }.filter {
                it.toByteArray().size <= 160 && it.length <= 64 && PracticeProfile(code,it,obs.profileSize,"").valid()
            }.take(3)
            if (choices.isEmpty()) return null
            return FrontDraft(code, source, now, obs.profileSize, obs.kind?.takeIf { it in packages }.orEmpty(), raw, choices, incomplete)
        }

        // Offer one unambiguous inserted/deleted letter, never silently rewrite a barcode or saved name.
        private val words = "ice tea mix bar oil sea pie bbq ipa almond apple apricot bacon balsamic banana barley basil berry biscuit black blackberry blue blueberry bread butter caramel carrot cashew cheddar cheese cherry chicken chili chocolate cinnamon classic coffee cola coconut cookie cookies corn cranberry cracker crackers cream creamy cucumber dark decaf double drink espresso extra flour fresh garlic ginger grape grapefruit green ground hazelnut honey juice lager latte lemon lemonade light lime mango maple melon milk mint mocha muffin mushroom natural noodle noodles onion orange organic original pasta peach peanut pear pepper pineapple plain potato powder premium pumpkin raspberry regular roast roasted salted sauce soda sparkling spicy spinach strawberry sugar sweet syrup toasted tomato vanilla water wheat white yogurt".split(" ").toSet()
        fun spelling(line: String) = line.split(' ').joinToString(" ") { token ->
            val key = token.lowercase()
            if (key.length !in 5..16 || key.any { it !in 'a'..'z' } || key in words ||
                token !in listOf(key,key.uppercase(),key.replaceFirstChar { it.uppercaseChar() })) return@joinToString token
            val match = words.singleOrNull { word ->
                if (kotlin.math.abs(word.length-key.length) != 1) return@singleOrNull false
                val (short,long) = if (word.length < key.length) word to key else key to word
                var i = 0
                for (c in long) if (i < short.length && short[i] == c) i++
                i == short.length
            } ?: return@joinToString token
            when (token) {
                key -> match
                key.uppercase() -> match.uppercase()
                else -> match.replaceFirstChar { it.uppercaseChar() }
            }
        }
    }
}
