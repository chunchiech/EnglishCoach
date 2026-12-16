package com.andy.englishcoach.audio

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.util.Log
import com.andy.englishcoach.data.database.entity.ToeicAudioMaterialEntity
import com.andy.englishcoach.data.database.entity.ToeicQuestionEntity
import com.andy.englishcoach.util.TtsManager
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.io.File
import java.util.Locale
import java.util.concurrent.atomic.AtomicLong

enum class ToeicPlaybackStatus {
    IDLE,
    BUFFERING,
    PLAYING,
    PAUSED,
    COMPLETED,
    ERROR
}

/**
 * Represents a single parsed sentence line for TOEIC Listening intensive playback.
 */
data class ToeicScriptSentence(
    val index: Int,
    val rawText: String,
    val displayText: String,
    val spokenText: String,
    val speakerLabel: String? = null
)

/**
 * Deterministic parser splitting TOEIC Part 1–4 scripts into individually playable sentences.
 * - Preserves line breaks for Part 1/2/3 dialogue & options.
 * - Splits single-paragraph Part 4 monologues cleanly by sentence punctuation without splitting abbreviations.
 */
object ToeicScriptSentenceParser {
    private val ABBREVIATION_ENDINGS = setOf("Mr.", "Mrs.", "Ms.", "Dr.", "Prof.", "St.", "Sr.", "Jr.", "No.", "vs.", "etc.")

    fun parse(script: String, defaultSpeakerLabel: String? = null): List<ToeicScriptSentence> {
        val rawLines = script
            .lines()
            .map { it.trim() }
            .filter { it.isNotEmpty() }

        if (rawLines.isEmpty()) return emptyList()

        val expandedLines = if (rawLines.size == 1 && !hasExplicitPrefix(rawLines.first())) {
            splitIntoSentences(rawLines.first())
        } else {
            rawLines
        }

        return expandedLines.mapIndexed { idx, line ->
            val (speaker, display, spoken) = extractSpeakerAndText(line, defaultSpeakerLabel)
            ToeicScriptSentence(
                index = idx,
                rawText = line,
                displayText = display,
                spokenText = spoken,
                speakerLabel = speaker
            )
        }
    }

    private fun hasExplicitPrefix(line: String): Boolean {
        return line.startsWith("Man:") ||
            line.startsWith("Woman:") ||
            line.startsWith("Question:") ||
            Regex("^\\([A-D]\\)").containsMatchIn(line)
    }

    private fun splitIntoSentences(paragraph: String): List<String> {
        val tokens = paragraph.split(Regex("\\s+")).filter { it.isNotEmpty() }
        if (tokens.isEmpty()) return emptyList()

        val result = mutableListOf<String>()
        val buffer = StringBuilder()

        for (token in tokens) {
            if (buffer.isNotEmpty()) buffer.append(' ')
            buffer.append(token)
            val endsSentence = (token.endsWith(".") || token.endsWith("?") || token.endsWith("!")) &&
                token !in ABBREVIATION_ENDINGS &&
                !Regex("^[A-Za-z]\\.[A-Za-z]\\.$").matches(token)
            if (endsSentence) {
                result.add(buffer.toString().trim())
                buffer.clear()
            }
        }
        if (buffer.isNotEmpty()) {
            result.add(buffer.toString().trim())
        }
        return result.ifEmpty { listOf(paragraph) }
    }

    private fun extractSpeakerAndText(
        line: String,
        defaultSpeakerLabel: String?
    ): Triple<String?, String, String> {
        return when {
            line.startsWith("Man:") -> {
                val body = line.removePrefix("Man:").trim()
                Triple("男聲", body, body)
            }
            line.startsWith("Woman:") -> {
                val body = line.removePrefix("Woman:").trim()
                Triple("女聲", body, body)
            }
            line.startsWith("Question:") -> {
                val body = line.removePrefix("Question:").trim()
                Triple("問題", body, body)
            }
            Regex("^\\(([A-D])\\)\\s*(.*)").matches(line) -> {
                val match = Regex("^\\(([A-D])\\)\\s*(.*)").find(line)
                val letter = match?.groupValues?.getOrNull(1)
                val body = match?.groupValues?.getOrNull(2)?.trim().orEmpty()
                Triple(letter?.let { "($it)" }, body.ifEmpty { line }, body.ifEmpty { line })
            }
            else -> Triple(defaultSpeakerLabel, line, line)
        }
    }
}

data class ToeicAudioPlaybackState(
    val status: ToeicPlaybackStatus = ToeicPlaybackStatus.IDLE,
    val currentPlayingId: String? = null,
    val speed: Float = 1.0f,
    val errorMessage: String? = null,
    val currentSentenceIndex: Int? = null,
    val totalSentences: Int = 0,
    val isSingleSentenceMode: Boolean = false,
    val isSpeedControlSupported: Boolean = true
) {
    /**
     * Returns true strictly for the single sentence currently active (PLAYING or PAUSED).
     */
    fun isSentenceActive(index: Int): Boolean {
        return currentSentenceIndex == index &&
            (status == ToeicPlaybackStatus.PLAYING || status == ToeicPlaybackStatus.PAUSED)
    }

    fun isSentencePlaying(index: Int): Boolean {
        return currentSentenceIndex == index && status == ToeicPlaybackStatus.PLAYING
    }
}

/**
 * Interface for TOEIC Listening Audio Playback.
 * Supports full material/question playback, sentence-by-sentence intensive listening,
 * speed adjustments (0.5x ~ 1.5x), audio focus lifecycle, and clean resource release.
 */
interface ToeicAudioPlayer {
    val playbackState: StateFlow<ToeicAudioPlaybackState>
    fun playQuestion(question: ToeicQuestionEntity, onCompletion: (() -> Unit)? = null)
    fun playMaterial(material: ToeicAudioMaterialEntity, onCompletion: (() -> Unit)? = null)
    fun playScript(script: String, id: String? = null, onCompletion: (() -> Unit)? = null)

    /**
     * Plays a parsed list of sentences starting at [startIndex].
     * When [singleSentenceOnly] is true, stops and clears active state immediately after that sentence completes.
     */
    fun playSentences(
        sentences: List<String>,
        id: String? = null,
        startIndex: Int = 0,
        singleSentenceOnly: Boolean = false,
        onCompletion: (() -> Unit)? = null
    ) {
        val target = if (singleSentenceOnly) {
            sentences.getOrNull(startIndex).orEmpty()
        } else {
            sentences.drop(startIndex.coerceAtLeast(0)).joinToString("\n")
        }
        playScript(target, id = id, onCompletion = onCompletion)
    }

    /**
     * Convenience entry point to play/replay a single specific sentence index.
     */
    fun playSentence(
        sentences: List<String>,
        sentenceIndex: Int,
        id: String? = null,
        onCompletion: (() -> Unit)? = null
    ) {
        playSentences(
            sentences = sentences,
            id = id,
            startIndex = sentenceIndex,
            singleSentenceOnly = true,
            onCompletion = onCompletion
        )
    }

    fun pause()
    fun resume()
    fun stop()
    fun setPlaybackSpeed(speed: Float)
    fun release()
    fun authorizeToeic() {}
    fun revokeToeic() {}
}

/**
 * Production implementation of [ToeicAudioPlayer].
 *
 * Audio lifecycle guarantees:
 * 1. Never leaks or repeatedly constructs [TtsManager]: reuses injected [ttsManager] or creates at most one owned instance.
 * 2. Mutual exclusion: MediaPlayer and TextToSpeech are never active simultaneously.
 * 3. Session token invalidates stale TTS completion callbacks when switching sentences/questions or stopping.
 * 4. AudioFocus integration pauses playback on transient/permanent audio focus loss and abandons focus on stop/release.
 * 5. [release] only shuts down an internally owned [TtsManager], leaving a shared injected [ttsManager] intact for other features.
 */
open class DefaultToeicAudioPlayer(
    private val context: Context,
    private val ttsManager: TtsManager? = null,
    private val ttsFactory: (Context) -> TtsManager = { TtsManager(it.applicationContext) }
) : ToeicAudioPlayer {

    companion object {
        private const val TAG = "DefaultToeicAudioPlayer"
    }

    private val _playbackState = MutableStateFlow(ToeicAudioPlaybackState())
    override val playbackState: StateFlow<ToeicAudioPlaybackState> = _playbackState.asStateFlow()

    private val ttsLock = Any()
    private var ownedTtsManager: TtsManager? = null
    private var ownedTtsCreationCount: Int = 0

    internal val createdOwnedTtsCount: Int
        get() = synchronized(ttsLock) { ownedTtsCreationCount }

    @Volatile
    private var isReleased = false

    private var mediaPlayer: MediaPlayer? = null
    private var completionCallback: (() -> Unit)? = null
    private val sessionToken = AtomicLong(0L)

    // Active TTS sentence queue state for pause/resume and sequential highlight tracking
    private var activeSentences: List<String> = emptyList()
    private var activeSpeakers: List<String?> = emptyList()
    private var activeSentenceIndex: Int = 0
    private var activePlayingId: String? = null
    private var activeSingleSentenceOnly: Boolean = false
    private var isTtsPaused: Boolean = false

    // AudioFocus management
    private val audioManager: AudioManager? = try {
        context.applicationContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    } catch (_: Exception) {
        null
    }
    private var audioFocusRequest: AudioFocusRequest? = null
    private val audioFocusChangeListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
        when (focusChange) {
            AudioManager.AUDIOFOCUS_LOSS,
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                if (_playbackState.value.status == ToeicPlaybackStatus.PLAYING) {
                    pause()
                }
            }
        }
    }

    private fun resolveTtsManager(): TtsManager {
        ttsManager?.let { return it }
        synchronized(ttsLock) {
            ownedTtsManager?.let { return it }
            val created = ttsFactory(context.applicationContext)
            ownedTtsManager = created
            ownedTtsCreationCount++
            return created
        }
    }

    private fun activeTtsIfAvailable(): TtsManager? {
        return ttsManager ?: synchronized(ttsLock) { ownedTtsManager }
    }

    override fun playQuestion(question: ToeicQuestionEntity, onCompletion: (() -> Unit)?) {
        if (isReleased) return
        stop()
        completionCallback = onCompletion
        val fileName = question.audioFileName

        if (!fileName.isNullOrBlank() && tryPlayAudioFile(fileName, question.id)) {
            return
        }

        val parsed = ToeicScriptSentenceParser.parse(question.audioScript)
        activeSpeakers = parsed.map { it.speakerLabel }
        playSentences(
            sentences = parsed.map { it.spokenText },
            id = question.id,
            startIndex = 0,
            singleSentenceOnly = false,
            onCompletion = onCompletion
        )
    }

    override fun playMaterial(material: ToeicAudioMaterialEntity, onCompletion: (() -> Unit)?) {
        if (isReleased) return
        stop()
        completionCallback = onCompletion
        val fileName = material.audioFileName

        if (!fileName.isNullOrBlank() && tryPlayAudioFile(fileName, material.id)) {
            return
        }

        val parsed = ToeicScriptSentenceParser.parse(material.audioScript)
        activeSpeakers = parsed.map { it.speakerLabel }
        playSentences(
            sentences = parsed.map { it.spokenText },
            id = material.id,
            startIndex = 0,
            singleSentenceOnly = false,
            onCompletion = onCompletion
        )
    }

    override fun playScript(script: String, id: String?, onCompletion: (() -> Unit)?) {
        if (isReleased) return
        val parsed = ToeicScriptSentenceParser.parse(script)
        activeSpeakers = parsed.map { it.speakerLabel }
        playSentences(
            sentences = parsed.map { it.spokenText },
            id = id,
            startIndex = 0,
            singleSentenceOnly = false,
            onCompletion = onCompletion
        )
    }

    override fun playSentences(
        sentences: List<String>,
        id: String?,
        startIndex: Int,
        singleSentenceOnly: Boolean,
        onCompletion: (() -> Unit)?
    ) {
        if (isReleased) return
        val preservedSpeakers = if (activeSpeakers.size == sentences.size) activeSpeakers else emptyList()
        stop()
        activeSpeakers = preservedSpeakers

        val cleaned = sentences.map { it.trim() }.filter { it.isNotEmpty() }
        if (cleaned.isEmpty() || startIndex !in cleaned.indices) {
            _playbackState.value = _playbackState.value.copy(
                status = ToeicPlaybackStatus.IDLE,
                currentPlayingId = null,
                currentSentenceIndex = null,
                totalSentences = cleaned.size,
                isSingleSentenceMode = singleSentenceOnly,
                errorMessage = null
            )
            onCompletion?.invoke()
            return
        }

        completionCallback = onCompletion
        activeSentences = cleaned
        activeSentenceIndex = startIndex
        activePlayingId = id
        activeSingleSentenceOnly = singleSentenceOnly
        isTtsPaused = false

        requestAudioFocus()
        val token = sessionToken.incrementAndGet()
        speakSentenceAt(index = startIndex, token = token)
    }

    private fun speakSentenceAt(index: Int, token: Long) {
        if (isReleased || sessionToken.get() != token) return
        val text = activeSentences.getOrNull(index)
        if (text.isNullOrBlank()) {
            completePlayback(token)
            return
        }

        activeSentenceIndex = index
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.PLAYING,
            currentPlayingId = activePlayingId,
            currentSentenceIndex = index,
            totalSentences = activeSentences.size,
            isSingleSentenceMode = activeSingleSentenceOnly,
            errorMessage = null
        )

        val tts = resolveTtsManager()
        val desiredSpeed = _playbackState.value.speed
        val speedApplied = tts.setSpeechRateWithResult(desiredSpeed)
        if (!speedApplied && desiredSpeed != 1.0f) {
            _playbackState.value = _playbackState.value.copy(
                speed = 1.0f,
                isSpeedControlSupported = false
            )
        }
        // Subtle pitch contrast for Part 3 two-speaker conversations (男聲 vs 女聲)
        val speakerPitch = when (activeSpeakers.getOrNull(index)) {
            "男聲" -> 0.90f
            "女聲" -> 1.10f
            else -> TtsManager.DEFAULT_PITCH
        }
        tts.setPitch(speakerPitch)
        tts.speakAutoToeic(
            text = text,
            locale = Locale.US,
            onStart = {
                if (!isReleased && sessionToken.get() == token) {
                    _playbackState.value = _playbackState.value.copy(
                        status = ToeicPlaybackStatus.PLAYING,
                        currentPlayingId = activePlayingId,
                        currentSentenceIndex = index,
                        totalSentences = activeSentences.size,
                        isSingleSentenceMode = activeSingleSentenceOnly,
                        errorMessage = null
                    )
                }
            },
            onDone = {
                if (isReleased || sessionToken.get() != token) return@speakAutoToeic
                if (activeSingleSentenceOnly || index + 1 >= activeSentences.size) {
                    completePlayback(token)
                } else {
                    speakSentenceAt(index = index + 1, token = token)
                }
            },
            onError = { message ->
                if (isReleased || sessionToken.get() != token) return@speakAutoToeic
                abandonAudioFocus()
                clearActiveQueueMetadata()
                _playbackState.value = _playbackState.value.copy(
                    status = ToeicPlaybackStatus.ERROR,
                    currentPlayingId = null,
                    currentSentenceIndex = null,
                    isSingleSentenceMode = false,
                    errorMessage = message ?: "語音播放失敗"
                )
            }
        )
    }

    private fun completePlayback(token: Long) {
        if (isReleased || sessionToken.get() != token) return
        val callback = completionCallback
        completionCallback = null
        clearActiveQueueMetadata()
        abandonAudioFocus()
        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.COMPLETED,
            currentPlayingId = null,
            currentSentenceIndex = null,
            isSingleSentenceMode = false,
            errorMessage = null
        )
        callback?.invoke()
    }

    private fun tryPlayAudioFile(fileName: String, playingId: String): Boolean {
        var player: MediaPlayer? = null
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
            }

            val localFile = File(context.filesDir, fileName)
            if (localFile.exists()) {
                player.setDataSource(localFile.absolutePath)
            } else {
                val afd = try {
                    context.assets.openFd(fileName)
                } catch (_: Exception) {
                    null
                }
                if (afd != null) {
                    player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                } else {
                    player.release()
                    return false
                }
            }

            player.prepare()
            val desiredSpeed = _playbackState.value.speed
            val speedApplied = applyPlaybackSpeed(player, desiredSpeed)
            if (!speedApplied && desiredSpeed != 1.0f) {
                _playbackState.value = _playbackState.value.copy(
                    speed = 1.0f,
                    isSpeedControlSupported = false
                )
            }

            val token = sessionToken.incrementAndGet()
            player.setOnCompletionListener {
                if (sessionToken.get() != token) return@setOnCompletionListener
                abandonAudioFocus()
                val callback = completionCallback
                completionCallback = null
                _playbackState.value = _playbackState.value.copy(
                    status = ToeicPlaybackStatus.COMPLETED,
                    currentPlayingId = null,
                    currentSentenceIndex = null,
                    isSingleSentenceMode = false
                )
                callback?.invoke()
            }

            player.setOnErrorListener { _, what, extra ->
                Log.e(TAG, "MediaPlayer error: what=$what, extra=$extra")
                abandonAudioFocus()
                _playbackState.value = _playbackState.value.copy(
                    status = ToeicPlaybackStatus.ERROR,
                    currentPlayingId = null,
                    currentSentenceIndex = null,
                    errorMessage = "Error code: $what"
                )
                true
            }

            // Guarantee TTS is stopped before starting MediaPlayer
            activeTtsIfAvailable()?.stop()
            requestAudioFocus()
            player.start()
            mediaPlayer = player
            _playbackState.value = _playbackState.value.copy(
                status = ToeicPlaybackStatus.PLAYING,
                currentPlayingId = playingId,
                currentSentenceIndex = null,
                totalSentences = 0,
                isSingleSentenceMode = false,
                errorMessage = null
            )
            return true
        } catch (e: Exception) {
            Log.w(TAG, "Failed to play audio file: $fileName, error: ${e.message}")
            try {
                player?.release()
            } catch (_: Exception) {
            }
            return false
        }
    }

    override fun pause() {
        if (_playbackState.value.status != ToeicPlaybackStatus.PLAYING) return

        val mp = mediaPlayer
        if (mp != null) {
            try {
                if (mp.isPlaying) {
                    mp.pause()
                }
            } catch (e: Exception) {
                Log.w(TAG, "Error pausing MediaPlayer", e)
            }
        } else if (activeSentences.isNotEmpty()) {
            // Invalidate active utterance token so stop() doesn't advance to the next sentence
            sessionToken.incrementAndGet()
            isTtsPaused = true
            activeTtsIfAvailable()?.stop()
        }

        _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PAUSED)
    }

    override fun resume() {
        if (isReleased || _playbackState.value.status != ToeicPlaybackStatus.PAUSED) return

        val mp = mediaPlayer
        if (mp != null) {
            requestAudioFocus()
            mp.start()
            _playbackState.value = _playbackState.value.copy(status = ToeicPlaybackStatus.PLAYING)
        } else if (isTtsPaused && activeSentences.isNotEmpty() && activeSentenceIndex in activeSentences.indices) {
            isTtsPaused = false
            requestAudioFocus()
            val token = sessionToken.incrementAndGet()
            speakSentenceAt(index = activeSentenceIndex, token = token)
        }
    }

    override fun stop() {
        sessionToken.incrementAndGet()
        completionCallback = null
        clearActiveQueueMetadata()

        try {
            mediaPlayer?.let {
                if (it.isPlaying) {
                    it.stop()
                }
                it.reset()
                it.release()
            }
        } catch (e: Exception) {
            Log.w(TAG, "Error stopping MediaPlayer", e)
        } finally {
            mediaPlayer = null
        }

        activeTtsIfAvailable()?.stop()
        abandonAudioFocus()

        _playbackState.value = _playbackState.value.copy(
            status = ToeicPlaybackStatus.IDLE,
            currentPlayingId = null,
            currentSentenceIndex = null,
            isSingleSentenceMode = false,
            errorMessage = null
        )
    }

    override fun setPlaybackSpeed(speed: Float) {
        if (isReleased) return
        val clampedSpeed = speed.coerceIn(0.5f, 2.0f)
        val mp = mediaPlayer
        if (mp != null) {
            val applied = applyPlaybackSpeed(mp, clampedSpeed)
            if (applied) {
                _playbackState.value = _playbackState.value.copy(
                    speed = clampedSpeed,
                    isSpeedControlSupported = true,
                    errorMessage = null
                )
            } else {
                _playbackState.value = _playbackState.value.copy(
                    isSpeedControlSupported = false,
                    errorMessage = "目前音訊引擎不支援調整語速"
                )
            }
            return
        }

        val existingTts = activeTtsIfAvailable()
        if (existingTts != null) {
            val applied = existingTts.setSpeechRateWithResult(clampedSpeed)
            if (!applied) {
                _playbackState.value = _playbackState.value.copy(
                    isSpeedControlSupported = false,
                    errorMessage = "目前語音引擎不支援調整語速"
                )
                return
            }
        }

        _playbackState.value = _playbackState.value.copy(
            speed = clampedSpeed,
            isSpeedControlSupported = true,
            errorMessage = null
        )

        // iOS parity: if TTS is currently playing a sentence, immediately restart the current
        // sentence at the newly selected speed instead of waiting until the next sentence.
        if (_playbackState.value.status == ToeicPlaybackStatus.PLAYING &&
            activeSentences.isNotEmpty() &&
            activeSentenceIndex in activeSentences.indices
        ) {
            val token = sessionToken.incrementAndGet()
            existingTts?.stop()
            speakSentenceAt(index = activeSentenceIndex, token = token)
        }
    }

    private fun applyPlaybackSpeed(player: MediaPlayer, speed: Float): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            Log.w(TAG, "MediaPlayer playback speed requires API 23+")
            return false
        }
        return try {
            val params = player.playbackParams
            params.speed = speed
            player.playbackParams = params
            true
        } catch (e: Exception) {
            Log.w(TAG, "Failed to set playback params speed", e)
            false
        }
    }

    private fun clearActiveQueueMetadata() {
        activeSentences = emptyList()
        activeSpeakers = emptyList()
        activeSentenceIndex = 0
        activePlayingId = null
        activeSingleSentenceOnly = false
        isTtsPaused = false
    }

    private fun requestAudioFocus() {
        val manager = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = audioFocusRequest ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build()
                    )
                    .setOnAudioFocusChangeListener(audioFocusChangeListener)
                    .build()
                    .also { audioFocusRequest = it }
                manager.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                manager.requestAudioFocus(
                    audioFocusChangeListener,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
                )
            }
        } catch (e: Exception) {
            Log.w(TAG, "Unable to request audio focus", e)
        }
    }

    private fun abandonAudioFocus() {
        val manager = audioManager ?: return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { manager.abandonAudioFocusRequest(it) }
            } else {
                @Suppress("DEPRECATION")
                manager.abandonAudioFocus(audioFocusChangeListener)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Unable to abandon audio focus", e)
        }
    }

    override fun authorizeToeic() {
        resolveTtsManager().authorizeToeic()
    }

    override fun revokeToeic() {
        activeTtsIfAvailable()?.revokeToeic()
    }

    override fun release() {
        if (isReleased) return
        isReleased = true
        stop()
        activeTtsIfAvailable()?.revokeToeic()
        // Only shut down internally owned TtsManager; never shut down a shared injected TtsManager!
        synchronized(ttsLock) {
            ownedTtsManager?.shutdown()
            ownedTtsManager = null
        }
        audioFocusRequest = null
    }
}
