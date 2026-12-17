package com.collective.vision.counter

import java.nio.file.Files
import org.junit.Assert.*
import org.junit.Test

class PracticeProfileTest {
    private val code = "0200000000011"
    private fun read(vararg lines: String) = Observation(lines.map { Candidate(it, 0.94f) },
        emptyList(), listOf(Candidate("bottle", 0.8f)))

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
}
