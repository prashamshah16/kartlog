const form = document.querySelector("#login-form");

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const email = document.querySelector("#email").value; 
  const password = document.querySelector("#password").value;

  const res = await fetch("/login", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email, password }),
  });

  if (!res.ok) {
    document.querySelector('#message').textContent = "Login failed";
    return;
  }

  const data = await res.json();
  localStorage.setItem("token", data.access_token);
  document.querySelector("#who").textContent = email;
  document.querySelector("#login-box").hidden = true;
  document.querySelector("#user-box").hidden = false;
});

document.querySelector("#logout").addEventListener("click", () => {
    localStorage.removeItem("token");
    document.querySelector("#who").textContent = "";
    document.querySelector("#user-box").hidden = true;
    document.querySelector("#login-box").hidden = false;
});

async function checkLogin() {
    const token = localStorage.getItem("token");
    if (!token) return;

    const res = await fetch("/me",{
        headers: { Authorization: `Bearer ${token}`},
    });
    if (!res.ok) {
        localStorage.removeItem("token");
        return;
    } 
    
    const me = await res.json();
    document.querySelector("#who").textContent = `driver #${me.id} (${me.role})`;
    document.querySelector("#login-box").hidden = true;
    document.querySelector("#user-box").hidden = false;
}

checkLogin();

function formatTime(ms) {
    const minutes = Math.floor(ms/ 60000);
    const seconds = Math.floor((ms % 60000) / 1000);
    const millis = ms % 1000;
    return `${minutes}:${String(seconds).padStart(2, "0")}.${String(millis).padStart(3, "0")}`;
}

async function loadTracks() {
  const res = await fetch("/tracks");
  const tracks = await res.json();
  const select = document.querySelector("#track");
  select.innerHTML = tracks
    .map(t => `<option value="${t.id}">${t.name}</option>`)
    .join("");
  if (select.value){
    await loadLeaderboard(select.value);
  }
}

async function loadLeaderboard(trackId) {
  const res = await fetch(`/leaderboard/${trackId}`);
  const rows = await res.json();
  document.querySelector("#board").innerHTML = rows
    .map((r, i) => `<tr><td>${i + 1}</td><td>${r.driver_name}</td><td>${formatTime(r.best_lap_time_ms)}</td></tr>`)
    .join("");
}

document.querySelector("#track").addEventListener("change", (e) => {
  loadLeaderboard(e.target.value);
});
loadTracks();

document.querySelector("#lap-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const body = {
    session_id: Number(document.querySelector("#session").value),
    lap_number: Number(document.querySelector("#lapno").value),
    time_ms: Math.round(Number(document.querySelector("#time").value) * 1000),
  };

  const token = localStorage.getItem("token");
  const res = await fetch("/laps", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });

  const msg = document.querySelector("#message");
  if (!res.ok) {
    const err = await res.json();
    const text = Array.isArray(err.detail)
        ? err.detail.map(d => d.msg).join(", ")
        : err.detail;
    msg.textContent = `Error ${res.status}: ${text}`;
    return;
  }

  msg.textContent = "Lap added ✅";
  await loadLeaderboard(document.querySelector("#track").value);
});