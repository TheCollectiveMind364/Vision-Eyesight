package com.collective.vision.counter

import java.io.File

fun main(args: Array<String>) {
    val directory = java.nio.file.Files.createTempDirectory("counter-test").toFile()
    try { runCases(args, directory) } finally { directory.deleteRecursively() }
}

private fun runCases(args: Array<String>, directory: File) {
    var held: FrontDraft? = null
    var review: PracticeReview? = null
    var bot = LiveCounter()
    var pending: LiveCounter.Read? = null
    val a = "0200000000011"
    val b = "0200000000028"
    var checked = 0
    File(args.single()).forEachLine { row ->
        if (row.startsWith("#") || row.isBlank()) return@forEachLine
        val fields = row.split('\t')
        check(fields.size == 5) { "Invalid case: $row" }
        val (ms, event, arg, expected, exact) = fields
        val now = ms.toLong()
        val scene = Scene(IntArray(144) { if (arg == "blank") 230 else 80 },true)
        var outcome: String? = null
        when (event) {
            "read","move" -> {
                val request = bot.preview(scene, now)
                if (request != null) pending = request
                if (event == "read") outcome = if (request == null) "skip" else "start"
            }
            "result" -> {
                val codes = mapOf("upc" to listOf("200000000011"), "A" to listOf(a), "B" to listOf(b), "X" to listOf(a,b), "invalid" to listOf("0200000000012"))
                val lines = if (arg.startsWith("front:")) {
                    arg.removePrefix("front:").split('|').map { Candidate(it, 0.95f) }
                } else if (arg in listOf("F", "can", "small")) listOf(
                    Candidate("ORBIT OATS",0.9f),Candidate(if (arg == "small") "250 mL" else "750 mL",0.9f)
                ) else if (arg == "stack") listOf(
                    Candidate("Cranberrry Soda", 0.95f, 60), Candidate("Dry", 0.9f, 40),
                    Candidate("NORTH VALE", 0.9f, 20), Candidate("DRY (72)", 0.9f, 30),
                    Candidate("330 mL", 1f), Candidate("Nutrition Facts", 1f)
                ) else emptyList()
                val hints = if (arg == "can") listOf(Candidate("can",0.9f)) else emptyList()
                bot.receive(checkNotNull(pending),Observation(lines,codes[arg].orEmpty(),hints),now)
                pending = null
            }
            "hold" -> {
                bot.holdFront(now)
                held = bot.draft
                outcome = held?.choices?.joinToString(" / ") ?: "reject"
            }
            "proposal" -> {
                bot.holdFront(now)
                held = bot.draft
                outcome = (held ?: bot.partial)?.proposedName ?: "none"
            }
            "edit" -> {
                held?.let { bot.editFront(it, now) }
                outcome = if (bot.editingName) "editing" else "reject"
            }
            "inspect" -> {
                bot.holdFront(now)
                held = bot.draft
                outcome = bot.partial?.let { "partial " + it.lines.joinToString(" ") }
                    ?: bot.draft?.let { (if (it.incomplete) "limited " else "ready ") + it.choices.joinToString(" / ") }
                    ?: "none"
            }
            "notice" -> outcome = bot.nameNotice ?: "clear"
            "choices" -> outcome = bot.draft?.choices?.joinToString(" / ") ?: "clear"
            "submit", "temporary" -> {
                held?.let { bot.submitName(it, arg, event == "submit", now) }
                outcome = if (bot.awaitingCode != null) "recheck" else bot.nameNotice ?: "reject"
                bot.clearNameNotice()
            }
            "retry" -> held?.let { bot.retryFront(it, now) }
            "stored" -> outcome = (bot.shelfCount ?: -1).toString()
            "ask" -> bot.ask(Question.parse(arg))
            "compare" -> {
                val code = if (arg == "B") b else a
                bot.compare(code, now)
                outcome = if (bot.comparison == code) "comparing" else "reject"
            }
            "select" -> outcome = if (bot.confirm(a,arg,now)) "accept" else "reject"
            "open" -> bot = LiveCounter(PracticeShelf(directory) { true })
            "review" -> {
                review = bot.review(arg)
                outcome = review?.profile?.summary ?: "reject"
            }
            "save" -> outcome = if (review?.let { bot.accept(it, true, now) } == true) "saved" else "reject"
            "forget" -> outcome = if (bot.savedCard?.let { bot.forget(it, now) } == true) "removed" else "reject"
            "expire" -> bot.expire(now)
            "shield" -> bot.shield()
            "stop" -> bot.stop()
            "reset" -> bot = LiveCounter()
            else -> error("Unsupported event")
        }
        val actual = outcome ?: bot.answer ?: "clear"
        check(actual == exact.replace("\\n", "\n") && expected in actual && (expected != "count" || actual.none(Char::isDigit))) { "$row returned $actual" }
        checked++
        println("$ms $event ${actual.replace("\n", "\\n")}")
    }
    check(checked >= 466)
}
