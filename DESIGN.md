---
name: iSpend
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#45464d'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#76777d'
  outline-variant: '#c6c6cd'
  surface-tint: '#565e74'
  primary: '#000000'
  on-primary: '#ffffff'
  primary-container: '#131b2e'
  on-primary-container: '#7c839b'
  inverse-primary: '#bec6e0'
  secondary: '#006c49'
  on-secondary: '#ffffff'
  secondary-container: '#6cf8bb'
  on-secondary-container: '#00714d'
  tertiary: '#000000'
  on-tertiary: '#ffffff'
  tertiary-container: '#400010'
  on-tertiary-container: '#da586c'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#dae2fd'
  primary-fixed-dim: '#bec6e0'
  on-primary-fixed: '#131b2e'
  on-primary-fixed-variant: '#3f465c'
  secondary-fixed: '#6ffbbe'
  secondary-fixed-dim: '#4edea3'
  on-secondary-fixed: '#002113'
  on-secondary-fixed-variant: '#005236'
  tertiary-fixed: '#ffdadc'
  tertiary-fixed-dim: '#ffb2b9'
  on-tertiary-fixed: '#400010'
  on-tertiary-fixed-variant: '#891933'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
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
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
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

The palette is anchored by **Deep Navy**, providing a grounded, professional foundation. Actionable financial data is color-coded for immediate cognitive processing: **Vibrant Success Green** for income and positive growth, and a **Soft Coral** for expenses and outflows. 

To distinguish the **AI Agent**, we introduce an **Electric Blue** accent. This color should be reserved exclusively for AI-driven insights, automated suggestions, and the agent's interaction states.

**Usage Guidelines:**
- **Primary (Navy):** Used for primary navigation, headings, and high-emphasis buttons.
- **Success (Green):** Used for "Money In," profit percentages, and completion states.
- **Expense (Coral):** Used for "Money Out," budget overages, and critical alerts.
- **AI Accent (Blue):** Used for sparks, "Ask AI" buttons, and intelligent insight cards.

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
- **Level 0 (Background):** The base layer, using a subtle off-white (`#F8FAFC`).
- **Level 1 (Cards):** Standard containers for data. These use a white surface with a 1px border (`#E2E8F0`) and a very soft, diffused shadow (0px 4px 12px rgba(15, 23, 42, 0.05)).
- **Level 2 (Active/Hover):** Slightly more pronounced shadow to indicate interactivity or focus.
- **AI Layer:** The AI Agent interface uses a specialized elevation style involving a **Backdrop Blur** (12px) and a subtle 1px inner stroke of the AI Accent color to create a "glass-like" appearance that feels technologically advanced.

## Shapes

The design system uses a **Rounded** shape language (`0.5rem` or `8px` base) to appear modern and approachable while retaining a professional, structured edge. 

- **Standard Buttons & Inputs:** 8px (`rounded-md`).
- **Cards & Modal Containers:** 16px (`rounded-lg`) for a softer, more premium container feel.
- **Chips & Tags:** Fully pill-shaped to distinguish them from interactive buttons.
- **AI Elements:** May use slightly larger radii (up to 24px) to feel more organic and "fluid" compared to the rigid financial grid.

## Components

### Buttons
- **Primary:** Solid Deep Navy with white text. High contrast, sharp focus.
- **Secondary:** Ghost style with a Deep Navy 1px border.
- **AI Action:** A subtle gradient from Electric Blue to a deeper indigo, signifying a "smart" action.

### Cards
- Cards are the primary container for financial data. They should always have a white background, a 1px border, and the Level 1 ambient shadow. 
- Headers within cards should use `label-md` for the title and `headline-md` for the primary value.

### Data Inputs
- Fields use a subtle grey background that turns white on focus.
- Focus states for standard fields use a 2px Navy ring. 
- AI-assisted fields (where the agent can fill data) should feature a subtle Electric Blue glow on focus.

### Chips & Badges
- Used for transaction categories (e.g., "Food", "Rent").
- Use a low-opacity version of the category color (e.g., Success Green at 10% opacity) with a darkened text color of the same hue for high readability.

### AI Agent Insights
- Insight cards are distinguished by a very thin gradient border using the AI Accent. 
- They should include a "sparkle" icon in the header to clearly mark the content as machine-generated.