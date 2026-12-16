package com.andy.englishcoach.ui.paywall

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.andy.englishcoach.billing.BillingProductCatalog
import com.andy.englishcoach.billing.PremiumEntitlement
import com.andy.englishcoach.billing.PremiumProduct
import com.andy.englishcoach.billing.PremiumProductInfo
import com.andy.englishcoach.ui.theme.EnglishCoachColors
import com.andy.englishcoach.ui.theme.EnglishCoachGradients
import com.andy.englishcoach.ui.theme.EnglishCoachIcons
import com.andy.englishcoach.ui.theme.EnglishCoachShapes
import com.andy.englishcoach.ui.theme.EnglishCoachSpacing
import com.andy.englishcoach.ui.theme.EnglishCoachTypography

/**
 * Paywall & Membership Management Bottom Sheet for EnglishCoach PRO.
 *
 * Stage M5 Guarantees:
 * - Strictly renders Google Play localizedPrice from ProductDetails (zero hardcoded NT$ fallback prices).
 * - Shows Loading state while ProductDetails load and Error + Retry when catalog fetch fails.
 * - Does not pre-select any plan without user consent.
 * - Clearly separates Free user upgrade flow vs PRO member status & Google Play subscription management.
 * - Preserves Restore Purchases, Terms of Service, Privacy Policy, and explicit Close (X) button.
 * - Does not modify GooglePlayBillingRepository, BillingRepository, or product IDs.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PaywallBottomSheet(
    onDismissRequest: () -> Unit,
    onPurchaseProduct: (PremiumProduct) -> Unit,
    onRestorePurchases: () -> Unit,
    currentEntitlement: PremiumEntitlement = PremiumEntitlement.Free,
    statusMessage: String? = null,
    products: List<PremiumProductInfo> = emptyList(),
    catalog: BillingProductCatalog? = null,
    onRetryLoadProducts: (() -> Unit)? = null,
    onManageSubscriptions: (() -> Unit)? = null,
    onOpenTermsOfService: (() -> Unit)? = null,
    onOpenPrivacyPolicy: (() -> Unit)? = null
) {
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val context = LocalContext.current

    val presentation = remember(currentEntitlement, catalog, products, statusMessage) {
        PaywallPresentationMapper.buildState(
            currentEntitlement = currentEntitlement,
            catalog = catalog,
            fallbackProducts = products,
            statusMessage = statusMessage
        )
    }

    val openManageSubscriptions = onManageSubscriptions ?: {
        val url = PaywallPresentationMapper.googlePlaySubscriptionManagementUrl(
            packageName = context.packageName,
            activeProduct = presentation.currentProduct
        )
        openExternalUrl(context, url, "無法開啟 Google Play 訂閱管理頁面")
    }

    val openTerms = onOpenTermsOfService ?: {
        openExternalUrl(context, PaywallPresentationMapper.TERMS_OF_SERVICE_URL, "無法開啟使用條款")
    }

    val openPrivacy = onOpenPrivacyPolicy ?: {
        openExternalUrl(context, PaywallPresentationMapper.PRIVACY_POLICY_URL, "無法開啟隱私權政策")
    }

    ModalBottomSheet(
        onDismissRequest = onDismissRequest,
        sheetState = sheetState,
        containerColor = EnglishCoachColors.Surface,
        shape = EnglishCoachShapes.card
    ) {
        PaywallSheetContent(
            presentation = presentation,
            onDismissRequest = onDismissRequest,
            onPurchaseProduct = onPurchaseProduct,
            onRestorePurchases = onRestorePurchases,
            onRetryLoadProducts = onRetryLoadProducts,
            onManageSubscriptions = openManageSubscriptions,
            onOpenTermsOfService = openTerms,
            onOpenPrivacyPolicy = openPrivacy
        )
    }
}

@Composable
fun PaywallSheetContent(
    presentation: PaywallPresentationState,
    onDismissRequest: () -> Unit,
    onPurchaseProduct: (PremiumProduct) -> Unit,
    onRestorePurchases: () -> Unit,
    onRetryLoadProducts: (() -> Unit)? = null,
    onManageSubscriptions: () -> Unit = {},
    onOpenTermsOfService: () -> Unit = {},
    onOpenPrivacyPolicy: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    // Never pre-select a plan the user has not explicitly tapped
    var selectedProduct by remember(presentation.currentProduct, presentation.catalogLoadState) {
        mutableStateOf<PremiumProduct?>(null)
    }
    var showPlanChangeSection by remember(presentation.currentProduct) {
        mutableStateOf(false)
    }

    Column(
        modifier = modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = EnglishCoachSpacing.lg, vertical = EnglishCoachSpacing.xs)
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.md)
    ) {
        // Top Bar with explicit X close button + EnglishCoach PRO brand badge
        Box(modifier = Modifier.fillMaxWidth()) {
            Column(
                modifier = Modifier
                    .align(Alignment.Center)
                    .padding(top = 4.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(60.dp)
                        .clip(CircleShape)
                        .background(
                            Brush.linearGradient(
                                colors = listOf(
                                    EnglishCoachColors.Purple.copy(alpha = 0.2f),
                                    EnglishCoachColors.Orange.copy(alpha = 0.2f)
                                )
                            )
                        ),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = EnglishCoachIcons.Crown,
                        contentDescription = "EnglishCoach PRO",
                        tint = if (presentation.isPremiumUser) EnglishCoachColors.Purple else EnglishCoachColors.Orange,
                        modifier = Modifier.size(30.dp)
                    )
                }

                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(999.dp))
                        .background(EnglishCoachColors.Purple.copy(alpha = 0.12f))
                        .padding(horizontal = 10.dp, vertical = 3.dp)
                ) {
                    Text(
                        text = "EnglishCoach PRO",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold
                        ),
                        color = EnglishCoachColors.Purple
                    )
                }
            }

            IconButton(
                onClick = onDismissRequest,
                modifier = Modifier.align(Alignment.TopEnd)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Close,
                    contentDescription = "關閉",
                    tint = EnglishCoachColors.TextSecondary
                )
            }
        }

        // Title & Subtitle
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Text(
                text = presentation.headerTitle,
                style = EnglishCoachTypography.screenTitle.copy(fontSize = 20.sp),
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center
            )
            Text(
                text = presentation.headerSubtitle,
                style = EnglishCoachTypography.caption.copy(fontSize = 13.sp),
                color = EnglishCoachColors.TextSecondary,
                textAlign = TextAlign.Center
            )
        }

        // Optional status message (e.g. cancelled / pending / restore message)
        presentation.statusBannerMessage?.takeIf { it.isNotBlank() }?.let { msg ->
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(EnglishCoachShapes.secondaryCard)
                    .background(EnglishCoachColors.Blue.copy(alpha = 0.1f))
                    .padding(EnglishCoachSpacing.sm),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = msg,
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                    color = EnglishCoachColors.Blue,
                    textAlign = TextAlign.Center
                )
            }
        }

        if (presentation.isPremiumUser) {
            // PRO Member Status & Management View (no free-user sales pitch)
            ProMembershipStatusSection(
                presentation = presentation,
                onManageSubscriptions = onManageSubscriptions,
                showPlanChangeSection = showPlanChangeSection,
                onTogglePlanChange = { showPlanChangeSection = !showPlanChangeSection },
                selectedProduct = selectedProduct,
                onSelectProduct = { selectedProduct = it },
                onPurchaseProduct = onPurchaseProduct,
                onRetryLoadProducts = onRetryLoadProducts
            )
        } else {
            // Free User: Truthful Free vs PRO comparison + Continuous Promise + Google Play localizedPrice plans
            FreeVsProBenefitsCard(
                comparisonRows = presentation.comparisonRows,
                proBenefits = presentation.proBenefits
            )

            ProContinuousPromiseCard()

            PlanCatalogSection(
                presentation = presentation,
                selectedProduct = selectedProduct,
                onSelectProduct = { selectedProduct = it },
                onRetryLoadProducts = onRetryLoadProducts
            )

            // Selected plan transparent renewal/billing disclosure
            val selectedPlanItem = when (selectedProduct) {
                PremiumProduct.MONTHLY -> presentation.monthlyPlan
                PremiumProduct.ANNUAL -> presentation.annualPlan
                PremiumProduct.LIFETIME -> presentation.lifetimePlan
                null -> null
            }

            if (selectedPlanItem != null) {
                SelectedPlanDisclosureCard(plan = selectedPlanItem)
            }

            // Explicit Purchase CTA (disabled until user selects a loaded plan)
            val isCtaEnabled = presentation.catalogLoadState == PaywallCatalogLoadState.LOADED &&
                selectedPlanItem != null &&
                selectedPlanItem.isPurchasable

            val ctaLabel = when {
                presentation.catalogLoadState == PaywallCatalogLoadState.LOADING -> "正在載入 Google Play 方案…"
                presentation.catalogLoadState != PaywallCatalogLoadState.LOADED -> "方案暫時無法購買"
                selectedPlanItem == null -> "請先選擇方案"
                selectedPlanItem.isOneTimePurchase -> "確認購買${selectedPlanItem.title}（${selectedPlanItem.localizedPrice}）"
                else -> "訂閱${selectedPlanItem.title}（${selectedPlanItem.localizedPrice} ${selectedPlanItem.billingPeriodSuffix}）"
            }

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(52.dp)
                    .clip(EnglishCoachShapes.button)
                    .background(
                        if (isCtaEnabled) EnglishCoachGradients.purpleBlue
                        else Brush.linearGradient(
                            listOf(
                                EnglishCoachColors.CardBorder,
                                EnglishCoachColors.CardBorder
                            )
                        )
                    )
                    .clickable(
                        enabled = isCtaEnabled,
                        role = Role.Button,
                        onClick = { selectedPlanItem?.let { onPurchaseProduct(it.product) } }
                    ),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    text = ctaLabel,
                    style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                    color = if (isCtaEnabled) Color.White else EnglishCoachColors.TextSecondary,
                    textAlign = TextAlign.Center
                )
            }
        }

        // Footer: Restore Purchases + Manage Subscriptions + Legal Links
        PaywallFooterSection(
            isPremiumUser = presentation.isPremiumUser,
            canManageGooglePlaySubscription = presentation.canManageGooglePlaySubscription,
            onRestorePurchases = onRestorePurchases,
            onManageSubscriptions = onManageSubscriptions,
            onOpenTermsOfService = onOpenTermsOfService,
            onOpenPrivacyPolicy = onOpenPrivacyPolicy,
            onDismissRequest = onDismissRequest
        )
    }
}

@Composable
private fun ProMembershipStatusSection(
    presentation: PaywallPresentationState,
    onManageSubscriptions: () -> Unit,
    showPlanChangeSection: Boolean,
    onTogglePlanChange: () -> Unit,
    selectedProduct: PremiumProduct?,
    onSelectProduct: (PremiumProduct) -> Unit,
    onPurchaseProduct: (PremiumProduct) -> Unit,
    onRetryLoadProducts: (() -> Unit)?
) {
    // 1. Active Membership Summary Card
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Purple.copy(alpha = 0.08f)),
        border = BorderStroke(1.2.dp, EnglishCoachColors.Purple.copy(alpha = 0.35f))
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "目前會員狀態",
                    style = EnglishCoachTypography.button.copy(fontSize = 15.sp),
                    color = EnglishCoachColors.TextPrimary
                )
                presentation.membershipStatusBadge?.let { badge ->
                    Box(
                        modifier = Modifier
                            .clip(EnglishCoachShapes.pill)
                            .background(EnglishCoachColors.Green.copy(alpha = 0.16f))
                            .padding(horizontal = 10.dp, vertical = 3.dp)
                    ) {
                        Text(
                            text = badge,
                            style = EnglishCoachTypography.caption.copy(
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = EnglishCoachColors.Green
                            )
                        )
                    }
                }
            }

            presentation.membershipBillingNote?.let { note ->
                Text(
                    text = note,
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }
    }

    // 2. Active PRO Benefits List
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Background)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = "您目前享有的 PRO 權益",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                color = EnglishCoachColors.Purple
            )
            presentation.proBenefits.forEach { benefit ->
                PaywallFeatureRow(benefit)
            }
        }
    }

    // 3. Google Play Subscription Management (for recurring subscribers)
    if (presentation.currentProduct != PremiumProduct.LIFETIME) {
        Button(
            onClick = onManageSubscriptions,
            modifier = Modifier
                .fillMaxWidth()
                .height(48.dp),
            shape = EnglishCoachShapes.button,
            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
        ) {
            Text(
                text = "前往 Google Play 管理訂閱",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                color = Color.White
            )
        }

        // Optional plan switch toggle (Monthly <-> Annual) without pushing ads/upsell
        val alternatePlan = when (presentation.currentProduct) {
            PremiumProduct.MONTHLY -> presentation.annualPlan
            PremiumProduct.ANNUAL -> presentation.monthlyPlan
            else -> null
        }

        OutlinedButton(
            onClick = onTogglePlanChange,
            modifier = Modifier.fillMaxWidth(),
            shape = EnglishCoachShapes.button,
            border = BorderStroke(1.dp, EnglishCoachColors.Purple.copy(alpha = 0.5f))
        ) {
            Text(
                text = if (showPlanChangeSection) "收起變更訂閱週期" else "檢視或變更訂閱週期",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Bold,
                    color = EnglishCoachColors.Purple
                )
            )
        }

        if (showPlanChangeSection) {
            when (presentation.catalogLoadState) {
                PaywallCatalogLoadState.LOADING -> {
                    CatalogLoadingCard()
                }
                PaywallCatalogLoadState.ERROR, PaywallCatalogLoadState.EMPTY -> {
                    CatalogErrorCard(
                        message = presentation.catalogErrorMessage ?: "無法載入方案資訊，請稍後重試。",
                        onRetry = onRetryLoadProducts
                    )
                }
                PaywallCatalogLoadState.LOADED -> {
                    if (alternatePlan != null) {
                        PlanTierCard(
                            plan = alternatePlan,
                            isSelected = selectedProduct == alternatePlan.product,
                            onClick = { onSelectProduct(alternatePlan.product) }
                        )
                        Button(
                            onClick = { onPurchaseProduct(alternatePlan.product) },
                            enabled = selectedProduct == alternatePlan.product,
                            modifier = Modifier.fillMaxWidth(),
                            shape = EnglishCoachShapes.button,
                            colors = ButtonDefaults.buttonColors(containerColor = EnglishCoachColors.Purple)
                        ) {
                            Text(
                                text = if (selectedProduct == alternatePlan.product) {
                                    "變更為${alternatePlan.title}（${alternatePlan.localizedPrice} ${alternatePlan.billingPeriodSuffix}）"
                                } else {
                                    "請先點選上方方案再確認變更"
                                }
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun FreeVsProBenefitsCard(
    comparisonRows: List<PaywallMembershipBenefitRow>,
    proBenefits: List<String>
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Background)
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(
                text = "免費版 vs PRO 會員權益",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                color = EnglishCoachColors.Purple
            )

            // Table Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "功能項目",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, fontSize = 11.sp),
                    color = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.weight(1.1f)
                )
                Text(
                    text = "免費版",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, fontSize = 11.sp),
                    color = EnglishCoachColors.TextSecondary,
                    modifier = Modifier.weight(1f)
                )
                Text(
                    text = "PRO 會員",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, fontSize = 11.sp),
                    color = EnglishCoachColors.Purple,
                    modifier = Modifier.weight(1f)
                )
            }

            HorizontalDivider(color = EnglishCoachColors.CardBorder.copy(alpha = 0.6f))

            comparisonRows.forEach { row ->
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = row.featureName,
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold, fontSize = 12.sp),
                        color = EnglishCoachColors.TextPrimary,
                        modifier = Modifier.weight(1.1f)
                    )
                    Text(
                        text = row.freeValue,
                        style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                        color = EnglishCoachColors.TextSecondary,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        text = row.proValue,
                        style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold, fontSize = 11.sp),
                        color = EnglishCoachColors.Purple,
                        modifier = Modifier.weight(1f)
                    )
                }
            }

            HorizontalDivider(color = EnglishCoachColors.CardBorder.copy(alpha = 0.6f))

            proBenefits.forEach { benefit ->
                PaywallFeatureRow(benefit)
            }
        }
    }
}

@Composable
private fun PlanCatalogSection(
    presentation: PaywallPresentationState,
    selectedProduct: PremiumProduct?,
    onSelectProduct: (PremiumProduct) -> Unit,
    onRetryLoadProducts: (() -> Unit)?
) {
    when (presentation.catalogLoadState) {
        PaywallCatalogLoadState.LOADING -> {
            CatalogLoadingCard()
        }
        PaywallCatalogLoadState.ERROR, PaywallCatalogLoadState.EMPTY -> {
            CatalogErrorCard(
                message = presentation.catalogErrorMessage ?: "方案價格載入失敗，請重試。",
                onRetry = onRetryLoadProducts
            )
        }
        PaywallCatalogLoadState.LOADED -> {
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                // Section 1: Subscription Plans (SUBS)
                if (presentation.annualPlan != null || presentation.monthlyPlan != null) {
                    Text(
                        text = "訂閱方案（自動續訂・可隨時於 Google Play 取消）",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.TextSecondary
                        )
                    )
                    presentation.annualPlan?.let { annual ->
                        PlanTierCard(
                            plan = annual,
                            isSelected = selectedProduct == PremiumProduct.ANNUAL,
                            onClick = { onSelectProduct(PremiumProduct.ANNUAL) }
                        )
                    }
                    presentation.monthlyPlan?.let { monthly ->
                        PlanTierCard(
                            plan = monthly,
                            isSelected = selectedProduct == PremiumProduct.MONTHLY,
                            onClick = { onSelectProduct(PremiumProduct.MONTHLY) }
                        )
                    }
                }

                // Section 2: Lifetime One-Time INAPP Info (clearly separated from recurring subscriptions)
                Text(
                    text = "終身方案（一次性購買・非自動續訂）",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = EnglishCoachColors.TextSecondary
                    )
                )
                if (presentation.lifetimePlan != null) {
                    PlanTierCard(
                        plan = presentation.lifetimePlan,
                        isSelected = selectedProduct == PremiumProduct.LIFETIME,
                        onClick = { onSelectProduct(PremiumProduct.LIFETIME) }
                    )
                } else {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(EnglishCoachShapes.secondaryCard)
                            .background(EnglishCoachColors.Background)
                            .border(1.dp, EnglishCoachColors.CardBorder, EnglishCoachShapes.secondaryCard)
                            .padding(12.dp)
                    ) {
                        Text(
                            text = presentation.lifetimePolicyNote,
                            style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                            color = EnglishCoachColors.TextSecondary
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun CatalogLoadingCard() {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(EnglishCoachShapes.card)
            .background(EnglishCoachColors.Purple.copy(alpha = 0.06f))
            .padding(EnglishCoachSpacing.lg),
        contentAlignment = Alignment.Center
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            CircularProgressIndicator(
                color = EnglishCoachColors.Purple,
                strokeWidth = 3.dp,
                modifier = Modifier.size(22.dp)
            )
            Text(
                text = "正在向 Google Play 載入即時方案價格…",
                style = EnglishCoachTypography.caption.copy(
                    fontSize = 13.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = EnglishCoachColors.Purple
                )
            )
        }
    }
}

@Composable
private fun CatalogErrorCard(
    message: String,
    onRetry: (() -> Unit)?
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = EnglishCoachShapes.card,
        colors = CardDefaults.cardColors(containerColor = EnglishCoachColors.Orange.copy(alpha = 0.08f)),
        border = BorderStroke(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.35f))
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(EnglishCoachSpacing.md),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            Text(
                text = "無法載入 Google Play 商品價格",
                style = EnglishCoachTypography.button.copy(fontSize = 14.sp),
                color = EnglishCoachColors.Orange
            )
            Text(
                text = message,
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextPrimary,
                textAlign = TextAlign.Center
            )
            if (onRetry != null) {
                OutlinedButton(
                    onClick = onRetry,
                    shape = EnglishCoachShapes.button,
                    border = BorderStroke(1.dp, EnglishCoachColors.Purple)
                ) {
                    Text(
                        text = "重新載入方案",
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
        }
    }
}

@Composable
private fun SelectedPlanDisclosureCard(plan: PaywallPlanDisplayItem) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(EnglishCoachShapes.secondaryCard)
            .background(EnglishCoachColors.Purple.copy(alpha = 0.06f))
            .padding(EnglishCoachSpacing.sm)
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(
                text = "${plan.title}扣款與續訂說明",
                style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.Bold),
                color = EnglishCoachColors.TextPrimary
            )
            val details = if (plan.isOneTimePurchase) {
                "• 實際扣款金額為 Google Play 顯示之 ${plan.localizedPrice}（一次性購買，非自動續訂）。\n• 確認購買後將由您的 Google Play 帳戶扣款，不會定期續訂。"
            } else {
                "• 實際扣款金額為 Google Play 顯示之 ${plan.localizedPrice} ${plan.billingPeriodSuffix}（${plan.billingCycleLabel}）。\n• 確認購買後將由您的 Google Play 帳戶扣款，可隨時於續訂前至 Google Play「付款與訂閱」取消。"
            }
            Text(
                text = details,
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

@Composable
private fun PaywallFooterSection(
    isPremiumUser: Boolean,
    canManageGooglePlaySubscription: Boolean,
    onRestorePurchases: () -> Unit,
    onManageSubscriptions: () -> Unit,
    onOpenTermsOfService: () -> Unit,
    onOpenPrivacyPolicy: () -> Unit,
    onDismissRequest: () -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(4.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            TextButton(onClick = onRestorePurchases) {
                Text(
                    text = "恢復購買",
                    style = EnglishCoachTypography.caption.copy(fontWeight = FontWeight.SemiBold),
                    color = EnglishCoachColors.Purple
                )
            }
            if (canManageGooglePlaySubscription && !isPremiumUser) {
                TextButton(onClick = onManageSubscriptions) {
                    Text(
                        text = "管理訂閱",
                        style = EnglishCoachTypography.caption,
                        color = EnglishCoachColors.Purple
                    )
                }
            }
            TextButton(onClick = onDismissRequest) {
                Text(
                    text = if (isPremiumUser) "關閉" else "暫時不用",
                    style = EnglishCoachTypography.caption,
                    color = EnglishCoachColors.TextSecondary
                )
            }
        }

        Row(
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = "使用條款",
                style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                color = EnglishCoachColors.TextSecondary,
                modifier = Modifier
                    .clickable(role = Role.Button, onClick = onOpenTermsOfService)
                    .padding(4.dp)
            )
            Text(
                text = "•",
                style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                color = EnglishCoachColors.TextSecondary
            )
            Text(
                text = "隱私權政策",
                style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                color = EnglishCoachColors.TextSecondary,
                modifier = Modifier
                    .clickable(role = Role.Button, onClick = onOpenPrivacyPolicy)
                    .padding(4.dp)
            )
        }

        Text(
            text = "價格以 Google Play 結帳頁面顯示之當地貨幣為準；訂閱方案於到期前未取消將自動續訂，您可隨時透過 Google Play 訂閱管理變更或取消。",
            style = EnglishCoachTypography.caption.copy(fontSize = 11.sp, fontWeight = FontWeight.Normal),
            color = EnglishCoachColors.TextSecondary,
            textAlign = TextAlign.Center,
            modifier = Modifier.padding(top = 4.dp, bottom = EnglishCoachSpacing.sm)
        )
    }
}

@Composable
private fun ProContinuousPromiseCard() {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(EnglishCoachShapes.secondaryCard)
            .background(EnglishCoachColors.Orange.copy(alpha = 0.08f))
            .border(1.dp, EnglishCoachColors.Orange.copy(alpha = 0.22f), EnglishCoachShapes.secondaryCard)
            .padding(EnglishCoachSpacing.md)
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Icon(
                    imageVector = EnglishCoachIcons.Star,
                    contentDescription = null,
                    tint = EnglishCoachColors.Orange,
                    modifier = Modifier.size(16.dp)
                )
                Text(
                    text = "持續進化的 PRO 學習內容",
                    style = EnglishCoachTypography.caption.copy(
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Bold
                    ),
                    color = EnglishCoachColors.TextPrimary
                )
            }
            Text(
                text = "PRO 會員享有全題庫 TOEIC 聽力 Part 1–4、閱讀 Part 5–7、3,600 核心商務單字與無上限翻譯體驗，隨版本持續擴充。",
                style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                color = EnglishCoachColors.TextSecondary
            )
        }
    }
}

@Composable
private fun PaywallFeatureRow(text: String) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(EnglishCoachSpacing.xs)
    ) {
        Icon(
            imageVector = EnglishCoachIcons.CheckCircle,
            contentDescription = null,
            tint = EnglishCoachColors.Green,
            modifier = Modifier.size(16.dp)
        )
        Text(
            text = text,
            style = EnglishCoachTypography.caption,
            color = EnglishCoachColors.TextPrimary
        )
    }
}

@Composable
private fun PlanTierCard(
    plan: PaywallPlanDisplayItem,
    isSelected: Boolean,
    onClick: () -> Unit
) {
    val borderColor = when {
        isSelected -> EnglishCoachColors.Purple
        plan.isCurrentPlan -> EnglishCoachColors.Green
        else -> EnglishCoachColors.CardBorder
    }
    val borderWidth = if (isSelected || plan.isCurrentPlan) 2.dp else 1.dp
    val bgColor = when {
        isSelected -> EnglishCoachColors.Purple.copy(alpha = 0.08f)
        plan.isCurrentPlan -> EnglishCoachColors.Green.copy(alpha = 0.05f)
        else -> EnglishCoachColors.Surface
    }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(EnglishCoachShapes.card)
            .background(bgColor)
            .border(borderWidth, borderColor, EnglishCoachShapes.card)
            .clickable(role = Role.RadioButton, onClick = onClick)
            .padding(EnglishCoachSpacing.md)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = plan.title,
                        style = EnglishCoachTypography.button,
                        color = EnglishCoachColors.TextPrimary
                    )
                    (plan.badgeText ?: plan.billingCycleLabel).let { badge ->
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(4.dp))
                                .background(
                                    when {
                                        plan.isOneTimePurchase -> EnglishCoachColors.Blue.copy(alpha = 0.14f)
                                        plan.product == PremiumProduct.ANNUAL -> EnglishCoachColors.Orange.copy(alpha = 0.16f)
                                        else -> EnglishCoachColors.Purple.copy(alpha = 0.14f)
                                    }
                                )
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = badge,
                                style = EnglishCoachTypography.caption.copy(
                                    fontSize = 10.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = when {
                                        plan.isOneTimePurchase -> EnglishCoachColors.Blue
                                        plan.product == PremiumProduct.ANNUAL -> EnglishCoachColors.Orange
                                        else -> EnglishCoachColors.Purple
                                    }
                                )
                            )
                        }
                    }
                }
                Text(
                    text = plan.description,
                    style = EnglishCoachTypography.caption.copy(fontSize = 12.sp),
                    color = EnglishCoachColors.TextSecondary
                )
                plan.audienceHint?.let { hint ->
                    Text(
                        text = hint,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            color = EnglishCoachColors.TextSecondary
                        )
                    )
                }
                plan.savingsDetailText?.let { savings ->
                    Text(
                        text = savings,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = EnglishCoachColors.Green
                        )
                    )
                }
                plan.offerNotice?.let { offer ->
                    Text(
                        text = offer,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Green
                        )
                    )
                }
            }

            Spacer(modifier = Modifier.width(EnglishCoachSpacing.sm))

            Column(horizontalAlignment = Alignment.End) {
                Text(
                    text = plan.localizedPrice,
                    style = EnglishCoachTypography.sectionHeader,
                    color = if (isSelected) EnglishCoachColors.Purple else EnglishCoachColors.TextPrimary
                )
                Text(
                    text = plan.billingPeriodSuffix,
                    style = EnglishCoachTypography.caption.copy(fontSize = 11.sp),
                    color = EnglishCoachColors.TextSecondary
                )
                plan.equivalentMonthlyText?.let { avg ->
                    Text(
                        text = avg,
                        style = EnglishCoachTypography.caption.copy(
                            fontSize = 10.sp,
                            fontWeight = FontWeight.SemiBold,
                            color = EnglishCoachColors.Purple
                        )
                    )
                }
            }
        }
    }
}

private fun openExternalUrl(context: Context, url: String, fallbackError: String) {
    try {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        context.startActivity(intent)
    } catch (_: Exception) {
        Toast.makeText(context, fallbackError, Toast.LENGTH_SHORT).show()
    }
}
