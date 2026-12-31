// Plays a clip while it is on screen, and downloads it only when it is about to be.
const Clip = {
  mounted() {
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return

    // The attribute alone does not mute a video that arrived through a page change.
    this.el.muted = true
    this.observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) this.el.play().catch(() => {})
        else this.el.pause()
      },
      { rootMargin: '200px 0px' }
    )
    this.observer.observe(this.el)
  },

  destroyed() {
    this.observer?.disconnect()
  },
}

export default Clip
