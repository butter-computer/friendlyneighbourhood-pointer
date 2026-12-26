// A single rotating queue ensures that the active pal and the three prints
// are always different, even if the same slot is dragged repeatedly.
export function album(ids) {
  let [current, ...queue] = ids
  const photos = queue.splice(0, 3)
  function pick(slot) {
    queue.push(current)
    current = photos[slot]
    photos[slot] = queue.shift()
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
