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
    operator fun get(code: String) = if (available) records[code] else null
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
                if (next.size >= 128 || next.put(card.code, card) != null) return false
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
