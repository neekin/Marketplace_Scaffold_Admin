import type { CSSProperties } from "react"
import type { ThemeConfig } from "antd"

import {
  ADMIN_THEME_STORAGE_KEY,
  APPEARANCE_ALGORITHMS,
  BRAND_THEMES,
  DEFAULT_THEME_PREFERENCE,
  SURFACE_THEME,
  type AdminThemePreference,
  type BrandThemeDefinition,
  type BrandThemeId,
  type ThemeAppearance,
} from "./themes"

type CssVariableMap = CSSProperties & Record<`--${string}`, string>

export function isBrandThemeId(value: unknown): value is BrandThemeId {
  return typeof value === "string" && value in BRAND_THEMES
}

export function isThemeAppearance(value: unknown): value is ThemeAppearance {
  return value === "light" || value === "dark"
}

export function getBrandTheme(brand: BrandThemeId): BrandThemeDefinition {
  return BRAND_THEMES[brand]
}

export function readStoredThemePreference(): AdminThemePreference {
  if (typeof window === "undefined") {
    return DEFAULT_THEME_PREFERENCE
  }

  try {
    const rawPreference = window.localStorage.getItem(ADMIN_THEME_STORAGE_KEY)

    if (!rawPreference) {
      return DEFAULT_THEME_PREFERENCE
    }

    const parsedPreference = JSON.parse(rawPreference) as Partial<AdminThemePreference>

    return {
      brand: isBrandThemeId(parsedPreference.brand)
        ? parsedPreference.brand
        : DEFAULT_THEME_PREFERENCE.brand,
      appearance: isThemeAppearance(parsedPreference.appearance)
        ? parsedPreference.appearance
        : DEFAULT_THEME_PREFERENCE.appearance,
    }
  } catch {
    return DEFAULT_THEME_PREFERENCE
  }
}

export function writeStoredThemePreference(preference: AdminThemePreference): void {
  if (typeof window === "undefined") {
    return
  }

  window.localStorage.setItem(ADMIN_THEME_STORAGE_KEY, JSON.stringify(preference))
}

export function buildThemeConfig(preference: AdminThemePreference): ThemeConfig {
  const brandTheme = getBrandTheme(preference.brand)

  return {
    algorithm: APPEARANCE_ALGORITHMS[preference.appearance],
    token: {
      colorPrimary: brandTheme.primaryColor,
      colorInfo: brandTheme.primaryColor,
      colorLink: brandTheme.primaryColor,
      colorBgBase: SURFACE_THEME.layoutBackground,
      colorBgLayout: SURFACE_THEME.layoutBackground,
      colorBgContainer: SURFACE_THEME.cardBackground,
      colorBorderSecondary: SURFACE_THEME.weakBorder,
      borderRadius: SURFACE_THEME.controlRadius,
      borderRadiusLG: SURFACE_THEME.cardRadius,
      borderRadiusSM: SURFACE_THEME.controlRadius,
      boxShadowSecondary: SURFACE_THEME.softShadow,
      wireframe: false,
      fontFamily: SURFACE_THEME.fontFamily,
    },
  }
}

export function getThemeCssVariables(preference: AdminThemePreference): CssVariableMap {
  const brandTheme = getBrandTheme(preference.brand)

  return {
    "--admin-brand-primary": brandTheme.primaryColor,
    "--admin-brand-primary-rgb": brandTheme.primaryRgb,
    "--admin-sidebar-gradient-start": brandTheme.sidebarGradient[0],
    "--admin-sidebar-gradient-end": brandTheme.sidebarGradient[1],
    "--admin-chart-gradient-start": brandTheme.chartGradient[0],
    "--admin-chart-gradient-end": brandTheme.chartGradient[1],
    "--admin-soft-glow": brandTheme.softGlow,
    "--admin-layout-background": SURFACE_THEME.layoutBackground,
    "--admin-card-background": SURFACE_THEME.cardBackground,
    "--admin-weak-border": SURFACE_THEME.weakBorder,
    "--admin-soft-shadow": SURFACE_THEME.softShadow,
    "--admin-card-radius": `${SURFACE_THEME.cardRadius}px`,
    "--admin-control-radius": `${SURFACE_THEME.controlRadius}px`,
  }
}
