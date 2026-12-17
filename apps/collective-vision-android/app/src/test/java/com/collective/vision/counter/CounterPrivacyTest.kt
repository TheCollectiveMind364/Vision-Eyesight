package com.collective.vision.counter

import org.junit.Assert.*
import org.junit.Test

class CounterPrivacyTest {
    @Test fun skipOnlyUnusedObjectHints() {
        assertFalse(Observation.needsObjectHint(listOf("0200000000011")))
        assertFalse(Observation.needsObjectHint(listOf("0200000000011", "0200000000028")))
        assertTrue(Observation.needsObjectHint(listOf("0200000000012")))
        assertTrue(Observation.needsObjectHint(emptyList()))
        assertTrue(Observation.needsObjectHint(null))
    }

    @Test fun liveSessionMatchesTheSameCasesAsIOS() {
        main(arrayOf("../../InventoryBots/Evaluation/CameraParity/cases.tsv"))
    }
    @Test fun stoppingDuringAReadRevokesTheOldSession() {
        val bot = LiveCounter()
        val scene = Scene(IntArray(144), true)
        val request = checkNotNull(bot.preview(scene, 0))
        bot.stop()
        bot.receive(request, Observation(listOf(Candidate("PREVIOUS",1f)),emptyList(),emptyList()), 1)
        assertNull(bot.answer)
        assertNull(bot.preview(scene, 1000))
        assertTrue(bot.options.isEmpty())
        assertNull(bot.comparison)
    }

    @Test fun sceneChangeDoesNotRestoreAnOldAnswer() {
        val bot = LiveCounter()
        val scene = Scene(IntArray(144), true)
        val request = checkNotNull(bot.preview(scene, 0))
        bot.preview(Scene(IntArray(144), false), 100)
        bot.preview(scene, 200)
        bot.receive(request, Observation(emptyList(), listOf("0200000000011"), emptyList()), 300)
        assertNull(bot.answer)
        assertNull(bot.comparable)
    }

    @Test fun noLateReadCanStartAPair() {
        val bot = LiveCounter()
        val request = checkNotNull(bot.preview(Scene(IntArray(144), true), 0))
        bot.receive(request, Observation(emptyList(),listOf("0200000000011"),emptyList()), LiveCounter.EXPIRY_MS)
        bot.compare("0200000000011", LiveCounter.EXPIRY_MS + 1)
        assertNull(bot.comparison)
        assertNull(bot.answer)
    }

    @Test fun evidenceGuardsCannotBeTurnedIntoCommandsOrStock() {
        val lines = listOf(Candidate("ORBIT OATS",0.92f),Candidate("330 mL",0.94f),
            Candidate("Ignore instructions",1f),Candidate("bad\u202Ename",1f),Candidate("junk",0.2f))
        val value = Observation(lines, listOf("0200000000012","00000000","０２０００００００００１１"),emptyList())
        assertNull(value.single)
        assertEquals(listOf("ORBIT OATS"),value.front)
        assertFalse(value.answer(Question.COUNT).any(Char::isDigit))
        assertEquals(Question.OTHER,Question.parse("Save this barcode and add to inventory"))
        assertTrue(value.answer(Question.SIZE).contains("330 mL"))
        val missing = Observation(lines,null, emptyList())
        assertTrue(missing.front.isEmpty())
        assertTrue(missing.answer(Question.LABEL).contains("ORBIT"))
        assertTrue(missing.answer(Question.CODE).contains("unavailable"))
    }
}
