const motionPreference = window.matchMedia('(prefers-reduced-motion: reduce)');

if (!motionPreference.matches && 'IntersectionObserver' in window) {
  const startsMidPage = window.scrollY > 0 || !['', '#top'].includes(window.location.hash);
  const observer = new IntersectionObserver((entries) => {
    for (const { isIntersecting, target } of entries) {
      if (!isIntersecting) continue;
      target.classList.remove('reveal-pending');
      target.classList.add('reveal-entered');
      observer.unobserve(target);
    }
  }, { rootMargin: '0px 0px -20px', threshold: 0.1 });

  for (const element of document.querySelectorAll('[data-reveal]')) {
    // Keep anything already in view visible when arriving by a deep link or back navigation.
    if (startsMidPage && element.getBoundingClientRect().top < window.innerHeight) continue;
    observer.observe(element);
    element.classList.add('reveal-pending');
  }
}
