// ====== ISI DI SINI ======
const SUPABASE_URL = 'https://bcsoxrkzwdjvyfkmnisa.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_vSlxaCcVR-S7qb3U8udOtw_EgaxVWDp';
// =========================

const sb = supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
const $ = id => document.getElementById(id);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const today = () => new Date().toLocaleDateString('sv', { timeZone: 'Asia/Jakarta' });
const fmtTime = t => t ? new Date(t).toLocaleTimeString('id-ID', { timeZone: 'Asia/Jakarta', hour: '2-digit', minute: '2-digit' }) : '-';
const fmtDate = d => new Date(d + 'T00:00:00').toLocaleDateString('id-ID', { day: '2-digit', month: 'short', year: 'numeric' });
const pubUrl = p => p ? sb.storage.from('attendance').getPublicUrl(p).data.publicUrl : '';
const logout = async () => { await sb.auth.signOut(); location.href = 'index.html'; };

// Rumus Haversine (meter)
function haversine(lat1, lon1, lat2, lon2) {
  const R = 6371000, r = x => x * Math.PI / 180;
  const a = Math.sin(r(lat2 - lat1) / 2) ** 2 + Math.cos(r(lat1)) * Math.cos(r(lat2)) * Math.sin(r(lon2 - lon1) / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(a));
}

// Proteksi halaman berdasarkan role
async function guard(role) {
  const { data: { session } } = await sb.auth.getSession();
  if (!session) { location.href = 'index.html'; return null; }
  const { data: p, error } = await sb.from('profiles').select('*').eq('id', session.user.id).maybeSingle();
  if (!p) { alert('Profil tidak terbaca: ' + (error ? error.message : 'baris tidak ada atau diblokir RLS')); await sb.auth.signOut(); location.href = 'index.html'; return null; }
  if (p.role !== role) { location.href = p.role === 'admin' ? 'admin.html' : 'user.html'; return null; }
  return p;
}

// Selfie langsung dari kamera depan (tanpa galeri) + kompres via Canvas
function selfie() {
  return new Promise(async (res, rej) => {
    let st;
    try { st = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'user' }, audio: false }); }
    catch (e) { return rej(new Error('Kamera tidak dapat diakses. Izinkan akses kamera & gunakan HTTPS.')); }
    const m = document.createElement('div');
    m.className = 'fixed inset-0 bg-black z-50 flex flex-col items-center justify-center p-4 gap-4';
    m.innerHTML = '<video autoplay playsinline muted class="w-full max-w-sm rounded-xl" style="transform:scaleX(-1)"></video><div class="flex gap-3"><button id="sc" class="bg-blue-600 text-white px-6 py-3 rounded-full font-semibold">📸 Ambil Foto</button><button id="sx" class="bg-gray-600 text-white px-6 py-3 rounded-full">Batal</button></div>';
    document.body.appendChild(m);
    const v = m.querySelector('video'); v.srcObject = st;
    const end = () => { st.getTracks().forEach(t => t.stop()); m.remove(); };
    m.querySelector('#sx').onclick = () => { end(); rej(new Error('Pengambilan foto dibatalkan')); };
    m.querySelector('#sc').onclick = () => {
      if (!v.videoWidth) return;
      const w = 480, h = Math.round(w * v.videoHeight / v.videoWidth);
      const c = document.createElement('canvas'); c.width = w; c.height = h;
      c.getContext('2d').drawImage(v, 0, 0, w, h);
      end(); c.toBlob(b => res(b), 'image/jpeg', 0.6);
    };
  });
}
