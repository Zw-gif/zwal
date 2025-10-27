<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>King & Queen Voting — Final</title>
<style>

  :root{
    --bg:#ffffff; --accent:#1e7ed1; --dark:#003a63; --muted:#6b8798;
  }
  *{box-sizing:border-box}
  body{margin:0;font-family:system-ui,Segoe UI,Roboto,Arial;background:linear-gradient(180deg,#f6fbff,#ffffff);color:var(--dark)}
  header{background:var(--accent);color:#fff;padding:14px 12px;text-align:center}
  main{max-width:980px;margin:18px auto;padding:12px}
  .card{background:#fff;border-radius:12px;padding:14px;margin-bottom:14px;box-shadow:0 6px 20px rgba(30,126,209,0.06)}
  h1,h2,h3{margin:6px 0}
  input,select,textarea{width:100%;padding:8px;border-radius:8px;border:1px solid #dbeefc;margin-top:6px}
  button{background:var(--accent);color:#fff;padding:8px 12px;border:0;border-radius:8px;cursor:pointer;font-weight:600}
  button.ghost{background:transparent;border:1px solid rgba(30,126,209,0.12);color:var(--accent)}
  button.danger{background:#d64545}
  .flex{display:flex;gap:10px;align-items:center}
  .right{margin-left:auto}
  .candidate{display:flex;gap:12px;align-items:center;border-radius:10px;padding:10px;border:1px solid #eef7ff;margin-bottom:10px;flex-wrap:wrap}
  .candidate img{width:78px;height:78px;object-fit:cover;border-radius:8px}
  .candidate .meta{flex:1;min-width:160px}
  .small{font-size:13px;color:var(--muted)}
  #publicTimer,#timer{font-weight:700;color:var(--accent);text-align:center;font-size:20px;margin:8px 0}
  .hidden{display:none}
  /* profile popup (bio only) */
  .modal-backdrop{position:fixed;inset:0;background:rgba(2,18,32,0.5);display:none;align-items:center;justify-content:center;padding:18px;z-index:9999}
  .modal{background:#fff;padding:18px;border-radius:10px;max-width:520px;width:100%;box-shadow:0 10px 30px rgba(2,18,32,0.2);position:relative}
  .modal .close{position:absolute;right:12px;top:8px;border:0;background:transparent;font-size:18px;color:var(--muted);cursor:pointer}
  /* responsive */
  @media (max-width:768px){
    .candidate{flex-direction:column;align-items:flex-start}
    .candidate img{width:100%;height:auto}
    .flex{flex-direction:column;align-items:stretch}
  }

</style>
</head>
<body>
<header><h1>King & Queen Voting</h1></header>
<main>

  <!-- Public timer -->
  <div class="card">
    <h3 style="margin:0">Voting Timer</h3>
    <div id="publicTimer">Timer: 00:00</div>
  </div>

  <!-- Admin unlock -->
  <div class="card" id="loginCard">
    <h3 style="margin:0">Admin Unlock</h3>
    <div class="small">Enter admin password to manage candidates & view results.</div>
    <input id="adminPassword" type="password" placeholder="Admin password" />
    <div style="height:8px"></div>
    <button id="btnUnlock">Unlock Admin</button>
  </div>

  <!-- Admin panel -->
  <div class="card hidden" id="adminPanel">
    <div class="flex" style="align-items:flex-start">
      <div style="flex:1">
        <h3 style="margin:0">Admin Panel</h3>
        <div id="timer">Timer: 00:00</div>
        <label class="small">Timer length</label>
        <select id="timerSelect">
          <option value="900">15 minutes</option>
          <option value="1800">30 minutes</option>
        </select>
        <div style="height:8px"></div>
        <div class="flex">
          <button id="btnStart">Start</button>
          <button id="btnPause" class="ghost">Pause</button>
          <button id="btnResume" class="ghost">Resume</button>
          <button id="btnReset" class="ghost">Reset Votes</button>
        </div>
      </div>

      <div style="width:260px">
        <button id="btnLogout" class="ghost right">Logout</button>
        <div class="small" style="margin-top:8px">Admin-only: add / edit / remove candidates below.</div>
      </div>
    </div>

    <hr style="margin:12px 0;border:none;border-top:1px dashed #e6f6ff" />

    <h4 style="margin:4px 0">Add Candidate</h4>
    <label class="small">Contest</label>
    <select id="contestSelect">
      <option value="king">King</option>
      <option value="queen">Queen</option>
    </select>
    <label class="small">Name</label>
    <input id="candidateName" type="text" placeholder="Full name" />
    <label class="small">Bio (will be shown in profile only)</label>
    <textarea id="candidateBio" rows="3" placeholder="Short bio (only visible when user opens Profile)"></textarea>
    <label class="small">Photo (upload from your computer)</label>
    <input id="candidatePhoto" type="file" accept="image/*" />
    <div style="height:8px"></div>
    <button id="btnAddCandidate">Add Candidate</button>
  </div>

  <!-- King list -->
  <div class="card">
    <h2 style="margin:0 0 8px 0">King Candidates</h2>
    <div id="kingList"></div>
  </div>

  <!-- Queen list -->
  <div class="card">
    <h2 style="margin:0 0 8px 0">Queen Candidates</h2>
    <div id="queenList"></div>
  </div>

  <!-- Admin results panel (admin only) -->
  <div class="card hidden" id="adminResults">
    <h3 style="margin:0 0 8px 0">Live Results (Admin)</h3>
    <div id="resultsArea" class="small"></div>
  </div>

  <!-- Winners (auto shown when timer ends) -->
  <div class="card hidden" id="winnerCard">
    <h3 style="margin:0 0 8px 0">Winners</h3>
    <div id="winnerArea" class="small"></div>
  </div>
<!-- Profile Popup -->
<div id="profileModal" class="hidden" style="
  position: fixed; top:0; left:0; width:100%; height:100%;
  background: rgba(0,0,0,0.6); justify-content:center; align-items:center;
">
  <div style="background:white; border-radius:12px; padding:20px; width:90%; max-width:400px; text-align:center; position:relative;">
    <button onclick="closeProfile()" style="position:absolute; top:8px; right:10px; background:#007bff; color:white; border:none; border-radius:6px; padding:4px 8px;">X</button>
    <p id="profileBio" style="font-size:15px;"></p>
  </div>
</div>
</main>

<!-- Profile modal: SHOWS ONLY BIO TEXT (as requested) -->
<div class="modal-backdrop" id="profileBackdrop" aria-hidden="true">
  <div class="modal" role="dialog" aria-modal="true">
    <button class="close" id="closeProfileBtn">✕</button>
    <div id="profileBioText" style="white-space:pre-wrap; line-height:1.4; font-size:15px; color:var(--dark)"></div>
  </div>
</div>

<script>
/* Full client-side voting app
   - Admin password: zwal1234
   - Admin-only add/edit/remove, view results
   - Photo uploads stored as base64 in localStorage
   - Unique voter id stored in localStorage to enforce one vote per contest
   - Timer visible to public; voting disabled when paused or time ended
   - Winner + second displayed when timer ends
   - PROFILE POPUP SHOWS ONLY BIO TEXT (no name/photo)
*/

const ADMIN_PASS = 'zwal1234';
const ls = localStorage;

// --- utilities ---
const $ = (sel, root=document) => root.querySelector(sel);
const $$ = (sel, root=document) => Array.from((root||document).querySelectorAll(sel));
function nowId(){ return Date.now() + Math.floor(Math.random()*999); }

// initialize storage defaults
function initDefaults(){
  if(!ls.getItem('vs_candidates')){
    const sample = {
      king: [
        { id: nowId(), name: 'Min Htet', bio: 'Energetic leader and community volunteer.', photo: '' },
        { id: nowId(), name: 'Aung Kyaw', bio: 'Athlete and team-builder.', photo: '' }
      ],
      queen: [
        { id: nowId(), name: 'Thuzar', bio: 'Talented speaker and volunteer.', photo: '' },
        { id: nowId(), name: 'Mya', bio: 'Great organizer and mentor.', photo: '' }
      ]
    };
    ls.setItem('vs_candidates', JSON.stringify(sample));
  }
  if(!ls.getItem('vs_votes')) ls.setItem('vs_votes', JSON.stringify({ king:{}, queen:{} }));
  if(!ls.getItem('vs_admin_unlocked')) { /* locked by default */ }
  if(!ls.getItem('vs_voter_id')){
    ls.setItem('vs_voter_id', 'voter_' + Date.now() + '_' + Math.floor(Math.random()*10000));
  }
}
initDefaults();

function getCandidates(){ return JSON.parse(ls.getItem('vs_candidates')||'{}'); }
function setCandidates(v){ ls.setItem('vs_candidates', JSON.stringify(v)); }
function getVotes(){ return JSON.parse(ls.getItem('vs_votes')||'{}'); }
function setVotes(v){ ls.setItem('vs_votes', JSON.stringify(v)); }
function isAdminUnlocked(){ return ls.getItem('vs_admin_unlocked') === 'true'; }
function setAdminUnlocked(val){ if(val) ls.setItem('vs_admin_unlocked','true'); else ls.removeItem('vs_admin_unlocked'); }

let timerInterval = null;
let remaining = 0; // seconds
let paused = false;

// --- UI rendering ---
function renderCandidates(){
  const data = getCandidates();
  const admin = isAdminUnlocked();

  function buildList(contest, container){
    container.innerHTML = '';
    (data[contest]||[]).forEach(c=>{
      const div = document.createElement('div');
      div.className = 'candidate';
      // photo (if exists) or initials block
      const photoHtml = c.photo ? `<img src="${c.photo}" alt="">` : `<div style="width:78px;height:78px;border-radius:8px;background:linear-gradient(135deg,var(--accent),#125f9d);display:flex;align-items:center;justify-content:center;color:white;font-weight:700">${c.name.split(' ').map(n=>n[0]).slice(0,2).join('')}</div>`;
      // For users: show Profile & Vote buttons. For admin: show Edit & Remove buttons (no vote visible)
      const actions = admin
        ? `<div><button class="ghost" data-edit="${contest}|${c.id}">Edit</button> <button class="ghost" data-remove="${contest}|${c.id}">Remove</button></div>`
        : `<div><button class="ghost" data-profile="${contest}|${c.id}">Profile</button> <button class="btnVote" data-vote="${contest}|${c.id}">Vote</button></div>`;

      div.innerHTML = `
        ${photoHtml}
        <div class="meta">
          <h3 style="margin:0">${escapeHtml(c.name)}</h3>
          <div class="small" style="margin-top:6px;color:var(--muted)">${admin ? 'Admin controls available' : ''}</div>
        </div>
        ${actions}
      `;
      container.appendChild(div);
    });
  }

  buildList('king', $('#kingList'));
  buildList('queen', $('#queenList'));

  // wire up buttons
  $$('#kingList [data-profile], #queenList [data-profile]').forEach(btn=>{
    btn.addEventListener('click', e=>{
      const [contest,id] = btn.getAttribute('data-profile').split('|');
      openProfileBio(contest, id);
    });
  });
  $$('#kingList [data-vote], #queenList [data-vote]').forEach(btn=>{
    btn.addEventListener('click', e=>{
      const [contest,id] = btn.getAttribute('data-vote').split('|');
      attemptVote(contest, id);
    });
  });
  $$('#kingList [data-edit], #queenList [data-edit]').forEach(btn=>{
    btn.addEventListener('click', e=>{
      const [contest,id] = btn.getAttribute('data-edit').split('|');
      openEditCandidate(contest, id);
    });
  });
  $$('#kingList [data-remove], #queenList [data-remove]').forEach(btn=>{
    btn.addEventListener('click', e=>{
      const [contest,id] = btn.getAttribute('data-remove').split('|');
      removeCandidate(contest, id);
    });
  });

  updateAdminResults();
}

function updateAdminResults(){
  if(!isAdminUnlocked()){
    $('#adminResults').classList.add('hidden');
    return;
  }
  $('#adminResults').classList.remove('hidden');
  const candidates = getCandidates();
  const votes = getVotes();
  let html = '';
  ['king','queen'].forEach(contest=>{
    html += `<h4 style="margin:8px 0 4px 0">${contest.toUpperCase()}</h4>`;
    const tally = {};
    (candidates[contest]||[]).forEach(c => tally[c.id] = 0);
    Object.values(votes[contest]||{}).forEach(cid => { if(tally[cid]!==undefined) tally[cid]++; });
    (candidates[contest]||[]).forEach(c => {
      html += `${escapeHtml(c.name)}: ${tally[c.id]||0} votes<br>`;
    });
  });
  $('#resultsArea').innerHTML = html;
}

function escapeHtml(str=''){ return String(str).replace(/[&<>"']/g, s => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":"&#39;"}[s])); }

// --- profile modal (BIO ONLY) ---
function openProfileBio(contest, id){
  const candidates = getCandidates();
  const cand = (candidates[contest]||[]).find(x => String(x.id) === String(id));
  const bio = cand ? (cand.bio || 'No bio available.') : 'No bio available.';
  $('#profileBioText').textContent = bio;
  $('#profileBackdrop').style.display = 'flex';
  $('#profileBackdrop').setAttribute('aria-hidden','false');
}
$('#closeProfileBtn').addEventListener('click', ()=>{ $('#profileBackdrop').style.display='none'; $('#profileBackdrop').setAttribute('aria-hidden','true'); });
document.addEventListener('keydown', (e)=>{ if(e.key === 'Escape') { $('#profileBackdrop').style.display='none'; $('#profileBackdrop').setAttribute('aria-hidden','true'); } });

// --- voting logic ---
function getVoterId(){ return ls.getItem('vs_voter_id') || (function(){ const id='voter_'+Date.now()+'_'+Math.floor(Math.random()*10000); ls.setItem('vs_voter_id', id); return id; })(); }

function attemptVote(contest, id){
  // enforce timer
  if(remaining <= 0){ alert('Voting has ended'); return; }
  if(paused){ alert('Voting is paused'); return; }

  const votes = getVotes();
  votes[contest] = votes[contest] || {};
  const vid = getVoterId();
  if(votes[contest][vid]){ alert('You already voted in this contest'); return; }
  votes[contest][vid] = id;
  setVotes(votes);
  alert('Vote recorded — thank you!');
  renderCandidates();
}

// --- admin controls ---
$('#btnUnlock').addEventListener('click', ()=>{
  const p = $('#adminPassword').value || '';
  if(p === ADMIN_PASS){
    setAdminUnlocked(true);
    $('#adminPanel').classList.remove('hidden');
    $('#loginCard').classList.add('hidden');
    renderCandidates();
  } else {
    alert('Wrong password');
  }
});
$('#btnLogout').addEventListener('click', ()=>{
  setAdminUnlocked(false);
  $('#adminPanel').classList.add('hidden');
  $('#loginCard').classList.remove('hidden');
  $('#adminResults').classList.add('hidden');
  renderCandidates();
});

// add candidate with file upload -> base64
$('#btnAddCandidate').addEventListener('click', ()=>{
  const name = $('#candidateName').value.trim();
  const bio  = $('#candidateBio').value.trim();
  const file = $('#candidatePhoto').files && $('#candidatePhoto').files[0];
  const contest = $('#contestSelect').value;
  if(!name){ alert('Enter candidate name'); return; }
  const all = getCandidates(); all[contest] = all[contest] || [];
  if(file){
    const reader = new FileReader();
    reader.onload = (e) => {
      all[contest].push({ id: nowId(), name, bio, photo: e.target.result });
      setCandidates(all); renderCandidates();
    };
    reader.readAsDataURL(file);
  } else {
    all[contest].push({ id: nowId(), name, bio, photo: '' });
    setCandidates(all); renderCandidates();
  }
  $('#candidateName').value=''; $('#candidateBio').value=''; $('#candidatePhoto').value='';
});

// edit candidate (opens prompt for name & bio; photo edit via URL/prompt optional)
function openEditCandidate(contest, id){
  const all = getCandidates();
  const cand = (all[contest]||[]).find(x=>String(x.id)===String(id));
  if(!cand) return;
  const newName = prompt('Edit name', cand.name);
  if(!newName) return;
  const newBio = prompt('Edit bio', cand.bio || '');
  if(newBio === null) return;
  // optionally allow replacing photo by entering a data URL or leaving blank to keep
  const changePhoto = confirm('Do you want to replace the photo? (Cancel to keep current)');
  if(changePhoto){
    const newPhotoInput = prompt('Paste image URL or leave blank to clear (base64 also allowed):', cand.photo||'');
    if(newPhotoInput !== null) cand.photo = newPhotoInput;
  }
  cand.name = newName;
  cand.bio = newBio;
  setCandidates(all);
  renderCandidates();
}

function removeCandidate(contest, id){
  if(!confirm('Remove candidate? This will also remove any votes for them.')) return;
  const all = getCandidates(); all[contest] = (all[contest]||[]).filter(x => String(x.id) !== String(id));
  setCandidates(all);
  // remove votes referencing candidate
  const votes = getVotes();
  Object.keys(votes[contest]||{}).forEach(voter => {
    if(String(votes[contest][voter]) === String(id)) delete votes[contest][voter];
  });
  setVotes(votes);
  renderCandidates();
}

// --- timer logic ---
function updateTimerDisplays(){
  const m = Math.floor(Math.max(0,remaining)/60).toString().padStart(2,'0');
  const s = Math.floor(Math.max(0,remaining)`).toString().padStart(2,'0');
  $('#timer').textContent = `Timer: ${m}:${s}`;
  $('#publicTimer').textContent = `Timer: ${m}:${s}`;
}

function startTimer(){
  // selected values are seconds (900 or 1800)
  remaining = parseInt($('#timerSelect').value, 10);
  paused = false;
  updateTimerDisplays();
  if(timerInterval) clearInterval(timerInterval);
  timerInterval = setInterval(()=>{
    if(paused) return;
    remaining--;
    updateTimerDisplays();
    if(remaining <= 0){
      clearInterval(timerInterval);
      updateTimerDisplays();
      alert('Voting time finished — winners will be shown.');
      showWinners();
    }
  }, 1000);
}
$('#btnStart').addEventListener('click', startTimer);
$('#btnPause').addEventListener('click', ()=>{ paused = true; updateTimerDisplays(); });
$('#btnResume').addEventListener('click', ()=>{ paused = false; updateTimerDisplays(); });
$('#btnReset').addEventListener('click', ()=>{
  if(!confirm('Reset votes? This clears all votes in this browser.')) return;
  ls.removeItem('vs_votes');
  setVotes({ king:{}, queen:{} });
  remaining = 0; paused = false; if(timerInterval) clearInterval(timerInterval);
  updateTimerDisplays();
  renderCandidates();
});

// winners: winner and second place
function showWinners(){
  const candidates = getCandidates();
  const votes = getVotes();
  let html = '';
  ['king','queen'].forEach(contest=>{
    const list = candidates[contest] || [];
    const tally = {};
    list.forEach(c => tally[c.id] = 0);
    Object.values(votes[contest]||{}).forEach(id => { if(tally[id] !== undefined) tally[id]++; });
    const sorted = list.slice().sort((a,b) => (tally[b.id]||0) - (tally[a.id]||0));
    html += `<h4 style="margin:8px 0 6px 0">${contest.toUpperCase()}</h4>`;
    if(sorted.length === 0){ html += 'No candidates.<br>'; return; }
    html += `Winner: ${escapeHtml(sorted[0].name)} (${tally[sorted[0].id]||0} votes)<br>`;
    if(sorted.length > 1) html += `Second: ${escapeHtml(sorted[1].name)} (${tally[sorted[1].id]||0} votes)<br>`;
    else html += 'Second: N/A<br>';
  });
  $('#winnerArea').innerHTML = html;
  $('#winnerCard').classList.remove('hidden');
  // also reveal admin results if admin unlocked
  if(isAdminUnlocked()) updateAdminResults();
}

// --- startup & wiring ---
function renderCandidates(){
  renderCandidates = renderCandidates; // keep function name for readability
  renderCandidatesInner();
}
function renderCandidatesInner(){ renderCandidates = renderCandidatesInner; renderCandidatesInternal(); }
function renderCandidatesInternal(){ renderCandidatesInternal = renderCandidatesInternal; /* noop */ }

// simpler: call renderCandidatesInternal implementation directly:
function renderCandidatesInternal(){
  // actual implementation kept in renderCandidates() earlier: call it
  const data = getCandidates();
  const admin = isAdminUnlocked();

  // build lists
  function build(contest, containerId){
    const container = $(containerId);
    container.innerHTML = '';
    (data[contest]||[]).forEach(c=>{
      const el = document.createElement('div');
      el.className = 'candidate';
      const photoHtml = c.photo ? `<img src="${c.photo}" alt="">` : `<div style="width:78px;height:78px;border-radius:8px;background:linear-gradient(135deg,var(--accent),#125f9d);display:flex;align-items:center;justify-content:center;color:white;font-weight:700">${c.name.split(' ').map(n=>n[0]).slice(0,2).join('')}</div>`;
      const actions = admin
        ? `<div><button class="ghost" data-edit="${contest}|${c.id}">Edit</button> <button class="ghost" data-remove="${contest}|${c.id}">Remove</button></div>`
        : `<div><button class="ghost" data-profile="${contest}|${c.id}">Profile</button> <button class="btnVote" data-vote="${contest}|${c.id}">Vote</button></div>`;
      el.innerHTML = `${photoHtml}<div class="meta"><h3 style="margin:0">${escapeHtml(c.name)}</h3></div>${actions}`;
      container.appendChild(el);
    });
  }

  build('king', '#kingList');
  build('queen', '#queenList');

  // events - profile
  $$('[data-profile]').forEach(btn => {
    btn.onclick = () => {
      const [contest,id] = btn.getAttribute('data-profile').split('|');
      openProfileBio(contest, id);
    };
  });
  // events - vote
  $$('[data-vote]').forEach(btn => {
    btn.onclick = () => {
      const [contest,id] = btn.getAttribute('data-vote').split('|');
      attemptVote(contest, id);
    };
  });
  // admin edit/remove
  $$('[data-edit]').forEach(btn => {
    btn.onclick = () => {
      const [contest,id] = btn.getAttribute('data-edit').split('|');
      openEditCandidate(contest, id);
    };
  });
  $$('[data-remove]').forEach(btn => {
    btn.onclick = () => {
      const [contest,id] = btn.getAttribute('data-remove').split('|');
      removeCandidate(contest, id);
    };
  });

  updateAdminResults();
  // Hide/show admin panel sections
  if(isAdminUnlocked()){
    $('#adminPanel').classList.remove('hidden');
    $('#loginCard').classList.add('hidden');
  } else {
    $('#adminPanel').classList.add('hidden');
    $('#loginCard').classList.remove('hidden');
    $('#adminResults').classList.add('hidden');
  }
}

// call the explicit implementation
renderCandidatesInternal();

// initial timer display
updateTimerDisplays();

// allow modal click outside to close
$('#profileBackdrop').addEventListener('click', (e)=>{ if(e.target === $('#profileBackdrop')){ $('#profileBackdrop').style.display='none'; $('#profileBackdrop').setAttribute('aria-hidden','true'); } });

// storage listener to update if other tab changed data
window.addEventListener('storage', (e)=>{
  if(['vs_candidates','vs_votes','vs_admin_unlocked'].includes(e.key)) renderCandidatesInternal();
});

</script>
</body>
</html>
