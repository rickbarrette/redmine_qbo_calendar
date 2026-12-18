// "Show calendar" on the appointment form: one week of appointments (customer_appointments/week) under the date,
// to schedule around without opening the calendar in another tab. It follows the form's date and duration, and
// a day's Pick button sets the date. Whether it's open is remembered in this browser.
document.addEventListener('DOMContentLoaded', function() {
  const STORAGE_KEY = 'qbo-calendar-appointment-week';
  const toggle = document.getElementById('appointment-week-toggle');
  const panel = document.getElementById('appointment-week');
  const dateField = document.getElementById('customer_appointment_date');
  const durationField = document.getElementById('customer_appointment_duration');
  if (!toggle || !panel || !dateField) return;

  let shownWeek = '';  // any day of the week shown; blank for the form's date (or today)
  let request = 0;
  let timer = null;

  function load() {
    const current = ++request;
    const query = new URLSearchParams({
      week: shownWeek,
      date: dateField.value.slice(0, 10),
      duration: durationField ? durationField.value : ''
    });
    panel.classList.add('loading');
    fetch(panel.dataset.url + '?' + query, {
      headers: { 'X-Requested-With': 'XMLHttpRequest' },
      credentials: 'same-origin'
    }).then(function(response) {
      // Redirected: logged out, so this would be the login page
      if (!response.ok || response.redirected) throw new Error(response.status);
      return response.text();
    }).then(function(html) {
      if (current !== request) return;  // a later one is on its way
      panel.innerHTML = html;
      // Leaving the page would lose the form
      panel.querySelectorAll('a[href]:not([data-remote])').forEach(function(link) {
        link.target = '_blank';
        link.rel = 'noopener';
      });
    }).catch(function() {
      if (current === request) panel.textContent = panel.dataset.error;
    }).finally(function() {
      if (current === request) panel.classList.remove('loading');
    });
  }

  function show(open) {
    panel.hidden = !open;
    toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    toggle.textContent = open ? toggle.dataset.hide : toggle.dataset.show;
    if (open) {
      shownWeek = '';
      load();
    }
  }

  toggle.addEventListener('click', function() {
    const open = panel.hidden;
    show(open);
    try { localStorage.setItem(STORAGE_KEY, open ? '1' : '0'); } catch (e) { /* not remembered */ }
  });

  panel.addEventListener('click', function(e) {
    const button = e.target.closest('button[data-week], button[data-pick]');
    if (!button) return;
    if (button.dataset.week) {
      shownWeek = button.dataset.week;
      load();
    } else {
      // Keeps the time; 9:00 when there's none yet, like the calendar's add button
      dateField.value = button.dataset.pick + 'T' + (dateField.value.slice(11) || '09:00');
      dateField.dispatchEvent(new Event('change', { bubbles: true }));
    }
  });

  // A date being typed changes several times
  function reloadSoon() {
    clearTimeout(timer);
    timer = setTimeout(function() { if (!panel.hidden) load(); }, 250);
  }

  dateField.addEventListener('change', function() {
    if (dateField.value && dateField.value < '2000') return;  // a year half typed
    shownWeek = '';
    reloadSoon();
  });
  if (durationField) durationField.addEventListener('input', reloadSoon);

  let remembered = null;
  try { remembered = localStorage.getItem(STORAGE_KEY); } catch (e) { /* closed */ }
  if (remembered === '1') show(true);
});
