package com.collective.vision.counter

import java.io.File

fun main(args: Array<String>) {
    val dir = File(args.single())
    val book = PracticeShelf(dir) { true }
    check(book.count == 128)
    val first = checkNotNull(book["0200000000011"])
    val next = PracticeProfile("0200000000004", "NORTH TEA", "250 mL", "can")
    check(!book.change(next, false))
    check(book.change(first, true))
    check(book.change(next, false))
    val reopened = PracticeShelf(dir) { true }
    check(reopened.count == 128 && reopened[first.code] == null && reopened[next.code] == next)
    println("Kotlin passed capacity, removal, replacement and reload")
}
