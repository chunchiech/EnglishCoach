package com.andy.englishcoach.phototranslation

/**
 * Deterministic reading-order sorter for OCR text blocks.
 * - Filters blank blocks without discarding any recognized non-blank text.
 * - Groups blocks into horizontal bands (tolerant of slight camera skew) and sorts top-to-bottom,
 *   then left-to-right within each band.
 * - Never merges unrelated blocks together.
 */
object OcrBlockOrdering {

    fun sortBlocks(blocks: List<OcrTextBlock>): List<OcrTextBlock> {
        val nonBlank = blocks.filter { it.text.isNotBlank() }
        if (nonBlank.size <= 1) return nonBlank

        val withBoxes = nonBlank.filter { it.boundingBox != null }
        val withoutBoxes = nonBlank.filter { it.boundingBox == null }
        if (withBoxes.isEmpty()) return nonBlank

        // First sort primarily by top coordinate so we can cluster rows reliably
        val sortedByTop = withBoxes.sortedWith(
            compareBy<OcrTextBlock> { it.boundingBox!!.top }
                .thenBy { it.boundingBox!!.left }
        )

        val rows = mutableListOf<MutableList<OcrTextBlock>>()
        for (block in sortedByTop) {
            val box = block.boundingBox!!
            val matchingRow = rows.lastOrNull()?.takeIf { row ->
                val anchor = row.first().boundingBox!!
                val tolerance = (minOf(anchor.height, box.height) * 0.6f).coerceAtLeast(18f)
                kotlin.math.abs(box.top - anchor.top) <= tolerance ||
                    (box.centerY in anchor.top..anchor.bottom)
            }
            if (matchingRow != null) {
                matchingRow.add(block)
            } else {
                rows.add(mutableListOf(block))
            }
        }

        val ordered = mutableListOf<OcrTextBlock>()
        for (row in rows) {
            row.sortBy { it.boundingBox!!.left }
            ordered.addAll(row)
        }
        ordered.addAll(withoutBoxes)
        return ordered
    }
}
