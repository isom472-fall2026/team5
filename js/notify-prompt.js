/*
 * js/notify-prompt.js — Story #41: prompt for notification permissions.
 * Loaded by js/sidebar.js on every page.
 *
 * - Shown once to a signed-in student, the first time they open the platform
 *   in this browser, while the browser has not been asked yet.
 * - "Allow" asks the browser for permission; "Not now" hides the prompt.
 * - The browser remembers the choice, so the prompt does not appear again.
 *   The student can change it later from the lock icon next to the address.
 */
(function () {
  const KEY = 'osta-notify-asked';

  function asked() {
    try { return localStorage.getItem(KEY) === '1'; } catch (e) { return false; }
  }
  function remember() {
    try { localStorage.setItem(KEY, '1'); } catch (e) { /* private window: ask again next time */ }
  }

  function addStyles() {
    const style = document.createElement('style');
    style.textContent = `
      .notify-prompt { position: fixed; right: 16px; bottom: 16px; z-index: 30; max-width: 360px;
        background: #ffffff; color: #002856; border: 1px solid #dbd9da; border-left: 4px solid #002856;
        border-radius: 10px; padding: 16px; box-shadow: 0 6px 20px rgba(0,40,86,.18);
        font-family: Arial, sans-serif; line-height: 1.45; }
      .notify-prompt h2 { font-size: 16px; margin: 0 0 6px; }
      .notify-prompt p { margin: 0 0 12px; font-size: 14px; color: #33415c; }
      .notify-prompt .row { display: flex; gap: 8px; flex-wrap: wrap; }
      .notify-prompt button { border: 0; border-radius: 8px; padding: 9px 14px; font: inherit; font-weight: bold; cursor: pointer; }
      .notify-prompt .yes { background: #002856; color: #ffffff; }
      .notify-prompt .no { background: #eef2f8; color: #002856; }
      .notify-prompt .msg { margin: 10px 0 0; font-size: 13px; }
      @media (max-width: 600px) { .notify-prompt { left: 16px; right: 16px; max-width: none; } }
    `;
    document.head.appendChild(style);
  }

  function show() {
    addStyles();
    const box = document.createElement('section');
    box.className = 'notify-prompt';
    box.setAttribute('role', 'dialog');
    box.setAttribute('aria-labelledby', 'notify-title');
    box.innerHTML = `
      <h2 id="notify-title">Turn on notifications?</h2>
      <p>Get an alert when OSTA decides on your application or posts a new announcement.</p>
      <div class="row">
        <button type="button" class="yes">Allow</button>
        <button type="button" class="no">Not now</button>
      </div>
      <p class="msg" role="status" hidden></p>`;
    document.body.appendChild(box);

    const msg = box.querySelector('.msg');
    const close = (text) => {
      remember();
      box.querySelector('.row').hidden = true;
      msg.textContent = text;
      msg.hidden = false;
      setTimeout(() => box.remove(), 3500);
    };

    box.querySelector('.no').addEventListener('click', () => {
      close('No problem. You can turn notifications on later from the lock icon next to the address.');
    });
    box.querySelector('.yes').addEventListener('click', async () => {
      try {
        const result = await Notification.requestPermission();
        if (result === 'granted') {
          close('Notifications are on.');
          try { new Notification('OSTA Field Training', { body: 'Notifications are on. We will let you know about updates.' }); } catch (e) { /* some browsers only allow this from a service worker */ }
        } else {
          close('Notifications are off. You can change this later from the lock icon next to the address.');
        }
      } catch (err) {
        console.error('Notification permission error:', err);
        close('Your browser could not turn on notifications. Please try again later.');
      }
    });
  }

  async function run() {
    if (!('Notification' in window)) return;          // browser does not support notifications
    if (Notification.permission !== 'default') return; // already allowed or blocked
    if (asked()) return;                               // student chose "Not now" before
    if (typeof SUPABASE_URL === 'undefined' || typeof SUPABASE_ANON_KEY === 'undefined' || !window.supabase) return;

    try {
      const db = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
      const { data } = await db.auth.getSession();
      const user = data && data.session ? data.session.user : null;
      if (!user) return;
      const { data: student, error } = await db.from('student').select('student_id').eq('user_id', user.id).limit(1).maybeSingle();
      if (error || !student) return; // only students are asked
      show();
    } catch (err) {
      console.error('Notification prompt error:', err);
    }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', run);
  else run();
})();
