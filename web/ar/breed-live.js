// 전면 카메라를 켜고, 추천 견종을 화면 안(얼굴 옆 또는 아래)에 그린다.
const CHANNEL = 'petbefore-breed-live';
const video = document.querySelector('#camera');
const canvas = document.querySelector('#overlay');
const ctx = canvas.getContext('2d');

let targets = [];
let selectedId = '';
let stream = null;
let running = false;
let detector = null;
let faceBox = null;
let faceAt = 0;
let frame = 0;
let lastKind = '';

function post(type, extra = {}) {
  window.parent.postMessage(
    JSON.stringify({ channel: CHANNEL, type, ...extra }),
    window.location.origin,
  );
}

function currentTarget() {
  return (
    targets.find((t) => t.id === selectedId) ||
    targets[0] ||
    null
  );
}

function hexToRgb(hex) {
  const n = parseInt(String(hex || '#C68642').replace('#', ''), 16);
  return { r: (n >> 16) & 255, g: (n >> 8) & 255, b: n & 255 };
}

function drawDog(g, x, y, scale, target, t) {
  const coat = hexToRgb(target.coatHex);
  const size = target.bodySize === 'large' ? 1.18 : target.bodySize === 'small' ? 0.82 : 1;
  const s = scale * size;
  const wag = Math.sin(t / 180) * 0.35;
  const bounce = Math.sin(t / 240) * 6 * size;
  g.save();
  g.translate(x, y + bounce);
  g.scale(s, s);
  // 꼬리
  g.save();
  g.translate(-38, 10);
  g.rotate(-0.8 + wag);
  g.fillStyle = `rgb(${coat.r},${coat.g},${coat.b})`;
  g.beginPath();
  g.ellipse(0, 0, 28, 8, 0, 0, Math.PI * 2);
  g.fill();
  g.restore();
  // 몸
  g.fillStyle = `rgb(${coat.r},${coat.g},${coat.b})`;
  g.beginPath();
  g.ellipse(0, 18, 42, 28, 0, 0, Math.PI * 2);
  g.fill();
  g.fillStyle = '#fff8';
  g.beginPath();
  g.ellipse(8, 24, 16, 12, 0, 0, Math.PI * 2);
  g.fill();
  // 머리
  g.fillStyle = `rgb(${Math.min(255, coat.r + 12)},${Math.min(255, coat.g + 8)},${coat.b})`;
  g.beginPath();
  g.ellipse(28, -18, 26, 24, 0, 0, Math.PI * 2);
  g.fill();
  const ear = target.earStyle || 'fold';
  g.fillStyle = `rgb(${Math.max(0, coat.r - 30)},${Math.max(0, coat.g - 30)},${Math.max(0, coat.b - 20)})`;
  if (ear === 'prick') {
    g.beginPath();
    g.moveTo(12, -28);
    g.lineTo(6, -58);
    g.lineTo(24, -34);
    g.fill();
    g.beginPath();
    g.moveTo(36, -32);
    g.lineTo(48, -56);
    g.lineTo(50, -26);
    g.fill();
  } else if (ear === 'drop') {
    g.beginPath();
    g.ellipse(10, -8, 10, 18, 0.4, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.ellipse(44, -6, 10, 18, -0.3, 0, Math.PI * 2);
    g.fill();
  } else {
    g.beginPath();
    g.ellipse(14, -30, 11, 8, -0.4, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.ellipse(40, -30, 11, 8, 0.4, 0, Math.PI * 2);
    g.fill();
  }
  g.fillStyle = '#1b1b1b';
  g.beginPath();
  g.arc(24, -20, 3.2, 0, Math.PI * 2);
  g.arc(38, -20, 3.2, 0, Math.PI * 2);
  g.fill();
  g.beginPath();
  g.ellipse(31, -10, 5, 3.2, 0, 0, Math.PI * 2);
  g.fill();
  g.restore();
}

async function detectFace() {
  if (!detector || video.readyState < 2) return;
  try {
    const faces = await detector.detect(video);
    if (faces && faces[0]) {
      const box = faces[0].boundingBox;
      faceBox = {
        x: box.x,
        y: box.y,
        w: box.width,
        h: box.height,
      };
      faceAt = performance.now();
    }
  } catch (_) {
    detector = null;
  }
}

function drawFrame(now) {
  if (!running) return;
  requestAnimationFrame(drawFrame);
  const rect = canvas.getBoundingClientRect();
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const w = Math.max(1, Math.round(rect.width * dpr));
  const h = Math.max(1, Math.round(rect.height * dpr));
  if (canvas.width !== w || canvas.height !== h) {
    canvas.width = w;
    canvas.height = h;
  }
  ctx.clearRect(0, 0, w, h);
  const target = currentTarget();
  if (!target || video.readyState < 2) return;
  ctx.save();
  ctx.translate(w, 0);
  ctx.scale(-1, 1);
  const vw = video.videoWidth;
  const vh = video.videoHeight;
  const cover = Math.max(w / vw, h / vh);
  const dw = vw * cover;
  const dh = vh * cover;
  const ox = (w - dw) / 2;
  const oy = (h - dh) / 2;
  let x = w * 0.62;
  let y = h * 0.72;
  let scale = Math.min(w, h) / 280;
  const fresh = faceBox && now - faceAt < 800;
  if (fresh) {
    const fx = ox + faceBox.x * cover;
    const fy = oy + faceBox.y * cover;
    const fw = faceBox.w * cover;
    const fh = faceBox.h * cover;
    x = fx + fw * 0.92;
    y = fy + fh * 0.85;
    scale = Math.max(0.7, fw / 140);
    if (lastKind !== 'tracking') {
      lastKind = 'tracking';
      post('tracking', { id: target.id });
    }
  } else if (lastKind !== 'searching') {
    lastKind = 'searching';
    post('searching', { id: target.id });
  }
  drawDog(ctx, x, y, scale, target, now);
  ctx.restore();
  frame += 1;
  if (frame % 8 === 0) detectFace();
}

async function start(nextTargets, id) {
  stop();
  targets = Array.isArray(nextTargets) ? nextTargets : [];
  selectedId = id || targets[0]?.id || '';
  if (!targets.length) {
    post('error', { code: 'NoTargets' });
    return;
  }
  post('preparing', { id: selectedId });
  try {
    if ('FaceDetector' in window) {
      detector = new window.FaceDetector({ fastMode: true, maxDetectedFaces: 1 });
    }
    stream = await navigator.mediaDevices.getUserMedia({
      audio: false,
      video: { facingMode: 'user', width: { ideal: 1280 } },
    });
    video.srcObject = stream;
    await video.play();
    running = true;
    lastKind = '';
    post('live', { id: selectedId });
    requestAnimationFrame(drawFrame);
  } catch (err) {
    post('error', { code: err?.name || 'Error' });
  }
}

function stop() {
  running = false;
  stream?.getTracks().forEach((t) => t.stop());
  stream = null;
  video.srcObject = null;
  faceBox = null;
  ctx?.clearRect(0, 0, canvas.width, canvas.height);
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
  if (data.type === 'start') start(data.targets, data.selectedId);
  if (data.type === 'select' && data.id) {
    selectedId = data.id;
    post('live', { id: selectedId });
  }
  if (data.type === 'stop') stop();
});

document.addEventListener('visibilitychange', () => {
  if (document.visibilityState === 'hidden') stop();
});

post('ready');
