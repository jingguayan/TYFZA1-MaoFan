'use strict';
'require view';
'require rpc';
'require poll';
'require dom';

/* TYFZA1 科技仪表盘：配合 MaoFan 视觉（暖橙下载/青蓝上传、毛玻璃卡、
   68px 图标栏由主题提供），深/浅双模式跟随系统与主题切换。
   纯前端读 ubus，无常驻进程。 */

var callStatus = rpc.declare({ object: 'luci.tyfza1', method: 'status' });
var callToggle = rpc.declare({ object: 'luci.tyfza1', method: 'toggle', params: [ 'service', 'enabled' ] });

var CSS = [
'.tz{--tz-card:rgba(255,255,255,.05);--tz-line:rgba(125,211,252,.18);--tz-text:#e8f2ff;--tz-sub:#8fb3d9;',
'--tz-orange:#ff9a4d;--tz-cyan:#2dd4ee;--tz-violet:#a5b4fc;--tz-green:#3ddc97;color:var(--tz-text)}',
'@media (prefers-color-scheme:light){.tz{--tz-card:rgba(255,255,255,.75);--tz-line:rgba(56,130,200,.22);--tz-text:#12263f;--tz-sub:#5b7a9e}}',
'html[data-theme="light"] .tz,body.light .tz{--tz-card:rgba(255,255,255,.75);--tz-line:rgba(56,130,200,.22);--tz-text:#12263f;--tz-sub:#5b7a9e}',
'.tz-grid{display:grid;gap:14px}.tz-kpis{grid-template-columns:repeat(auto-fit,minmax(180px,1fr))}',
'.tz-mid{grid-template-columns:2fr 1fr}@media(max-width:900px){.tz-mid{grid-template-columns:1fr}}',
'.tz-bot{grid-template-columns:repeat(auto-fit,minmax(260px,1fr))}',
'.tz-card{background:var(--tz-card);border:1px solid var(--tz-line);border-radius:18px;padding:16px 18px;backdrop-filter:blur(12px)}',
'.tz-lbl{font-size:12px;color:var(--tz-sub);letter-spacing:.14em}',
'.tz-v{font-size:32px;font-weight:800;font-variant-numeric:tabular-nums;margin-top:4px}',
'.tz-v small{font-size:13px;color:var(--tz-sub);font-weight:500}',
'.tz-d{font-size:12px;color:var(--tz-sub);margin-top:3px}',
'.tz-h{display:flex;align-items:center;gap:10px;margin-bottom:10px}.tz-h h3{margin:0;font-size:15px}',
'.tz-gauges{display:grid;grid-template-columns:repeat(3,1fr);text-align:center;gap:6px}',
'.tz-gauge{position:relative}.tz-gv{position:absolute;inset:0;display:grid;place-content:center;font-weight:800;font-size:17px}',
'.tz-gl{font-size:11px;color:var(--tz-sub);letter-spacing:.1em}',
'.tz-ports{display:flex;gap:9px;flex-wrap:wrap}',
'.tz-port{flex:1;min-width:64px;text-align:center;padding:10px 4px;border-radius:13px;border:1px solid var(--tz-line)}',
'.tz-led{width:9px;height:9px;border-radius:50%;margin:0 auto 6px;background:#64748b}',
'.tz-port.up .tz-led{background:var(--tz-green);box-shadow:0 0 10px var(--tz-green)}',
'.tz-bar{height:8px;border-radius:99px;background:rgba(127,160,200,.18);overflow:hidden;margin-top:10px}',
'.tz-bar i{display:block;height:100%;border-radius:99px;background:linear-gradient(90deg,var(--tz-cyan),#6366f1)}',
'.tz-sw{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px 16px}',
'.tz-row{display:flex;align-items:center;justify-content:space-between;font-size:13.5px}',
'.tz-tgl{width:44px;height:25px;border-radius:999px;background:rgba(127,160,200,.3);position:relative;cursor:pointer;flex:0 0 44px;border:0}',
'.tz-tgl::after{content:"";position:absolute;top:3px;left:3px;width:19px;height:19px;border-radius:50%;background:#94a3b8;transition:.2s}',
'.tz-tgl.on{background:linear-gradient(90deg,#0ea5c6,#6366f1);box-shadow:0 0 14px rgba(34,211,238,.45)}',
'.tz-tgl.on::after{left:22px;background:#fff}'
].join('\n');

function fmtRate(bps) {
	if (bps >= 1e9) return (bps / 1e9).toFixed(2) + ' Gbps';
	if (bps >= 1e6) return Math.round(bps / 1e6) + ' Mbps';
	if (bps >= 1e3) return Math.round(bps / 1e3) + ' Kbps';
	return Math.round(bps) + ' bps';
}
function fmtUptime(s) {
	var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
	return (d ? d + ' 天 ' : '') + h + ' 小时 ' + m + ' 分';
}
function gauge(label, text, pct, color) {
	var r = 34, c = 2 * Math.PI * r, off = c * (1 - Math.min(100, Math.max(0, pct)) / 100);
	return E('div', { 'class': 'tz-gauge' }, [
		E('div', { innerHTML:
			'<svg width="88" height="88" viewBox="0 0 88 88">' +
			'<circle cx="44" cy="44" r="' + r + '" fill="none" stroke="rgba(127,160,200,.2)" stroke-width="8"/>' +
			'<circle cx="44" cy="44" r="' + r + '" fill="none" stroke="' + color + '" stroke-width="8" stroke-linecap="round" ' +
			'stroke-dasharray="' + c + '" stroke-dashoffset="' + off + '" transform="rotate(-90 44 44)"/></svg>' }),
		E('div', { 'class': 'tz-gv', style: 'color:' + color }, text),
		E('div', { 'class': 'tz-gl' }, label)
	]);
}

return view.extend({
	history: [],
	last: null,

	render: function() {
		var self = this;
		var root = E('div', { 'class': 'tz' }, [
			E('style', {}, CSS),
			E('h2', {}, 'TYFZA1 仪表盘'),
			E('div', { 'class': 'tz-d', id: 'tz-meta' }, '读取状态中…'),
			E('div', { 'class': 'tz-grid tz-kpis', style: 'margin-top:12px' }, [
				this.kpi('tz-down', '↓ 实时下载', 'var(--tz-orange)'),
				this.kpi('tz-up', '↑ 实时上传', 'var(--tz-cyan)'),
				this.kpi('tz-conn', '实时连接数', 'var(--tz-violet)'),
				this.kpi('tz-dev', '在线设备（DHCP）', 'var(--tz-green)')
			]),
			E('div', { 'class': 'tz-grid tz-mid', style: 'margin-top:14px' }, [
				E('div', { 'class': 'tz-card' }, [
					E('div', { 'class': 'tz-h' }, [ E('h3', {}, '流量脉冲'),
						E('span', { 'class': 'tz-lbl' }, '最近约 2 分钟 · 橙=下载 青=上传') ]),
					E('canvas', { id: 'tz-chart', height: 190, style: 'width:100%' })
				]),
				E('div', { 'class': 'tz-card' }, [
					E('div', { 'class': 'tz-h' }, [ E('h3', {}, '系统健康') ]),
					E('div', { 'class': 'tz-gauges', id: 'tz-gauges' }),
					E('div', { 'class': 'tz-d', id: 'tz-overlay', style: 'margin-top:12px' })
				])
			]),
			E('div', { 'class': 'tz-grid tz-bot', style: 'margin-top:14px' }, [
				E('div', { 'class': 'tz-card' }, [
					E('div', { 'class': 'tz-h' }, [ E('h3', {}, '物理接口') ]),
					E('div', { 'class': 'tz-ports', id: 'tz-ports' })
				]),
				E('div', { 'class': 'tz-card' }, [
					E('div', { 'class': 'tz-h' }, [ E('h3', {}, '无线 · USB') ]),
					E('div', { id: 'tz-wifi' })
				]),
				E('div', { 'class': 'tz-card' }, [
					E('div', { 'class': 'tz-h' }, [ E('h3', {}, '快捷开关'),
						E('span', { 'class': 'tz-lbl' }, '一键启停') ]),
					E('div', { 'class': 'tz-sw', id: 'tz-switches' }),
					E('div', { 'class': 'tz-d', style: 'margin-top:12px' },
						'应用过滤开启时自动关闭硬件流量分载（否则识别不到），千兆测速可能打折，关闭时自动恢复；与 OpenClash TUN 同时开启可能冲突，建议二选一或实测。')
				])
			])
		]);
		poll.add(function() { return self.refresh(); }, 3);
		this.refresh();
		return root;
	},

	kpi: function(id, label, color) {
		return E('div', { 'class': 'tz-card' }, [
			E('div', { 'class': 'tz-lbl' }, label),
			E('div', { 'class': 'tz-v', id: id, style: 'color:' + color }, '—')
		]);
	},

	refresh: function() {
		var self = this;
		return callStatus().then(function(st) {
			var now = Date.now();
			var down = 0, up = 0;
			if (self.last && st.wan_rx >= self.last.rx) {
				var dt = (now - self.last.t) / 1000;
				if (dt > 0) {
					down = (st.wan_rx - self.last.rx) * 8 / dt;
					up = (st.wan_tx - self.last.tx) * 8 / dt;
				}
			}
			self.last = { t: now, rx: st.wan_rx, tx: st.wan_tx };
			self.history.push({ down: down, up: up });
			if (self.history.length > 40) self.history.shift();

			var set = function(id, v) { var n = document.getElementById(id); if (n) n.textContent = v; };
			set('tz-meta', 'WAN ' + (st.wan_dev || '未配置') + ' · 已运行 ' + fmtUptime(st.uptime_s || 0));
			set('tz-down', fmtRate(down));
			set('tz-up', fmtRate(up));
			set('tz-conn', String(st.connections || 0));
			set('tz-dev', String(st.leases || 0));
			set('tz-overlay', '剩余空间 ' + Math.round((st.overlay_free_kb || 0) / 1024) + ' MB');

			var memPct = st.mem_total_kb ? st.mem_used_kb * 100 / st.mem_total_kb : 0;
			dom.content(document.getElementById('tz-gauges'), [
				gauge('CPU', (st.cpu || 0) + '%', st.cpu || 0, '#2dd4ee'),
				gauge('内存', Math.round((st.mem_used_kb || 0) / 1024) + 'M', memPct, '#a5b4fc'),
				gauge('温度', (st.temp_c || 0) + '°', st.temp_c || 0, '#ff9a4d')
			]);

			dom.content(document.getElementById('tz-ports'), (st.ports || []).map(function(p) {
				return E('div', { 'class': 'tz-port' + (p.up ? ' up' : '') }, [
					E('div', { 'class': 'tz-led' }),
					E('div', { style: 'font-weight:700;font-size:12px' }, p.name),
					E('div', { 'class': 'tz-d' }, p.up ? ((p.speed > 0 ? p.speed + 'M' : '已连接')) : '未连接')
				]);
			}));

			var wifiRows = (st.wifi || []).map(function(w) {
				return E('div', { 'class': 'tz-row', style: 'margin-top:8px' }, [
					E('span', {}, w.name), E('b', {}, (w.clients || 0) + ' 台终端') ]);
			});
			if (st.usb_mount) {
				var pct = st.usb_total_kb ? Math.round(st.usb_used_kb * 100 / st.usb_total_kb) : 0;
				wifiRows.push(E('div', { 'class': 'tz-row', style: 'margin-top:12px' }, [
					E('span', {}, 'USB ' + st.usb_mount), E('b', {}, '已用 ' + pct + '%') ]));
				wifiRows.push(E('div', { 'class': 'tz-bar' }, [
					E('i', { style: 'width:' + pct + '%' }) ]));
			} else {
				wifiRows.push(E('div', { 'class': 'tz-d', style: 'margin-top:12px' }, 'USB 未挂载存储'));
			}
			dom.content(document.getElementById('tz-wifi'), wifiRows);

			var defs = [
				[ 'openclash', 'OpenClash' ], [ 'appfilter', '应用过滤' ],
				[ 'wireguard', 'WireGuard' ], [ 'guest_wifi', '访客 Wi-Fi' ],
				[ 'ksmbd', 'USB 共享' ], [ 'adblock', '广告拦截' ]
			];
			dom.content(document.getElementById('tz-switches'), defs.map(function(d) {
				var key = d[0] === 'appfilter' ? 'oaf' : d[0];
				var on = !!(st.switches && st.switches[key]);
				var btn = E('button', { 'class': 'tz-tgl' + (on ? ' on' : ''), 'aria-label': d[1] });
				btn.addEventListener('click', function() {
					if (d[0] === 'appfilter' && !on &&
					    !window.confirm('开启应用过滤将自动关闭硬件流量分载，千兆测速可能打折；与 OpenClash TUN 同时开启可能冲突。确定开启？'))
						return;
					btn.disabled = true;
					callToggle(d[0], on ? 0 : 1).then(function() { self.refresh(); });
				});
				return E('div', { 'class': 'tz-row' }, [ E('span', {}, d[1]), btn ]);
			}));

			self.drawChart();
		}).catch(function() {});
	},

	drawChart: function() {
		var cv = document.getElementById('tz-chart');
		if (!cv || !this.history.length) return;
		var w = cv.clientWidth || 800, h = 190;
		cv.width = w; cv.height = h;
		var ctx = cv.getContext('2d');
		var max = 1e6;
		this.history.forEach(function(p) { max = Math.max(max, p.down, p.up); });
		ctx.clearRect(0, 0, w, h);
		ctx.strokeStyle = 'rgba(127,160,200,.18)';
		for (var i = 1; i < 4; i++) {
			ctx.beginPath(); ctx.moveTo(0, h * i / 4); ctx.lineTo(w, h * i / 4); ctx.stroke();
		}
		var line = function(key, color, fill) {
			ctx.beginPath();
			this.history.forEach(function(p, idx) {
				var x = w * idx / Math.max(1, this.history.length - 1);
				var y = h - 8 - (h - 24) * p[key] / max;
				idx ? ctx.lineTo(x, y) : ctx.moveTo(x, y);
			}.bind(this));
			ctx.strokeStyle = color; ctx.lineWidth = 2.5;
			ctx.shadowColor = color; ctx.shadowBlur = 8; ctx.stroke();
			ctx.shadowBlur = 0;
			ctx.lineTo(w, h); ctx.lineTo(0, h); ctx.closePath();
			ctx.fillStyle = fill; ctx.fill();
		}.bind(this);
		line('down', '#ff9a4d', 'rgba(255,154,77,.18)');
		line('up', '#2dd4ee', 'rgba(45,212,238,.15)');
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
