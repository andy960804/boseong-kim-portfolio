const languageSwitch = document.querySelector('.language-switch');

function preserveSection() {
  languageSwitch.hash = window.location.hash;
}

preserveSection();
window.addEventListener('hashchange', preserveSection);
