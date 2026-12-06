/*
 * js/page-lock.js — Story #237: unlock student pages based on the application status.
 * Loaded by js/sidebar.js on every page.
 *
 * - Not a student (professor, training site, signed out): nothing changes.
 * - Student accepted (has a final placement, or an Approved application): all pages open.
 * - Student not accepted yet (not applied, waiting, or rejected): only the pages
 *   in ALLOWED stay open; other menu links are disabled with a short note, and
 *   opening a locked page directly shows a message instead of the page.
 * - If the status cannot be loaded, the pages stay locked and a clear message is shown.
 * Tables read: student (employment_place, employment_preference),
 *              internshipapplication (status, decision_note). See db/schema.sql
 */
(function () {
  // Pages a student can use before acceptance (file names only)
  const ALLOWED = [
    'index.html',
    'update-student-profile.html',
    'training-opportunities.html',
    'company-requirements.html',
    'internship-selection.html',
    'application-notifications.html',
    'contact.html',
    'contact-support.html',
    'privacy.html',
  ];

  const MESSAGES = {
    notApplied: 'Choose your training site first. This page opens after OSTA accepts your application.',
    waiting: 'Your application is waiting for OSTA\'s decision. This page opens after it is accepted.',
    rejected: 'Your application was not accepted, so this page is still locked. Please check Application Status or contact OSTA.',
    error: 'We could not check your application status, so this page is locked for now. Please try again later.',
  };

  const fileOf = (href) => {
    const clean = String(href || '').split('#')[0].split('?')[0];
    return (clean.split('/').pop() || 'index.html').toLowerCase();
  };
  const currentFile = fileOf(window.location.pathname);
  const inPages = /\/pages\//.test(window.location.pathname);
  const statusHref = inPages ? 'application-notifications.html' : 'pages/application-notifications.html';

  function addStyles() {
    if (document.getElementById('page-lock-styles')) return;
    const style = document.createElement('style');
    style.id = 'page-lock-styles';
    style.textContent = `
      .sidebar a.locked { opacity: .45; cursor: not-allowed; }
      .sidebar .lock-note { margin: 6px 18px 10px; font-size: 13px; line-height: 1.4; color: #f8d81b; }
      .page-lock-msg { max-width: 640px; margin: 32px auto; padding: 18px; border: 1px solid #dbd9da;
        border-left: 4px solid #f8d81b; border-radius: 10px; font-family: Arial, sans-serif; color: #002856; line-height: 1.5; }
      .page-lock-msg h1 { font-size: 22px; margin: 0 0 8px; }
      .page-lock-msg p { margin: 0 0 8px; }
      .page-lock-msg a { color: #002856; font-weight: bold; }
    `;
    document.head.appendChild(style);
  }

  function lockMenu(note) {
    const sidebar = document.getElementById('sidebar');
    if (!sidebar) return;
    sidebar.querySelectorAll('a[href]').forEach((a) => {
      if (ALLOWED.includes(fileOf(a.getAttribute('href')))) return;
      a.classList.add('locked');
      a.setAttribute('aria-disabled', 'true');
      a.setAttribute('tabindex', '-1');
      a.title = note;
      a.addEventListener('click', (e) => e.preventDefault());
    });
    if (!sidebar.querySelector('.lock-note')) {
      const p = document.createElement('p');
      p.className = 'lock-note';
      p.textContent = 'Some pages open after your application is accepted.';
      const home = sidebar.querySelector('.home-link');
      if (home) home.insertAdjacentElement('afterend', p);
      else sidebar.prepend(p);
    }
  }

  function lockPage(message, decisionNote) {
    if (ALLOWED.includes(currentFile)) return;
    const keep = (el) => el.tagName === 'HEADER' || el.tagName === 'SCRIPT' || el.tagName === 'STYLE'
      || el.id === 'sidebar' || el.id === 'overlay';
    Array.from(document.body.children).forEach((el) => { if (!keep(el)) el.hidden = true; });

    const box = document.createElement('section');
    box.className = 'page-lock-msg';
    box.setAttribute('role', 'status');
    const h = document.createElement('h1');
    h.textContent = 'This page is not open yet';
    const p = document.createElement('p');
    p.textContent = message;
    box.append(h, p);
    if (decisionNote) {
      const n = document.createElement('p');
      n.textContent = 'OSTA\'s note: ' + decisionNote;
      box.append(n);
    }
    const link = document.createElement('a');
    link.href = statusHref;
    link.textContent = 'Go to Application Status';
    box.append(link);

    const header = document.querySelector('body > header');
    if (header) header.insertAdjacentElement('afterend', box);
    else document.body.prepend(box);
  }

  function lock(message, decisionNote) {
    addStyles();
    lockMenu(message);
    lockPage(message, decisionNote);
  }

  async function run() {
    if (typeof SUPABASE_URL === 'undefined' || typeof SUPABASE_ANON_KEY === 'undefined' || !window.supabase) return;
    const db = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

    let user = null;
    try {
      const { data } = await db.auth.getSession();
      user = data && data.session ? data.session.user : null;
    } catch (err) {
      return; // cannot tell who is signed in; the page itself handles sign-in
    }
    if (!user) return;

    try {
      const { data: student, error } = await db
        .from('student')
        .select('student_id, employment_place, employment_preference')
        .eq('user_id', user.id)
        .order('student_id')
        .limit(1)
        .maybeSingle();
      if (error) throw error;
      if (!student) return; // not a student: professors and training sites are not locked
      if (!Number.isInteger(student.student_id) || student.student_id < 1) throw new Error('invalid student_id');

      if (student.employment_place) return; // accepted: final placement assigned

      const { data: apps, error: appError } = await db
        .from('internshipapplication')
        .select('status, decision_note, decided_at')
        .eq('student_id', student.student_id)
        .order('decided_at', { ascending: false, nullsFirst: false })
        .limit(5);
      if (appError) throw appError;

      const list = apps || [];
      if (list.some((a) => a.status === 'Approved')) return; // accepted

      const rejected = list.find((a) => a.status === 'Rejected');
      const pending = list.some((a) => a.status === 'Pending');
      if (pending || (student.employment_preference && !rejected)) {
        lock(MESSAGES.waiting);
      } else if (rejected) {
        lock(MESSAGES.rejected, rejected.decision_note || '');
      } else {
        lock(MESSAGES.notApplied);
      }
    } catch (err) {
      console.error('Page lock error:', err);
      lock(MESSAGES.error);
    }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', run);
  else run();
})();
