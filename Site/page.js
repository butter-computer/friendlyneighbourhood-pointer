import { icon, toy, arrow } from './art.js'
import { playground } from './play.js'

const repo = 'https://github.com/butter-computer/friendlyneighbourhood-pointer'
const prompt = `Install Friendly Neighbourhood Pointer on my Mac from ${repo}. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.`
const concepts = {
  pawsy: {
    name: 'Pawsy',
    pal: 'soot',
    title: 'A little pal<br>for your <em>cursor.</em>',
    toys: ['fish', 'yarn', 'star'],
  },
  mallow: {
    name: 'Mallow',
    pal: 'bunny-2',
    title: 'Bring your cursor to life.',
    toys: ['folder', 'flower', 'yarn'],
  },
  nuzzle: {
    name: 'Nuzzle',
    pal: 'dex-092',
    title: 'Meet your<br><em>night shift.</em>',
    toys: ['moon', 'saturn', 'star'],
  },
}
const key = new URLSearchParams(location.search).get('style')
const theme = Object.hasOwn(concepts, key) ? key : 'pawsy'
const { name, pal, title, toys } = concepts[theme]
const local = ['localhost', '127.0.0.1', '[::1]'].includes(location.hostname)
const list = await fetch('./assets/pals/pals.json').then((r) => r.json())
const order = [
  'soot',
  'dex-133',
  'bunny-2',
  'dex-092',
  'puddle',
  'snow',
  'dex-025',
  'biscuit',
  'dex-197',
  'shiba-1',
  'fox-2',
  'otter-1',
  'marshmallow',
  'clover',
]
const find = (id) => list.find((p) => p.id === id)
const thumb = (id) => {
  const i = list.indexOf(find(id))
  return `<span aria-hidden="true" class="thumb" style="background-position:${((i % 7) / 6) * 100}% ${i >= 7 ? 100 : 0}%"></span>`
}
const github = `<a class="git" href="${repo}" target="_blank" rel="noopener">${icon('github')} GitHub ${icon('arrow')}</a>`
const copies = `<button class="copy" data-copy>${icon('copy')}Copy install prompt</button>`
const close = `<button aria-label="Close" class="close">${icon('close')}</button>`
const gestures = [
  ['tap', 'Click to tap', 'left'],
  ['move', 'Drag a toy', 'drag'],
  ['roll', 'Scroll to roll', 'roll'],
  ['love', 'Circle for love', 'love'],
]
document.title = name + ' · Pointer Pals for Mac'
document.body.className = theme
document.body.innerHTML = `
<div class="world" aria-hidden="true"></div>
<header>
  <div class="brand"><img src="assets/cat.svg" width="43" height="38" alt="">${name}</div>
  <nav><button data-open="features">How it works</button>${github}</nav>
</header>
<main>
  <section class="intro">
    <h1>${title}</h1>
    <p>${theme === 'mallow' ? 'Pick one of 14 tiny pals to follow your pointer across your Mac.' : 'Choose from 14 tiny companions that follow your mouse, tap when you click, and nap when you stop.'}</p>
    <div class="install"><button class="primary" data-open="install">${icon('paw')} Install for Mac ${icon('right')}</button>
      <span>Free · macOS 14+</span>
    </div>
  </section>
  <section class="demo" aria-label="Interactive preview">
    <div class="arena" tabindex="0" role="group" aria-label="Play with your pal. Use arrow keys to move, Space to tap, R to roll or H for hearts.">
      <div class="pattern" aria-hidden="true"></div>
      <div class="cue" aria-hidden="true"><span>Move your mouse!</span>${arrow}</div>
      ${toys.map((t, i) => `<button class="toy toy${i}" data-toy="${t}" aria-label="Move ${t}" title="Drag me or use the arrow keys">${toy(t)}</button>`).join('')}
      <div class="pal"><canvas width="512" height="512" aria-hidden="true"></canvas></div>
      <svg class="cursor" aria-hidden="true" viewBox="0 0 36 41"><path d="M4 4 31 23l-13 2-7 12Z" fill="#fffdf9" stroke="#23222b" stroke-width="3.5" stroke-linejoin="round"/></svg>
      <i class="dot"></i>
    </div>
    <div class="tools"><button data-open="settings" title="Preview settings" aria-label="Preview settings">${icon('settings')}</button><button title="Reset playground" aria-label="Reset playground" id="reset">${icon('reset')}</button></div>
    <div class="dock" aria-label="Choose a pal">
      ${order
        .slice(0, 5)
        .map(
          (id) =>
            `<button data-pal="${id}" title="${find(id).name}" aria-label="${find(id).name}">${thumb(id)}</button>`,
        )
        .join('')}
      <button class="all" data-open="catalog" aria-label="All 14 pals">${icon('grid')}<span>All 14</span></button>
    </div>
  </section>
</main>
<footer><div class="actions" aria-label="Preview a gesture">${gestures.map(([i, t, k]) => `<button data-gesture="${k}">${icon(i)}${t}</button>`).join('')}</div>
${
  local
    ? `<nav class="concepts" aria-label="Compare local concepts">${Object.entries(concepts)
        .map(
          ([id, c]) =>
            `<a href="?style=${id}" ${id === theme ? 'aria-current="page"' : ''}>${c.name}</a>`,
        )
        .join('')}</nav>`
    : ''
}
</footer>
<dialog id="catalog" aria-labelledby="catalogTitle">${close}<h2 id="catalogTitle">Pick a pal</h2><div class="choices">${order.map((id) => `<button data-pal="${id}">${thumb(id)}${find(id).name}</button>`).join('')}</div></dialog>
<dialog id="features" aria-labelledby="aboutTitle">${close}
  <h2 id="aboutTitle">At your fingertips</h2>
  <p>Try a pal here. Install Pointer Pals to take it across your Mac, from Finder to the menu bar.</p>
  <dl>
    <dt>Move and click</dt><dd>Walk, sprint and turn. Tap with the nearer paw, reach sideways on a right-click or raise a paw on a middle-click. Gastly uses its tongue.</dd>
    <dt>Play and carry</dt><dd>Drag a toy here, roll with the scroll wheel or draw a circle and pause for hearts. On Mac, drag a file or text to carry a tiny page.</dd>
    <dt>Watch for little reactions</dt><dd>On Mac, try a gentle shake, change the volume or wait for an app to open. Leave your pal alone to watch it stretch, curl up and sleep.</dd>
    <dt>Make it yours</dt><dd>Choose a pal, change its size, switch between an arrow, a dot or just the pal, and turn click sparks on or off.</dd>
  </dl>
  <button class="primary" data-open="install">Install for Mac ${icon('right')}</button>
</dialog>
<dialog id="install" aria-labelledby="installTitle">${close}
  <h2 id="installTitle">Install Pointer Pals</h2>
  <p>Copy this prompt into a coding agent running on your Mac. It will build the app from GitHub and open it in your menu bar.</p>
  <blockquote tabindex="0">${prompt}</blockquote>
  ${copies}
  <p class="fine">Requires macOS 14+, Metal, and Xcode or Command Line Tools with the macOS 26 SDK or newer. Built locally, signed on your Mac, and not notarized. Accessibility access is optional.</p>
  <a class="manual" href="${repo}#install" target="_blank" rel="noopener">Install manually on GitHub ${icon('arrow')}</a>
</dialog>
<dialog id="settings" aria-labelledby="settingsTitle">${close}<h2 id="settingsTitle">Preview settings</h2>
<label>Pal size <input id="size" type="range" min="28" max="100" value="72"></label>
<label>Pointer <select id="mode"><option value="dot">Dot</option><option value="normal">Normal</option><option value="off">Pal only</option></select></label>
<label>Click feedback <input type="checkbox" checked id="sparks"></label>
<label>Pause animations <input type="checkbox" id="pause"></label>
<p class="fine">These settings only change the browser preview.</p></dialog>
<span class="sr" aria-live="polite" id="notice"></span>`

const $ = (s) => document.querySelector(s)
const play = playground($('.arena'))
function choose(id) {
  const member = find(id)
  play.select(id)
  const extra = !order.slice(0, 5).includes(id)
  $('.all').innerHTML = extra ? thumb(id) : icon('grid') + '<span>All 14</span>'
  $('.all').classList.toggle('extra', extra)
  document
    .querySelectorAll('[data-pal]')
    .forEach((b) => b.setAttribute('aria-pressed', b.dataset.pal === id))
  $('#notice').textContent = member.name + ' selected'
  $('#catalog').close()
}
choose(pal)
document.addEventListener('click', async (e) => {
  const button = e.target.closest('button')
  if (e.target.matches('dialog')) {
    const r = e.target.getBoundingClientRect()
    if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom)
      e.target.close()
  }
  if (!button) return
  const { open, pal, gesture } = button.dataset
  if (open) {
    $('dialog[open]')?.close()
    $('#' + open).showModal()
  }
  if (button.matches('.close')) button.closest('dialog').close()
  if (pal) choose(pal)
  if (gesture) {
    play.show(gesture)
    if (!$('.arena').matches(':focus') && innerWidth < 800)
      $('.arena').scrollIntoView({ block: 'nearest' })
  }
  if (button.id === 'reset') play.reset()
  if (button.hasAttribute('data-copy')) {
    try {
      await navigator.clipboard.writeText(prompt)
      button.innerHTML = icon('check') + 'Prompt copied'
      $('#notice').textContent = 'Install prompt copied'
    } catch {
      getSelection().selectAllChildren($('blockquote'))
      button.textContent = 'Selected · Press ⌘C to copy'
    }
    setTimeout(() => (button.innerHTML = icon('copy') + 'Copy install prompt'), 2400)
  }
})
