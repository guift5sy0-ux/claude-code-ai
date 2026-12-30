export type Mode = '1' | '2'

declare module 'claude-code' {
  interface PluginState {
    'mistake-note': { deep: boolean }
  }
}
