package com.collective.vision.auth

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch

/** Online business identity is verified by Supabase membership/RLS; offline continuation stays local-only. */
@Composable
fun AccountAccessScreen(
    onAuthenticated: () -> Unit,
    onContinueOffline: () -> Unit,
) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val scope = rememberCoroutineScope()
    val client = remember { runCatching { SupabaseAuthClient() }.getOrNull() }
    val vault = remember { SupabaseSessionVault(context) }
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    var membershipCount by remember { mutableStateOf(0) }
    val businessStore = remember { ActiveBusinessStore(context) }
    var signedInUserId by remember { mutableStateOf<String?>(null) }
    var businessChoices by remember { mutableStateOf<List<TenantMembership>>(emptyList()) }
    // Account email used as the display name in named-approver confirmations (2026-12-16). In memory only.
    var signedInDisplayName by remember { mutableStateOf<String?>(null) }

    // One business continues automatically; several require an explicit choice (issue #70).
    fun proceed(userId: String, active: List<TenantMembership>, noneMessage: String, displayName: String? = null) {
        signedInUserId = userId
        signedInDisplayName = displayName
        when (val resolution = ActiveBusinessResolution.resolve(active, businessStore.load(userId))) {
            is ActiveBusinessResolution.Selected -> {
                businessStore.save(userId, resolution.membership.tenantId)
                ActiveTenantSession.select(userId, resolution.membership, displayName)
                onAuthenticated()
            }
            is ActiveBusinessResolution.NeedsChoice -> {
                businessStore.clear(userId)
                ActiveTenantSession.clear()
                businessChoices = resolution.choices
            }
            ActiveBusinessResolution.None -> error = noneMessage
        }
    }

    LaunchedEffect(client) {
        val saved = runCatching { vault.load() }.getOrNull() ?: return@LaunchedEffect
        if (client == null) return@LaunchedEffect
        busy = true
        try {
            val current = if (saved.isExpired()) client.refresh(saved) else saved
            val active = client.memberships(current)
            vault.save(current)
            membershipCount = active.size
            proceed(current.user.id, active, "Signed in, but this account has no active business membership. Ask an owner to add it.", current.user.email)
        } catch (_: Exception) {
            runCatching { vault.clear() }
            error = "Your saved sign-in could not be verified. Please sign in again."
        } finally {
            busy = false
        }
    }

    Surface(modifier = Modifier.fillMaxSize(), color = Color(0xFF090B0D)) {
        Column(
            modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp),
            verticalArrangement = Arrangement.Center,
        ) {
            Text("⬡", color = Color(0xFFFFC247), style = MaterialTheme.typography.displayLarge)
            Text("COLLECTIVE VISION", color = Color(0xFFFFE2A3), style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.ExtraBold)
            Text("BUSINESS ACCOUNT ACCESS", color = Color(0xFFB9985B), style = MaterialTheme.typography.labelMedium)
            Spacer(Modifier.height(22.dp))
            if (businessChoices.isNotEmpty()) {
                Card(colors = CardDefaults.cardColors(containerColor = Color(0xFF151A1F))) {
                    Column(Modifier.fillMaxWidth().padding(18.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Text("Choose a business", color = Color(0xFFFFD477), fontWeight = FontWeight.Bold)
                        Text(
                            "Your account belongs to more than one business. Inventory you see and change will belong to the one you choose.",
                            color = Color(0xFFB9AD95), style = MaterialTheme.typography.bodySmall,
                        )
                        businessChoices.forEach { choice ->
                            OutlinedButton(
                                onClick = {
                                    signedInUserId?.let {
                                        businessStore.save(it, choice.tenantId)
                                        ActiveTenantSession.select(it, choice, signedInDisplayName)
                                    }
                                    businessChoices = emptyList()
                                    onAuthenticated()
                                },
                                modifier = Modifier.fillMaxWidth(),
                            ) { Text("${choice.displayName} · ${choice.roleLabel}") }
                        }
                    }
                }
                Spacer(Modifier.height(16.dp))
            }
            Card(colors = CardDefaults.cardColors(containerColor = Color(0xFF151A1F))) {
                Column(Modifier.fillMaxWidth().padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text("Sign in to your business", color = Color(0xFFFFD477), fontWeight = FontWeight.Bold)
                    OutlinedTextField(
                        value = email, onValueChange = { email = it }, modifier = Modifier.fillMaxWidth(),
                        label = { Text("Email") }, singleLine = true,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                    )
                    OutlinedTextField(
                        value = password, onValueChange = { password = it }, modifier = Modifier.fillMaxWidth(),
                        label = { Text("Password") }, singleLine = true,
                        visualTransformation = PasswordVisualTransformation(),
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                    )
                    Button(
                        onClick = {
                            scope.launch {
                                busy = true
                                error = null
                                try {
                                    val auth = requireNotNull(client) { "Online account access is not configured in this build." }
                                    val signedIn = auth.signIn(email, password.toCharArray())
                                    val active = auth.memberships(signedIn)
                                    vault.save(signedIn)
                                    membershipCount = active.size
                                    password = ""
                                    proceed(signedIn.user.id, active, "Sign-in succeeded, but no active business membership was found. Ask an owner to add this account.", signedIn.user.email)
                                } catch (failure: Exception) {
                                    error = failure.localizedMessage ?: "Sign-in failed. Check your details and try again."
                                } finally {
                                    busy = false
                                }
                            }
                        },
                        modifier = Modifier.fillMaxWidth(),
                        enabled = !busy && email.isNotBlank() && password.isNotEmpty() && client != null,
                    ) {
                        if (busy) CircularProgressIndicator()
                        else Text("SIGN IN SECURELY", fontWeight = FontWeight.Bold)
                    }
                    if (client == null) Text(
                        "Online sign-in is not configured on this build. Offline device features remain available.",
                        color = Color(0xFFFFC247), style = MaterialTheme.typography.bodySmall,
                    )
                    error?.let { Text(it, color = Color(0xFFFFB4AB), style = MaterialTheme.typography.bodySmall) }
                }
            }
            Spacer(Modifier.height(16.dp))
            Text(
                "Business roles are read from the authenticated server membership. An offline PIN does not grant online manager permissions. Shared inventory remains disabled until the live database and row-level security are verified.",
                color = Color(0xFFB9AD95), style = MaterialTheme.typography.bodySmall,
            )
            Spacer(Modifier.height(16.dp))
            OutlinedButton(onClick = {
                // Offline mode has no verified business, so catalog matching is refused.
                ActiveTenantSession.clear()
                onContinueOffline()
            }, modifier = Modifier.fillMaxWidth(), enabled = !busy) {
                Text("CONTINUE IN OFFLINE MODE")
            }
        }
    }
}
