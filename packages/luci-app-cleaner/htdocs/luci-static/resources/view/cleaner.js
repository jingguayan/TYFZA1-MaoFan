'use strict';
'require view';
'require rpc';
'require dom';
'require ui';

var callScan = rpc.declare({ object: 'luci.cleaner', method: 'scan' });
var callClean = rpc.declare({ object: 'luci.cleaner', method: 'clean' });

function fmtKB(kb) {
	if (kb >= 1048576) return (kb / 1048576).toFixed(2) + ' GB';
	if (kb >= 1024) return (kb / 1024).toFixed(1) + ' MB';
	return kb + ' KB';
}

return view.extend({
	render: function() {
		var self = this;
		this.body = E('div', {}, '扫描中…');
		var btn = E('button', { 'class': 'btn cbi-button-action important' }, '一键清理');
		btn.addEventListener('click', function() {
			btn.disabled = true;
			btn.textContent = '清理中…';
			callClean().then(function(res) {
				ui.addNotification(null, E('p', {},
					'清理完成，释放 ' + fmtKB(res.freed_kb || 0) +
					'，剩余空间 ' + fmtKB(res.overlay_free_kb || 0)), 'info');
				btn.disabled = false;
				btn.textContent = '一键清理';
				self.refresh();
			}).catch(function(e) {
				btn.disabled = false;
				btn.textContent = '一键清理';
				ui.addNotification(null, E('p', {}, '清理失败：' + e.message), 'error');
			});
		});
		this.refresh();
		return E('div', {}, [
			E('h2', {}, '垃圾清理'),
			E('p', { 'class': 'cbi-section-descr' },
				'白名单清理日志、缓存与临时残留，不碰配置和用户数据，并释放内存页缓存。'),
			this.body,
			E('div', { style: 'margin-top:14px' }, [ btn ])
		]);
	},

	refresh: function() {
		var self = this;
		return callScan().then(function(res) {
			var total = 0;
			var rows = (res.items || []).map(function(it) {
				total += it.size_kb || 0;
				return E('tr', { 'class': 'tr' }, [
					E('td', { 'class': 'td' }, it.name),
					E('td', { 'class': 'td' }, E('code', {}, it.path)),
					E('td', { 'class': 'td', style: 'text-align:right' }, fmtKB(it.size_kb || 0))
				]);
			});
			dom.content(self.body, [
				E('p', {}, '可清理约 ' + fmtKB(total) +
					' · 剩余空间 ' + fmtKB(res.overlay_free_kb || 0) +
					' · 可用内存 ' + fmtKB(res.mem_available_kb || 0)),
				E('table', { 'class': 'table' }, [
					E('tr', { 'class': 'tr table-titles' }, [
						E('th', { 'class': 'th' }, '项目'),
						E('th', { 'class': 'th' }, '位置'),
						E('th', { 'class': 'th', style: 'text-align:right' }, '占用')
					])
				].concat(rows))
			]);
		}).catch(function(e) {
			dom.content(self.body, '扫描失败：' + e.message);
		});
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
