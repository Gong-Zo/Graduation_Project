// 추천 견종 사진을 QR 없이 지문으로 찾는다. 마사회 입간판처럼 그림을 비춘다.
const CHANNEL = 'petbefore-breed-ar';
const video = document.querySelector('#camera');
const work = document.querySelector('#work');
const ctx = work.getContext('2d', { willReadFrequently: true });

let targets = [];
let hashes = [];
let stream = null;
let running = false;
let foundId = '';
let lostAt = 0;
let frame = 0;

function post(type, extra = {}) {
  window.parent.postMessage(
    JSON.stringify({ channel: CHANNEL, type, ...extra }),
    window.location.origin,
  );
}

function dHashFromImageData(data, width, height) {
  const cols = 9;
  const rows = 8;
  const gray = [];
  for (let y = 0; y < rows; y += 1) {
    for (let x = 0; x < cols; x += 1) {
      const px = Math.min(width - 1, Math.floor(((x + 0.5) * width) / cols));
      const py = Math.min(height - 1, Math.floor(((y + 0.5) * height) / rows));
      const i = (py * width + px) * 4;
      gray.push(data[i] * 0.299 + data[i + 1] * 0.587 + data[i + 2] * 0.114);
    }
  }
  let bits = 0n;
  for (let y = 0; y < rows; y += 1) {
    for (let x = 0; x < cols - 1; x += 1) {
      const i = y * cols + x;
      if (gray[i] > gray[i + 1]) bits |= 1n << BigInt(y * 8 + x);
    }
  }
  return bits;
}

function hamming(a, b) {
  let x = a ^ b;
  let n = 0;
  while (x) {
    x &= x - 1n;
    n += 1;
  }
  return n;
}

async function hashUrl(url) {
  const img = new Image();
  img.crossOrigin = 'anonymous';
  img.src = url;
  await img.decode();
  const size = 72;
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const g = c.getContext('2d', { willReadFrequently: true });
  g.drawImage(img, 0, 0, size, size);
  return dHashFromImageData(g.getImageData(0, 0, size, size).data, size, size);
}

async function prepareHashes() {
  hashes = [];
  for (const target of targets) {
    for (const url of target.photoUrls || []) {
      try {
        hashes.push({ id: target.id, bits: await hashUrl(url) });
      } catch (_) {
        // CORS로 지문을 못 만들면 QR만으로 찾는다.
      }
    }
  }
}

function matchQr(text) {
  const raw = (text || '').trim();
  const hit = targets.find(
    (t) => t.qrPayload === raw || raw.endsWith(t.qrPayload),
  );
  return hit?.id || '';
}

function matchHash() {
  if (!hashes.length) return '';
  const w = work.width;
  const h = work.height;
  const x = Math.floor(w * 0.18);
  const y = Math.floor(h * 0.18);
  const cw = Math.max(2, Math.floor(w * 0.64));
  const ch = Math.max(2, Math.floor(h * 0.64));
  const bits = dHashFromImageData(
    ctx.getImageData(x, y, cw, ch).data,
    cw,
    ch,
  );
  let best = '';
  let bestDist = 65;
  let second = 65;
  for (const item of hashes) {
    const d = hamming(bits, item.bits);
    if (d < bestDist) {
      second = bestDist;
      bestDist = d;
      best = item.id;
    } else if (d < second) {
      second = d;
    }
  }
  // 비슷한 강아지 사진끼리 섞이지 않게 간격이 있을 때만 인정한다.
  if (bestDist <= 14 && second - bestDist >= 3) return best;
  return '';
}

function speak(target) {
  if (!window.speechSynthesis || !target) return;
  window.speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(target.introText);
  u.lang = 'ko-KR';
  u.rate = 1;
  window.speechSynthesis.speak(u);
}

function tick() {
  if (!running) return;
  requestAnimationFrame(tick);
  if (!video.videoWidth) return;
  frame += 1;
  // 그림 지문을 먼저 보고, 있으면 QR은 보조로만 쓴다.
  work.width = 320;
  work.height = 240;
  ctx.save();
  ctx.translate(work.width, 0);
  ctx.scale(-1, 1);
  ctx.drawImage(video, 0, 0, work.width, work.height);
  ctx.restore();
  let id = '';
  if (frame % 4 === 0) id = matchHash();
  if (!id && window.jsQR) {
    const pixels = ctx.getImageData(0, 0, work.width, work.height);
    const qr = window.jsQR(pixels.data, pixels.width, pixels.height, {
      inversionAttempts: 'dontInvert',
    });
    if (qr?.data) id = matchQr(qr.data);
  }
  const now = performance.now();
  if (id) {
    lostAt = 0;
    if (id !== foundId) {
      foundId = id;
      const target = targets.find((t) => t.id === id);
      post('found', { id });
      speak(target);
    }
    return;
  }
  if (foundId) {
    if (!lostAt) lostAt = now;
    if (now - lostAt > 700) {
      post('lost', { id: foundId });
      foundId = '';
      window.speechSynthesis?.cancel();
    }
  }
}

async function start(nextTargets) {
  stop();
  targets = Array.isArray(nextTargets) ? nextTargets : [];
  if (!targets.length) {
    post('error', { code: 'NoTargets' });
    return;
  }
  post('preparing');
  try {
    stream = await navigator.mediaDevices.getUserMedia({
      audio: false,
      video: { facingMode: { ideal: 'environment' }, width: { ideal: 1280 } },
    });
    video.srcObject = stream;
    await video.play();
    await prepareHashes();
    running = true;
    post('scanning');
    tick();
  } catch (err) {
    post('error', { code: err?.name || 'Error' });
  }
}

function stop() {
  running = false;
  foundId = '';
  lostAt = 0;
  window.speechSynthesis?.cancel();
  stream?.getTracks().forEach((t) => t.stop());
  stream = null;
  video.srcObject = null;
}

window.addEventListener('message', (event) => {
  if (event.origin !== window.location.origin) return;
  let data = event.data;
  if (typeof data === 'string') {
    try {
      data = JSON.parse(data);
    } catch {
      return;
    }
  }
  if (!data || data.channel !== CHANNEL) return;
  if (data.type === 'start') start(data.targets);
  if (data.type === 'stop') stop();
});

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'hidden') stop();
});

post('ready');
