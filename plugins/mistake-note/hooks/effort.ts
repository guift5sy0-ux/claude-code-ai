import type { Register } from 'claude-code'

// 항상 깊게 생각하게 한다. 기본값(medium)일 때만 xhigh로 올린다.
// /effort 로 low, high, max 등을 직접 고르면 그 선택을 그대로 둔다.
// 하위 에이전트는 자기 설정을 따르게 둔다(토큰이 몇 배로 늘 수 있어서).
export const register: Register = on => {
  on('turn.step', async function* ($, e, next) {
    const raise = e.agentId === undefined && e.effort === 'medium'
    return yield* next(raise ? { ...e, effort: 'xhigh' } : e)
  })
}
