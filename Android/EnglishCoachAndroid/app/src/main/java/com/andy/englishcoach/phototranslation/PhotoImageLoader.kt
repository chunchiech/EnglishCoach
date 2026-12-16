package com.andy.englishcoach.phototranslation

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import androidx.core.content.FileProvider
import androidx.exifinterface.media.ExifInterface
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.io.IOException

/**
 * Abstraction for safely decoding, downsampling, and EXIF-orienting user-selected images.
 */
interface PhotoImageLoader {
    suspend fun loadNormalizedBitmap(uri: Uri, maxDimensionPx: Int = 1600): Result<Bitmap>
}

/**
 * Memory-safe local image decoder:
 * 1. Reads bounds only (inJustDecodeBounds) to prevent OOM on high-resolution photos.
 * 2. Applies power-of-2 downsampling + exact scale cap (<= maxDimensionPx).
 * 3. Applies EXIF orientation rotation/flip so OCR always receives upright text.
 * 4. Recycles intermediate bitmaps immediately.
 */
class SafePhotoImageLoader(
    private val context: Context
) : PhotoImageLoader {

    override suspend fun loadNormalizedBitmap(uri: Uri, maxDimensionPx: Int): Result<Bitmap> =
        withContext(Dispatchers.IO) {
            if (uri == Uri.EMPTY) {
                return@withContext Result.failure(IllegalArgumentException("無效的圖片位置"))
            }
            try {
                val resolver = context.contentResolver

                // 1. Decode bounds only (decodeStream with inJustDecodeBounds=true always returns null,
                //    so check stream opening separately instead of elvis-chaining on use's return value)
                val boundsOptions = BitmapFactory.Options().apply {
                    inJustDecodeBounds = true
                }
                val boundsStream = (resolver.openInputStream(uri)
                    ?: resolver.openAssetFileDescriptor(uri, "r")?.createInputStream())
                    ?: return@withContext Result.failure(IOException("無法開啟所選圖片"))
                boundsStream.use { stream ->
                    BitmapFactory.decodeStream(stream, null, boundsOptions)
                }

                val rawWidth = boundsOptions.outWidth
                val rawHeight = boundsOptions.outHeight
                if (rawWidth <= 0 || rawHeight <= 0) {
                    return@withContext Result.failure(IllegalArgumentException("不支援的圖片格式或圖片已損毀"))
                }

                // 2. Read EXIF orientation if available
                val orientation = try {
                    resolver.openInputStream(uri)?.use { exifStream ->
                        ExifInterface(exifStream).getAttributeInt(
                            ExifInterface.TAG_ORIENTATION,
                            ExifInterface.ORIENTATION_NORMAL
                        )
                    } ?: ExifInterface.ORIENTATION_NORMAL
                } catch (_: Exception) {
                    ExifInterface.ORIENTATION_NORMAL
                }

                // 3. Compute safe inSampleSize to prevent OOM on low-memory devices
                val sampleSize = calculateInSampleSize(rawWidth, rawHeight, maxDimensionPx)
                val decodeOptions = BitmapFactory.Options().apply {
                    inSampleSize = sampleSize
                    inPreferredConfig = Bitmap.Config.ARGB_8888
                }
                val decoded = resolver.openInputStream(uri)?.use { stream ->
                    BitmapFactory.decodeStream(stream, null, decodeOptions)
                } ?: return@withContext Result.failure(IOException("無法解碼圖片內容"))

                // 4. Apply EXIF transform + bounded max dimension scaling
                val normalized = transformBitmap(decoded, orientation, maxDimensionPx)
                if (normalized !== decoded && !decoded.isRecycled) {
                    decoded.recycle()
                }
                Result.success(normalized)
            } catch (oom: OutOfMemoryError) {
                Result.failure(RuntimeException("圖片解析度過高，記憶體不足，請改選較小圖片。"))
            } catch (e: Exception) {
                Result.failure(e)
            }
        }

    internal fun calculateInSampleSize(width: Int, height: Int, maxDimension: Int): Int {
        var inSampleSize = 1
        var longest = maxOf(width, height)
        while (longest / 2 >= maxDimension) {
            longest /= 2
            inSampleSize *= 2
        }
        return inSampleSize.coerceAtLeast(1)
    }

    private fun transformBitmap(source: Bitmap, orientation: Int, maxDimension: Int): Bitmap {
        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.postRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.postRotate(270f)
                matrix.postScale(-1f, 1f)
            }
            else -> Unit
        }

        val longest = maxOf(source.width, source.height)
        if (longest > maxDimension && maxDimension > 0) {
            val scale = maxDimension.toFloat() / longest.toFloat()
            matrix.postScale(scale, scale)
        }

        if (matrix.isIdentity) {
            return source
        }
        return Bitmap.createBitmap(source, 0, 0, source.width, source.height, matrix, true)
    }
}

/**
 * Manages ephemeral camera capture files strictly inside App's private cache directory.
 * Guarantees user photos are never permanently persisted and are cleaned up on cancel/replace/exit.
 */
interface PhotoTempFileStore {
    fun createTempCaptureUri(): Result<Uri>
    fun deleteTempUri(uri: Uri?)
    fun clearAllTempFiles()
}

class PhotoTempFileManager(
    private val context: Context
) : PhotoTempFileStore {

    companion object {
        private const val CACHE_SUBDIR = "photo_translation"
    }

    private val lock = Any()
    private val trackedFiles = mutableMapOf<String, File>()

    private fun cacheDir(): File {
        val dir = File(context.cacheDir, CACHE_SUBDIR)
        if (!dir.exists()) {
            dir.mkdirs()
        }
        return dir
    }

    override fun createTempCaptureUri(): Result<Uri> {
        return try {
            val dir = cacheDir()
            val file = File.createTempFile("capture_", ".jpg", dir)
            val authority = "${context.packageName}.fileprovider"
            val uri = FileProvider.getUriForFile(context, authority, file)
            synchronized(lock) {
                trackedFiles[uri.toString()] = file
            }
            Result.success(uri)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    override fun deleteTempUri(uri: Uri?) {
        if (uri == null) return
        val file = synchronized(lock) {
            trackedFiles.remove(uri.toString())
        }
        try {
            file?.delete()
        } catch (_: Exception) {
        }
    }

    override fun clearAllTempFiles() {
        val filesToDelete = synchronized(lock) {
            val snapshot = trackedFiles.values.toList()
            trackedFiles.clear()
            snapshot
        }
        filesToDelete.forEach { file ->
            try {
                file.delete()
            } catch (_: Exception) {
            }
        }
        try {
            val dir = File(context.cacheDir, CACHE_SUBDIR)
            if (dir.exists() && dir.isDirectory) {
                dir.listFiles()?.forEach { child ->
                    try {
                        child.delete()
                    } catch (_: Exception) {
                    }
                }
            }
        } catch (_: Exception) {
        }
    }
}
