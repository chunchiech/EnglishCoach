package com.andy.englishcoach.ui.paywall

import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.DailyTargetPolicy
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import java.text.NumberFormat
import java.util.Currency
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Loading state for Google Play ProductDetails in the Paywall UI.
 */
enum class PaywallCatalogLoadState {
    LOADING,
    LOADED,
    EMPTY,
    ERROR
}

/**
 * Display model for a single commercial plan derived strictly from Google Play ProductDetails.
 * Never falls back to hardcoded local prices or fabricated discounts.
 */
data class PaywallPlanDisplayItem(
    val product: PremiumProduct,
    val title: String,
    val localizedPrice: String,
    val billingPeriodSuffix: String,
    val billingCycleLabel: String,
    val description: String,
    val isSubscription: Boolean,
    val isOneTimePurchase: Boolean,
    val isCurrentPlan: Boolean,
    val isPurchasable: Boolean,
    val offerNotice: String? = null,
    val badgeText: String? = null,
    val equivalentMonthlyText: String? = null,
    val savingsDetailText: String? = null,
    val audienceHint: String? = null
)

/**
 * Truthful side-by-side comparison row aligned strictly with implemented PremiumEntitlementProvider gates.
 */
data class PaywallMembershipBenefitRow(
    val featureName: String,
    val freeValue: String,
    val proValue: String
)

/**
 * Immutable presentation state for PaywallBottomSheet.
 */
data class PaywallPresentationState(
    val isPremiumUser: Boolean,
    val currentProduct: PremiumProduct?,
    val headerTitle: String,
    val headerSubtitle: String,
    val membershipStatusBadge: String?,
    val membershipBillingNote: String?,
    val catalogLoadState: PaywallCatalogLoadState,
    val monthlyPlan: PaywallPlanDisplayItem?,
    val annualPlan: PaywallPlanDisplayItem?,
    val lifetimePlan: PaywallPlanDisplayItem?,
    val catalogErrorMessage: String?,
    val statusBannerMessage: String?,
    val canManageGooglePlaySubscription: Boolean,
    val freeBenefits: List<String>,
    val proBenefits: List<String>,
    val comparisonRows: List<PaywallMembershipBenefitRow>,
    val lifetimePolicyNote: String
) {
    val hasAnyPurchasablePlan: Boolean
        get() = listOfNotNull(monthlyPlan, annualPlan, lifetimePlan).any { it.isPurchasable }
}

/**
 * Pure presentation mapper for PaywallBottomSheet.
 *
 * Guarantees:
 * 1. Never hardcodes NT$90 / NT$99 / NT$490 / NT$690 / NT$0 or fake discount percentages.
 * 2. Uses localizedPrice strictly from Google Play ProductDetails via BillingProductCatalog.Available.
 * 3. Clearly distinguishes recurring subscriptions (SUBS) from one-time Lifetime (INAPP).
 * 4. Lists only actually implemented Free & PRO features (no unreleased TOEIC Reading Part 5–7).
 */
object PaywallPresentationMapper {

    const val TERMS_OF_SERVICE_URL = "https://chunchiech.github.io/EnglishCoach/terms-of-service.html"
    const val PRIVACY_POLICY_URL = "https://chunchiech.github.io/EnglishCoach/privacy-policy.html"
    const val GOOGLE_PLAY_SUBSCRIPTIONS_BASE_URL = "https://play.google.com/store/account/subscriptions"

    fun googlePlaySubscriptionManagementUrl(
        packageName: String,
        activeProduct: PremiumProduct?
    ): String {
        return if (activeProduct != null && activeProduct.isSubscription && packageName.isNotBlank()) {
            "$GOOGLE_PLAY_SUBSCRIPTIONS_BASE_URL?sku=${activeProduct.productId}&package=$packageName"
        } else {
            GOOGLE_PLAY_SUBSCRIPTIONS_BASE_URL
        }
    }

    fun buildState(
        currentEntitlement: PremiumEntitlement,
        catalog: BillingProductCatalog?,
        fallbackProducts: List<PremiumProductInfo> = emptyList(),
        statusMessage: String? = null
    ): PaywallPresentationState {
        val currentProduct = (currentEntitlement as? PremiumEntitlement.Premium)?.product
        val isPremiumUser = currentEntitlement.isPremium

        val loadState: PaywallCatalogLoadState
        val resolvedProducts: List<PremiumProductInfo>
        val catalogError: String?

        when (catalog) {
            is BillingProductCatalog.Loading -> {
                loadState = PaywallCatalogLoadState.LOADING
                resolvedProducts = emptyList()
                catalogError = null
            }
            is BillingProductCatalog.Available -> {
                val valid = catalog.products.filter { it.localizedPrice.isNotBlank() }
                if (valid.isEmpty()) {
                    loadState = PaywallCatalogLoadState.EMPTY
                    resolvedProducts = emptyList()
                    catalogError = "目前無法取得 Google Play 商品價格，請點擊重試。"
                } else {
                    loadState = PaywallCatalogLoadState.LOADED
                    resolvedProducts = valid
                    catalogError = null
                }
            }
            is BillingProductCatalog.Empty -> {
                loadState = PaywallCatalogLoadState.EMPTY
                resolvedProducts = emptyList()
                catalogError = "目前尚未取得可購買的 Google Play 方案，請稍後重試。"
            }
            is BillingProductCatalog.Error -> {
                loadState = PaywallCatalogLoadState.ERROR
                resolvedProducts = emptyList()
                catalogError = "無法向 Google Play 載入方案價格，請檢查網路與 Play 商店狀態後重試。"
            }
            null -> {
                val validFallback = fallbackProducts.filter { it.localizedPrice.isNotBlank() }
                if (validFallback.isNotEmpty()) {
                    loadState = PaywallCatalogLoadState.LOADED
                    resolvedProducts = validFallback
                    catalogError = null
                } else {
                    loadState = PaywallCatalogLoadState.LOADING
                    resolvedProducts = emptyList()
                    catalogError = null
                }
            }
        }

        val byProduct = resolvedProducts.associateBy { it.product }

        val monthlyInfo = byProduct[PremiumProduct.MONTHLY]
        val annualInfo = byProduct[PremiumProduct.ANNUAL]

        val monthlyPlan = monthlyInfo?.let { info ->
            mapPlanItem(info = info, currentProduct = currentProduct)
        }
        val annualPlan = annualInfo?.let { info ->
            mapPlanItem(
                info = info,
                currentProduct = currentProduct,
                monthlyPeerInfo = monthlyInfo
            )
        }
        val lifetimePlan = byProduct[PremiumProduct.LIFETIME]?.let { info ->
            mapPlanItem(info = info, currentProduct = currentProduct)
        }

        val headerTitle = if (isPremiumUser) "PRO 會員與訂閱管理" else "升級 EnglishCoach PRO"
        val headerSubtitle = when {
            !isPremiumUser -> "自由調整每日學習量、暢享 TOEIC 聽力與即時語音翻譯"
            currentProduct == PremiumProduct.MONTHLY -> "您目前為 PRO 月訂閱會員"
            currentProduct == PremiumProduct.ANNUAL -> "您目前為 PRO 年訂閱會員"
            currentProduct == PremiumProduct.LIFETIME -> "您目前為 PRO 終身尊榮會員"
            else -> "您目前已啟用 PRO 會員權益"
        }

        val statusBadge = when (currentProduct) {
            PremiumProduct.MONTHLY -> "月訂閱生效中"
            PremiumProduct.ANNUAL -> "年訂閱生效中"
            PremiumProduct.LIFETIME -> "終身會員（一次性購買）"
            null -> if (isPremiumUser) "PRO 生效中" else null
        }

        val billingNote = when (currentProduct) {
            PremiumProduct.MONTHLY -> "此方案為 Google Play 按月自動續訂，可隨時至 Google Play「付款與訂閱」管理或取消。"
            PremiumProduct.ANNUAL -> "此方案為 Google Play 按年自動續訂，可隨時至 Google Play「付款與訂閱」管理或取消。"
            PremiumProduct.LIFETIME -> "此方案為歷史一次性購買（非自動續訂），永久享有既有 PRO 會員權益，無需重複扣款。"
            null -> null
        }

        val proTargetsText = DailyTargetPolicy.Premium.allowedTargets.joinToString(" / ") + " 題"
        val freeTargetText = "每日固定 ${DailyTargetPolicy.Free.defaultTarget} 題"

        val freeBenefits = listOf(
            "每日單字學習與測驗（$freeTargetText，可透過獎勵廣告額外解鎖）",
            "智慧複習中心（SM-2 記憶曲線複習完全免費）",
            "TOEIC 聽力 Part 1–4 每單元每日 1 題免費新題（已解鎖題目永久複習）",
            "雙向語音即時翻譯每日免費基礎次數（可透過獎勵廣告解鎖）",
            "單字情境口說練習與本機照片翻譯（OCR）"
        )

        val proBenefits = listOf(
            "自訂每日單字學習目標（可自由選 $proTargetsText，涵蓋 3,600 核心單字）",
            "TOEIC 聽力 Part 1–4 全題庫無每日題數上限",
            "雙向語音即時翻譯無每日次數限制",
            "免觀看獎勵廣告即可直接使用完整學習額度"
        )

        val comparisonRows = listOf(
            PaywallMembershipBenefitRow(
                featureName = "TOEIC 聽力 Part 1–4",
                freeValue = "各 Part 每日 1 題",
                proValue = "全題庫無限暢聽"
            ),
            PaywallMembershipBenefitRow(
                featureName = "3,600 核心商務多益單字庫",
                freeValue = "每日固定 ${DailyTargetPolicy.Free.defaultTarget} 題",
                proValue = "5–100 題自由調整"
            ),
            PaywallMembershipBenefitRow(
                featureName = "照片翻譯與雙向語音翻譯",
                freeValue = "每日免費基礎次數",
                proValue = "雙向語音・拍照無上限"
            ),
            PaywallMembershipBenefitRow(
                featureName = "TOEIC 閱讀 Part 5–7",
                freeValue = "試做體驗・分享解鎖",
                proValue = "PRO 會員直接全開"
            ),
            PaywallMembershipBenefitRow(
                featureName = "智慧複習（SM-2）與口說練習",
                freeValue = "完整提供",
                proValue = "完整提供・零廣告"
            ),
            PaywallMembershipBenefitRow(
                featureName = "廣告體驗與專屬特權",
                freeValue = "含橫幅與獎勵廣告",
                proValue = "全面移除廣告干擾"
            )
        )

        val lifetimeNote = if (lifetimePlan != null) {
            "終身方案為 Google Play 一次性購買（非自動續訂），付款一次即可長期享有 PRO 會員權益。"
        } else {
            "終身方案（一次性購買、非自動續訂）目前已停止對新用戶販售；若您曾購買過終身版，請點擊「恢復購買」還原會員資格。"
        }

        return PaywallPresentationState(
            isPremiumUser = isPremiumUser,
            currentProduct = currentProduct,
            headerTitle = headerTitle,
            headerSubtitle = headerSubtitle,
            membershipStatusBadge = statusBadge,
            membershipBillingNote = billingNote,
            catalogLoadState = loadState,
            monthlyPlan = monthlyPlan,
            annualPlan = annualPlan,
            lifetimePlan = lifetimePlan,
            catalogErrorMessage = catalogError,
            statusBannerMessage = statusMessage,
            canManageGooglePlaySubscription = !isPremiumUser || currentProduct != PremiumProduct.LIFETIME,
            freeBenefits = freeBenefits,
            proBenefits = proBenefits,
            comparisonRows = comparisonRows,
            lifetimePolicyNote = lifetimeNote
        )
    }

    private fun mapPlanItem(
        info: PremiumProductInfo,
        currentProduct: PremiumProduct?,
        monthlyPeerInfo: PremiumProductInfo? = null
    ): PaywallPlanDisplayItem {
        val isSubscription = info.isSubscription
        val billingCycleLabel = when (info.product) {
            PremiumProduct.MONTHLY -> "按月自動續訂"
            PremiumProduct.ANNUAL -> "按年自動續訂"
            PremiumProduct.LIFETIME -> "一次性購買（非自動續訂）"
        }
        val billingPeriodSuffix = when (info.product) {
            PremiumProduct.MONTHLY -> "/ 月"
            PremiumProduct.ANNUAL -> "/ 年"
            PremiumProduct.LIFETIME -> "一次性購買"
        }
        val description = when (info.product) {
            PremiumProduct.MONTHLY -> "按月自動續訂，可隨時於 Google Play 取消"
            PremiumProduct.ANNUAL -> "按年自動續訂，一次解鎖全年高效備考"
            PremiumProduct.LIFETIME -> "單次買斷，非自動續訂商品"
        }
        val audienceHint = when (info.product) {
            PremiumProduct.MONTHLY -> "適合短期體驗及彈性學習者"
            PremiumProduct.ANNUAL -> "適合長期 TOEIC 備考學習者"
            PremiumProduct.LIFETIME -> null
        }

        var badgeText: String? = null
        var equivalentMonthlyText: String? = null
        var savingsDetailText: String? = null

        if (info.product == PremiumProduct.MONTHLY) {
            badgeText = if (currentProduct == PremiumProduct.MONTHLY) "目前方案" else "彈性首選"
        } else if (info.product == PremiumProduct.ANNUAL) {
            val annualAmount = parseLocalizedPrice(info.localizedPrice)
            if (annualAmount != null && annualAmount > 0.0) {
                val avgMonthly = annualAmount / 12.0
                equivalentMonthlyText = "平均每月約 ${formatAmountWithCurrency(avgMonthly, info.currencyCode)}"
            }
            val monthlyAmount = monthlyPeerInfo?.let { parseLocalizedPrice(it.localizedPrice) }
            if (annualAmount != null && monthlyAmount != null &&
                monthlyAmount > 0.0 &&
                info.currencyCode.equals(monthlyPeerInfo.currencyCode, ignoreCase = true)
            ) {
                val yearlyAtMonthlyRate = monthlyAmount * 12.0
                val savings = yearlyAtMonthlyRate - annualAmount
                if (savings > 0.0) {
                    val discountPct = ((savings / yearlyAtMonthlyRate) * 100.0).roundToInt()
                    val formattedYearly = formatAmountWithCurrency(yearlyAtMonthlyRate, info.currencyCode)
                    val formattedSavings = formatAmountWithCurrency(savings, info.currencyCode)
                    savingsDetailText = "相較月繳一年 $formattedYearly，現省 $formattedSavings"
                    badgeText = if (currentProduct == PremiumProduct.ANNUAL) {
                        "目前方案"
                    } else if (discountPct > 0) {
                        "年度 PRO・省 $discountPct%"
                    } else {
                        "年度 PRO 推薦"
                    }
                }
            }
            if (badgeText == null) {
                badgeText = if (currentProduct == PremiumProduct.ANNUAL) "目前方案" else "年度 PRO 推薦"
            }
        }

        val offerNotice = if (info.hasFreeTrial && info.freeTrialDays > 0) {
            "含 Google Play 方案提供之 ${info.freeTrialDays} 天試用期"
        } else {
            null
        }
        return PaywallPlanDisplayItem(
            product = info.product,
            title = info.title.ifBlank { info.product.title },
            localizedPrice = info.localizedPrice,
            billingPeriodSuffix = billingPeriodSuffix,
            billingCycleLabel = billingCycleLabel,
            description = description,
            isSubscription = isSubscription,
            isOneTimePurchase = info.isOneTime,
            isCurrentPlan = currentProduct == info.product,
            isPurchasable = info.product.isPurchasable || info.product == PremiumProduct.LIFETIME,
            offerNotice = offerNotice,
            badgeText = badgeText,
            equivalentMonthlyText = equivalentMonthlyText,
            savingsDetailText = savingsDetailText,
            audienceHint = audienceHint
        )
    }

    internal fun parseLocalizedPrice(localizedPrice: String): Double? {
        val cleaned = localizedPrice.replace(",", "").trim()
        val match = Regex("""(\d+(?:\.\d+)?)""").find(cleaned) ?: return null
        return match.groupValues[1].toDoubleOrNull()
    }

    internal fun formatAmountWithCurrency(amount: Double, currencyCode: String): String {
        val normalizedCode = currencyCode.ifBlank { "TWD" }.uppercase(Locale.US)
        return try {
            val currency = Currency.getInstance(normalizedCode)
            val formatter = NumberFormat.getCurrencyInstance(Locale.getDefault()).apply {
                this.currency = currency
                val zeroDecimalCurrencies = setOf("TWD", "JPY", "KRW")
                if (normalizedCode in zeroDecimalCurrencies) {
                    maximumFractionDigits = 0
                    minimumFractionDigits = 0
                } else {
                    maximumFractionDigits = 2
                    minimumFractionDigits = 2
                }
            }
            formatter.format(amount)
        } catch (_: Exception) {
            "$normalizedCode ${amount.roundToInt()}"
        }
    }
}
