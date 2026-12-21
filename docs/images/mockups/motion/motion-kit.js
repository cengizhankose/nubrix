(function () {
  var M = {};
  function clamp(v, a, b) { return Math.min(b, Math.max(a, v)); }
  function lerp(a, b, p) { return a + (b - a) * p; }
  function seg(t, a, b) { return clamp((t - a) / (b - a), 0, 1); }
  function ease(p) { return p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2; }
  function spring(t, t0) {
    var s = t - t0;
    if (s <= 0) return 0;
    if (s > 1.2) return 1;
    var z = 0.72, w = 12, wd = w * Math.sqrt(1 - z * z);
    return 1 - Math.exp(-z * w * s) * (Math.cos(wd * s) + z * w / wd * Math.sin(wd * s));
  }
  function win(t, a, b, c, d) {
    if (t < a || t > d) return 0;
    if (t < b) return ease(seg(t, a, b));
    if (t <= c) return 1;
    return 1 - ease(seg(t, c, d));
  }
  function track(t, init, steps) {
    var base = init, key;
    for (var i = 0; i < steps.length; i++) {
      var s = steps[i];
      if (t < s.at) break;
      var dur = s.kind === 'spring' ? 1.2 : s.dur;
      if (t >= s.at + dur) { base = s.to; continue; }
      var p = s.kind === 'spring' ? spring(t, s.at) : ease(seg(t, s.at, s.at + s.dur));
      var out = {};
      for (key in s.to) out[key] = lerp(base[key], s.to[key], p);
      return out;
    }
    return base;
  }
  function notchPath(w, h, T, B) {
    return 'M0,0 Q' + T + ',0 ' + T + ',' + T + ' L' + T + ',' + (h - B) +
      ' Q' + T + ',' + h + ' ' + (T + B) + ',' + h + ' L' + (w - T - B) + ',' + h +
      ' Q' + (w - T) + ',' + h + ' ' + (w - T) + ',' + (h - B) + ' L' + (w - T) + ',' + T +
      ' Q' + (w - T) + ',0 ' + w + ',0 Z';
  }
  function setNotch(el, w, h, T, B) {
    h = Math.max(h, 32);
    el.style.setProperty('--nw', w + 'px');
    el.style.setProperty('--nh', h + 'px');
    el.querySelector('.notch-body').style.clipPath = "path('" + notchPath(w, h, T, B) + "')";
  }
  function radii(h, openH) {
    var k = clamp((h - 32) / (openH - 32), 0, 1);
    return { T: lerp(6, 19, k), B: lerp(14, 24, k) };
  }
  function move(t, keys) {
    if (t <= keys[0].t) return { x: keys[0].x, y: keys[0].y };
    for (var i = 0; i < keys.length - 1; i++) {
      var a = keys[i], b = keys[i + 1];
      if (t <= b.t) {
        var p = ease(seg(t, a.t, b.t));
        var dx = b.x - a.x, dy = b.y - a.y, d = Math.sqrt(dx * dx + dy * dy) || 1;
        var arc = (b.arc || 0) * Math.sin(Math.PI * p) * d;
        return { x: lerp(a.x, b.x, p) + (-dy / d) * arc, y: lerp(a.y, b.y, p) + (dx / d) * arc };
      }
    }
    var l = keys[keys.length - 1];
    return { x: l.x, y: l.y };
  }
  function makeCursor(scene) {
    var el = document.createElement('div');
    el.className = 'cursor';
    el.innerHTML = '<svg viewBox="0 0 16 24"><path d="M1.2 1.2V18.2l4.1-3.9 2.9 6.6 2.9-1.3-2.9-6.5h5.6z" fill="#000" stroke="#fff" stroke-width="1.3" stroke-linejoin="round"/></svg>';
    scene.appendChild(el);
    return el;
  }
  function placeCursor(el, x, y, opacity, scale) {
    el.style.opacity = opacity;
    el.style.transformOrigin = '1px 1px';
    el.style.transform = 'translate(' + (x - 1.6) + 'px,' + (y - 1.6) + 'px) scale(' + (scale || 1) + ')';
  }
  function spin(root, t) {
    var nodes = root.querySelectorAll('[data-spin]');
    for (var i = 0; i < nodes.length; i++) {
      var size = parseFloat(nodes[i].getAttribute('data-spin'));
      nodes[i].innerHTML = window.Nubrix.spinner(size, (t * 360) % 360);
    }
  }
  function mix(a, b, p) { return a.map(function (v, i) { return Math.round(lerp(v, b[i], p)); }); }
  M.clamp = clamp; M.lerp = lerp; M.seg = seg; M.ease = ease; M.spring = spring; M.win = win;
  M.track = track; M.setNotch = setNotch; M.radii = radii; M.move = move;
  M.makeCursor = makeCursor; M.placeCursor = placeCursor; M.spin = spin; M.mix = mix;
  window.Motion = M;
})();
