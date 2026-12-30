import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Mode } from '../types'

// 모드1: 깊게 생각하기 켜기, 모드2: 끄기. 새 세션은 모드2로 시작한다.
// 켜져 있을 때 기본값(medium)만 xhigh로 올리고, /effort 로 직접 고른 값은 둔다.
// 말로 된 안내는 note.sh가 맡는다. 두 파일의 알아듣는 말(START, END, ASK)은 같아야 한다.
const deep = atom({ plugin: 'mistake-note', key: 'deep' } as const, false)

const START = /^\s*(?:모드|mode)\s*([12])(?:\s|로|으로|켜|[,.!:~]|$)/i
const END = /(?:모드|mode)\s*([12])\s*(?:로|으로)?\s*(?:(?:켜|해|바꿔|전환|전환해|진행해|하자|가자)(?:줘)?)?[\s.!~]*$/i
const ASK = /(?:모드|mode)\s*[12]\s*(?:[?？]|뭐|뭔|무슨|차이|설명|켜졌|켜져)/i // 모드에 대해 묻는 말

export const modeIn = (text: string): Mode | undefined => {
  if (ASK.test(text)) return undefined
  return (START.exec(text) ?? END.exec(text))?.[1] as Mode | undefined
}

export const register: Register = on => {
  on('prompt.submit', async ($, e, next) => {
    const mode = e.isMeta ? undefined : modeIn(e.text)
    if (mode !== undefined) await update($, deep, () => mode === '1', { lasts: 'transcript' })
    return next(e)
  })

  on('turn.step', async function* ($, e, next) {
    const raise = e.agentId === undefined && e.effort === 'medium' && (await read($, deep))
    return yield* next(raise ? { ...e, effort: 'xhigh' } : e)
  })
}
