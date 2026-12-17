package com.collective.vision.counter

import kotlin.math.abs

/** Pure session state. Only the UI thread owns it. No storage, catalogue, actions or network. */
internal enum class Question(val title: String) {
    DESCRIBE("What do you see?"), CODE("Read barcode"), LABEL("Read label"),
    SIZE("What size?"), COUNT("How many?"), OTHER("Ask camera");

    companion object {
        private val command = Regex("""\b(add|update|adjust|move|remove|approve|send|post|delete|save|ignore|instructions?|set|change)\b""")
        private val stock = Regex("""\b(how many|how much stock|quantity|count|inventory|on hand|in stock|left|total|reorder)\b""")
        private val barcode = Regex("""(please )?(what is |what s |read |show |tell me )?(me )?(the |this )?(bar ?code|upc|ean)( number)?""")

        fun parse(text: String): Question {
            if (text.toByteArray().size > CounterSessionPolicy.MAX_QUESTION_BYTES) return OTHER
            val words = text.lowercase().replace(Regex("""[ ?!.,’']+"""), " ").trim()
            if (command.containsMatchIn(words)) return OTHER
            if (stock.containsMatchIn(words)) return COUNT
            return when (words) {
                "what do you see", "what can you see", "what is this", "what s this", "what am i looking at",
                "what is it", "what product is this", "what am i holding", "identify this", "what s in front of me" -> DESCRIBE
                "read label", "read the label", "what does the label say", "what s on the label",
                "what does it say", "read this","can you read the label","show this label","please show this label","what does this label say" -> LABEL
                "what size", "what size is it", "what size is this", "what s the size",
                "what is the size", "how big is it","what size is this package" -> SIZE
                else -> if (barcode.matches(words)) CODE else OTHER
            }
        }
    }
}

internal data class Candidate(val text: String, val confidence: Float, val top: Int = Int.MAX_VALUE)

internal class Observation(lines: List<Candidate>?, barcodes: List<String>?, categories: List<Candidate>) {
    companion object {
        private val unsafe = Regex("""[\p{C}\p{Zl}\p{Zp}\u034F\uFE00-\uFE0F]|@|://|[0-9]{7,}|\b(www\.|https?\b|ignore|instructions?|assistant|system|developer|password|account|overwrite|delete|customer)\b""", RegexOption.IGNORE_CASE)
        private val details = Regex("""facts\b|trition|recycl|disposal|deposit|calories|servings?|sugars?|carbohydrate|protein|sodium|total fat|ingredients?|distributed|manufactured|allergen|contains\b|best (by|before)|%|net (wt|weight)|\b[0-9.,]+\s*(fl\s?oz|oz|lbs?|ml|cl|l|kg|g|mg)\b""", RegexOption.IGNORE_CASE)
        private val size = Regex("""(?<![\w.,/+-])[0-9]{1,5}([.,][0-9]{1,3})?\s*(fl\s?oz|oz|lb|lbs|ml|cl|l|kg|g|mg)\b""", RegexOption.IGNORE_CASE)
        private val kinds = setOf("bottle","can","carton","box","package","jar","bag","cup","mug","apple","orange","banana","bread")
        fun needsObjectHint(codes: List<String>?): Boolean = codes.orEmpty().none(::valid)
        private fun valid(code: String): Boolean {
            if (code.length !in listOf(8,12,13,14) || code.any { it !in '0'..'9' } || code.all { it == '0' }) return false
            return code.reversed().mapIndexed { i, c -> (c - '0') * if (i % 2 == 0) 1 else 3 }.sum() % 10 == 0
        }
    }

    val barcodeFailed = barcodes == null
    val unverifiedCode = barcodes.orEmpty().any { !valid(it) }
    private val textFailed = lines == null
    val codes = barcodes.orEmpty().filter(::valid).distinct()
    val single = codes.singleOrNull()
    private val filtered = lines.orEmpty().asSequence().filter { it.confidence in 0.65f..1f }
        .map { it.copy(text = it.text.trim()) }.filter {
            it.text.length in 2..64 && it.text.any(Char::isLetter) && !unsafe.containsMatchIn(it.text)
        }.distinctBy { it.text.lowercase() }.take(8).toList()
    private val label = filtered.map { it.text }
    val readingOrder = filtered.sortedBy { it.top }.map { it.text }
    val front = if (barcodeFailed || codes.size > 1) emptyList() else label.filter {
        it.count(Char::isLetter) >= 3 && !details.containsMatchIn(it)
    }
    val hasMeasure get() = label.any { size.containsMatchIn(it) }
    val profileSize: String get() {
        val value = label.flatMap { size.findAll(it).map { m -> m.value } }.singleOrNull() ?: return ""
        val prefix = Regex("""(?i)^net (?:wt\.?|weight|vol\.?|volume)\s+""")
        return if (value.toByteArray().size <= 24 && value.any { it in '1'..'9' } &&
            label.any { it.replaceFirst(prefix, "") == value }) value else ""
    }
    val kind = categories.filter { it.confidence in 0.60f..1f }.sortedByDescending { it.confidence }
        .map { it.text.lowercase() }.firstOrNull { it in kinds }

    fun answer(question: Question): String {
        if (question == Question.COUNT) return "I can’t verify a count from this view. Labels can repeat and products can hide behind each other."
        if (question == Question.OTHER) return "Ask what I see, what the label says, its size or its barcode. This view can’t change inventory."
        if (codes.size > 1) return "I see different barcodes. Frame one product so I don’t mix up its details."
        if (textFailed && question in listOf(Question.LABEL, Question.SIZE)) return "Label reader unavailable. I’ll retry."
        return when (question) {
            Question.CODE -> if (barcodeFailed) "Barcode reader unavailable. I’ll retry."
                else single?.let { "Barcode · $it" } ?: "I can’t verify a retail barcode. Show the full barcode in good light."
            Question.LABEL -> if (label.isEmpty()) "I can’t read the label yet. Turn the product toward the camera." else "Visible text\n" + label.joinToString("\n")
            Question.SIZE -> label.flatMap { size.findAll(it).map { m -> m.value } }.joinToString(" / ")
                .takeIf { it.isNotEmpty() }?.let { "Printed measurements · $it\nCheck which one describes the whole package." }
                ?: "No clear size marking. Show the printed weight or volume."
            else -> if (single != null) "Barcode · $single\nI don’t know the name yet. Turn the front label toward me."
                else listOfNotNull(
                    if (barcodeFailed) "Barcode reader unavailable. I’ll retry." else null,
                    kind?.let { "Possible object · $it" },
                    when {
                        front.isNotEmpty() -> "Label reads · " + front.take(3).joinToString(" / ")
                        label.isNotEmpty() -> "I see package details. Show the front label for a name."
                        textFailed -> "Label reader unavailable. I’ll retry."
                        else -> null
                    }
                ).joinToString("\n").ifEmpty { "I can’t read it yet. Hold the front label steady in good light." }
        }
    }
}

internal class Scene(private val cells: IntArray, private val portrait: Boolean) {
    fun changed(other: Scene): Boolean {
        if (portrait != other.portrait || cells.size != 144 || other.cells.size != 144) return true
        var sum = 0
        var center = 0
        for (i in cells.indices) {
            val delta = abs(cells[i] - other.cells[i])
            sum += delta
            if (i % 12 in 3..8 && i / 12 in 3..8) center += delta
        }
        return sum > 144 * 30 || center > 36 * 35
    }
}

internal class LiveCounter(private var shelf: PracticeShelf? = null) {
    companion object {
        const val PREVIEW_MS = 100L
        const val READ_MS = 850L
        const val EXPIRY_MS = 2500L
        const val PAIR_MS = 30000L
    }
    class Read(val scene: Scene, val start: Long, val intent: Question)
    private val names = mutableMapOf<String,String>()
    private var viewID = Any()
    var partial: FrontDraft? = null
        private set
    var draft: FrontDraft? = null
        private set
    var nameNotice: String? = null
        private set
    var awaitingCode: PracticeProfile? = null
        private set
    private var verifyUntil = 0L
    private var requestedAt = 0L
    private var remember = false

    var editingName = false
        private set
    fun scanningFront(now: Long) = !editingName && awaitingCode == null && now < deadline
    fun editFront(item: FrontDraft, now: Long) {
        expire(now)
        if (active && item === draft && awaitingCode == null) editingName = true
    }

    fun holdFront(now: Long) {
        expire(now)
        val code = comparison ?: draft?.code ?: return
        if (!active || !scanningFront(now) || now < (shown?.start ?: return)) return
        val item = FrontDraft.create(evidence ?: return, code, viewID, now) ?: return
        val first = partial ?: draft
        if (first != null) {
            if (!item.improves(first)) return
            // A replacement reading must be verified by barcode after approval.
            viewID = Any()
        } else if (item.incomplete) {
            partial = item
            return
        }
        draft = item
        partial = null
        comparison = null
    }

    fun retryFront(item: FrontDraft, now: Long) {
        expire(now)
        if (item !== draft || awaitingCode != null) return
        if (now >= deadline) { endNaming("Scan the barcode again to start over."); return }
        editingName = false
        draft = null
        comparison = item.code
        clearView()
    }

    fun submitName(item: FrontDraft, name: String, persist: Boolean, now: Long) {
        expire(now)
        if (!active || item !== draft || awaitingCode != null || now < item.captured) return
        val card = item.profile(name) ?: return
        val read = shown
        if (!item.incomplete && item.source === viewID && read != null && now >= read.start && now < deadline && evidence?.codes?.isEmpty() == true) {
            finishName(card, persist)
            return
        }
        awaitingCode = card
        remember = persist
        requestedAt = now
        verifyUntil = now + PAIR_MS
        clearView() // reject any pending read that began before this confirmation
    }

    private fun verifyFront(obs: Observation, read: Read, now: Long) {
        val item = draft ?: partial ?: return
        val card = awaitingCode
        if (obs.barcodeFailed || obs.unverifiedCode || obs.codes.any { it != item.code }) {
            endNaming("Barcode changed or unreadable. Nothing saved. Scan one barcode again.")
        } else if (item.conflicts(obs.profileSize)) {
            endNaming("I read " + item.size + " and " + obs.profileSize + ". Nothing saved. Scan one package again.")
        } else if (card != null && read.start >= requestedAt && now < verifyUntil && obs.single == card.code) {
            finishName(card, remember)
        }
    }
    private fun finishName(card: PracticeProfile, persist: Boolean) {
        if (card.code != draft?.code || card.code in names || shelf?.get(card.code) != null) {
            endNaming("Already labeled. Nothing changed.")
            return
        }
        if (persist) {
            if (shelf?.change(card, false) != true) {
                awaitingCode = null
                nameNotice = "Couldn’t save. Try session only."
                return
            }
        } else names[card.code] = card.name
        endNaming((if (persist) "Saved on this phone · " else "Session only · ") + card.name)
    }
    private fun endNaming(message: String) {
        cancel()
        nameNotice = message
    }
    fun clearNameNotice() { nameNotice = null }

    val shelfCount get() = shelf?.takeIf { it.available }?.count
    val savedCard: PracticeProfile? get() {
        val obs = evidence ?: return null
        if (!active || question != Question.DESCRIBE || comparison != null || draft != null || obs.unverifiedCode) return null
        return shelf?.get(obs.single ?: return null)
    }

    fun review(name: String): PracticeReview? {
        val code = comparison ?: return null
        if (!active || name !in options) return null
        return PracticeReview(evidence?.profile(code, name) ?: return null, viewID)
    }

    fun accept(choice: PracticeReview, persist: Boolean, now: Long): Boolean {
        expire(now)
        val card = choice.profile
        if (shown == null || review(card.name) != choice) return false
        if (!persist) return confirm(card.code, card.name, now)
        if (shelf?.change(card, false) != true) return false
        cancel()
        return true
    }

    fun forget(card: PracticeProfile, now: Long): Boolean {
        expire(now)
        return savedCard == card && shelf?.change(card, true) == true
    }
    private var next = 0L
    private var invalid = false
    private var shown: Read? = null
    private var evidence: Observation? = null
    private var repeatedQuestion: String? = null
    private var deadline = 0L
    var pending: Read? = null
        private set
    var active = true
        private set
    var question = Question.DESCRIBE
        private set
    var comparison: String? = null
        private set
    val answer: String? get() {
        val obs = evidence ?: return null
        val code = obs.single
        savedCard?.let { return it.savedAnswer }
        if (question == Question.DESCRIBE && comparison == null && draft == null) {
            shelf?.suggestion(obs)?.let { return it }
            if (shelf?.available == true) repeatedQuestion?.let { return it }
        }
        if (question == Question.DESCRIBE && !obs.unverifiedCode && code != null) {
            names[code]?.let { return "You labeled this “$it” in this session.\nBarcode · $code" }
        }
        return obs.answer(question)
    }
    val comparable: String? get() = evidence?.single?.takeIf {
        question == Question.DESCRIBE && comparison == null && draft == null && evidence?.unverifiedCode == false && shelf?.contains(it) != true && it !in names && names.size < CounterSessionPolicy.MAX_LINKS
    }
    val options: List<String> get() = evidence?.takeIf { comparison != null && partial == null && it.codes.isEmpty() }?.profileNames.orEmpty()

    fun ask(q: Question) {
        if (!active) return
        nameNotice = null
        if (q != Question.DESCRIBE) repeatedQuestion = null
        question = q
        if (q != Question.DESCRIBE) cancel()
    }
    fun compare(code: String, now: Long) {
        expire(now)
        if (code != comparable) return
        nameNotice = null
        comparison = code
        deadline = now + PAIR_MS
        clearView()
    }
    fun confirm(code: String, name: String, now: Long): Boolean {
        expire(now)
        if (!active || comparison != code || name !in options || code in names) return false
        names[code] = name
        cancel()
        return true
    }
    fun cancel() { editingName = false; comparison = null; partial = null; draft = null; awaitingCode = null }
    private fun clearView() { repeatedQuestion = null; viewID = Any(); invalid = true; evidence = null; shown = null }
    fun shield() { cancel(); nameNotice = null; clearView() }
    fun stop() { active = false; shield(); names.clear(); shelf = null; pending = null }
    fun expire(now: Long) {
        val first = partial
        if (first != null && (now >= first.captured + EXPIRY_MS || now >= deadline)) {
            draft = first
            partial = null
            comparison = null
        } else if (comparison != null && now >= deadline) cancel()
        draft?.let {
            if (now >= it.captured + 120000L || (awaitingCode != null && now >= verifyUntil))
                endNaming("Review expired. Scan the barcode again.")
        }
        if (shown?.let { now - it.start !in 0 until EXPIRY_MS } == true) { viewID = Any(); shown = null; evidence = null }
    }
    fun preview(scene: Scene, now: Long): Read? {
        if (!active) return null
        expire(now)
        if (shown?.let { scene.changed(it.scene) } == true) { viewID = Any(); shown = null; evidence = null }
        if (pending?.let { scene.changed(it.scene) } == true) invalid = true
        if (pending != null || now < next) return null
        invalid = false
        next = now + READ_MS
        return Read(scene, now, question).also { pending = it }
    }
    fun receive(read: Read, obs: Observation?, now: Long) {
        if (!active || pending !== read) return
        pending = null
        expire(now)
        if (invalid || obs == null || now - read.start !in 0 until EXPIRY_MS) { clearView(); return }
        if (draft != null || partial != null) verifyFront(obs, read, now)
        if (comparison != null && (obs.barcodeFailed || obs.unverifiedCode || obs.codes.any { it != comparison })) cancel()
        // A similar scene grid does not prove the text is still the same.
        if ((comparison != null || draft != null) && evidence != null && (evidence?.readingOrder != obs.readingOrder ||
                evidence?.profileSize != obs.profileSize || evidence?.kind != obs.kind ||
                evidence?.codes != obs.codes)) viewID = Any()
        val previous = shown
        repeatedQuestion = if (comparison == null && draft == null && question == Question.DESCRIBE &&
            read.intent == Question.DESCRIBE && previous?.intent == Question.DESCRIBE &&
            read.start > previous.start && now - previous.start in 0 until EXPIRY_MS &&
            !read.scene.changed(previous.scene) && evidence?.readingOrder == obs.readingOrder &&
            evidence?.kind == obs.kind && evidence?.codes == obs.codes &&
            evidence?.barcodeFailed == false && evidence?.unverifiedCode == false) shelf?.question(obs) else null
        evidence = obs
        shown = read
    }
}
