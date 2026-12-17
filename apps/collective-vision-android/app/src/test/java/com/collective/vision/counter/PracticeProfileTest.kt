package com.collective.vision.counter

import java.nio.file.Files
import org.junit.Assert.*
import org.junit.Test

class PracticeProfileTest {
    private val code = "0200000000011"
    private fun read(vararg lines: String) = Observation(lines.map { Candidate(it, 0.94f) },
        emptyList(), listOf(Candidate("bottle", 0.8f)))

    @Test fun longerFlavorIsNotAnImprovement() {
        val first = checkNotNull(FrontDraft.create(read("NORTH BANK", "PEAR JUICE"), code, Any(), 1000))
        val different = checkNotNull(FrontDraft.create(read("NORTH BANK", "APPLE LIME JUICE"), code, Any(), 2000))
        assertFalse(different.improves(first))
    }

    @Test fun repeatedViewsAndPackageQuestions() {
        val votes = RepeatedCode()
        assertFalse(votes.read(code, 0))
        assertFalse(votes.read(code, 0))
        assertTrue(votes.read("200000000011", 1000))
        assertFalse(votes.read(null, 2000))
        assertFalse(votes.read(code, 3000))
        assertFalse(votes.read("0200000000028", 4000))
        assertFalse(votes.read("0200000000028", 6500))
        assertFalse(votes.read("0200000000029", 7000))
        assertFalse(votes.read("0200000000029", 8000))
        assertFalse(RetailCode.equivalent("12345670", "0000012345670"))
        assertEquals("Bay Road IPA iTea", LabelCue.display("BAY ROAD IPA iTea"))
        val names = listOf("River Pear Soda", "River Pear Soda Six Pack", "River Lime Soda")
        assertNull(LabelCue.prompt(listOf("RIVER"), names))
        assertEquals("Is that one item or a multipack? Show the package barcode.",
            LabelCue.prompt(listOf("River", "Pear Soda"), names))
        assertEquals("Could this be River Lime Soda? Show the barcode to check.",
            LabelCue.prompt(listOf("River Lime Soda"), names))
        assertNull(LabelCue.prompt(listOf("River Orange Soda"), names))
    }

    @Test fun onlyVisibleWordsAndUnambiguousMeasurements() {
        val obs = read("NORTH", "LEMON TEA", "Net wt 350 g", "Nutrition Facts", "customer@example.org")
        assertEquals("NORTH LEMON TEA · 350 g · Possible bottle", obs.profile(code, "NORTH LEMON TEA")?.summary)
        assertNull(obs.profile(code, "Nutrition Facts"))
        assertNull(obs.profile(code, "not on label"))
        assertNull(obs.profile("0200000000012", "NORTH"))
        assertEquals("", read("TEA","Serving size 100 mL").profileSize)
        assertEquals("", read("TEA","6 x 250 mL").profileSize)
        assertEquals("", read("TEA","250 mL","12 fl oz").profileSize)
    }

    @Test fun staleWritersScopeChangesAndCorruptionDoNotReplaceSavedEvidence() {
        val dir = Files.createTempDirectory("profiles").toFile()
        try {
            val card = checkNotNull(read("TEA","500 mL","Nutrition Facts").profile(code, "TEA"))
            val other = checkNotNull(read("OTHER").profile(code, "OTHER"))
            var practice = true
            val shelf = PracticeShelf(dir) { practice }
            val stale = PracticeShelf(dir) { practice }
            assertTrue(shelf.change(card, false))
            assertFalse(shelf.change(other, false))
            assertFalse(shelf.change(other, true))
            assertFalse(stale.change(other, false))
            val file = dir.listFiles()!!.single()
            val text = file.readText()
            assertEquals("CounterPractice/1\n0200000000011\tTEA\t500 mL\tbottle", text)
            assertNotNull(shelf.suggestion(read("TEA","500 mL")))
            assertNull(shelf.suggestion(read("TEA","LEMON","500 mL")))
            practice = false
            assertNull(shelf[code])
            assertNull(shelf.suggestion(read("TEA","500 mL")))
            assertFalse(shelf.change(card, true))
            assertTrue(runCatching { PracticeShelf(dir) { false } }.isFailure)
            practice = true
            for (bad in listOf("", "bad", text + "\n" + text.lines().last(), "x".repeat(32769))) {
                file.writeText(bad)
                assertTrue(runCatching { PracticeShelf(dir) { true } }.isFailure)
                assertFalse(shelf.change(card, true))
                assertEquals(bad, file.readText())
            }
        } finally { dir.deleteRecursively() }
    }

    @Test fun staleAndSessionOnlyChoicesDoNotPersist() {
        val dir = Files.createTempDirectory("session").toFile()
        try {
            val scene = Scene(IntArray(144) { 80 }, true)
            for (at in listOf(800L,1200L,3500L,31000L)) {
                val bot = LiveCounter(PracticeShelf(dir) { true })
                val request = checkNotNull(bot.preview(scene,0))
                bot.receive(request, Observation(emptyList(),listOf(code),emptyList()),100)
                bot.compare(code,200)
                bot.receive(checkNotNull(bot.preview(scene,1000)), read("TEA","500 mL"),1100)
                val choice = checkNotNull(bot.review("TEA"))
                assertEquals(at == 1200L, bot.accept(choice, at != 1200L, at))
                bot.stop()
                assertFalse(bot.accept(choice, true, 1400))
                assertEquals(0, PracticeShelf(dir) { true }.count)
            }
        } finally { dir.deleteRecursively() }
    }

    @Test fun editedNamesAreExplicitAndRawSpellingSurvives() {
        val obs = read("RIDGE FARM", "Fresh", "Apricopt Juice", "Fresh (31)", "Net vol 300 mL")
        val item = checkNotNull(FrontDraft.create(obs, code, Any(), 1))
        assertEquals("Apricopt Juice", item.lines.last())
        assertEquals(listOf("RIDGE FARM Fresh Apricot Juice", "Fresh Apricot Juice", "Apricot Juice"), item.choices)
        assertEquals("RIDGE FARM Apricot Nectar · 300 mL · Possible bottle", item.profile("RIDGE FARM Apricot Nectar")?.summary)
        assertEquals("APRICOT Apricot apricot ApriCopt 90proof", FrontDraft.spelling("APRICOPT Apricopt apricopt ApriCopt 90proof"))
        assertEquals("Vanilla", FrontDraft.spelling("Vanila"))
        for (bad in listOf("", "abc\ndef", "private@example.org", "Nutrition Facts", "300 mL", "12345678", "x".repeat(65))) {
            assertNull(item.profile(bad))
        }
        for (bad in listOf(read("Nutrition Facts"),read("Best served cold"),
            Observation(listOf(Candidate("FARM",1f)), null, emptyList()),
            Observation(listOf(Candidate("FARM",1f)),listOf("0200000000012"),emptyList()))) {
            assertNull(FrontDraft.create(bad, code, Any(), 1))
        }
    }

    @Test fun recheckCannotOutliveCancelStopBusinessSwitchOrDifferentBarcode() {
        val dir = Files.createTempDirectory("draft").toFile()
        try {
            val still = Scene(IntArray(144) { 80 },true)
            for (action in listOf("cancel", "stop", "conflict", "invalid", "switch")) {
                var allowed = true
                val bot = LiveCounter(PracticeShelf(dir) { allowed })
                bot.receive(checkNotNull(bot.preview(still,0)), Observation(emptyList(), listOf(code), emptyList()),100)
                bot.compare(code,200)
                bot.receive(checkNotNull(bot.preview(still,1000)), read("FARM TEA"),1100)
                bot.holdFront(1100)
                val draft = checkNotNull(bot.draft)
                bot.submitName(draft,"FARM TEA",true,4000)
                assertNotNull(bot.awaitingCode)
                val check = checkNotNull(bot.preview(still,5000))
                if (action == "cancel") bot.cancel()
                if (action == "stop") bot.stop()
                if (action == "switch") allowed = false
                val codes = when (action) {
                    "conflict" -> listOf(code,"0200000000028")
                    "invalid" -> listOf(code,"0200000000012")
                    else -> listOf(code)
                }
                bot.receive(check, Observation(emptyList(),codes,emptyList()),5100)
                if (action == "switch") bot.stop()
                bot.submitName(draft,"FARM TEA",true,5200)
                assertNull(bot.draft)
                assertNull(bot.awaitingCode)
                assertEquals(0, PracticeShelf(dir) { true }.count)
            }
        } finally { dir.deleteRecursively() }
    }
}
