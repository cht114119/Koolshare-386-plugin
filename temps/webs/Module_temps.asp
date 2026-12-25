<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>温度监控</title>
<style>
  html, body { margin: 0; padding: 0; background: #14181f; color: #dbe4ee; font-family: -apple-system, "PingFang SC", "Microsoft YaHei", sans-serif; }
  .wrap { max-width: 980px; margin: 0 auto; padding: 18px 16px 40px; }
  h1 { font-size: 20px; margin: 6px 0 4px; font-weight: 600; }
  .sub { color: #8b97a7; font-size: 12px; margin-bottom: 14px; }
  #live { display: flex; gap: 12px; flex-wrap: wrap; margin-bottom: 14px; }
  .card { flex: 1 1 150px; background: #1c232d; border: 1px solid #2a3442; border-radius: 10px; padding: 12px 14px; }
  .card .lbl { color: #8b97a7; font-size: 12px; margin-bottom: 6px; }
  .card .val { font-size: 30px; font-weight: 600; line-height: 1.1; }
  .card .val small { font-size: 13px; font-weight: 400; margin-left: 3px; color: #8b97a7; }
  .card .val.small { font-size: 16px; font-weight: 400; padding-top: 8px; }
  .muted { color: #8b97a7; }
  .panel { background: #1c232d; border: 1px solid #2a3442; border-radius: 10px; padding: 12px 14px 8px; }
  .toolbar { display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px; margin-bottom: 6px; }
  #ranges button { background: #232c38; color: #c7d2df; border: 1px solid #33404f; border-radius: 6px; padding: 5px 10px; margin-right: 6px; font-size: 12px; cursor: pointer; }
  #ranges button.on { background: #2f6fb3; border-color: #3f86d1; color: #fff; }
  #stats { display: flex; flex-direction: column; gap: 3px; font-size: 12px; color: #a9b6c6; margin: 6px 0 2px; }
  .stat .dot { display: inline-block; width: 8px; height: 8px; border-radius: 50%; margin-right: 6px; }
  .stat em { font-style: normal; color: #e6edf5; }
  #chartWrap { width: 100%; margin-top: 4px; }
  canvas { display: block; }
  #err { color: #ff8a80; font-size: 12px; min-height: 16px; margin-top: 6px; }
  .foot { color: #6f7c8c; font-size: 12px; margin-top: 10px; line-height: 1.7; }
</style>
</head>
<body>
<div class="wrap">
  <h1>温度监控 <a href="/Module_Softcenter.asp" style="float:right;font-size:12px;font-weight:400;color:#7fb3e6;text-decoration:none;">← 返回软件中心</a></h1>
  <div class="sub">CPU 来自 /sys/class/thermal/thermal_zone0，WiFi 来自 wl phy_tempsense（换算为 °C）；每 10 秒采样一次，历史保存在内存中（最多 7 天，路由器重启后清空）。</div>
  <div id="live"><div class="muted">加载中…</div></div>
  <div class="panel">
    <div class="toolbar"><div id="ranges"></div></div>
    <div id="stats"></div>
    <div id="chartWrap"><canvas id="chart"></canvas></div>
    <div id="err"></div>
  </div>
  <div class="foot">
    数据文件：/tmp/temps_history.csv（内存，7 天滚动）。曲线每 10 秒自动刷新；鼠标移到图上可看具体时间点的数值。
  </div>
</div>
<script>
// 温度监控页面（独立页面，不依赖路由器其它 JS）
// 数据来源：/_api/ -> temps_status.sh（备用：/Module_temps_data.asp -> /tmp/temps_history.csv）
(function () {
  var RANGES = [
    { label: '30分钟', sec: 1800 },
    { label: '1小时', sec: 3600 },
    { label: '6小时', sec: 21600 },
    { label: '24小时', sec: 86400 },
    { label: '3天', sec: 259200 },
    { label: '7天', sec: 604800 }
  ];
  var SERIES = [
    { key: 'cpu', name: 'CPU', color: '#ff7043' },
    { key: 'w6', name: 'WiFi 2.4G', color: '#4fc3f7' },
    { key: 'w7', name: 'WiFi 5G', color: '#81c784' }
  ];
  var raw = [];
  var rangeIdx = 1;
  var hoverIdx = -1;

  var $ = function (id) { return document.getElementById(id); };

  function parseCSV(text) {
    var out = [];
    var lines = text.split(/\r?\n/);
    for (var i = 0; i < lines.length; i++) {
      var ln = lines[i].trim();
      if (!ln || ln.charAt(0) === 't') continue;
      var p = ln.split(',');
      if (p.length < 4) continue;
      var t = Number(p[0]);
      if (!t) continue;
      var cpu = p[1] === '' ? null : Number(p[1]);
      var w6 = p[2] === '' ? null : Number(p[2]);
      var w7 = p[3] === '' ? null : Number(p[3]);
      out.push({ t: t * 1000, cpu: isFinite(cpu) ? cpu : null, w6: isFinite(w6) ? w6 : null, w7: isFinite(w7) ? w7 : null });
    }
    return out;
  }

  function fmtTime(ms, withDate) {
    var d = new Date(ms);
    var hh = ('0' + d.getHours()).slice(-2), mm = ('0' + d.getMinutes()).slice(-2);
    if (!withDate) return hh + ':' + mm;
    return ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2) + ' ' + hh + ':' + mm;
  }

  function sliceRange() {
    var now = Date.now();
    var from = now - RANGES[rangeIdx].sec * 1000;
    var arr = [];
    for (var i = 0; i < raw.length; i++) if (raw[i].t >= from) arr.push(raw[i]);
    return arr;
  }

  function bucket(arr, maxPts) {
    if (arr.length <= maxPts) return arr;
    var step = arr.length / maxPts, out = [];
    for (var i = 0; i < arr.length; i += step) {
      var s = Math.floor(i), e = Math.min(arr.length, Math.floor(i + step));
      var b = { t: arr[Math.floor((s + e) / 2)].t, cpu: null, w6: null, w7: null, n: 0 };
      var sum = { cpu: 0, w6: 0, w7: 0 }, cnt = { cpu: 0, w6: 0, w7: 0 };
      for (var j = s; j < e; j++) {
        for (var k = 0; k < SERIES.length; k++) {
          var key = SERIES[k].key, v = arr[j][key];
          if (v !== null) { sum[key] += v; cnt[key]++; }
        }
      }
      for (var k2 = 0; k2 < SERIES.length; k2++) {
        var key2 = SERIES[k2].key;
        if (cnt[key2] > 0) b[key2] = sum[key2] / cnt[key2];
      }
      out.push(b);
    }
    return out;
  }

  function computeStats(arr) {
    var res = {};
    for (var k = 0; k < SERIES.length; k++) {
      var key = SERIES[k].key, mn = Infinity, mx = -Infinity, sum = 0, n = 0;
      for (var i = 0; i < arr.length; i++) {
        var v = arr[i][key];
        if (v === null) continue;
        if (v < mn) mn = v;
        if (v > mx) mx = v;
        sum += v; n++;
      }
      res[key] = n ? { min: mn, max: mx, avg: sum / n } : null;
    }
    return res;
  }

  function niceStep(span) {
    var steps = [1, 2, 5, 10, 20, 25, 50];
    for (var i = 0; i < steps.length; i++) if (span / steps[i] <= 6) return steps[i];
    return 50;
  }

  function draw() {
    var canvas = $('chart');
    var wrap = $('chartWrap');
    var dpr = window.devicePixelRatio || 1;
    var W = wrap.clientWidth, H = 340;
    canvas.width = W * dpr; canvas.height = H * dpr;
    canvas.style.width = W + 'px'; canvas.style.height = H + 'px';
    var ctx = canvas.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, W, H);

    var arr = sliceRange();
    if (arr.length < 2) {
      ctx.fillStyle = '#9aa4b2'; ctx.font = '14px -apple-system, "PingFang SC", sans-serif';
      ctx.fillText('数据不足（采样刚启动，请稍等片刻）', 20, 40);
      return;
    }
    var pts = bucket(arr, 800);
    var padL = 46, padR = 14, padT = 16, padB = 30;
    var x0 = padL, x1 = W - padR, y0 = padT, y1 = H - padB;
    var tMin = arr[0].t, tMax = arr[arr.length - 1].t;
    if (tMax - tMin < 1000) tMax = tMin + 1000;

    var vMin = Infinity, vMax = -Infinity;
    for (var i = 0; i < pts.length; i++) for (var k = 0; k < SERIES.length; k++) {
      var v = pts[i][SERIES[k].key];
      if (v !== null) { if (v < vMin) vMin = v; if (v > vMax) vMax = v; }
    }
    if (!isFinite(vMin)) { vMin = 30; vMax = 90; }
    var step = niceStep(vMax - vMin);
    var yMin = Math.floor((vMin - 1) / step) * step, yMax = Math.ceil((vMax + 1) / step) * step;
    if (yMax - yMin < step * 2) yMax = yMin + step * 2;

    var X = function (t) { return x0 + (t - tMin) / (tMax - tMin) * (x1 - x0); };
    var Y = function (v) { return y1 - (v - yMin) / (yMax - yMin) * (y1 - y0); };

    // grid + y labels
    ctx.strokeStyle = 'rgba(255,255,255,0.08)'; ctx.lineWidth = 1;
    ctx.fillStyle = '#9aa4b2'; ctx.font = '11px -apple-system, "PingFang SC", sans-serif'; ctx.textAlign = 'right'; ctx.textBaseline = 'middle';
    for (var yv = yMin; yv <= yMax + 1e-9; yv += step) {
      var yy = Y(yv);
      ctx.beginPath(); ctx.moveTo(x0, yy); ctx.lineTo(x1, yy); ctx.stroke();
      ctx.fillText(yv + '°', x0 - 6, yy);
    }
    // x labels
    var withDate = (RANGES[rangeIdx].sec >= 86400);
    var nLab = Math.max(2, Math.min(6, Math.floor((x1 - x0) / 90)));
    ctx.textAlign = 'center'; ctx.textBaseline = 'top';
    for (var j = 0; j <= nLab; j++) {
      var tt = tMin + (tMax - tMin) * j / nLab;
      var xx = X(tt);
      ctx.beginPath(); ctx.moveTo(xx, y0); ctx.lineTo(xx, y1); ctx.strokeStyle = 'rgba(255,255,255,0.05)'; ctx.stroke();
      ctx.fillStyle = '#9aa4b2';
      ctx.fillText(fmtTime(tt, withDate), Math.min(Math.max(xx, 30), W - 34), y1 + 8);
    }
    // series
    for (var s = 0; s < SERIES.length; s++) {
      var key = SERIES[s].key;
      ctx.strokeStyle = SERIES[s].color; ctx.lineWidth = 1.6; ctx.lineJoin = 'round';
      ctx.beginPath();
      var started = false;
      for (var p = 0; p < pts.length; p++) {
        var val = pts[p][key];
        if (val === null) { started = false; continue; }
        var px = X(pts[p].t), py = Y(val);
        if (!started) { ctx.moveTo(px, py); started = true; } else ctx.lineTo(px, py);
      }
      ctx.stroke();
    }
    // hover line
    if (hoverIdx >= 0 && hoverIdx < pts.length) {
      var hp = pts[hoverIdx];
      var hx = X(hp.t);
      ctx.strokeStyle = 'rgba(255,255,255,0.35)'; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(hx, y0); ctx.lineTo(hx, y1); ctx.stroke();
      ctx.setLineDash([]);
      var lines = [fmtTime(hp.t, true)];
      for (var s2 = 0; s2 < SERIES.length; s2++) {
        var vv = hp[SERIES[s2].key];
        lines.push(SERIES[s2].name + ': ' + (vv === null ? '--' : vv.toFixed(1) + '°C'));
      }
      var bw = 132, bh = 18 * lines.length + 10;
      var bx = Math.min(Math.max(hx + 10, x0 + 4), x1 - bw - 4);
      var by = y0 + 6;
      ctx.fillStyle = 'rgba(15,20,28,0.92)'; ctx.strokeStyle = 'rgba(255,255,255,0.15)';
      ctx.beginPath(); ctx.rect(bx, by, bw, bh); ctx.fill(); ctx.stroke();
      ctx.textAlign = 'left'; ctx.textBaseline = 'top'; ctx.font = '11px -apple-system, "PingFang SC", sans-serif';
      for (var li = 0; li < lines.length; li++) {
        ctx.fillStyle = li === 0 ? '#c9d4e0' : SERIES[li - 1].color;
        ctx.fillText(lines[li], bx + 8, by + 5 + li * 18);
      }
    }
    draw._pts = pts;
    draw._geom = { x0: x0, x1: x1, tMin: tMin, tMax: tMax };
  }

  function renderStats(arr) {
    var st = computeStats(arr);
    var html = '';
    for (var i = 0; i < SERIES.length; i++) {
      var s = SERIES[i], r = st[s.key];
      html += '<div class="stat"><span class="dot" style="background:' + s.color + '"></span><b>' + s.name + '</b>';
      if (r) html += ' 当前 <em>' + (arr.length ? (function () { for (var j = arr.length - 1; j >= 0; j--) if (arr[j][s.key] !== null) return arr[j][s.key].toFixed(1); return '--'; })() : '--') + '°C</em> · 最高 ' + r.max.toFixed(1) + '° · 最低 ' + r.min.toFixed(1) + '° · 平均 ' + r.avg.toFixed(1) + '°';
      else html += ' --';
      html += '</div>';
    }
    $('stats').innerHTML = html;
  }

  function renderLive() {
    if (!raw.length) { $('live').innerHTML = '<div class="muted">等待数据…</div>'; return; }
    var last = raw[raw.length - 1];
    var html = '';
    for (var i = 0; i < SERIES.length; i++) {
      var s = SERIES[i], v = last[s.key];
      html += '<div class="card"><div class="lbl">' + s.name + '</div><div class="val" style="color:' + s.color + '">' + (v === null ? '--' : v.toFixed(1)) + '<small>°C</small></div></div>';
    }
    html += '<div class="card"><div class="lbl">数据时间</div><div class="val small">' + fmtTime(last.t, true) + '</div></div>';
    $('live').innerHTML = html;
  }

  function postApiOnce(sec) {
    return fetch('/_api/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ id: Math.floor(Math.random() * 100000000), method: 'temps_status.sh', params: ['history', sec], fields: '' })
    }).then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); })
      .then(function (j) { if (!j || typeof j.result !== 'string') throw new Error('无数据'); return j.result.replace(/;/g, '\n'); });
  }
  function postApi(sec) {
    return postApiOnce(sec).catch(function () {
      return new Promise(function (res) { setTimeout(res, 400); })
        .then(function () { return postApiOnce(sec); })
        .catch(function () {
          return new Promise(function (res) { setTimeout(res, 900); })
            .then(function () { return postApiOnce(sec); });
        });
    });
  }
  function staticCsv() {
    return fetch('/res/temps_data.csv?t=' + Date.now(), { cache: 'no-store' })
      .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.text(); })
      .then(function (txt) {
        var first = txt.split(/\r?\n/)[0] || '';
        if (txt.indexOf('Main_Login') >= 0 || (first.indexOf('ts,cpu') !== 0 && !/^\d{9,},/.test(first))) throw new Error('无效响应');
        return txt;
      });
  }

  function applyData(txt) {
    raw = parseCSV(txt);
    $('err').textContent = '';
    renderLive();
    renderStats(sliceRange());
    draw();
  }

  function refresh() {
    var sec = RANGES[rangeIdx].sec;
    staticCsv().then(applyData).catch(function () {
      postApi(sec).then(applyData).catch(function (e) {
        $('err').textContent = '读取温度数据失败：' + e.message + '（10 秒后自动重试）';
        if (!raw.length) $('live').innerHTML = '<div class="muted">正在等待数据接口恢复…</div>';
      });
    });
  }

  function setRange(i) {
    rangeIdx = i; hoverIdx = -1;
    var btns = document.querySelectorAll('#ranges button');
    for (var k = 0; k < btns.length; k++) btns[k].className = (k === i ? 'on' : '');
    refresh();
  }

  window.addEventListener('load', function () {
    var box = $('ranges');
    RANGES.forEach(function (r, i) {
      var b = document.createElement('button');
      b.textContent = r.label;
      b.onclick = function () { setRange(i); };
      if (i === rangeIdx) b.className = 'on';
      box.appendChild(b);
    });
    var canvas = $('chart');
    canvas.addEventListener('mousemove', function (ev) {
      var g = draw._geom, pts = draw._pts;
      if (!g || !pts || !pts.length) return;
      var rect = canvas.getBoundingClientRect();
      var mx = ev.clientX - rect.left;
      var t = g.tMin + (mx - g.x0) / (g.x1 - g.x0) * (g.tMax - g.tMin);
      var best = 0, bd = Infinity;
      for (var i = 0; i < pts.length; i++) { var d = Math.abs(pts[i].t - t); if (d < bd) { bd = d; best = i; } }
      hoverIdx = best; draw();
    });
    canvas.addEventListener('mouseleave', function () { hoverIdx = -1; draw(); });
    window.addEventListener('resize', function () { draw(); });
    refresh();
    setInterval(refresh, 10000);
  });
})();

</script>
</body>
</html>
