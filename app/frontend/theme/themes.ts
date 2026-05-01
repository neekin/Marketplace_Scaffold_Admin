import { theme, type ThemeConfig } from "antd"

export type BrandThemeId = "chuanzhi-blue" | "fwd-orange" | "hsbc-red"
export type ThemeAppearance = "light" | "dark"

export interface AdminThemePreference {
  brand: BrandThemeId
  appearance: ThemeAppearance
}

export interface BrandThemeDefinition {
  id: BrandThemeId
  label: string
  primaryColor: string
  primaryRgb: string
  sidebarGradient: readonly [string, string]
  chartGradient: readonly [string, string]
  softGlow: string
}

export interface SurfaceThemeDefinition {
  layoutBackground: string
  cardBackground: string
  weakBorder: string
  softShadow: string
  cardRadius: number
  controlRadius: number
  fontFamily: string
}

export const ADMIN_THEME_STORAGE_KEY = "marketplace-admin-theme"

export const DEFAULT_THEME_PREFERENCE: AdminThemePreference = {
  brand: "chuanzhi-blue",
  appearance: "light",
}

export const SURFACE_THEME: SurfaceThemeDefinition = {
  layoutBackground: "#f5f8fc",
  cardBackground: "#ffffff",
  weakBorder: "#e6edf5",
  softShadow: "0 6px 18px rgba(15,23,42,0.06)",
  cardRadius: 16,
  controlRadius: 10,
  fontFamily: `"Avenir Next", "PingFang SC", "Microsoft YaHei", "Segoe UI", sans-serif`,
}

export const BRAND_THEMES: Record<BrandThemeId, BrandThemeDefinition> = {
  "chuanzhi-blue": {
    id: "chuanzhi-blue",
    label: "传智蓝",
    primaryColor: "#0094ff",
    primaryRgb: "0, 148, 255",
    sidebarGradient: ["#0f3a67", "#133b73"],
    chartGradient: ["rgba(0, 148, 255, 0.28)", "rgba(0, 148, 255, 0.02)"],
    softGlow: "rgba(0, 148, 255, 0.16)",
  },
  "fwd-orange": {
    id: "fwd-orange",
    label: "富卫橙",
    primaryColor: "#e87722",
    primaryRgb: "232, 119, 34",
    sidebarGradient: ["#6d3410", "#92461a"],
    chartGradient: ["rgba(232, 119, 34, 0.28)", "rgba(232, 119, 34, 0.02)"],
    softGlow: "rgba(232, 119, 34, 0.18)",
  },
  "hsbc-red": {
    id: "hsbc-red",
    label: "汇丰红",
    primaryColor: "#db0011",
    primaryRgb: "219, 0, 17",
    sidebarGradient: ["#63020b", "#8f0813"],
    chartGradient: ["rgba(219, 0, 17, 0.28)", "rgba(219, 0, 17, 0.02)"],
    softGlow: "rgba(219, 0, 17, 0.18)",
  },
}

export const BRAND_THEME_OPTIONS = Object.values(BRAND_THEMES).map(({ id, label }) => ({
  label,
  value: id,
}))

export const APPEARANCE_ALGORITHMS: Record<ThemeAppearance, ThemeConfig["algorithm"]> = {
  light: theme.defaultAlgorithm,
  dark: theme.darkAlgorithm,
}
