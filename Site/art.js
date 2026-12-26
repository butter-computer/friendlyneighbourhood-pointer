const shapes = {
  github:
    '<path fill="currentColor" stroke="none" d="M12 1a11 11 0 0 0-3.47 21.44c.55.1.75-.24.75-.53v-2.06c-3.06.67-3.7-1.3-3.7-1.3-.5-1.27-1.22-1.61-1.22-1.61-1-.68.08-.67.08-.67 1.1.08 1.68 1.13 1.68 1.13.98 1.68 2.57 1.2 3.2.92.1-.71.38-1.2.7-1.48-2.44-.28-5.01-1.23-5.01-5.44 0-1.2.43-2.19 1.14-2.96-.11-.28-.49-1.4.11-2.92 0 0 .93-.3 3.03 1.13a10.4 10.4 0 0 1 5.52 0c2.1-1.43 3.02-1.13 3.02-1.13.6 1.52.23 2.64.12 2.92.71.77 1.14 1.76 1.14 2.96 0 4.22-2.57 5.16-5.02 5.43.39.34.74 1.01.74 2.04v3.03c0 .3.2.64.76.53A11 11 0 0 0 12 1Z"/>',
  arrow: '<path d="M6 18 18 6M7 6h11v11"/>',
  copy: '<rect x="8" y="8" width="13" height="13" rx="3"/><path d="M15 5V4a2 2 0 0 0-2-2H5a3 3 0 0 0-3 3v8a2 2 0 0 0 2 2h1"/>',
  check: '<path d="m4 13 5 5L20 6"/>',
  close: '<path d="M5 5l14 14M5 19 19 5"/>',
  love: '<path d="M12 21C-9 7 8-2 12 7c5-9 21 0 0 14Z"/>',
  paw: '<g fill="currentColor" stroke="none"><ellipse cx="4" cy="10" rx="2.5" ry="3.5"/><ellipse cx="20" cy="10" rx="2.5" ry="3.5"/><ellipse cx="9" cy="5" rx="2.5" ry="3.5"/><ellipse cx="15" cy="5" rx="2.5" ry="3.5"/><path d="M5 18q7-15 14 0 2 6-7 3-9 3-7-3"/></g>',
  right: '<path d="M4 12h16m-6-6 6 6-6 6"/>',
}
export function icon(key) {
  return `<svg class="icon" aria-hidden="true" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.95" stroke-linejoin="round" stroke-linecap="round" fill="none">${shapes[key]}</svg>`
}
const art = {
  yarn: `<path d="M46 67C42 95 8 94 9 77s33-7 22 11q-7 12-34 8" fill="none" stroke="#dd5753" stroke-width="5"/>
    <circle cx="56" cy="42" r="36" fill="#ff8271" stroke="#d54a47" stroke-width="3"/>
    <path d="M29 21q43 1 52 45M23 31q38 0 48 43M20 42q33 0 41 35M23 55q19 2 25 21M54 8Q88 23 89 51M40 11q35 9 45 47" fill="none" stroke="#de514b" stroke-width="4"/>
    <path d="M27 63Q34 35 76 14Q89 20 91 36Q55 44 46 75Z" fill="#ff8d79" stroke="#d74b44" stroke-width="3"/>
    <path d="M33 67q14-34 48-46M40 71q15-32 47-42" fill="none" stroke="#d74b44" stroke-width="4"/>`,
  folder: `<path d="M6 30Q5 20 14 20h24l10 9h39q8 0 7 9v37q0 8-9 8H14q-8 0-8-9Z" fill="#267dc9" stroke="#15589d" stroke-width="3"/><path d="M10 34h80v33H10Z" fill="#f7fbff"/><path d="M3 41q-1-4 5-4h84q6 0 5 5l-4 37q0 5-6 5H14q-7 0-7-6Z" fill="#76caff" stroke="#3398e6" stroke-width="2"/><path d="M49 70q-21-14-10-19 6-3 10 4 10-13 15-1 2 6-15 16" fill="#cff5ff"/>`,
}
export const toy = (name) =>
  `<svg viewBox="0 0 100 100" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true">${art[name]}</svg>`
export const arrow =
  '<svg aria-hidden="true" viewBox="0 0 98 67" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"><path d="M93 6C76 41 38 44 37 29 36 16 65 18 47 41 36 54 22 56 6 56M15 46 5 56l13 7"/></svg>'

// Folded paper blades rotate independently of the handle and enamel pin.
const paper = [
  ['#ff8771', '#dd5148'],
  ['#ffcf59', '#e69736'],
  ['#83d9cc', '#36acaa'],
  ['#a696ed', '#7563cd'],
]
export const pinwheel = `<svg viewBox="0 0 96 104" aria-hidden="true">
  <path d="M48 46v53" stroke="#b97c56" stroke-width="7" stroke-linecap="round"/>
  <path d="M47 46v52" stroke="#f0b376" stroke-width="4" stroke-linecap="round"/>
  <g transform="translate(48 43)">
    <g class="rotor">${paper
      .map(
        ([face, fold], i) => `
      <g transform="rotate(${90 * i})">
        <path fill="${fold}" d="M0 0 -24 -10Q-17 -34 17 -37Z"/>
        <path fill="${face}" d="M0 0Q-24 -11 -20 -29Q-19 -35 17 -37Z"/>
        <path fill="none" stroke="#fff" opacity=".45" stroke-width="2.4" stroke-linecap="round" d="M-15 -27q1 -3 12 -4"/>
      </g>`,
      )
      .join('')}</g>
    <circle r="11" fill="#fff7e8" stroke="#553f52" stroke-width="2"/>
    <path d="M-4 -2v1m8 -1v1M-3 3q3 3 6 0" fill="none" stroke="#36283b" stroke-width="2.2" stroke-linecap="round"/>
  </g>
</svg>`
