import { icon, toy, arrow } from './art.js?v=pawsy3'
import { playground } from './play.js?v=pawsy3'

const repo = 'https://github.com/butter-computer/friendlyneighbourhood-pointer'
const prompt = `Install Friendly Neighbourhood Pointer on my Mac from ${repo}. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.`
const toys = ['fish', 'yarn', 'star', 'folder', 'flower']
const list = await fetch('./assets/pals/pals.json?v=pawsy3').then((r) => r.json())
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
const copies = `<button class="copy" data-copy>${icon('copy')}Copy install prompt</button>`
const close = `<button aria-label="Close" class="close">${icon('close')}</button>`
const gestures = [
  ['tap', 'Click to tap', 'left'],
  ['move', 'Drag a toy', 'drag'],
  ['roll', 'Scroll to roll', 'roll'],
  ['love', 'Circle for love', 'love'],
]
document.body.innerHTML = `
<header>
  <div class="brand"><img src="assets/cat.svg" width="43" height="38" alt="">Pawsy</div>
  <a class="git" href="${repo}" target="_blank" rel="noopener" aria-label="GitHub">${icon('github')}</a>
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
    ${toys.map((t) => `<button class="toy" data-toy="${t}" aria-label="Move ${t}">${toy(t)}${t === 'yarn' ? `<span class="cue" aria-hidden="true">Drag me!${arrow}</span>` : ''}</button>`).join('')}
  </div>
  <div class="overlay" aria-hidden="true"><canvas class="pal" width="256" height="256"></canvas></div>
</main>
<footer>
  <div class="dock" aria-label="Choose a pal">
      ${order
        .slice(0, 5)
        .map(
          (id) =>
            `<button data-pal="${id}" title="${find(id).name}" aria-label="${find(id).name}">${thumb(id)}</button>`,
        )
        .join('')}
      <button class="all" data-open="catalog" aria-label="All 14 pals">${icon('grid')}<span>All 14</span></button>
    <div class="tools"><button data-open="settings" title="Settings" aria-label="Preview settings">${icon('settings')}</button><button title="Reset toys" aria-label="Reset playground" id="reset">${icon('reset')}</button></div>
    </div>
  <div class="actions" aria-label="Preview a gesture">${gestures.map(([i, t, k]) => `<button data-gesture="${k}">${icon(i)}${t}</button>`).join('')}</div>
</footer>
<dialog id="catalog" aria-labelledby="catalogTitle">${close}<h2 id="catalogTitle">Pick a pal</h2><div class="choices">${order.map((id) => `<button data-pal="${id}">${thumb(id)}${find(id).name}</button>`).join('')}</div></dialog>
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
<p class="fine">These settings only change the browser preview.</p></dialog>
<span class="sr" aria-live="polite" id="notice"></span>`

const $ = (s) => document.querySelector(s)
const play = playground($('.arena'))
function choose(id) {
  const member = find(id)
  play.select(member)
  const extra = !order.slice(0, 5).includes(id)
  $('.all').innerHTML = extra ? thumb(id) : icon('grid') + '<span>All 14</span>'
  $('.all').classList.toggle('extra', extra)
  document
    .querySelectorAll('[data-pal]')
    .forEach((b) => b.setAttribute('aria-pressed', b.dataset.pal === id))
  $('#notice').textContent = member.name + ' selected'
  $('#catalog').close()
}
choose('soot')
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
