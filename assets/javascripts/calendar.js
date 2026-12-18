document.addEventListener('DOMContentLoaded', function() {
  document.addEventListener('click', function(e) {
    const clickedBlock = e.target.closest('.appointment-block');
    const clickedLink = e.target.closest('a');

    // Allow standard links (like subject title or avatar links) to navigate normally
    if (clickedLink) return;

    // Clicks inside an open tooltip (e.g. selecting a phone number to copy) leave it open
    if (e.target.closest('.appointment-block .tip')) return;

    // Close any other open tooltips across the calendar
    document.querySelectorAll('.appointment-block.open').forEach(function(block) {
      if (block !== clickedBlock) {
        block.classList.remove('open');
      }
    });

    // Toggle the clicked appointment block's tooltip
    if (clickedBlock) {
      e.stopPropagation();
      clickedBlock.classList.toggle('open');
    }
  });

  // A link in a tooltip that opens a dialog (data-remote, e.g. another plugin's Print key ticket) closes the
  // tooltip, which would cover the dialog. Caught on the way down: rails-ujs stops remote clicks from bubbling.
  document.addEventListener('click', function(e) {
    const link = e.target.closest('.appointment-block .tip a[data-remote]');
    if (link) link.closest('.appointment-block').classList.remove('open');
  }, true);
});

(function() {
  window.scrollToToday = function() {
    // Line up today's day number near the top of the window. Centering the whole cell hid the number
    // above the window when the day is busy (tall cell).
    const todayElement = document.getElementById('today');
    if (todayElement) {
      const target = todayElement.querySelector('.day-num') || todayElement;
      const top = target.getBoundingClientRect().top + window.scrollY - 10;
      window.scrollTo({ top: Math.max(top, 0), behavior: 'smooth' });
    }
  };

  document.addEventListener('DOMContentLoaded', function() {
    // Automatically scroll to today if present and no hash anchor is in the URL
    // The Week and 4 weeks views start with this week, so only phones (days stacked) need it
    const weeksView = document.querySelector('ul.cal.cal-weeks');
    if (weeksView && window.matchMedia('(min-width: 900px)').matches) return;
    if (!window.location.hash) {
      window.scrollToToday();
    }
  });

  // The toggles are kept in the session (CalendarsControllerPatch), so turning one off sends 0 rather
  // than leaving it out
  function setToggle(name, checked) {
    const urlParams = new URLSearchParams(window.location.search);
    urlParams.set(name, checked ? '1' : '0');
    window.location.search = urlParams.toString();
  }

  window.toggleOnlyAppointments = function(checked) {
    setToggle('only_appointments', checked);
  };

  window.toggleHidePastWeeks = function(checked) {
    setToggle('hide_past_weeks', checked);
  };

  // The checkbox at the start of each week: flags it "no new work" (circled in red) without reloading
  window.toggleNoWorkWeek = function(checkbox, week) {
    const calendar = checkbox.closest('ul.cal');
    const token = document.querySelector('meta[name="csrf-token"]');
    const body = new URLSearchParams({ week: week, flagged: checkbox.checked ? '1' : '0' });
    const cells = calendar.querySelectorAll('li[data-no-work-week="' + week + '"]');
    checkbox.disabled = true;

    fetch(calendar.dataset.noWorkWeeksUrl, {
      method: 'POST',
      headers: { 'Accept': 'application/json', 'X-CSRF-Token': token ? token.content : '' },
      body: body,
      credentials: 'same-origin'
    }).then(function(response) {
      if (!response.ok) throw new Error(response.status);
      return response.json();
    }).then(function(data) {
      cells.forEach(function(cell) { cell.classList.toggle('no-work-week', data.flagged); });
    }).catch(function() {
      checkbox.checked = !checkbox.checked;
      alert(calendar.dataset.noWorkWeekError || 'Could not save the week');
    }).finally(function() {
      checkbox.disabled = false;
    });
  };
})();

// Right-clicking an appointment on the calendar picks a new status from a menu (users who can edit
// appointments; call-outs have no status). Saved through the appointment's update, then the page reloads
// so its colour and the day's hours match.
(function() {
  let menu = null;

  function closeMenu() {
    if (menu) {
      menu.remove();
      menu = null;
    }
  }

  function saveStatus(block, key, calendar) {
    const token = document.querySelector('meta[name="csrf-token"]');
    const body = new URLSearchParams({ _method: 'patch', 'customer_appointment[status]': key });
    fetch(block.dataset.statusUrl, {
      method: 'POST',
      headers: { 'Accept': 'application/json', 'X-CSRF-Token': token ? token.content : '' },
      body: body,
      credentials: 'same-origin'
    }).then(function(response) {
      if (response.ok) return window.location.reload();
      return response.json().catch(function() { return {}; }).then(function(data) {
        throw new Error((data.errors || []).join('\n'));
      });
    }).catch(function(error) {
      alert(error.message || calendar.dataset.appointmentStatusError || 'Could not change the status');
    });
  }

  function openMenu(block, calendar, x, y) {
    closeMenu();
    const statuses = JSON.parse(calendar.dataset.appointmentStatuses);
    menu = document.createElement('div');
    menu.className = 'appointment-status-menu';
    menu.setAttribute('role', 'menu');

    const heading = document.createElement('div');
    heading.className = 'appointment-status-menu-heading';
    heading.textContent = calendar.dataset.appointmentStatusLabel || 'Change status';
    menu.appendChild(heading);

    statuses.forEach(function(status) {
      const item = document.createElement('button');
      item.type = 'button';
      item.setAttribute('role', 'menuitem');
      item.className = 'appointment-status-menu-item';
      item.style.setProperty('--status-color', status.color);
      item.textContent = status.name;
      if (status.key === block.dataset.status) {
        item.classList.add('current');
        item.disabled = true;
      }
      item.addEventListener('click', function(e) {
        e.stopPropagation();
        closeMenu();
        saveStatus(block, status.key, calendar);
      });
      menu.appendChild(item);
    });

    document.body.appendChild(menu);
    // Kept inside the window
    const rect = menu.getBoundingClientRect();
    menu.style.left = Math.max(0, Math.min(x, window.innerWidth - rect.width - 4)) + 'px';
    menu.style.top = Math.max(0, Math.min(y, window.innerHeight - rect.height - 4)) + 'px';
    const first = menu.querySelector('button:not([disabled])');
    if (first) first.focus();
  }

  document.addEventListener('contextmenu', function(e) {
    const block = e.target.closest('.appointment-block[data-status-url]');
    // The open tooltip keeps the browser's menu (e.g. to copy a phone number)
    if (!block || e.target.closest('.tip')) return closeMenu();
    const calendar = block.closest('ul.cal');
    if (!calendar || !calendar.dataset.appointmentStatuses) return;

    e.preventDefault();
    block.classList.remove('open');
    openMenu(block, calendar, e.clientX, e.clientY);
  });

  document.addEventListener('click', function(e) {
    if (menu && !menu.contains(e.target)) closeMenu();
  }, true);
  document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') closeMenu();
  });
  window.addEventListener('scroll', closeMenu, true);
  window.addEventListener('resize', closeMenu);
})();
