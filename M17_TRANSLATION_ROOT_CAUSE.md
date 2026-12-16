# M17 — Translation Root Cause Analysis

## Root Cause (`PhotoImageLoader.kt` Lines 42–47)
In `SafePhotoImageLoader.loadNormalizedBitmap(uri: Uri, maxDimensionPx: Int)`:
```kotlin
val boundsOptions = BitmapFactory.Options().apply {
    inJustDecodeBounds = true
}
resolver.openInputStream(uri)?.use { stream ->
    BitmapFactory.decodeStream(stream, null, boundsOptions)
} ?: return@withContext Result.failure(IOException("無法開啟所選圖片"))
```

### Why It Failed on Every Real Image
1. When `BitmapFactory.Options.inJustDecodeBounds = true`, `BitmapFactory.decodeStream(stream, null, boundsOptions)` **always returns `null`** by Android framework specification (it only populates `boundsOptions.outWidth` and `boundsOptions.outHeight`).
2. Kotlin's `?.use { ... }` returns the lambda's return value (`null`).
3. The trailing Elvis operator `?: return@withContext Result.failure(IOException("無法開啟所選圖片"))` therefore evaluated the `null` return of `decodeStream` as if `resolver.openInputStream(uri)` had failed, aborting every Gallery and Camera image before OCR or ML Kit Translation could ever run.
4. Unit tests did not catch this because `PhotoTranslationViewModelTest` used `FakePhotoImageLoader` rather than `SafePhotoImageLoader`.

### Minimal Fix Applied
Separated stream-opening nullability from `BitmapFactory.decodeStream(..., boundsOptions)` (with `openAssetFileDescriptor` fallback):
```kotlin
val boundsStream = (resolver.openInputStream(uri)
    ?: resolver.openAssetFileDescriptor(uri, "r")?.createInputStream())
    ?: return@withContext Result.failure(IOException("無法開啟所選圖片"))
boundsStream.use { stream ->
    BitmapFactory.decodeStream(stream, null, boundsOptions)
}
```
