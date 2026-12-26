// Every pal is either at the pointer or in exactly one print.
export function album(ids) {
  let [current, ...photos] = ids
  function pick(slot) {
    const previous = current
    current = photos[slot]
    photos[slot] = previous
    return current
  }
  return {
    photos,
    pick,
    get current() {
      return current
    },
  }
}
