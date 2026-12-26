import { icon, toy, pinwheel } from './art.js?v=perch4'
import { playground } from './play.js?v=perch4'
import { album } from './photos.js?v=perch4'

const repo = 'https://github.com/butter-computer/friendlyneighbourhood-pointer'
const prompt = `Install Friendly Neighbourhood Pointer on my Mac from ${repo}. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.`
const list = await fetch('./assets/pals/pals.json?v=wheel1').then((r) => r.json())
const deck = album(list.map((p) => p.id))
const $ = (s) => document.querySelector(s)
const motion = matchMedia('(prefers-reduced-motion: reduce)')

function portrait({ id, name }) {
  return `<button type="button" class="toy photo" data-photo="${id}" aria-label="Choose ${name}" aria-pressed="false">
    <span class="mount">
      <span class="print"><span class="caption">${name}</span></span>
      <span class="crop"><img src="assets/pals/${id}-perch.webp" alt="" draggable="false"></span>
      <span class="favorite">${icon('love')}</span>
    </span>
  </button>`
}

document.body.innerHTML = `
<header>
  <img class="logo" src="assets/icon.png" width="46" height="46" alt="Pointer Pals" draggable="false">
  <a class="git" href="${repo}" target="_blank" rel="noopener" aria-label="GitHub">${icon('github')}</a>
</header>
<main>
  <div class="arena" role="group" aria-label="Choose a pal by tapping or dragging. Press Space to tap, R to roll or H for hearts.">
    <div class="stage">
      <h1>Pawsy</h1>
      ${[0, 3, 2, 1].map((i) => portrait(list[i])).join('')}
    </div>
    <div class="install">
      <p>Little friends for your cursor.</p>
      <button class="primary" aria-haspopup="dialog" data-open="install">${icon('apple')}Install for Mac<span class="free">Free</span></button>
      <small>Copy a prompt for your agent</small>
    </div>
    <footer>
      <div class="drag">
        <span class="objects">
          <button class="toy" data-toy="folder" aria-label="Drag folder">${toy('folder')}</button>
          <button class="toy" data-toy="yarn" aria-label="Drag yarn">${toy('yarn')}</button>
        </span><span class="dragLabel">Drag</span>
      </div>
      <button class="scroll" data-gesture="roll" aria-label="Scroll to roll">${pinwheel}Scroll to roll</button>
      <button class="love" data-gesture="love">${icon('love')}Circle for love</button>
    </footer>
  </div>
  <div class="overlay" aria-hidden="true"><canvas class="pal" width="256" height="256"></canvas></div>
</main>
<dialog id="install" aria-labelledby="installTitle">
  <button aria-label="Close" class="close">${icon('close')}</button>
  <h2 id="installTitle">Install Pawsy</h2>
  <p>Paste the prompt into your coding agent.</p>
  <button class="primary copy" data-copy>
    <span>${icon('copy')}Copy prompt</span>
    <span aria-hidden="true">${icon('check')}Copied</span>
  </button>
  <span class="sr" aria-live="polite" id="copyNotice"></span>
  <div class="links">
    <button class="previewPrompt" aria-expanded="false" aria-controls="prompt">View prompt</button>
    <a class="manual" href="${repo}#install" target="_blank" rel="noopener">Install manually ${icon('arrow')}</a>
  </div>
  <div id="prompt" inert><div><blockquote tabindex="0">${prompt}</blockquote></div></div>
</dialog>
<span class="sr" aria-live="polite" id="notice"></span>`

const pictures = [...document.querySelectorAll('.photo')]
function choose(id) {
  const i = list.findIndex((p) => p.id === id)
  play.select(list[i], i)
  for (const picture of pictures)
    picture.setAttribute('aria-pressed', String(picture.dataset.photo === id))
  $('#notice').textContent = list[i].name + ' selected'
}
function selectPhoto(button) {
  const slot = deck.photos.indexOf(button.dataset.photo)
  if (slot >= 0) choose(deck.pick(slot))
  else play.show('love')
}
const play = playground($('.arena'), selectPhoto)
choose(deck.current)

const dialog = $('dialog')
let dismissing = false
async function dismiss() {
  if (!dialog.open || dismissing) return
  dismissing = true
  dialog.classList.add('closing')
  if (!motion.matches) await Promise.allSettled(dialog.getAnimations().map((a) => a.finished))
  dialog.close()
  dialog.classList.remove('closing')
  dismissing = false
}
dialog.addEventListener('cancel', (e) => {
  e.preventDefault()
  dismiss()
})
dialog.addEventListener('click', (e) => {
  if (e.target !== dialog) return
  const r = dialog.getBoundingClientRect()
  if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) dismiss()
})
$('.close').onclick = dismiss
$('[data-open]').onclick = () => dialog.showModal()
for (const button of document.querySelectorAll('[data-gesture]')) {
  button.onclick = () => play.show(button.dataset.gesture)
}
for (const picture of pictures) {
  picture.onpointerenter = (e) => picture.classList.toggle('preview', e.pointerType !== 'touch')
  picture.onpointerleave = () => picture.classList.remove('preview')
  // Pointer release also covers drops. Native activation covers keyboard and AT.
  picture.onclick = (e) => {
    if (e.detail === 0) selectPhoto(picture)
  }
}

const previewPrompt = $('.previewPrompt')
function revealPrompt(show) {
  $('#prompt').inert = !show
  previewPrompt.setAttribute('aria-expanded', String(show))
  previewPrompt.textContent = show ? 'Hide prompt' : 'View prompt'
}
previewPrompt.onclick = () => revealPrompt($('#prompt').inert)
dialog.onclose = () => revealPrompt(false)
let resetCopy
const copy = $('.copy')
copy.onclick = async () => {
  try {
    await navigator.clipboard.writeText(prompt)
    copy.classList.add('copied')
    $('#copyNotice').textContent = 'Install prompt copied'
  } catch {
    revealPrompt(true)
    getSelection().selectAllChildren($('blockquote'))
    $('.copy span:first-child').textContent = 'Selected · Press ⌘C to copy'
  }
  clearTimeout(resetCopy)
  resetCopy = setTimeout(() => {
    $('#copyNotice').textContent = ''
    copy.classList.remove('copied')
    $('.copy span:first-child').innerHTML = icon('copy') + 'Copy prompt'
  }, 2000)
}
