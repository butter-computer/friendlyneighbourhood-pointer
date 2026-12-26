import { icon, toy, pinwheel } from './art.js?v=pets3'
import { playground } from './play.js?v=pets3'
import { demos, gallery } from './demos.js?v=pets3'

const repo = 'https://github.com/butter-computer/friendlyneighbourhood-pointer'
const prompt = `Install Friendly Neighbourhood Pointer on my Mac from ${repo}. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.`
const list = await fetch('./assets/pals/pals.json?v=pets3').then((r) => r.json())
const featured = ['soot', 'puddle', 'dex-092', 'dex-133']
const byId = (id) => list.find((p) => p.id === id)
const $ = (s) => document.querySelector(s)
const motion = matchMedia('(prefers-reduced-motion: reduce)')

function portrait({ id, name }) {
  return `<button type="button" class="toy photo ${featured.includes(id) ? '' : 'guest'}" data-photo="${id}" aria-label="Choose ${name}" aria-pressed="false">
    <span class="mount">
      <span class="print"><span class="caption">${name}</span></span>
      <span class="crop">${featured.includes(id) ? `<img src="assets/pals/${id}-perch.webp?v=pets3" alt="" draggable="false">` : '<canvas width="180" height="180"></canvas>'}</span>
      <span class="favorite">${icon('love')}</span>
    </span>
  </button>`
}

const installButton = `<button class="primary" aria-haspopup="dialog" data-open="install">${icon('apple')}Install for Mac<span class="free">Free</span></button>`
document.body.innerHTML = `
<header>
  <img class="logo" src="assets/icon.png" width="46" height="46" alt="Pointer Pals" draggable="false">
  <nav><a class="more" href="#pets">${icon('paw')}More pets</a>
  <a class="git" href="${repo}" target="_blank" rel="noopener" aria-label="GitHub">${icon('github')}</a></nav>
</header>
<main>
  <div class="arena" role="group" aria-label="Choose a pal by tapping or dragging. Press Space to tap, R to roll or H for hearts.">
    <div class="stage">
      <h1>Pawsy</h1>
      ${featured.map((id) => portrait(byId(id))).join('')}
    </div>
    <div class="install">
      <p>Little friends for your cursor.</p>
      ${installButton}
      <small>Copy a prompt for your agent</small>
    </div>
    <footer>
      <div class="drag">
        <span class="objects">
          <button class="toy" data-toy="folder" aria-label="Drag folder">${toy('folder')}</button>
          <button class="toy" data-toy="ball" aria-label="Drag toy"><img alt="" draggable="false"></button>
        </span><span class="dragLabel">Drag</span>
      </div>
      <button class="scroll" data-gesture="roll" aria-label="Scroll to roll">${pinwheel}Scroll to roll</button>
      <button class="love" data-gesture="love">${icon('love')}Circle for love</button>
    </footer>
  </div>
  <section class="pets" hidden aria-labelledby="petsTitle">
    <div class="about">
      <h1 id="petsTitle" tabindex="-1">Just kidding, <br>everything’s <em>free.</em></h1>
      <ul>
        <li>${icon('paw')}Walks, rolls and naps by your cursor</li>
        <li>${icon('paw')}Types at your pace and carries files</li>
        <li>${icon('paw')}Set the size, pointer and click effects</li>
      </ul>
      ${installButton}
    </div>
    <div class="collection">
      <div class="modes" role="group" aria-label="Preview an action">
        ${demos.map(([label], i) => `<button data-demo="${i}">${label}</button>`).join('')}
      </div>
      <div class="lineup">
        ${list
          .map(
            ({ name, id, toy }) => `<button class="pet" data-id="${id}" aria-label="Choose ${name}">
        <canvas width="180" height="180" aria-hidden="true"></canvas>
        <span>${name}</span><small>${toy}</small></button>`,
          )
          .join('')}
      </div>
      <div class="hint"><span>Pick a pet to play</span><span>Type to set the pace</span></div>
    </div>
  </section>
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

const pets = $('.pets')
const home = $('.arena')
const galleryVisible = gallery(list, motion)
const play = playground(home, (button) => choose(button.dataset.photo))
let selected
function choose(id) {
  if (id === selected) return play.show('love')
  selected = id
  const member = byId(id)
  play.select(member, list.indexOf(member))
  for (const picture of document.querySelectorAll('.photo,.pet'))
    picture.setAttribute('aria-pressed', String((picture.dataset.photo ?? picture.dataset.id) === id))
  const ball = $('[data-toy="ball"]')
  ball.querySelector('img').src = './assets/pals/' + id + '-toy.webp?v=pets3'
  ball.setAttribute('aria-label', 'Drag ' + member.toy)
  $('#notice').textContent = member.name + ' selected'
}
function wirePhoto(picture) {
  picture.onpointerenter = (e) => picture.classList.toggle('preview', e.pointerType !== 'touch')
  picture.onpointerleave = () => picture.classList.remove('preview')
  picture.onclick = (e) => {
    if (e.detail === 0) choose(picture.dataset.photo)
  }
}
for (const picture of document.querySelectorAll('.photo')) wirePhoto(picture)
for (const card of document.querySelectorAll('.pet')) {
  card.onclick = () => {
    const id = card.dataset.id
    if (!document.querySelector('.photo[data-photo="' + id + '"]')) {
      const roll = document.querySelectorAll('.photo')[2]
      roll.outerHTML = portrait(byId(id))
      wirePhoto(document.querySelectorAll('.photo')[2])
    }
    choose(id)
    history.replaceState(null, '', location.pathname + location.search)
    route()
  }
}
choose('soot')
function route() {
  const show = location.hash === '#pets'
  home.hidden = show
  pets.hidden = !show
  const more = $('.more')
  more.href = show ? '#home' : '#pets'
  more.innerHTML = show ? '← Playground' : icon('paw') + 'More pets'
  document.title = show ? 'All pets · Pawsy' : 'Pawsy · Pointer Pals for Mac'
  window.scrollTo(0, 0)
  galleryVisible(show)
  play.leave()
  if (show) $('#petsTitle').focus({ preventScroll: true })
}
window.addEventListener('hashchange', route)
route()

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
for (const opener of document.querySelectorAll('[data-open]')) opener.onclick = () => dialog.showModal()
for (const button of document.querySelectorAll('[data-gesture]')) {
  button.onclick = () => play.show(button.dataset.gesture)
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
