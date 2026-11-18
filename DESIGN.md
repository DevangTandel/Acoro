---
name: ACORO
colors:
  # Fresh theme (T1): neutral canvas + purple brand + coral CTA
  surface: '#f4f5f7'
  surface-dim: '#dee1e8'
  surface-bright: '#f4f5f7'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f0f1f5'
  surface-container: '#e8eaee'
  surface-container-high: '#dee1e8'
  surface-container-highest: '#d4d7df'
  on-surface: '#1a1d26'
  on-surface-variant: '#6b7280'
  inverse-surface: '#252a32'
  inverse-on-surface: '#f3f4f6'
  outline: '#9ca3af'
  outline-variant: '#e5e7eb'
  surface-tint: '#7c4dff'
  primary: '#7c4dff'
  on-primary: '#ffffff'
  primary-container: '#ede7ff'
  on-primary-container: '#4c1d95'
  inverse-primary: '#a78bfa'
  secondary: '#ff6b4a'
  on-secondary: '#ffffff'
  secondary-container: '#ffe4de'
  on-secondary-container: '#9a3412'
  tertiary: '#252a32'
  on-tertiary: '#ffffff'
  tertiary-container: '#343a47'
  on-tertiary-container: '#e5e7eb'
  error: '#e11d48'
  on-error: '#ffffff'
  error-container: '#ffe4e6'
  on-error-container: '#9f1239'
  brand-purple: '#7c4dff'
  brand-coral: '#ff6b4a'
  hero-card-dark: '#252a32'
  income: '#0f9f6e'
  expense: '#e11d48'
  background: '#f4f5f7'
  on-background: '#1a1d26'
  surface-variant: '#e8eaee'
typography:
  display:
    fontFamily: Inter
    fontSize: 48px
    fontWeight: '700'
    lineHeight: 56px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '600'
    lineHeight: 40px
    letterSpacing: -0.01em
  headline-lg-mobile:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
  title-lg:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '500'
    lineHeight: 28px
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
  label-md:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.05em
  data-mono:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '500'
    lineHeight: 20px
rounded:
  sm: 0.5rem
  DEFAULT: 0.75rem
  md: 0.75rem
  lg: 0.875rem
  xl: 1.75rem
  full: 9999px
spacing:
  base: 8px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 32px
  2xl: 48px
  grid_columns: '12'
  grid_gutter: 24px
  grid_margin: 32px
---

## Brand & Style

This design system is engineered for a high-end financial management experience that balances institutional trust with the agility of modern technology. The brand personality is **precise, intelligent, and authoritative**, moving away from the "playfulness" of consumer apps toward a more sophisticated, "pro-sumer" aesthetic.

The visual direction follows a **Corporate Modern** style with a heavy emphasis on **Minimalism**. We prioritize information density and data readability without clutter. The introduction of an AI Agent layer is handled through a distinct visual sub-language, utilizing specific accent colors and ethereal glow effects to separate automated insights from manual financial data.

**Key Principles:**
- **Clarity over Decoration:** Every line and shadow must serve a functional purpose in data visualization.
- **Trust through Precision:** Perfect alignment, consistent stroke weights, and deliberate whitespace.
- **Intelligence:** Subtle transitions and motion that suggest the UI is thinking alongside the user.

## Colors

The palette is anchored by a **neutral soft-gray canvas** (`#F4F5F7`) with pure white cards. Brand energy comes from **electric purple** (`#7C4DFF`) and **coral** (`#FF6B4A`). Charcoal (`#252A32`) powers glass heroes and donut slices.

**Usage Guidelines:**
- **Primary (Purple):** Selected nav, progress tracks, filled primary actions in chrome.
- **Coral CTA:** Center FAB, form save buttons, year chips, selected calendar day.
- **Success (Green):** Money in / positive deltas.
- **Expense (Rose):** Money out / overages (distinct from coral CTAs).
- **Hero charcoal:** Dark glass balance cards and donut mid-slice.

## Typography

The typography utilizes **Inter** for its exceptional legibility and systematic feel. In a financial context, numbers are as important as letters; therefore, the `data-mono` role is critical, utilizing tabular num feature settings to ensure currency columns align perfectly for easy scanning.

**Hierarchy Rules:**
- **Headlines:** Use tighter letter spacing and semi-bold weights to create a strong "premium" feel.
- **Labels:** Small caps or uppercase labels are used for metadata and table headers to distinguish them from interactive body text.
- **Numeric Data:** Always use `data-mono` for transaction amounts and balances to maintain vertical alignment in lists and tables.

## Layout & Spacing

The design system employs a **12-column fluid grid** for desktop and a **4-column fluid grid** for mobile. The rhythm is based on an **8px spacing scale**, ensuring a consistent logical progression between elements.

**Layout Philosophy:**
- **Content Density:** Use `lg` (24px) padding for standard cards, but drop to `md` (16px) for data-heavy transaction lists to maximize visibility.
- **Safe Areas:** On mobile, maintain a minimum `grid_margin` of 16px to prevent content from touching the screen edges.
- **Grouping:** Use the `base` unit (8px) for related elements (e.g., a label and its input field) and `lg` (24px) for separating distinct sections or cards.

## Elevation & Depth

To achieve the "Fintech Premium" look, we avoid heavy drop shadows in favor of **Tonal Layers** and **Ambient Shadows**. Depth is used to communicate hierarchy, with the most important interactive elements appearing physically "closer" to the user.

**Depth Levels:**
- **Level 0 (Background):** Soft gray canvas (`#F4F5F7`).
- **Level 1 (Cards):** White surfaces, ~24–28px radius, soft ambient shadow (`AppShadows.card`) — no hard Material border by default.
- **Level 2 (Active/Hover):** Slightly stronger shadow / purple selected tint.
- **Hero glass:** Charcoal gradient cards with purple glow (Total Balance).

## Shapes

Rounded, soft fintech language:

- **Default cards / lists / sheets:** `radiusLg` (14px).
- **Primary heroes only** (Total Balance, Income/Expense tiles, net worth): `radiusXl` (28px).
- **Chips & FAB:** Fully pill-shaped.

## Components

### Buttons
- **Primary:** Solid brand purple (`#7C4DFF`) with white text.
- **Secondary / FAB:** Coral (`#FF6B4A`) for the center quick-add `+` and high-energy chips.
- **Ghost:** Outline / tonal styles for secondary actions.

### Bottom navigation (phone)
- Plain full-width white bar flush to the bottom (not a floating pill).
- Layout: Home · Transaction · **coral center +** · Accounts · Budgets.
- Selected tab: purple icon/label; unselected: muted gray. No selected pill chrome.
- Coral `+` sits in the bar (not a Scaffold corner FAB).

### Cards
- Prefer `SurfaceCard` / soft white containers with ambient shadow.
- Accounts, Budgets, Settings, and forms must use the same radius/shadow tokens as Home — no theme islands.

### Data Inputs
- Fields use a subtle grey fill that turns white on focus.
- Focus ring uses brand purple.
- Form primary CTAs (Save / Create) use coral.

### Chips & Badges
- Used for transaction categories (e.g., "Food", "Rent").
- Use a low-opacity version of the category color (e.g., Success Green at 10% opacity) with a darkened text color of the same hue for high readability.

### AI Agent Insights
- Insight cards use tonal / glass elevation and purple accents.
- Mark generated content clearly; prefer soft purple over legacy blue chrome.