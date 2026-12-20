package com.example.budgetbuddy.data

import com.google.android.gms.tasks.Task
import com.google.firebase.firestore.FirebaseFirestore
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

/** Cloud operations for the signed-in user's own document (users/{userId}). */
class ProfileRepository {

    private val users = FirebaseFirestore.getInstance().collection("users")

    /** Fire-and-forget: Firestore queues the write and sends it when the device is online. */
    fun updatePhone(userId: String, phone: String) {
        if (userId.isBlank()) return
        users.document(userId).update("phone", phone)
    }

    /** Fire-and-forget, same as [updatePhone]. */
    fun updateEmail(userId: String, email: String) {
        if (userId.isBlank()) return
        users.document(userId).update("email", email)
    }

    /**
     * Deletes the user document. Returns false if the server could not be reached in time,
     * so the caller can keep the account instead of half-deleting it.
     */
    suspend fun deleteAccount(userId: String): Boolean {
        if (userId.isBlank()) return false
        return withTimeoutOrNull(DELETE_TIMEOUT_MS) {
            await(users.document(userId).delete())
        } ?: false
    }

    private suspend fun <T> await(task: Task<T>): Boolean =
        suspendCancellableCoroutine { cont ->
            task.addOnSuccessListener { cont.resume(true) }
                .addOnFailureListener { cont.resume(false) }
        }

    private companion object {
        const val DELETE_TIMEOUT_MS = 10_000L
    }
}
