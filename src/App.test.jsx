import { describe, it, expect, beforeEach, afterEach, vi } from 'vitest'
import { render, screen, cleanup } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import App from './App.jsx'
import { clearCaches } from './api.js'

const BOM = {
  '2 Nephi': {
    12: {
      1: 'The word that Isaiah, the son of Amoz, saw concerning Judah and Jerusalem',
      2: 'And it shall come to pass in the last days, when the mountain of the Lord\'s house shall be established',
    },
  },
  '3 Nephi': {
    13: {
      1: 'After this manner therefore pray ye: Our Father who art in heaven, hallowed be thy name',
      2: 'And forgive us our debts, as we forgive our debtors',
    },
  },
}

const BIBLE = {
  'https://bible-api.com/Isaiah+2?translation=kjv': [
    { chapter: 2, verse: 1, text: 'The word that Isaiah the son of Amoz saw concerning Judah and Jerusalem.' },
    { chapter: 2, verse: 2, text: 'And it shall come to pass in the last days, that the mountain of the LORD\'s house shall be established' },
  ],
  'https://bible-api.com/Matthew+6?translation=kjv': [
    { chapter: 6, verse: 9, text: 'After this manner therefore pray ye: Our Father which art in heaven, Hallowed be thy name.' },
    { chapter: 6, verse: 11, text: 'Give us this day our daily bread.' },
    { chapter: 6, verse: 12, text: 'And forgive us our debts,\n as we forgive our debtors.' },
  ],
  'https://bible-api.com/John+3:16?translation=kjv': [
    { chapter: 3, verse: 16, text: 'For God so loved the world' },
  ],
  'https://bible-api.com/Psalm+23:1?translation=kjv': [
    { chapter: 23, verse: 1, text: 'The LORD is my shepherd' },
  ],
  'https://bible-api.com/Psalm+22?translation=dra': [
    { chapter: 22, verse: 1, text: 'The Lord ruleth me' },
    { chapter: 22, verse: 2, text: 'He hath set me' },
  ],
  'https://bible-api.com/John+3:16?translation=web': [
    { chapter: 3, verse: 16, text: 'For God so loved the world' },
  ],
}

const json = (body, status = 200) => Promise.resolve({ ok: status < 400, status, json: () => Promise.resolve(body) })

beforeEach(() => {
  clearCaches()
  vi.stubGlobal('fetch', vi.fn(url => {
    if (url.includes('book-of-mormon')) return json(BOM)
    if (BIBLE[url]) return json({ verses: BIBLE[url] })
    return json({ error: 'not found' }, 404)
  }))
})

afterEach(() => {
  cleanup()
  vi.unstubAllGlobals()
})

const panes = () => [...document.querySelectorAll('.whitespace-pre-wrap')].map(e => e.textContent)
const bibleCalls = () => fetch.mock.calls.filter(([url]) => url.startsWith('https://bible-api.com')).length

async function compare(user, ref) {
  const input = screen.getByRole('textbox')
  await user.clear(input)
  await user.type(input, ref)
  await user.click(screen.getByRole('button', { name: 'Compare' }))
}

describe('App', () => {
  it('quick cross-reference buttons compare on the first click', async () => {
    const user = userEvent.setup()
    render(<App />)
    await user.click(screen.getByRole('button', { name: /^2 Nephi 12 →/ }))

    expect(await screen.findByText('📖 Book of Mormon — 2 Nephi 12')).toBeTruthy()
    expect(screen.getByText('📖 Isaiah 2:1-2 (KJV)')).toBeTruthy()
    expect(screen.getByRole('textbox').value).toBe('2 Nephi 12')
    expect(panes()[0]).toContain('The word that Isaiah')
  })

  it('narrows the Bible side to the verses that line up, skipping ones the BOM omits', async () => {
    const user = userEvent.setup()
    render(<App />)
    await compare(user, '3 Nephi 13:2')

    expect(await screen.findByText('📖 Matthew 6:12 (KJV)')).toBeTruthy()
    // The fixture's embedded newline is collapsed, as bible-api returns for poetry
    expect(panes()[1]).toBe('And forgive us our debts, as we forgive our debtors.')
    expect(panes()[1]).not.toContain('daily bread')
  })

  it('reports chapters with no parallel and wrong-mode references', async () => {
    const user = userEvent.setup()
    render(<App />)

    await compare(user, 'Alma 5')
    expect(await screen.findByText(/Alma 5 has no Bible parallel/)).toBeTruthy()

    await compare(user, 'John 3:16')
    expect(await screen.findByText(/Enter a Book of Mormon reference/)).toBeTruthy()

    await user.click(screen.getByRole('button', { name: /Bible Translation Compare/ }))
    await compare(user, 'Alma 5')
    expect(await screen.findByText(/That is a Book of Mormon reference/)).toBeTruthy()
    expect(fetch).not.toHaveBeenCalled()
  })

  it('compares two Bible translations', async () => {
    const user = userEvent.setup()
    render(<App />)
    await user.click(screen.getByRole('button', { name: /Bible Translation Compare/ }))
    await compare(user, 'John 3:16')

    expect(await screen.findByText('KJV — John 3:16')).toBeTruthy()
    expect(screen.getByText('WEB — John 3:16')).toBeTruthy()
  })

  it('reads DRA psalms in KJV numbering', async () => {
    const user = userEvent.setup()
    render(<App />)
    await user.click(screen.getByRole('button', { name: /Bible Translation Compare/ }))
    await user.selectOptions(screen.getAllByRole('combobox')[1], 'dra')
    await compare(user, 'Psalm 23:1')

    expect(await screen.findByText('DRA — Psalm 22:1')).toBeTruthy()
    expect(screen.getByText('KJV — Psalm 23:1')).toBeTruthy()
    expect(panes()[1]).toBe('The Lord ruleth me')
  })

  it('explains when a translation lacks the passage', async () => {
    const user = userEvent.setup()
    render(<App />)
    await user.click(screen.getByRole('button', { name: /Bible Translation Compare/ }))
    await compare(user, 'Hezekiah 1:1')

    expect(await screen.findByText(/Hezekiah 1:1 \(KJV\) isn't available/)).toBeTruthy()
  })

  it('caches Bible passages instead of refetching them', async () => {
    const user = userEvent.setup()
    render(<App />)
    await compare(user, '2 Nephi 12')
    await screen.findByText('📖 Isaiah 2:1-2 (KJV)')
    await compare(user, '2 Nephi 12:1')
    await screen.findByText('📖 Isaiah 2:1 (KJV)')

    expect(bibleCalls()).toBe(1)
  })
})
