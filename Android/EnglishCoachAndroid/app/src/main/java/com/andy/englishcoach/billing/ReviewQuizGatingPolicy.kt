package com.andy.englishcoach.billing

/**
 * Policy governing access to Review Center quizzes.
 * Review Center is completely free for all users (Free and Premium).
 * No paywall or quota gating applies to Review Center.
 */
sealed interface ReviewQuizGatingPolicy {
    fun canStartReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean
    fun shouldShowPaywallOnReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean

    data object Free : ReviewQuizGatingPolicy {
        override fun canStartReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean {
            return reviewWordCount > 0
        }

        override fun shouldShowPaywallOnReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean {
            return false
        }
    }

    data object Premium : ReviewQuizGatingPolicy {
        override fun canStartReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean {
            return reviewWordCount > 0
        }

        override fun shouldShowPaywallOnReviewQuiz(remainingQuota: Int, reviewWordCount: Int): Boolean {
            return false
        }
    }

    companion object {
        fun forEntitlement(entitlement: PremiumEntitlement): ReviewQuizGatingPolicy {
            return if (entitlement.isPremium) Premium else Free
        }

        fun forIsPremium(isPremium: Boolean): ReviewQuizGatingPolicy {
            return if (isPremium) Premium else Free
        }
    }
}
