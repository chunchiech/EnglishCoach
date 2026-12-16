package com.andy.englishcoach.translation.engine

import com.andy.englishcoach.translation.model.TranslationAvailabilityResult
import com.andy.englishcoach.translation.model.TranslationDirection
import com.andy.englishcoach.translation.model.TranslationResult

/**
 * Abstraction for on-device and mock translation services.
 * Allows seamless swapping of translation providers.
 */
interface TranslationService {
    val isMock: Boolean
    suspend fun checkAvailability(direction: TranslationDirection): TranslationAvailabilityResult
    suspend fun downloadModelIfNeeded(direction: TranslationDirection, onProgress: ((Float) -> Unit)? = null): Result<Unit>
    suspend fun translate(text: String, direction: TranslationDirection, requestId: String): Result<TranslationResult>
    fun cancel() {}
    fun close() {}
}
