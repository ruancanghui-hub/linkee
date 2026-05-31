/* 链记 iOS 骨架 — 页面交互 + Hugeicons 挂载 */
(function () {
  if (window.HGI) HGI.mount();

  const phone = document.querySelector(".phone");
  const pages = document.querySelectorAll(".page");
  const tabs = document.querySelectorAll(".tabbar button");

  function showPage(name) {
    phone.dataset.activePage = name;
    pages.forEach((page) => page.classList.toggle("active", page.dataset.page === name));
    tabs.forEach((tab) => tab.classList.toggle("active", tab.dataset.target === name));
  }

  tabs.forEach((tab) => {
    tab.addEventListener("click", () => showPage(tab.dataset.target));
  });

  document.querySelectorAll(".chip, .segmented button, .cat-tabs button").forEach((button) => {
    button.addEventListener("click", () => {
      [...button.parentElement.children].forEach((peer) => peer.classList.remove("active"));
      button.classList.add("active");
    });
  });

  document.querySelectorAll("[data-fav]").forEach((star) => {
    star.addEventListener("click", (event) => {
      event.stopPropagation();
      star.classList.toggle("active");
    });
  });

  document.querySelectorAll("button").forEach((button) => {
    button.addEventListener("pointerdown", () => button.classList.add("is-pressed"));
    ["pointerup", "pointerleave", "blur"].forEach((eventName) => {
      button.addEventListener(eventName, () => button.classList.remove("is-pressed"));
    });
  });
})();
