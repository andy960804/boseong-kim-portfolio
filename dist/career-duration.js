const careerTimeZone = 'Asia/Seoul';

function careerDuration(start, now) {
  const date = new Intl.DateTimeFormat('en', {
    timeZone: careerTimeZone,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  });
  const { year, month, day } = Object.fromEntries(date.formatToParts(now).map(({ type, value }) => [type, value]));
  const [startYear, startMonth, startDay] = start.split('-').map(Number);
  const completedMonths = Math.max(0, (Number(year) - startYear) * 12
    + Number(month) - startMonth - (Number(day) < startDay ? 1 : 0));

  return {
    years: Math.floor(completedMonths / 12),
    months: completedMonths % 12,
    asOf: `${year}-${month}-${day}`,
  };
}

function renderCareerDuration() {
  const now = new Date();
  const language = document.documentElement.lang;
  const duration = document.querySelector('[data-career-start]');
  const asOfDate = document.querySelector('[data-career-as-of]');
  const { years, months, asOf } = careerDuration(duration.dataset.careerStart, now);

  duration.dateTime = `P${years}Y${months}M`;
  duration.textContent = language === 'ko'
    ? `${years}년 ${months}개월`
    : `${years} ${years === 1 ? 'year' : 'years'}, ${months} ${months === 1 ? 'month' : 'months'}`;
  asOfDate.dateTime = asOf;
  asOfDate.textContent = new Intl.DateTimeFormat(language, {
    timeZone: careerTimeZone,
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  }).format(now);
  asOfDate.closest('[hidden]')?.removeAttribute('hidden');
}

renderCareerDuration();
window.addEventListener('pageshow', (event) => {
  if (event.persisted) renderCareerDuration();
});
