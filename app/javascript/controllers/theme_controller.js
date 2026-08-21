import { Controller } from "@hotwired/stimulus"

const THEMES = ["amber", "slate", "indigo", "emerald", "rose"]
const STORAGE_KEY = "oficina-theme"

export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.apply(localStorage.getItem(STORAGE_KEY) || "amber")
  }

  select(event) {
    const theme = event.currentTarget.dataset.theme
    this.apply(theme)
    localStorage.setItem(STORAGE_KEY, theme)
    this.element.removeAttribute("open")
  }

  apply(theme) {
    if (!THEMES.includes(theme)) theme = "amber"
    document.documentElement.setAttribute("data-theme", theme)

    this.optionTargets.forEach(option => {
      const mark = option.querySelector("[data-theme-check]")
      if (mark) mark.classList.toggle("hidden", option.dataset.theme !== theme)
    })
  }
}
