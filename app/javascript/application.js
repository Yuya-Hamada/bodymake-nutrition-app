// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// 数値入力欄のスクロールによる値の変更を防止する
document.addEventListener(
  "wheel",
  (event) => {
    const input = event.target;

    if (
      input instanceof HTMLInputElement &&
      input.type === "number" &&
      document.activeElement === input
    ) {
      event.preventDefault();
    }
  },
  { passive: false }
);
