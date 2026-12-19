#!/usr/bin/env bash
# Dec 16 2026. Exercise the foreground check with synthetic reader results on JVM.
# No camera, hardware, Android lifecycle or real user storage. Pass a coroutines-core-jvm JAR.
set -eu
cd "$(git rev-parse --show-toplevel)"
base=apps/collective-vision-android/app/src/main/java/com/collective/vision
out=$(mktemp -d)
cat > "$out/Clock.kt" <<'KT'
package android.os
object SystemClock {
    @Volatile var tick = 0L
    fun elapsedRealtime() = tick
}
KT
cat > "$out/Bitmap.kt" <<'KT'
package android.graphics
class Bitmap(val codes: List<String>?) {
    enum class Config { ARGB_8888 }
    fun copy(config: Config, mutable: Boolean): Bitmap? = Bitmap(codes)
}
KT
cat > "$out/State.kt" <<'KT'
package androidx.compose.runtime
import kotlin.reflect.KProperty
class State<T>(var v: T)
fun <T> mutableStateOf(value: T) = State(value)
operator fun <T> State<T>.getValue(owner: Any?, p: KProperty<*>) = v
operator fun <T> State<T>.setValue(owner: Any?, p: KProperty<*>, value: T) { v = value }
KT
cat > "$out/Member.kt" <<'KT'
package com.collective.vision.auth
data class TenantMembership(val tenantId: String, val role: String, val active: Boolean)
KT
cat > "$out/CheckStream.kt" <<'KT'
package com.collective.vision.counter
import android.graphics.Bitmap
import android.os.SystemClock
import com.collective.vision.auth.*
import com.collective.vision.inventory.BusinessCatalogPath
import java.io.File
import kotlinx.coroutines.*

object CounterFrame { fun fromUpright(bitmap: Bitmap) = bitmap }
internal class CounterReader {
    fun read(bitmap: Bitmap, target: Question, valid: () -> Boolean): Observation? {
        check(target == Question.CODE)
        return if (valid()) Observation(null, bitmap.codes, emptyList()) else null
    }
    fun close() {}
}

fun main(args: Array<String>) = runBlocking {
    val user = "33333333-3333-4333-8333-333333333333"
    val a = TenantMembership("11111111-1111-4111-8111-111111111111", "staff", true)
    val b = TenantMembership("22222222-2222-4222-8222-222222222222", "staff", true)
    val root = File(args.single())
    val single = "0200000000011"
    val pack = "0200000000028"
    for ((shop, name) in listOf(a to "BLUE TEA", b to "GOLD TEA")) {
        val f = File(root, checkNotNull(BusinessCatalogPath.inventoryRelativePath(shop.tenantId)))
        f.parentFile.mkdirs()
        f.writeText("""[{"id":"aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1","name":"$name","sku":"T","barcode":"200000000011"}]""")
    }
    val owner = coroutineContext.job
    val stream = GlassesProductCheck(this, root)
    fun expect(expected: String?) {
        check(stream.message == expected) { "Expected $expected, received " + stream.message }
        println(expected ?: "Cleared")
    }
    suspend fun send(vararg codes: String) {
        val previous = owner.children.toSet()
        SystemClock.tick += 950
        stream.offer(Bitmap(codes.toList()), SystemClock.tick)
        // Wait for a submitted worker without waiting for the 8s user timer.
        val workers = owner.children.filterNot { it in previous }.toList()
        withTimeout(2500) { workers.joinAll() }
    }
    val steady = "Hold steady to check again."
    val aim = "Turn one barcode toward the glasses."
    ActiveTenantSession.select(user, a)
    send(single)
    expect(null)
    stream.start()
    stream.offer(Bitmap(listOf(single)), -2000L)
    expect("Hold one barcode steady.")
    send(single); expect(steady)
    send(single, pack); expect(aim)
    send(single); expect(steady)
    send(single, "0200000000012"); expect(aim)
    send(single); expect(steady)
    send(single); expect("Check product · Blue Tea")
    ActiveTenantSession.select(user, b); expect(null)
    stream.clear()
    stream.start()
    send(single); expect(steady)
    ActiveTenantSession.select(user, a)
    ActiveTenantSession.select(user, b)
    send(single); expect(null)
    stream.start()
    send(single); expect(steady)
    send(single); expect("Check product · Gold Tea")
    stream.clear()
    ActiveTenantSession.clear()
    stream.start()
    send(single); expect(steady)
    send(single); expect("Barcode $single · Check the item on the phone.")
    stream.start()
    send(single); stream.clear()
    send(single); expect(null)
    stream.start()
    delay(8200)
    expect("I couldn’t read it. Try again here, or use your phone.")
    stream.clear(); expect(null)
}
KT
coroutines=${COROUTINES_JAR:-}
cpArgs=()
if [[ -n "$coroutines" ]]; then cpArgs=(-classpath "$coroutines"); fi
kotlinc ${cpArgs[@]+"${cpArgs[@]}"} "$out"/*.kt "$base/auth/ActiveTenantSession.kt" \
  "$base/inventory/TenantBoundCatalog.kt" "$base/counter/"{RetailCode,LiveCounter,PracticeProfiles,CounterSessionPolicy,GlassesProductCheck}.kt \
  -jvm-target 17 -d "$out/run.jar"
kotlin -classpath "$out/run.jar${coroutines:+:$coroutines}" com.collective.vision.counter.CheckStreamKt "$out/sandbox"
