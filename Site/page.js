import { icon, toy, arrow } from './art.js?v=photos2'
import { album } from './photos.js'
import { playground } from './play.js?v=photos2'

const repo = 'https://github.com/butter-computer/friendlyneighbourhood-pointer'
const prompt = `Install Friendly Neighbourhood Pointer on my Mac from ${repo}. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.`
const toys = ['yarn', 'folder']
const list = await fetch('./assets/pals/pals.json?v=photos2').then((r) => r.json())
const featured = ['soot', 'dex-133', 'dex-025', 'bunny-2', 'dex-092', 'puddle']
const deck = album([...featured, ...list.map((p) => p.id).filter((id) => !featured.includes(id))])
const find = (id) => list.find((p) => p.id === id)
const thumb = (id) => {
  const i = list.indexOf(find(id))
  return `<span aria-hidden="true" class="thumb" style="background-position:${((i % 7) / 6) * 100}% ${i >= 7 ? 100 : 0}%"></span>`
}
const copies = `<button class="copy" data-copy>${icon('copy')}Copy install prompt</button>`
const close = `<button aria-label="Close" class="close">${icon('close')}</button>`
const photoSlots = deck.photos
  .map((_, i) => `<button class="toy photo" data-slot="${i}" data-toy="photo"></button>`)
  .join('')
document.body.innerHTML = `
<header>
  <div class="brand"><img src="assets/icon.png" width="50" height="50" draggable="false" alt="">Pawsy</div>
  <div class="tools">
    <button data-open="settings" aria-label="Preview settings">${icon('settings')}</button>
    <a class="git" href="${repo}" target="_blank" rel="noopener" aria-label="GitHub">${icon('github')}</a>
  </div>
</header>
<main>
  <section class="intro">
    <h1>A little pal<br>for your <em>cursor.</em></h1>
    <p>Choose from 14 tiny companions that follow your mouse, tap when you click, and nap when you stop.</p>
    <div class="install"><button class="primary" data-open="install">${icon('paw')} Install for Mac ${icon('right')}</button>
      <span>Free · macOS 14+</span>
    </div>
  </section>
  <div class="arena" role="group" aria-label="Play anywhere. Use arrow keys to move toys, Space to tap, R to roll or H for hearts.">
    ${toys.map((t) => `<button class="toy" data-toy="${t}" aria-label="Move ${t}">${toy(t)}</button>`).join('')}
    ${photoSlots}
    <span class="cue swap" aria-hidden="true">Drag to switch${arrow}</span>
    <button class="cue scroll" data-gesture="roll" aria-label="Scroll to roll">
      <span>Scroll to roll</span>
      <svg viewBox="0 0 60 52" aria-hidden="true" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.3">
        <rect x="18" y="7" width="24" height="38" rx="12"/><path d="M30 14v7M7 35Q4 25 7 14l-5 6m5-6 4 7M53 16q3 11 0 22l-4-7m4 7 5-6"/>
      </svg>
    </button>
  </div>
  <div class="overlay" aria-hidden="true"><canvas class="pal" width="256" height="256"></canvas></div>
</main>
<footer>
  <button data-gesture="love">${icon('love')}Circle for love</button>
</footer>
<dialog id="install" aria-labelledby="installTitle">${close}
  <h2 id="installTitle">Install Pointer Pals</h2>
  <p>Copy this prompt into a coding agent running on your Mac. It will build the app from GitHub and open it in your menu bar.</p>
  <blockquote tabindex="0">${prompt}</blockquote>
  ${copies}
  <p class="fine">Requires macOS 14+, Metal, and Xcode or Command Line Tools with the macOS 26 SDK or newer. Built locally, signed on your Mac, and not notarized. Accessibility access is optional.</p>
  <a class="manual" href="${repo}#install" target="_blank" rel="noopener">Install manually on GitHub ${icon('arrow')}</a>
</dialog>
<dialog id="settings" aria-labelledby="settingsTitle">${close}<h2 id="settingsTitle">Preview settings</h2>
<label>Pal size <input id="size" type="range" min="28" max="100" value="100"></label>
<label>Pointer <select id="mode"><option value="dot">Dot</option><option value="normal">Normal</option><option value="off">Pal only</option></select></label>
<label>Click feedback <input type="checkbox" checked id="sparks"></label>
<label>Pause animations <input type="checkbox" id="pause"></label>
<button class="reset" id="reset">${icon('reset')} Reset toys</button>
<p class="fine">These settings only change the browser preview.</p></dialog>
<span class="sr" aria-live="polite" id="notice"></span>`

const $ = (s) => document.querySelector(s)
function printPhoto(button) {
  const id = deck.photos[Number(button.dataset.slot)]
  const member = find(id)
  button.dataset.photo = id
  button.setAttribute('aria-label', 'Drag to switch to ' + member.name)
  button.innerHTML = `<span class="print"><span class="portrait">${thumb(id)}<svg viewBox="0 0 100 100" aria-hidden="true" fill="none" stroke="white" stroke-width="2.7" stroke-linecap="round"><path d="M10 35l6 2m-3-11 7 5m1-12 3 6M80 74c-8-8-11 5 2 10 11-12 1-16-2-10Z"/></svg></span><span class="caption">${member.name}</span></span>`
}
function choose(id) {
  const member = find(id)
  play.select(member, list.indexOf(member))
  $('#notice').textContent = member.name + ' selected'
}
function switchPhoto(button) {
  choose(deck.pick(Number(button.dataset.slot)))
  printPhoto(button)
}
const play = playground($('.arena'), switchPhoto)
document.querySelectorAll('.photo').forEach(printPhoto)
choose(deck.current)
document.addEventListener('click', async (e) => {
  const button = e.target.closest('button')
  if (e.target.matches('dialog')) {
    const r = e.target.getBoundingClientRect()
    if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom)
      e.target.close()
  }
  if (!button) return
  const { open, gesture } = button.dataset
  if (open) {
    $('dialog[open]')?.close()
    $('#' + open).showModal()
  }
  if (button.matches('.close')) button.closest('dialog').close()
  // Drag completion is handled by pointerup. Only non-pointer activation
  // (keyboard or assistive technology) needs a second entry point.
  if (button.dataset.photo && e.detail === 0) switchPhoto(button)
  if (gesture) play.show(gesture)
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
