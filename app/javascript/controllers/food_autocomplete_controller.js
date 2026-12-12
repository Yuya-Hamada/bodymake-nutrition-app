import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input", "foodId", "suggestions", "selected"]
  static values = { url: String }

  connect() {
    this.timeout = null
    this.abortController = null
  }

  disconnect() {
    clearTimeout(this.timeout)
    this.abortController?.abort()
  }

  search() {
    const query = this.inputTarget.value.trim()

    this.foodIdTarget.value = ""
    this.selectedTarget.textContent = "食品候補から選択してください。"

    clearTimeout(this.timeout)

    if (query.length === 0) {
      this.hideSuggestions()
      return
    }

    this.timeout = setTimeout(() => {
      this.loadSuggestions(query)
    }, 250)
  }

  async loadSuggestions(query) {
    this.abortController?.abort()
    this.abortController = new AbortController()

    try {
      const url = `${this.urlValue}?q=${encodeURIComponent(query)}`

      const response = await fetch(url, {
        headers: { Accept: "application/json" },
        signal: this.abortController.signal
      })

      if (!response.ok) {
        throw new Error("食品候補の取得に失敗しました")
      }

      const foods = await response.json()

      if (this.inputTarget.value.trim() !== query) {
        return
      }

      this.renderSuggestions(foods)
    } catch (error) {
      if (error.name === "AbortError") {
        return
      }

      this.showMessage("候補を取得できませんでした。もう一度入力してください。")
    }
  }

  renderSuggestions(foods) {
    this.suggestionsTarget.replaceChildren()

    if (foods.length === 0) {
      this.showMessage("該当する食品が見つかりませんでした。")
      return
    }

    foods.forEach((food) => {
      const item = document.createElement("li")
      const button = document.createElement("button")

      button.type = "button"
      button.className = "food-autocomplete-option"
      button.setAttribute("role", "option")

      const calories = Number(food.energy_kcal_per_100g).toFixed(1)

      button.textContent =
        `${food.name}（${food.food_code}）・${calories} kcal / 100g`

      button.addEventListener("click", () => {
        this.selectFood(food)
      })

      item.appendChild(button)
      this.suggestionsTarget.appendChild(item)
    })

    this.showSuggestions()
  }

  showMessage(message) {
    this.suggestionsTarget.replaceChildren()

    const item = document.createElement("li")
    item.className = "food-autocomplete-message"
    item.textContent = message

    this.suggestionsTarget.appendChild(item)
    this.showSuggestions()
  }

  showSuggestions() {
    this.suggestionsTarget.hidden = false
    this.inputTarget.setAttribute("aria-expanded", "true")
  }

  hideSuggestions() {
    this.suggestionsTarget.hidden = true
    this.inputTarget.setAttribute("aria-expanded", "false")
  }

  selectFood(food) {
    this.inputTarget.value = food.name
    this.foodIdTarget.value = food.id

    this.selectedTarget.textContent =
      `選択中：${food.name}（食品番号：${food.food_code}）`

    this.hideSuggestions()
  }

  keydown(event) {
    if (event.key === "Escape") {
      this.hideSuggestions()
    }

    if (event.key === "ArrowDown" && !this.suggestionsTarget.hidden) {
      event.preventDefault()
      this.suggestionsTarget.querySelector("button")?.focus()
    }
  }
}
