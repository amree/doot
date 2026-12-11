// Theme: System (no data-theme), Light or Dark. Runs in <head> so the first paint
// is right. Stores only the choice, in localStorage.
(function () {
  var d = document.documentElement, k = "theme";
  function get() { try { return localStorage.getItem(k); } catch (e) {} }
  function apply(v) {
    if (v != "light" && v != "dark") v = "system";
    v == "system" ? d.removeAttribute("data-theme") : d.setAttribute("data-theme", v);
    document.querySelectorAll(".theme-switch button").forEach(function (b) {
      b.setAttribute("aria-pressed", b.value == v);
    });
  }
  apply(get());
  d.classList.add("js");
  addEventListener("DOMContentLoaded", function () { apply(get()); });
  addEventListener("pageshow", function () { apply(get()); });
  addEventListener("click", function (e) {
    var b = e.target.closest(".theme-switch button");
    if (!b) return;
    try { b.value == "system" ? localStorage.removeItem(k) : localStorage.setItem(k, b.value); } catch (e) {}
    apply(b.value);
  });
})();
