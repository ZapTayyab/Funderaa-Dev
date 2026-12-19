# Funderaa — Flutter Mobile App Implementation Guide

This specification is written to be handed directly to an IDE coding agent inside the `apps/flutter_client` repository so the Flutter mobile app achieves **visual, UX, payment-rail, auth, and Firestore parity** with the current Funderaa web application.

> **Security Rule #1 (Non-Negotiable):** Never place `SAFEPAY_SECRET_KEY`, `SAFEPAY_PUBLIC_KEY`, `SAFEPAY_WEBHOOK_SECRET`, or `FIREBASE_SERVICE_ACCOUNT_JSON` inside Flutter code or `--dart-define` flags. All Safepay order creation and webhook verification run exclusively on the shared backend (`POST /api/safepay/create-checkout` and `POST /api/safepay/webhook`).

---

## 1. Architecture & Target Folder Structure

Follow the existing modular feature-first Riverpod layout referenced in `README.md`:

```text
apps/flutter_client/lib/
├── core/
│   ├── config/
│   │   ├── app_env.dart                  # API base URL, Firebase config refs (no secrets!)
│   │   └── app_routes.dart               # GoRouter routes + deep-link handlers
│   ├── theme/
│   │   ├── funderaa_colors.dart          # Pearl, obsidian charcoal, cobalt tokens
│   │   ├── funderaa_typography.dart      # Inter / Plus Jakarta Sans / JetBrains Mono
│   │   └── funderaa_glass.dart           # Reusable GlassCard & GlassDock widgets
│   └── deep_links/
│       └── payment_deep_link_service.dart# Handles funderaa://payment/success|cancel
├── features/
│   ├── splash/
│   │   └── presentation/
│   │       ├── splash_screen.dart        # Swiss-geometric + liquid FUNDERAA wordmark
│   │       └── widgets/liquid_wordmark.dart
│   ├── onboarding/
│   │   └── presentation/
│   │       ├── onboarding_screen.dart    # 3-slide editorial + frosted sheet flow
│   │       └── widgets/
│   │           ├── onboarding_slide_ledger.dart
│   │           ├── onboarding_slide_transfer.dart
│   │           └── onboarding_slide_scenarios.dart
│   ├── auth/
│   │   └── presentation/
│   │       ├── login_screen.dart         # Glass card, Google btn BELOW Sign In
│   │       ├── register_screen.dart      # Role toggle + Email/Password + Google
│   │       ├── email_verification_sheet.dart # 6-digit OTP verification UI
│   │       └── widgets/auth_backdrop.dart    # Geometric SVG-style CustomPainter + interactive liquid wordmark
│   ├── shell/
│   │   └── presentation/
│   │       └── main_shell.dart           # Frosted header + frosted floating bottom dock
│   ├── startups/
│   │   └── presentation/
│   │       ├── startups_screen.dart
│   │       ├── startup_detail_screen.dart
│   │       └── widgets/invest_bottom_sheet.dart # Safepay Sandbox + Manual Proof fallback
│   └── investments/
│       └── presentation/
│           ├── my_investments_screen.dart # Return banners + Safepay tracker chips
│           └── widgets/profit_claim_bottom_sheet.dart
├── models/
│   ├── investment_model.dart             # Synced with src/types/funderaa.ts
│   └── funding_round_model.dart
└── services/
    ├── payment_rail_service.dart         # PaymentRailService interface + Safepay/Manual impl
    └── firebase_auth_service.dart        # Google Sign-In + ID token retrieval
```

### Required Packages (`pubspec.yaml`)
Add (or verify existing versions compatible with Flutter 3.19+):
- `flutter_riverpod` (state management)
- `go_router` (routing & deep links)
- `http` or `dio` (calling `/api/safepay/create-checkout`)
- `google_sign_in` + `firebase_auth` + `cloud_firestore`
- `webview_flutter` (recommended for in-app Safepay Sandbox checkout) **or** `url_launcher`
- `app_links` (catching `funderaa://payment/success` & `funderaa://payment/cancel`)
- `shared_preferences` (persisting `has_completed_onboarding`)
- `google_fonts` (Inter, Plus Jakarta Sans, JetBrains Mono)

---

## 2. Exact Design System Tokens (Match Current Web UI)

### 2.1 Color Palette (`funderaa_colors.dart`)

| Token Name | Hex / ARGB | Usage |
|---|---|---|
| `canvasPearl` | `#FAFAFB` | App background, auth/onboarding/splash base field |
| `pureWhite` | `#FFFFFF` | Radial light center, card highlights, crisp strokes |
| `obsidianCharcoal` | `#1A1A1A` | Primary CTA buttons, active bottom-nav pill, headings, logo dots |
| `obsidianHover` | `#2E2E2E` | Pressed button / pill slot highlights |
| `cobaltAccent` | `#3B82F6` | Single brand accent dot, geometric translucent arcs, liquid wave highlight |
| `cobaltDeep` | `#1E3A8A` | Deep liquid wave gradient stop |
| `wordmarkGhost` | `#E7EAEE` (80% opacity) | Oversized backdrop `"FUNDERAA"` & `"GLOBAL TRANSFER"` typography |
| `slateBody` | `#525A66` | Secondary descriptions inside glass cards |
| `mutedLabel` | `#6B7280` | Back links, inactive nav items, helper captions |
| `placeholderGray` | `#8A929E` | Input hint text |
| `subtleBorder` | `rgba(0, 0, 0, 0.08)` | Input borders, dividers |
| `glassWhiteFill` | `rgba(255, 255, 255, 0.50)` | Auth & modal frosted glass surface |
| `glassSheetFill` | `rgba(255, 255, 255, 0.82)` | Bottom sheet frosted surface (higher readability) |
| `glassBorder` | `rgba(255, 255, 255, 0.75)` | Outer hairline specular border on glass surfaces |
| `successGreen` | `#16A34A` / `#F0FDF4` bg | Safepay confirmation banner & approved status |
| `warningAmber` | `#B45309` / `#FFFBEB` bg | Safepay cancel / fallback notice |
| `dangerRed` | `#B91C1C` / `#FEF2F2` bg | Validation & auth errors |
| `tetherTeal` | `#44A893` | Floating currency squircle (`₮`) |
| `usdcBlue` | `#2775CA` | Floating currency squircle (`USDC`) |

### 2.2 Typography (`funderaa_typography.dart`)
- **Display / Headings / Buttons:** `Inter` (fallback `Plus Jakarta Sans`), tight letter spacing (`-0.03em` to `-0.048em`), `FontWeight.w500`–`w600`.
- **Body / Form Fields:** `Inter` / `Plus Jakarta Sans`, `13.5sp`–`14.5sp`, line height `1.48`–`1.55`.
- **Numbers / Amounts / Tracker Tokens / Tx Hashes:** `JetBrains Mono` with `FontFeature.tabularFigures()`.
- **Oversized Backdrop Wordmark:** `Inter`, `FontWeight.w600`, uppercase, `letterSpacing: -0.04 * fontSize`, `height: 0.88`, single line spanning edge to edge.

### 2.3 Frosted Glass Surface Recipe (`funderaa_glass.dart`)
Replicate the web glassmorphism formula faithfully:
```dart
ClipRRect(
  borderRadius: BorderRadius.circular(28),
  child: BackdropFilter(
    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.55), // 0.82 for bottom sheets
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.12),
            blurRadius: 48,
            offset: const Offset(0, 20),
            spreadRadius: -14,
          ),
        ],
      ),
      child: child,
    ),
  ),
)
```

### 2.4 Spacing, Radius & Touch Targets
- Standard card radius: `28dp` (bottom sheets: top-left/top-right `28dp`).
- Input radius: `12dp`, minimum height `48dp`.
- Primary & secondary pill buttons: `BorderRadius.circular(999)`, minimum height `46dp`–`50dp`.
- Always respect `MediaQuery.of(context).padding` / `SafeArea` (top notch + bottom gesture bar).

---

## 3. New Splash Screen Design Concept (Web-Inspired)

**Visual Concept:** *"Architectural Pearl & Liquid Wordmark"* — directly inspired by the Funderaa web Landing Hero (recessed dark pill slot + floating currency/chain squircles) and the Auth Backdrop (minimalist Swiss-geometric arcs + oversized `"FUNDERAA"` wordmark filled with smooth dual-wave cobalt-to-obsidian liquid).

### Layout Layers (Bottom → Top inside `Stack`)
1. **Soft Radial Pearl Background:**
   - `RadialGradient` centered at `(0, -0.1)` from `#FFFFFF` (0%) → `#F8F9FB` (78%) → `#F1F3F6` (100%).
2. **Minimalist Swiss-Geometric Framing (`CustomPainter`):**
   - Top-left: quarter-circle light slate arc (`#E6E9EE` → `#F5F6F8`), nested crisp `#FFFFFF` cut, soft translucent cobalt ring segment (`#3B82F6` at 12% opacity), subtle `#1A1A1A` 6% diagonal hairline.
   - Bottom-right: balanced quarter-arc with subtle dashed outer curve and tilted rounded diamond (`#FFFFFF`, 8% border).
   - Keep the center completely calm and open.
3. **Oversized `"FUNDERAA"` Wordmark with Animated Liquid Fill (Letters Only):**
   - Base layer: `"FUNDERAA"` fitted across viewport width (`FittedBox(fit: BoxFit.fitWidth)` with horizontal padding `16dp`) in `#E7EAEE` (80% opacity).
   - Liquid fill overlay: **`ShaderMask`** (or `ClipPath` using `ui.Path` text outline if targeting exact vector clipping) masked strictly to the `"FUNDERAA"` letter glyphs!
   - Inside the mask, animate two counter-flowing sinusoidal wave `CustomPainter` layers:
     - **Back wave:** `#93C5FD` (62%) → `#3B82F6` (58%) → `#1E3A8A` (72%), drifting left-to-right.
     - **Front wave:** `#60A5FA` (72%) → `#2563EB` (78%) → `#1E293B` (88%) → `#111827` (94%) with a crisp `2.5px` white specular rim highlight along the wave crest, drifting right-to-left.
   - During the splash intro, the liquid level **smoothly rises from 0% → 72%** inside the letters (`Curves.easeInOutCubic`).
4. **Center Brand Mark & Signature Pill Slot (Subtle Floating Hero Motif):**
   - Centered above the wordmark: the 4-dot Funderaa icon mark (three `#1A1A1A` dots + one `#3B82F6` cobalt dot) rising slightly in opacity & scale.
   - Below the wordmark: small ultra-clean tagline: *"Dual-Ledger Venture Funding"* in `Inter 13sp #6B7280`, plus a whisper-thin recessed obsidian pill progress track (`#1A1A1A`, width `96dp`, height `4dp`) showing a smooth white/cobalt shimmer sweep.

### Splash Animation Timeline (`Total: ~2200ms`)
| Time | Animation |
|---|---|
| `0–450ms` | Radial pearl background & Swiss-geometric corner arcs fade in (`0 → 1`) with subtle `12dp` inward drift. |
| `250–1550ms` | Liquid wave rises smoothly inside `"FUNDERAA"` letters (`0% → 68%`) while counter-flowing horizontally. |
| `400–900ms` | 4-dot logo mark & tagline fade/scale gently (`0.94 → 1.0`, `Curves.easeOutCubic`). |
| `1850–2200ms` | Smooth cross-fade transition (`FadeTransition` + slight `scale 1.0 → 1.03`) to: **Onboarding** (if `!hasCompletedOnboarding`), **MainShell** (if authenticated), or **LoginScreen** (otherwise). |

> **Accessibility:** If `MediaQuery.of(context).disableAnimations` is `true`, display the settled frame immediately and navigate after `600ms`.

---

## 4. New 3-Slide Onboarding Design Concept (Web-Inspired)

**Visual Concept:** *"Editorial Fintech Cards over Calm Swiss Geometry"* — translates the landing page's hero pill slot, dual-phone global transfer section, 3-card motion graphic strip, and horizontal scenario marquee into a clean, swipeable 3-screen mobile onboarding experience anchored by a **persistent frosted glass bottom sheet**.

### Persistent Scaffold Shell
- Background: The same soft pearl field `#FAFAFB` with subtle Swiss-geometric corner painter (gentle parallax offset synced to `PageController.page`).
- Top bar (`SafeArea`):
  - Left: tiny 4-dot Funderaa mark + `"Funderaa"` wordmark.
  - Right: `"Skip"` text button (`#6B7280`, hidden on Slide 3).
- Center (`Expanded`): `PageView.builder` with 3 visual slides (rich illustrated motion cards — **no wall of text!**).
- Bottom (**Persistent Frosted Glass Sheet**, `GlassCard` with `radius: 28`, `margin: 16dp` above safe-area bottom):
  - Displays current slide's **Title** (`24sp`, `FontWeight.w600`, `-0.035em`), **Subtitle** (`13.5sp`, `#525A66`, max 2–3 crisp lines), animated pill **Progress Indicator** (active `#1A1A1A` elongated `22x6dp`, inactive `#D1D5DB` `6x6dp`), and full-width `#1A1A1A` pill CTA:
    - Slide 1 & 2: `"Continue"`
    - Slide 3: `"Get Started"` (saves `has_completed_onboarding = true` and routes to `LoginScreen`) + subtle `"I already have an account"` link.

### Slide-by-Slide Artwork & Copy

#### Slide 1 — **Dual-Ledger Venture Funding** *(Inspired by Web Hero + Section 2)*
- **Visual centerpiece:**
  - Recessed obsidian horizontal pill slot (`#2E2E2E → #141414 → #0A0A0A`, height `68dp`, width `220dp`, inner dark shadow + crisp `1px` white/10% inner ring).
  - Softly drifting rounded tactile squircles (`16dp` radius, `#FFFFFF` fill, soft drop shadow): `$` (charcoal), `₮` (`#44A893`), Ethereum diamond (`#1E293B`), `€` (charcoal) gliding smoothly toward and through the pill slot on a gentle looping `AnimationController` (4.8s).
  - Compact floating frosted receipt badge below: `Sepolia Receipt · Verified` with a `#16A34A` dot.
- **Title:** `Fund startups with dual-ledger clarity`
- **Subtitle:** `Back admin-vetted ventures with instant payment tracking and immutable Ethereum Sepolia audit receipts.`

#### Slide 2 — **Automated Escrow & Global Transfers** *(Inspired by Web Section 3 + 3-Card Motion Strip)*
- **Visual centerpiece:**
  - Oversized ultra-light `"GLOBAL TRANSFER"` typography in `#E7EAEE` (80%) spanning behind the visual.
  - Two cleanly layered angled **frosted glass mobile/payment cards** (never distorted 3D):
    - Card A (Fiat / Safepay): displays `Safepay Sandbox · PKR`, subtle animated cycling pulse across stacked fiat card layers (inspired by `fiatCardCycle` on web).
    - Card B (Crypto / On-Chain Proof): stacked `USDC / ETH` indicator badges with gentle vertical wave stagger (inspired by `cryptoTierWave` on web).
  - Soft white edge fade around the composition so it breathes seamlessly into the pearl canvas.
- **Title:** `Pay seamlessly with Safepay or bank proof`
- **Subtitle:** `Use automated Safepay sandbox checkout for instant escrow updates, or submit manual bank proof anytime as a fallback.`

#### Slide 3 — **Built for Every Capital Journey** *(Inspired by Web Section 5 Scenario Marquee)*
- **Visual centerpiece:**
  - Smooth horizontal **dwell-and-glide** mini card strip (each architectural card pauses gently for ~2.2s, then slides smoothly with `Curves.easeInOutCubic` to the next card; pauses while user touches/drags):
    - Card 1: `Investors` — *Explore vetted rounds & track basis points*
    - Card 2: `Founders` — *Launch rounds & distribute profits transparently*
    - Card 3: `Organizations` — *Manage escrow & audit trails cleanly*
    - Card 4: `Family & Friends` — *Private co-investment tracking*
  - Each card features a crisp dark monochrome architectural accent band/icon, subtle hairline border, and frosted caption chip.
- **Title:** `Track ownership and profits in one place`
- **Subtitle:** `Monitor live round progress, basis-point stakes, and blockchain-verified profit payouts from your phone.`

---

## 5. Auth Screens Parity (Sign In, Sign Up, Email OTP)

Match the **exact** redesigned web auth experience:

1. **Shared `AuthBackdrop` Widget:**
   - Pearl radial gradient + Swiss-geometric corner `CustomPainter`.
   - Oversized ultra-light `"FUNDERAA"` uppercase backdrop wordmark (`#E7EAEE/80`) positioned **after** the geometric corner shapes so outer letters stay crisp and unobstructed.
   - **Touch/Drag Liquid Interaction (Mobile Equivalent of Web Hover):**
     - Wrap the exposed backdrop area in a `GestureDetector` (`onPanUpdate`, `onPanDown`, `onPanEnd`, `onTapDown`).
     - When the user presses/drags across the `"FUNDERAA"` letters, reveal the dual-wave cobalt-to-obsidian liquid fill inside a soft radial spotlight mask (`ShaderMask` with `RadialGradient`) centered on the finger coordinates, smoothing motion via lerp ticker and gently fading out (`500ms`) on release.
     - Suppress the liquid trigger when touches land on the foreground frosted glass auth card.
   - 4 softly bobbing currency/chain squircles (`$`, `₮`, Ethereum diamond, `€`) placed in the outer corners (hidden on compact phones `< 360dp` height or pushed subtly to perimeter so they never crowd inputs).
2. **Header Above Card:**
   - **Remove** the inline Funderaa logo/wordmark above the sign-in and sign-up cards.
   - Keep **only** the left-aligned `← Back` / `Home` link (`#6B7280`).
3. **Frosted Glass Card:** Use `GlassCard` (`opacity: 0.55`, `blur: 24`, bright white 1px border).
4. **Sign In Screen Ordering (CRITICAL — Exact Match):**
   1. Title `"Welcome back"` + subtitle `"Sign in to your Funderaa dual-ledger investment portal"`
   2. Error banner (frosted red tint, if any)
   3. Email Address frosted input (`minHeight: 48`)
   4. Password frosted input with show/hide eye toggle
   5. Primary **`Sign In`** obsidian pill button (`#1A1A1A`)
   6. Hairline `"or"` divider
   7. **`Continue with Google`** frosted white pill button **BELOW** the `Sign In` button (with Google G SVG icon + loading spinner)
   8. Footer link: `"Don't have an account? Create Account"`
   - **Do NOT** include "Instant demo access by role" buttons.
5. **Sign Up Screen:**
   - Frosted segmented toggle (`Investor` | `Founder`)
   - Full Name, Email, Password, Terms checkbox
   - Primary `"Create Account & Verify Email"` button + `"Continue with Google"` option
   - Transitions smoothly to the **6-digit OTP Email Verification** frosted glass card (paste/autofill support, 30s resend cooldown).

---

## 6. Safepay Sandbox Payment Integration (`PaymentRailService`)

The Flutter app connects to the **exact same serverless API routes** already implemented in the repository (`api/safepay/create-checkout.ts` and `api/safepay/webhook.ts`).

### 6.1 Backend Endpoint Contracts

#### `POST {API_BASE_URL}/api/safepay/create-checkout`
**Headers:**
```http
Content-Type: application/json
Authorization: Bearer <firebase_id_token>
```
> Always attach the signed-in user's Firebase ID token (`await FirebaseAuth.instance.currentUser?.getIdToken()`). The server verifies the token and rejects mismatched `userId` values (`403 FORBIDDEN`).

**Request Body:**
```json
{
  "roundId": "round-101",
  "startupId": "startup-101",
  "userId": "firebase_uid_here",
  "amountPkr": 50000,
  "investorEmail": "investor@example.com",
  "clientType": "mobile",
  "returnUrl": "funderaa://payment/success",
  "cancelUrl": "funderaa://payment/cancel"
}
```
> Note: The backend strictly allows only `https:`, `http:`, or `funderaa://payment/*` URLs for `returnUrl` and `cancelUrl` (rejecting arbitrary schemes).

**Success Response (`200 OK`):**
```json
{
  "checkoutUrl": "https://sandbox.api.getsafepay.com/checkout/pay?env=sandbox&beacon=track_xxx&...",
  "trackerToken": "track_xxx",
  "environment": "sandbox"
}
```

**Fallback / Error Responses:**
- `503 SAFEPAY_NOT_CONFIGURED` — Server sandbox keys not set yet → display friendly amber notice with a 1-tap **"Switch to Manual Payment Proof"** button.
- `400 INVALID_INPUT` / `401 UNAUTHORIZED` / `403 FORBIDDEN` / `502 SAFEPAY_INIT_FAILED` — Show clear inline message inside the Invest Bottom Sheet.

#### `POST {API_BASE_URL}/api/safepay/webhook` *(Server-to-Server Only — Never Called from Flutter)*
- Safepay calls this endpoint directly with `X-SFPY-SIGNATURE` (HMAC-SHA256).
- On verified `payment:created` / `payment.succeeded` / `payment.completed`, the server atomically runs an idempotent Firestore transaction:
  - Writes `investments/sp_{trackerToken}` (`status: 'in_escrow'`, `paymentRail: 'safepay'`, `trackerToken`, `verifiedAt`).
  - Increments `raisedAmount` and `investorCount` on `fundingRounds/{roundId}`.
  - Writes immutable `investmentAudits/sp_{trackerToken}` with SHA-256 `payloadHash` awaiting Ethereum `InvestmentLedger` anchoring.

### 6.2 Dart `PaymentRailService` Blueprint (`lib/services/payment_rail_service.dart`)

```dart
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

enum PaymentMethodType { safepay, manualBank, easypaisa }

class CheckoutRequest {
  const CheckoutRequest({
    required this.roundId,
    required this.startupId,
    required this.userId,
    required this.amountPkr,
    required this.investorEmail,
    required this.paymentMethod,
    this.manualReference,
  });

  final String roundId;
  final String startupId;
  final String userId;
  final int amountPkr;
  final String investorEmail;
  final PaymentMethodType paymentMethod;
  final String? manualReference;
}

sealed class CheckoutResult {
  const CheckoutResult();
}

class SafepayCheckoutSuccess extends CheckoutResult {
  const SafepayCheckoutSuccess({
    required this.checkoutUrl,
    required this.trackerToken,
    required this.environment,
  });

  final Uri checkoutUrl;
  final String trackerToken;
  final String environment;
}

class ManualProofSuccess extends CheckoutResult {
  const ManualProofSuccess({required this.paymentReference});
  final String paymentReference;
}

class CheckoutFailure extends CheckoutResult {
  const CheckoutFailure({required this.message, this.code});
  final String message;
  final String? code;
}

abstract class PaymentRailService {
  Future<CheckoutResult> initiateCheckout(CheckoutRequest request);
}

class FunderaaPaymentRailService implements PaymentRailService {
  FunderaaPaymentRailService({
    required this.apiBaseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String apiBaseUrl; // Passed via --dart-define=API_BASE_URL=https://...
  final http.Client _client;

  static bool _isSafeCheckoutUri(Uri uri) =>
      uri.scheme == 'https' || uri.scheme == 'http';

  @override
  Future<CheckoutResult> initiateCheckout(CheckoutRequest request) async {
    if (request.paymentMethod != PaymentMethodType.safepay) {
      final ref = (request.manualReference ?? '').trim();
      return ManualProofSuccess(
        paymentReference: ref.isEmpty
            ? 'REF-${DateTime.now().millisecondsSinceEpoch}'
            : ref,
      );
    }

    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final endpoint = Uri.parse(
        '${apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/api/safepay/create-checkout',
      );

      final response = await _client.post(
        endpoint,
        headers: {
          'Content-Type': 'application/json',
          if (idToken != null && idToken.isNotEmpty)
            'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'roundId': request.roundId,
          'startupId': request.startupId,
          'userId': request.userId,
          'amountPkr': request.amountPkr,
          'investorEmail': request.investorEmail,
          'clientType': 'mobile',
          'returnUrl': 'funderaa://payment/success',
          'cancelUrl': 'funderaa://payment/cancel',
        }),
      );

      final map = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return CheckoutFailure(
          code: map['code'] as String?,
          message: (map['error'] as String?) ??
              'Could not start Safepay checkout. Try Manual Payment Proof instead.',
        );
      }

      final rawUrl = map['checkoutUrl'] as String?;
      final tracker = map['trackerToken'] as String?;
      final parsedUri = rawUrl != null ? Uri.tryParse(rawUrl) : null;

      if (parsedUri == null || !_isSafeCheckoutUri(parsedUri) || tracker == null || tracker.isEmpty) {
        return const CheckoutFailure(
          code: 'INVALID_CHECKOUT_URL',
          message: 'Received an invalid checkout link from the server.',
        );
      }

      return SafepayCheckoutSuccess(
        checkoutUrl: parsedUri,
        trackerToken: tracker,
        environment: (map['environment'] as String?) ?? 'sandbox',
      );
    } catch (_) {
      return const CheckoutFailure(
        code: 'NETWORK_ERROR',
        message: 'Payment service is unreachable. Try again or use Manual Payment Proof.',
      );
    }
  }
}
```

### 6.3 Native Deep-Link Setup (`funderaa://payment/*`)

**Android — `android/app/src/main/AndroidManifest.xml`** (inside the main `<activity>`):
```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data android:scheme="funderaa" android:host="payment" />
</intent-filter>
```

**iOS — `ios/Runner/Info.plist`:**
```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLName</key>
    <string>com.funderaa.app.payment</string>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>funderaa</string>
    </array>
  </dict>
</array>
```

**In-App Checkout Flow (`webview_flutter` recommended):**
1. When `SafepayCheckoutSuccess` returns, open a modal `SafepayWebViewScreen(checkoutUrl: result.checkoutUrl)`.
2. Intercept navigation in `NavigationDelegate.onNavigationRequest`:
   - If `url.startsWith('funderaa://payment/success')`: pop WebView, extract `tracker` query param, navigate to `MyInvestmentsScreen(paymentStatus: 'success', trackerToken: tracker)`.
   - If `url.startsWith('funderaa://payment/cancel')`: pop WebView, navigate to `MyInvestmentsScreen(paymentStatus: 'cancelled')`.
3. Never mark an investment as `in_escrow` or `confirmed` locally from the redirect URL alone — listen to Firestore `investments/sp_{trackerToken}` (written exclusively by the verified server webhook) to show real escrow confirmation!

---

## 7. Firestore Data & Security Rules Alignment

When initializing Firestore in Flutter, **always** pass the explicit database ID if using a non-default database (`firebase-applet-config.json`):

```dart
final db = FirebaseFirestore.instanceFor(
  app: Firebase.app(),
  databaseId: 'ai-studio-funderaadev-5762f516-1b72-4b74-9369-8b089441006d',
);
```

### Active Collections & Client Permissions (Synced with `firestore.rules`)

| Collection | Client Read | Client Write | Purpose |
|---|---|---|---|
| `users/{userId}` | Owner or verified Admin | Owner (`displayName`, `photoUrl`, `walletAddress`) | Private user profile (no role escalation) |
| `admins/{userId}` | Owner or verified Admin | **Denied** | Trusted admin allowlist |
| `fundingRounds/{roundId}` | Signed-in users | **Denied** (webhook/admin only) | Active rounds (`raisedAmount`, `investorCount`, `status`) |
| `investments/{investmentId}` | Owner (`userId == auth.uid`) or Admin | **Denied** (webhook/admin only) | Safepay checkout & escrow records (`sp_{trackerToken}`) |
| `investmentAudits/{auditId}` | Owner (`userId == auth.uid`) or Admin | **Denied** (immutable) | SHA-256 audit proof awaiting Ethereum `InvestmentLedger` |

> Remember: Queries against `investments` and `investmentAudits` **must** include `.where('userId', isEqualTo: currentUid)` so Firestore security rules authorize the `list` query.

---

## 8. Authenticated Mobile Shell, Bottom Sheets & UX Parity

1. **Main Shell (`main_shell.dart`):**
   - Background: `#FAFAFB` pearl canvas.
   - Sticky Frosted Top Header: `BackdropFilter` white/75%, `Funderaa.` wordmark (`#1A1A1A` + `#3B82F6` dot), notification bell with badge, compact avatar chip.
   - **Frosted Floating Bottom Navigation Dock:**
     - White/78% fill, `blur(24)`, `1px` bright white top border, soft upward drop shadow, `SafeArea` bottom padding.
     - Active tab: solid `#1A1A1A` rounded capsule (`16dp`) with crisp white icon + label.
     - Inactive tabs: `#6B7280`.
     - Investor tabs: `Home`, `Funding`, `Analytics`, `Explorer`, `Profile`.
2. **Invest Bottom Sheet (`invest_bottom_sheet.dart`):**
   - Modal bottom sheet (`isScrollControlled: true`), top corners `28dp`, glass white/82% fill + blur, drag handle (`40x4dp`, `black/15%`).
   - PKR amount numeric input (`minHeight: 48dp`, `JetBrains Mono`) + live ownership estimate (`%` and `bps`).
   - Stacked vertical payment rail selector (`minHeight: 44dp` each, active `#1A1A1A` fill with white text):
     - **Safepay Sandbox** (primary automated rail)
     - **Bank Proof** (Manual Payment Proof fallback)
     - **EasyPaisa** (Manual Payment Proof fallback)
   - If Safepay returns an error (e.g., `SAFEPAY_NOT_CONFIGURED`), show amber frosted inline card with a direct **"Switch to Manual Payment Proof"** button.
   - Bottom actions: full-width `#1A1A1A` pill CTA (`"Continue to Safepay"` / `"Submit Proof"`) above full-width outlined `"Cancel"` pill.
3. **My Investments Return Screen (`my_investments_screen.dart`):**
   - Green frosted banner on `funderaa://payment/success` explaining that escrow confirms automatically once Safepay's verified webhook settles.
   - Amber frosted banner on `funderaa://payment/cancel` reassuring no funds were captured and offering retry or Manual Proof.
   - Each Safepay investment card shows a compact **`SAFEPAY`** blue pill tag and `Tracker: track_xxx` in `JetBrains Mono`.
   - Profit Claim modal uses the exact same frosted glass bottom-sheet pattern.

---

## 9. Step-by-Step Implementation Checklist for Your IDE Agent

1. **Theme & Core:** Create `funderaa_colors.dart`, `funderaa_typography.dart`, and `funderaa_glass.dart` using Section 2 tokens.
2. **Splash Screen:** Build `SplashScreen` + `LiquidWordmark` (`CustomPainter` + `ShaderMask` rising dual-wave animation inside `"FUNDERAA"` letters) and wire initial route resolution (Onboarding → Auth → MainShell).
3. **Onboarding Flow:** Build the 3-slide `OnboardingScreen` with persistent frosted bottom sheet, parallax Swiss-geometric backdrop, Slide 1 pill-slot animation, Slide 2 `"GLOBAL TRANSFER"` layered cards, Slide 3 dwell-and-glide scenario strip, and `shared_preferences` completion flag.
4. **Auth Redesign:** Implement `AuthBackdrop` (geometric painter + drag-to-reveal liquid `"FUNDERAA"` letters), remove inline header logo from Sign In / Sign Up, apply `GlassCard`, place **`Continue with Google` below `Sign In`**, remove demo quick-login buttons, and add the 6-digit OTP verification sheet.
5. **Payment Rail & Deep Links:** Implement `PaymentRailService` (`FunderaaPaymentRailService`), configure `API_BASE_URL` via `--dart-define`, register `funderaa://payment` in Android & iOS manifests, and build `SafepayWebViewScreen` intercepting success/cancel deep links.
6. **Firestore Sync:** Pass explicit `databaseId` if using the provisioned Enterprise DB, update `InvestmentModel` with `in_escrow`, `paymentRail`, `trackerToken`, and `verifiedAt`, and scope all investor list queries with `.where('userId', isEqualTo: uid)`.
7. **Shell & Bottom Sheets:** Update `MainShell` with frosted header + floating `#1A1A1A`-active bottom dock, convert Invest & Profit Claim modals into frosted bottom sheets with `minHeight: 44–48dp` touch targets, and wire Safepay return banners on `MyInvestmentsScreen`.

---

## 10. Verification & QA Checklist

- [ ] No secret keys (`SAFEPAY_SECRET_KEY`, `SAFEPAY_WEBHOOK_SECRET`, `FIREBASE_SERVICE_ACCOUNT_JSON`) exist anywhere in `apps/flutter_client`.
- [ ] `flutter analyze` passes with zero errors.
- [ ] Splash liquid wave animates strictly inside `"FUNDERAA"` letters and respects reduced motion (`disableAnimations`).
- [ ] Onboarding persists completion across app restarts and `Skip` works cleanly on Slides 1–2.
- [ ] Sign In shows **no** inline logo above the card, **no** demo role buttons, and places **`Continue with Google` below `Sign In`**.
- [ ] Dragging on the exposed `"FUNDERAA"` backdrop letters reveals the smooth liquid wave; dragging on the frosted glass card does not.
- [ ] Tapping `Continue to Safepay` sends `Authorization: Bearer <idToken>` and `clientType: 'mobile'`; if sandbox keys are unset, the UI smoothly offers switching to **Manual Payment Proof**.
- [ ] Returning via `funderaa://payment/success` or `cancel` displays the corresponding banner without spoofing escrow status before the verified webhook updates Firestore.
- [ ] Test on small (`360×640`), standard (`390×844`), and notched iOS/Android viewports for zero overflow and proper safe-area spacing.
