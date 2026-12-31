// Reports how far down the article this reader is, as a 0-1 fraction.
const Presence = {
  mounted() {
    // Your own position lives on <html>, not on the track. LiveView re-renders the
    // track's style attribute and would wipe anything written there.
    this.root = document.documentElement

    let dirty = true
    this.onScroll = () => {
      dirty = true
    }
    addEventListener('scroll', this.onScroll, { passive: true })
    this.resize = new ResizeObserver(() => this.placePads())
    this.resize.observe(document.body)

    this.placePads()

    this.timer = setInterval(() => {
      if (!dirty) return
      dirty = false

      const at = this.placeSelf()
      this.markCurrent()

      this.pushEvent('scroll_position', {
        position: at,
        title: this.el.dataset.title,
      })
    }, 100)

    this.handleEvent('update_tag', ({ id, position }) => {
      const lamp = document.getElementById(id)
      if (lamp) this.placeLamp(lamp, position)
    })
  },

  // A patch rewrites the track, and with it anything set on its children here.
  updated() {
    this.placePads()
    this.markCurrent()
  },

  // The pads sit beside their names in the contents, so equal distances on the line
  // are not equal distances on the page. `stops` pairs the two, and every position
  // is read through it.
  placePads() {
    const track = this.el.querySelector('.presence__track').getBoundingClientRect()
    const max = document.documentElement.scrollHeight - innerHeight
    const clamp = (value) => Math.min(1, Math.max(0, value))

    // Where on the page each heading is reached: 120px from the top of the window.
    this.sections = []
    this.el.querySelectorAll('.presence__pad').forEach((pad) => {
      const heading = document.getElementById(pad.dataset.for)
      if (!heading) return
      const page = max > 0 ? (heading.getBoundingClientRect().top + scrollY - 120) / max : 1
      this.sections.push({ pad, page: Math.max(0, page) })
    })

    // The last ones may never get that high. They share out the scroll that is left,
    // so each is reached in turn and all of them by the end.
    const late = this.sections.filter(({ page }) => page >= 1)
    const from = this.sections[this.sections.length - late.length - 1]?.page ?? 0
    late.forEach((section, index) => {
      section.page = from + ((1 - from) * (index + 1)) / (late.length + 1)
    })

    this.stops = [[0, 0]]
    this.sections.forEach(({ pad, page }) => {
      const name = this.linkFor(pad)?.getBoundingClientRect()
      const line = name?.height ? clamp((name.top + name.height / 2 - track.top) / track.height) : page
      pad.style.setProperty('--at', line)
      this.stops.push([page, line])
    })
    this.stops.push([1, 1])

    this.placeSelf()
    this.el.querySelectorAll('[data-at]').forEach((lamp) => this.placeLamp(lamp, lamp.dataset.at))
  },

  linkFor(pad) {
    return this.el.querySelector(`.contents a[href="#${CSS.escape(pad.dataset.for)}"]`)
  },

  along(position) {
    const next = this.stops.findIndex(([page]) => page >= position)
    if (next <= 0) return next === 0 ? this.stops[0][1] : 1
    const [page0, line0] = this.stops[next - 1]
    const [page1, line1] = this.stops[next]
    return line0 + (line1 - line0) * ((position - page0) / (page1 - page0 || 1))
  },

  // Browsers can stop a fraction of a pixel short of the end, which still is the end.
  position() {
    const max = document.documentElement.scrollHeight - innerHeight
    if (max <= 0) return 0
    return max - scrollY < 2 ? 1 : Math.max(0, scrollY / max)
  },

  placeSelf() {
    const at = this.position()
    this.root.style.setProperty('--reading-at', this.along(at).toFixed(4))
    return at
  },

  placeLamp(lamp, position) {
    lamp.dataset.at = position
    lamp.style.setProperty('--at', this.along(Number(position)))
  },

  markCurrent() {
    const at = this.position()
    let current = null
    this.sections.forEach(({ pad, page }) => {
      const passed = at >= page
      pad.toggleAttribute('data-passed', passed)
      this.linkFor(pad)?.removeAttribute('aria-current')
      if (passed) current = pad
    })
    if (current) this.linkFor(current)?.setAttribute('aria-current', 'true')
  },

  destroyed() {
    this.resize.disconnect()
    removeEventListener('scroll', this.onScroll)
    clearInterval(this.timer)
    this.root.style.removeProperty('--reading-at')
  },
}

export default Presence
