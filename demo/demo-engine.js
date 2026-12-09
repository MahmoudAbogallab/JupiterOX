/* JupiterOX live demo: replaces the PowerShell server with an in-browser simulated PC.
   Every /api/* call of the real interface is answered here with sample data. Nothing leaves the browser. */
(function () {
  'use strict';
  var realFetch = window.fetch.bind(window);
  var HOST = 'WORKSTATION-01', USER = 'Demo';
  var st = { jobs: {}, seq: 1, profiles: [], orgLogs: [], printers: null, fleetOn: false, agent: false, share: '', updateUrl: '', pass: '280198' };
  var DOCS = 'C:\\Users\\Demo\\Documents';
  var lang = function () { try { return (typeof S !== 'undefined' && S.lang === 'ar') ? 'ar' : 'en'; } catch (e) { return 'en'; } };
  var say = function (en, ar) { try { if (typeof toast === 'function') toast(lang() === 'ar' ? ar : en, 'info'); } catch (e) { } };
  var p2 = function (n) { return (n < 10 ? '0' : '') + n; };
  var stamp = function () { var d = new Date(); return d.getFullYear() + '-' + p2(d.getMonth() + 1) + '-' + p2(d.getDate()) + ' ' + p2(d.getHours()) + ':' + p2(d.getMinutes()) + ':' + p2(d.getSeconds()); };
  var V = function (n, s, d) { return { name: n, status: s, detail: d }; };
  var rep = function (title, v, s, x) { return { title: title, host: HOST, generated: stamp(), verdicts: v || [], sections: s || [], extra: x || {} }; };
  var GB = 1073741824, MB = 1048576;

  /* ---------- simulated jobs (report tools) ---------- */
  var PH = {
    device: [['Battery', 'Reading power status'], ['Disks', 'Checking SMART health'], ['Event logs', 'Scanning the last 7 days'], ['Memory', 'Reading usage and uptime']],
    upgrade: [['Hardware', 'Reading memory and storage'], ['Processor', 'Checking CPU generation'], ['Windows 11', 'Testing the requirements']],
    forensic: [['Files', 'Reading recent files'], ['Accounts', 'Listing sign-ins and users'], ['USB', 'Reading device history'], ['Defender', 'Checking threat detections']],
    license: [['Windows', 'Reading activation state'], ['Office', 'Reading Office licenses']],
    cleaner: [['Scanning', 'Measuring temporary files'], ['Scanning', 'Measuring caches']],
    organizer: [['Reading', 'Listing the files'], ['Sorting', 'Building the plan']],
    eraser: [['Scanning', 'Reading installed programs'], ['Analyzing', 'Looking for leftovers']],
    diskfix: [['Disks', 'Reading disk health'], ['Volumes', 'Checking file systems']],
    netreset: [['Network', 'Applying the selected steps'], ['Adapters', 'Verifying the connection']],
    security: [['Encryption', 'Reading BitLocker status'], ['Firewall', 'Checking profiles'], ['Updates', 'Reading update state']],
    handover: [['Device', 'Collecting hardware'], ['Network', 'Reading adapters'], ['Programs', 'Listing installed programs']],
    offline: [['Downloading', 'Fetching installers'], ['Downloading', 'Verifying the files'], ['Script', 'Writing the install script']],
    diagnose: [['Checking', 'Running the relevant checks'], ['Explaining', 'Matching the likely cause']],
    drivers: [['Drivers', 'Reading installed drivers'], ['Windows Update', 'Looking for matches']]
  };
  function newJob(tool, opts) {
    var d = { device: 3600, upgrade: 3000, forensic: 4200, license: 1400, cleaner: 2600, organizer: 2400, eraser: 2800, diskfix: 3000, netreset: 4200, security: 3200, handover: 3600, offline: 6500, diagnose: 2800, drivers: 3600 }[tool] || 3000;
    var a = (opts && opts.action) || '';
    if (tool === 'cleaner' && a === 'clean') d = 4200; if (tool === 'eraser' && (a === 'pgerase' || a === 'erase')) d = 5200; if (tool === 'license' && a !== 'status') d = 2200;
    var id = 'j' + (st.seq++); st.jobs[id] = { id: id, tool: tool, opts: opts || {}, start: Date.now(), dur: d, cancelled: false }; return id;
  }
  function toolStatus(id) {
    var j = st.jobs[id]; if (!j) return { state: 'error', message: 'Unknown job' };
    var el = Date.now() - j.start; if (j.cancelled) return { state: 'cancelled', percent: 0, elapsed: Math.round(el / 1000) };
    var p = Math.min(1, el / j.dur), ph = PH[j.tool] || [['Working', '']], i = Math.min(ph.length - 1, Math.floor(p * ph.length));
    return { state: p >= 1 ? 'done' : 'running', percent: Math.round(p * 100), phase: ph[i][0], detail: ph[i][1], elapsed: Math.round(el / 1000) };
  }

  /* ---------- sample results ---------- */
  var R = {};
  R.device = function () {
    return rep('Device Health', [V('Battery', 'ok', 'Health 92% - 3 h 40 min on battery'), V('Storage space', 'ok', 'C: 182 GB free of 476 GB'), V('Disk health', 'ok', 'C: Healthy (SMART OK)'), V('Event logs', 'ok', 'No critical errors in the last 7 days'), V('Blue screens (30 days)', 'ok', 'None'), V('Unexpected shutdowns (30 days)', 'ok', 'None'), V('Crashes (30 days)', 'warn', '2 application crashes'), V('Memory usage', 'ok', '9.1 of 16 GB (57%)'), V('Uptime', 'warn', '19 days since the last restart')],
      [{ title: 'System', cols: ['Item', 'Value'], rows: [['Computer', HOST], ['Windows', 'Windows 11 Pro 23H2'], ['Processor', 'Intel Core i7-11700'], ['Memory', '16 GB']] }, { title: 'Disks', cols: ['Drive', 'Type', 'Size', 'Free'], rows: [['C:', 'SSD', '476 GB', '182 GB'], ['D:', 'HDD', '931 GB', '640 GB']] }]);
  };
  R.upgrade = function () {
    return rep('Upgrade Readiness', [V('Memory (RAM)', 'ok', '16 GB installed'), V('Storage', 'ok', '476 GB SSD, 182 GB free'), V('Processor (CPU)', 'ok', 'Intel Core i7-11700, 8 cores'), V('Motherboard', 'info', 'Dell OptiPlex 7090'), V('Graphics', 'info', 'Intel UHD Graphics 750'), V('Windows 11 readiness', 'ok', 'This PC meets the requirements'), V('Current Windows', 'ok', 'Windows 11 Pro 23H2')], [{ title: 'Memory modules', cols: ['Slot', 'Size', 'Speed'], rows: [['DIMM 1', '16 GB', '3200 MHz']] }]);
  };
  R.forensic = function () {
    return rep('Forensic & Health Audit', [V('Recycle Bin', 'ok', '12 items, 340 MB'), V('Uptime', 'warn', '19 days since the last restart'), V('Disk health', 'ok', 'All disks healthy'), V('Key services', 'ok', 'All key services are running'), V('System events (24 h)', 'ok', 'No errors'), V('Crashes (30 days)', 'ok', 'None'), V('Remote sign-ins', 'ok', 'None'), V('Accounts', 'info', '3 local accounts'), V('USB history', 'info', '4 devices seen'), V('Startup programs', 'warn', '11 startup items'), V('Microsoft Defender', 'ok', 'Active, signatures up to date'), V('Threat detections', 'ok', 'None')],
      [{ title: 'USB history', cols: ['Device', 'Last connected'], rows: [['Kingston DataTraveler', '2026-12-04 09:12'], ['SanDisk Ultra', '2026-11-28 14:40'], ['WD Elements', '2026-11-12 17:05'], ['Generic USB Flash', '2026-10-30 11:21']] }, { title: 'Startup programs', cols: ['Name', 'Location'], rows: [['OneDrive', 'HKCU Run'], ['Teams', 'HKCU Run'], ['Spotify', 'HKCU Run'], ['Updater', 'Startup folder']] }]);
  };
  R.license = function (o) {
    var a = o.action || 'status', base = [V('Windows', 'ok', 'Windows 11 Pro - Licensed'), V('Office', 'ok', 'Microsoft Office - Licensed')];
    if (a !== 'status') base.unshift(V('Demo mode', 'info', 'This action was simulated. Nothing was changed on your computer.'));
    return rep('Windows & Office Licensing', base, []);
  };
  var CATS = [
    { id: 'temp', label: 'User temporary files', note: 'C:\\Users\\Demo\\AppData\\Local\\Temp', bytes: 1.84 * GB, def: true, risk: 'safe' },
    { id: 'wintemp', label: 'Windows temporary files', note: 'C:\\Windows\\Temp', bytes: 612 * MB, def: true, risk: 'safe' },
    { id: 'thumbs', label: 'Thumbnail and icon cache', note: '', bytes: 204 * MB, def: true, risk: 'safe' },
    { id: 'werr', label: 'Windows error reports', note: '', bytes: 138 * MB, def: true, risk: 'safe' },
    { id: 'browser', label: 'Browser caches', note: 'Chrome, Edge, Firefox', bytes: 2.31 * GB, def: true, risk: 'low' },
    { id: 'wu', label: 'Windows Update download cache', note: 'C:\\Windows\\SoftwareDistribution\\Download', bytes: 3.1 * GB, def: false, risk: 'low' },
    { id: 'bin', label: 'Recycle Bin', note: '12 items', bytes: 340 * MB, def: false, risk: 'low' },
    { id: 'winold', label: 'Previous Windows installation (Windows.old)', note: 'Removes the option to go back', bytes: 21.4 * GB, def: false, risk: 'caution' }];
  R.cleaner = function (o) {
    if (o.action === 'scan') return rep('System Cleaner', [], [], { categories: CATS.map(function (c) { return { id: c.id, label: c.label, note: c.note, bytes: Math.round(c.bytes), def: c.def, risk: c.risk }; }), disk: { free: 182 * GB } });
    var ids = o.categories || [], tot = CATS.filter(function (c) { return ids.indexOf(c.id) >= 0; }).reduce(function (a, c) { return a + c.bytes; }, 0);
    return rep('System Cleaner', [V('Space recovered', 'ok', (tot / GB).toFixed(2) + ' GB'), V('Files in use', 'info', '14 files were skipped because they are in use'), V('Demo mode', 'info', 'Simulated. No file was deleted from your computer.')], []);
  };
  var CATSET = ['Documents', 'Images', 'Videos', 'Audio', 'Archives', 'Installers', 'Other'];
  R.organizer = function (o) {
    var rows = [['Documents', 84, '412 MB'], ['Images', 61, '388 MB'], ['Videos', 9, '1.04 GB'], ['Audio', 22, '96 MB'], ['Archives', 18, '210 MB'], ['Installers', 27, '1.12 GB'], ['Other', 15, '38 MB']];
    if (o.action === 'plan') return rep('File Organizer', [V('Files to organize', 'info', '236 files, 3.3 GB')], [{ title: 'Plan', cols: ['Category', 'Files', 'Size'], rows: rows.map(function (r) { return [r[0], String(r[1]), r[2]]; }) }], { total: 236, bytes: 3.3 * GB });
    if (o.action === 'run') { var id = 'demo' + st.seq; st.orgLogs.unshift({ id: id, created: stamp(), count: 236, folder: o.folder || (DOCS.replace('Documents', 'Downloads')) }); return rep('File Organizer', [V('Files organized', 'ok', '236 files moved into 7 folders'), V('Undo', 'info', 'You can undo this from the list below')], [], { logId: id }); }
    st.orgLogs = st.orgLogs.filter(function (l) { return l.id !== o.logId; });
    return rep('File Organizer', [V('Restored', 'ok', 'All 236 files are back in their original place')], []);
  };
  var PROGS = [
    ['7-Zip 23.01', '7-Zip', '23.01', 'msi', 'user', 5.2, '2026-09-14'], ['VLC media player', 'VideoLAN', '3.0.20', 'exe', 'machine', 171, '2026-06-02'], ['Notepad++', 'Notepad++ Team', '8.6.2', 'exe', 'machine', 12.4, '2026-03-21'],
    ['Adobe Acrobat Reader', 'Adobe', '24.002', 'exe', 'machine', 640, '2026-08-30'], ['Google Chrome', 'Google LLC', '131.0', 'exe', 'machine', 560, '2026-11-26'], ['Zoom Workplace', 'Zoom', '6.2.1', 'exe', 'user', 410, '2026-10-08'],
    ['Python 3.12.4', 'Python Software Foundation', '3.12.4', 'msi', 'machine', 98, '2026-05-17'], ['WinRAR', 'win.rar GmbH', '7.01', 'exe', 'machine', 8.6, '2025-12-09'], ['Old Search Toolbar', 'Unknown', '1.2', 'exe', 'machine', 21, '2024-02-11'],
    ['Solitaire Collection', 'Microsoft', '4.19', 'store', 'user', 83, '2026-01-12'], ['Clipchamp', 'Microsoft', '3.0', 'store', 'user', 120, '2026-01-12'], ['Sample Game Launcher (leftover folder)', '', '', 'orphan', 'machine', 340, '2025-08-03']];
  var PGL = PROGS.map(function (p, i) { return { id: 'pg' + i, name: p[0], publisher: p[1], version: p[2], type: p[3], scope: p[4], size: Math.round(p[5] * MB), date: p[6], location: p[3] === 'store' ? '' : 'C:\\Program Files\\' + p[0].split(' ')[0], key: 'k' + i, pkg: p[3] === 'store' ? 'Pkg.' + i : '', path: 'C:\\Program Files\\' + p[0].split(' ')[0], shared: false }; });
  R.eraser = function (o) {
    var a = o.action;
    if (a === 'programs') return rep('Installed programs', [], [], { programs: PGL });
    if (a === 'pgplan') {
      var sel = (o.progs || []).map(function (x) { return PGL.filter(function (p) { return p.id === x.id; })[0] || x; }), cands = [], progs = [];
      sel.forEach(function (p, i) {
        progs.push({ id: p.id, name: p.name, publisher: p.publisher, version: p.version, type: p.type, scope: p.scope, shared: false, method: p.type === 'store' ? 'Store app removal' : p.type === 'orphan' ? 'No uninstaller - folder cleanup' : p.type === 'msi' ? 'Windows Installer (silent)' : 'Uninstaller (quiet command)', locs: [p.path] });
        var n = p.name.replace(/[^A-Za-z0-9 ]/g, '');
        cands.push({ id: p.id + 'c1', prog: p.id, label: 'Install folder', path: p.path, kind: 'Folder', conf: 'sure', bytes: p.size });
        cands.push({ id: p.id + 'c2', prog: p.id, label: 'Program data', path: 'C:\\ProgramData\\' + n, kind: 'Folder', conf: 'sure', bytes: Math.round(p.size * 0.04) });
        cands.push({ id: p.id + 'c3', prog: p.id, label: 'Application settings', path: 'HKCU\\Software\\' + n, kind: 'Registry key', conf: 'sure', bytes: 0 });
        cands.push({ id: p.id + 'c4', prog: p.id, label: 'Start menu folder', path: 'C:\\ProgramData\\Microsoft\\Windows\\Start Menu\\Programs\\' + n, kind: 'Folder', conf: 'maybe', bytes: 24000 });
      });
      return rep('Uninstall plan', [V('Programs selected', 'info', String(progs.length))], [], { programs: progs, cands: cands });
    }
    if (a === 'pgerase') return rep('Uninstall & wipe', [V('Programs removed', 'ok', (o.progs || []).length + ' program(s) uninstalled'), V('Leftovers removed', 'ok', (o.leftIds || []).length + ' items'), V('Demo mode', 'info', 'Simulated. Nothing was removed from your computer.')], []);
    if (a === 'analyze') { var t = (o.paths || []).slice(0, 5); return rep('Force delete - analysis', [V('Items found', 'ok', t.length + ' item(s) can be deleted'), V('Protected folders', 'ok', 'No system folder in the list')], [], { targets: t, leftovers: [] }); }
    return rep('Force delete', [V('Deleted', 'ok', (o.paths || []).length + ' item(s) deleted permanently'), V('Demo mode', 'info', 'Simulated. Nothing was deleted from your computer.')], []);
  };
  R.diskfix = function (o) {
    var a = o.action;
    if (a === 'scan') return rep('Disk Repair', [V('Disks found', 'info', '3'), V('Problems', 'warn', '1 volume needs attention')], [], { items: [
      { key: 'v1', kind: 'volume', letter: 'E:', disk: 2, title: 'E: Removable disk (32 GB)', sub: 'FAT32 - Removable - Healthy', status: 'warn', issues: ['hidden', 'lnk'], steps: ['unhide', 'lnkclean', 'chkscan', 'chkfix'], rec: ['unhide', 'lnkclean'] },
      { key: 'v2', kind: 'volume', letter: 'D:', disk: 1, title: 'D: Data (931 GB)', sub: 'NTFS - Fixed - Healthy', status: 'ok', issues: ['ok'], steps: ['chkscan'], rec: [] },
      { key: 'v3', kind: 'volume', letter: 'C:', disk: 0, title: 'C: System (476 GB)', sub: 'NTFS - Fixed - Healthy', status: 'ok', issues: ['ok'], steps: ['chkscan'], rec: [] }] });
    if (a === 'surface') return rep('Disk surface read test', [V('Read test', 'ok', 'Read 931 GB with no errors'), V('Bad sectors', 'ok', '0 found'), V('Mode', 'info', 'Read-only. Nothing was changed.')], []);
    return rep('Disk Repair', [V('Repair', 'ok', 'Selected steps completed (demo)'), V('Your files', 'ok', 'No file was deleted or moved'), V('Demo mode', 'info', 'Simulated. Nothing was changed on your computer.')], []);
  };
  R.netreset = function (o) {
    if (o.mode === 'visits') return rep('Site visits report', [V('Browsers scanned', 'info', 'Chrome, Edge, Firefox - 3 profiles'), V('Listed websites visited', 'ok', 'None of the listed websites were found'), V('Note', 'info', 'Private browsing and cleared history are not recorded')], []);
    var names = { winsock: 'Winsock catalog reset', ip: 'TCP/IP stack reset', release: 'DHCP lease renewed', flushdns: 'DNS cache flushed', regdns: 'DNS names re-registered', arp: 'ARP cache cleared', proxy: 'WinHTTP proxy reset', adapters: 'Network adapters restarted', sites: 'Restricted websites check' };
    var v = (o.steps || []).map(function (s) { return V(names[s] || s, 'ok', s === 'sites' ? 'No blocked entries found in the hosts file' : 'Done'); });
    v.push(V('Connection', 'ok', 'Internet reachable after the repair')); v.push(V('Demo mode', 'info', 'Simulated. Your network was not touched.'));
    return rep('Network Reset', v, []);
  };
  R.security = function (o) {
    var v = [V('Security score', 'info', o.fix ? '94 / 100' : '82 / 100'), V('Drive encryption (BitLocker)', 'warn', 'Not enabled on C:'), V('Firewall', 'ok', 'On for all profiles'), V('Antivirus', 'ok', 'Microsoft Defender active'), V('SMBv1', o.fix ? 'ok' : 'warn', o.fix ? 'Disabled' : 'Enabled'), V('UAC', 'ok', 'Enabled'), V('Windows updates', 'ok', 'Up to date'), V('Remote Desktop NLA', 'ok', 'Required'), V('Guest account', o.fix ? 'ok' : 'warn', o.fix ? 'Disabled' : 'Enabled')];
    if (o.fix) v.push(V('Safe fixes applied', 'ok', 'SMBv1 and Guest account (demo)')); return rep('Security Check', v, []);
  };
  R.handover = function (o) {
    return rep('Handover Report', [V('Client', 'info', o.client || '-'), V('Technician', 'info', o.tech || '-'), V('Security score', 'info', '82 / 100'), V('Windows license', 'ok', 'Licensed'), V('Disk space', 'ok', 'C: 182 GB free of 476 GB')],
      [{ title: 'Device', cols: ['Item', 'Value'], rows: [['Computer', HOST], ['Model', 'Dell OptiPlex 7090'], ['Processor', 'Intel Core i7-11700'], ['Memory', '16 GB'], ['Windows', 'Windows 11 Pro 23H2']] }, { title: 'Network', cols: ['Adapter', 'IP', 'Status'], rows: [['Ethernet', '192.168.1.37', 'Connected']] }, { title: 'Installed programs', cols: ['Program', 'Version'], rows: [['7-Zip', '23.01'], ['Google Chrome', '131.0'], ['VLC media player', '3.0.20'], ['Adobe Acrobat Reader', '24.002']], note: o.notes || '' }]);
  };
  R.offline = function (o) {
    var n = (o.packages || []).length;
    return rep('Offline Pack', [V('Installers downloaded', 'ok', n + ' program(s)'), V('Install script', 'ok', 'Install-All.bat'), V('Demo mode', 'info', 'Simulated. Nothing was downloaded to your computer.')], [{ title: 'Packages', cols: ['Package'], rows: (o.packages || []).slice(0, 40).map(function (p) { return [p]; }) }], { dest: o.dest || (DOCS + '\\JupiterOX-Pack') });
  };
  var DG = {
    slow: [V('Memory usage', 'warn', '91% of 16 GB in use'), V('Startup programs', 'warn', '19 startup items, 7 of them heavy'), V('Processor load', 'ok', '12% average'), V('Disk space', 'ok', 'C: 182 GB free'), V('Uptime', 'warn', '23 days since the last restart'), V('Likely cause', 'info', 'Memory is almost full and many programs start with Windows'), V('What to do', 'info', 'Restart the PC, disable heavy startup items and close unused browser tabs')],
    net: [V('Router', 'ok', 'Reachable in 2 ms'), V('DNS', 'ok', 'google.com resolved in 38 ms'), V('Internet', 'ok', 'Connected'), V('Proxy', 'warn', 'A proxy is configured on this PC'), V('Likely cause', 'info', 'A leftover proxy setting can slow or block pages'), V('What to do', 'info', 'Open Network reset, keep the WinHTTP proxy step on and run the repair')],
    printer: [V('Print Spooler service', 'ok', 'Running'), V('Print queue', 'warn', '3 stuck jobs'), V('Default printer', 'ok', 'HP LaserJet Pro M404dn'), V('Printer reachable', 'ok', '192.168.1.45 answers'), V('Likely cause', 'info', 'Stuck jobs are blocking the queue'), V('What to do', 'info', 'Clear the print queue and restart the Print Spooler service')],
    disk: [V('Disk space', 'bad', 'C: only 9 GB free of 476 GB'), V('Recycle Bin', 'warn', '12 GB'), V('Windows Update cache', 'warn', '6.4 GB'), V('Temporary files', 'warn', '4.1 GB'), V('Likely cause', 'info', 'Caches and old files fill the system drive'), V('What to do', 'info', 'Run System cleaner, then review Windows.old')],
    crash: [V('Blue screens (30 days)', 'warn', '2 in the last 30 days'), V('Unexpected shutdowns', 'warn', '3 in the last 30 days'), V('Disk health', 'ok', 'Healthy'), V('Memory errors', 'ok', 'None reported'), V('Drivers', 'warn', 'A graphics driver faulted twice'), V('Likely cause', 'info', 'An outdated or faulty graphics driver'), V('What to do', 'info', 'Update the graphics driver from the vendor and watch for a week')],
    update: [V('Windows Update service', 'ok', 'Running'), V('Pending restart', 'warn', 'A restart is waiting'), V('Free space', 'ok', '182 GB free'), V('Last installed update', 'info', '5 days ago'), V('Likely cause', 'info', 'A pending restart blocks new updates'), V('What to do', 'info', 'Restart the PC, then check for updates again')],
    general: [V('Battery', 'ok', 'Health 92%'), V('Storage space', 'ok', 'C: 182 GB free'), V('Disk health', 'ok', 'Healthy'), V('Security score', 'info', '82 / 100'), V('Uptime', 'warn', '23 days since the last restart'), V('Event logs', 'ok', 'No critical errors'), V('Likely cause', 'info', 'No major problem found'), V('What to do', 'info', 'Restart the PC to clear the long uptime')]
  };
  R.diagnose = function (o) { return rep('Smart Diagnosis', DG[o.symptom] || DG.general, []); };
  R.drivers = function (o) {
    var a = o.action;
    if (a === 'scan') return rep('Driver Scan', [V('Missing or faulty drivers', 'ok', 'None found'), V('Third-party drivers', 'info', '14 installed, the oldest from 2021'), V('Windows Update', 'ok', '0 driver updates pending')], [{ title: 'Older third-party drivers', cols: ['Driver', 'Version', 'Date'], rows: [['Realtek Audio', '6.0.9235.1', '2021-07-12'], ['Intel Chipset', '10.1.19222', '2022-03-08'], ['Dell Touchpad', '19.5.4.1', '2022-09-30']] }]);
    if (a === 'install_wu') return rep('Drivers from Windows Update', [V('Restore point', o.restorePoint ? 'ok' : 'info', o.restorePoint ? 'Created before installing' : 'Skipped'), V('Drivers installed', 'ok', '2 drivers'), V('Restart', 'info', 'A restart may be needed'), V('Demo mode', 'info', 'Simulated. Nothing was installed.')], []);
    if (a === 'backup') return rep('Driver backup', [V('Drivers exported', 'ok', '187 drivers'), V('Destination', 'info', o.dest || (DOCS + '\\DriversBackup')), V('Demo mode', 'info', 'Simulated. Nothing was written to your disk.')], [], { dest: o.dest || (DOCS + '\\DriversBackup') });
    if (a === 'restore') return rep('Driver restore', [V('Drivers installed', 'ok', '187 .inf drivers'), V('Demo mode', 'info', 'Simulated. Nothing was installed.')], []);
    return rep('Hardware scan', [V('Devices', 'ok', 'Windows scanned for hardware changes'), V('New devices', 'info', 'None found')], []);
  };


  /* ---------- Arabic text for the sample reports (the real tool localizes its reports too) ---------- */
  var AR = {"Battery":"البطارية","Storage space":"مساحة التخزين","Disk health":"صحة القرص","Event logs":"سجلات الأحداث","Blue screens (30 days)":"الشاشات الزرقاء (30 يوماً)","Unexpected shutdowns (30 days)":"إيقاف التشغيل المفاجئ (30 يوماً)","Crashes (30 days)":"الأعطال (30 يوماً)","Memory usage":"استخدام الذاكرة","Uptime":"مدة التشغيل","Memory (RAM)":"الذاكرة (RAM)","Storage":"التخزين","Processor (CPU)":"المعالج (CPU)","Motherboard":"اللوحة الأم","Graphics":"الرسوميات","Windows 11 readiness":"جاهزية ويندوز 11","Current Windows":"ويندوز الحالي","Recycle Bin":"سلة المحذوفات","Key services":"الخدمات الأساسية","System events (24 h)":"أحداث النظام (24 ساعة)","Remote sign-ins":"تسجيلات الدخول عن بُعد","Accounts":"الحسابات","USB history":"سجل USB","Startup programs":"برامج بدء التشغيل","Threat detections":"التهديدات المكتشفة","Windows":"ويندوز","Office":"أوفيس","Demo mode":"وضع التجربة","Security score":"درجة الأمان","Drive encryption (BitLocker)":"تشفير القرص (BitLocker)","Firewall":"الجدار الناري","Antivirus":"مضاد الفيروسات","Windows updates":"تحديثات ويندوز","Remote Desktop NLA":"مصادقة سطح المكتب البعيد","Guest account":"حساب الضيف","Safe fixes applied":"الإصلاحات الآمنة المطبّقة","Likely cause":"السبب المحتمل","What to do":"ما يجب فعله","Processor load":"حمل المعالج","Disk space":"مساحة القرص","Router":"الراوتر","Internet":"الإنترنت","Proxy":"البروكسي","Print Spooler service":"خدمة الطباعة","Print queue":"طابور الطباعة","Default printer":"الطابعة الافتراضية","Printer reachable":"الوصول إلى الطابعة","Windows Update cache":"ذاكرة تحديثات ويندوز","Temporary files":"الملفات المؤقتة","Memory errors":"أخطاء الذاكرة","Drivers":"التعريفات","Windows Update service":"خدمة Windows Update","Pending restart":"إعادة تشغيل معلّقة","Free space":"المساحة الحرة","Last installed update":"آخر تحديث مثبّت","Space recovered":"المساحة المستردة","Files in use":"ملفات قيد الاستخدام",
    "Health 92% - 3 h 40 min on battery":"الصحة 92% - 3 ساعات و40 دقيقة على البطارية","C: 182 GB free of 476 GB":"C: متاح 182 جيجابايت من 476","C: Healthy (SMART OK)":"C: سليم (SMART جيد)","No critical errors in the last 7 days":"لا أخطاء حرجة في آخر 7 أيام","None":"لا شيء","2 application crashes":"تعطّل تطبيقين","9.1 of 16 GB (57%)":"9.1 من 16 جيجابايت (57%)","19 days since the last restart":"مرّت 19 يوماً منذ آخر إعادة تشغيل","16 GB installed":"مثبّت 16 جيجابايت","476 GB SSD, 182 GB free":"SSD سعة 476 جيجابايت، متاح 182","Intel Core i7-11700, 8 cores":"Intel Core i7-11700، ‏8 أنوية","This PC meets the requirements":"هذا الجهاز يحقق المتطلبات","12 items, 340 MB":"12 عنصراً، 340 ميجابايت","All disks healthy":"كل الأقراص سليمة","All key services are running":"كل الخدمات الأساسية تعمل","No errors":"لا أخطاء","3 local accounts":"3 حسابات محلية","4 devices seen":"ظهرت 4 أجهزة","11 startup items":"11 عنصر بدء تشغيل","Active, signatures up to date":"نشط والتعريفات محدّثة","Windows 11 Pro - Licensed":"Windows 11 Pro - مرخّص","Microsoft Office - Licensed":"Microsoft Office - مرخّص","This action was simulated. Nothing was changed on your computer.":"هذا الإجراء محاكى. لم يتغير شيء على جهازك.","Not enabled on C:":"غير مفعّل على C:","On for all profiles":"يعمل في كل الملفات الشخصية","Microsoft Defender active":"Microsoft Defender نشط","Enabled":"مفعّل","Disabled":"معطّل","Up to date":"محدّث","Required":"مطلوبة","SMBv1 and Guest account (demo)":"SMBv1 وحساب الضيف (تجربة)",
    "91% of 16 GB in use":"91% من 16 جيجابايت مستخدم","19 startup items, 7 of them heavy":"19 عنصر بدء تشغيل، 7 منها ثقيلة","12% average":"متوسط 12%","C: 182 GB free":"C: متاح 182 جيجابايت","23 days since the last restart":"مرّت 23 يوماً منذ آخر إعادة تشغيل","Memory is almost full and many programs start with Windows":"الذاكرة شبه ممتلئة وبرامج كثيرة تبدأ مع ويندوز","Restart the PC, disable heavy startup items and close unused browser tabs":"أعد تشغيل الجهاز وعطّل عناصر بدء التشغيل الثقيلة وأغلق تبويبات المتصفح غير المستخدمة","Reachable in 2 ms":"يستجيب خلال 2 مللي ثانية","google.com resolved in 38 ms":"تم تحليل google.com خلال 38 مللي ثانية","Connected":"متصل","A proxy is configured on this PC":"يوجد بروكسي مُعدّ على هذا الجهاز","A leftover proxy setting can slow or block pages":"إعداد بروكسي متبقٍ قد يبطئ الصفحات أو يحجبها","Open Network reset, keep the WinHTTP proxy step on and run the repair":"افتح إعادة ضبط الشبكة وأبقِ خطوة بروكسي WinHTTP مفعّلة ثم شغّل الإصلاح","Running":"يعمل","3 stuck jobs":"3 مهام عالقة","192.168.1.45 answers":"192.168.1.45 يستجيب","Stuck jobs are blocking the queue":"المهام العالقة تعطّل الطابور","Clear the print queue and restart the Print Spooler service":"امسح طابور الطباعة وأعد تشغيل خدمة الطباعة","C: only 9 GB free of 476 GB":"C: متاح 9 جيجابايت فقط من 476","12 GB":"12 جيجابايت","6.4 GB":"6.4 جيجابايت","4.1 GB":"4.1 جيجابايت","Caches and old files fill the system drive":"الملفات المؤقتة والقديمة تملأ قرص النظام","Run System cleaner, then review Windows.old":"شغّل منظّف النظام ثم راجع Windows.old","2 in the last 30 days":"2 خلال آخر 30 يوماً","3 in the last 30 days":"3 خلال آخر 30 يوماً","Healthy":"سليم","None reported":"لا شيء مُبلَّغ","A graphics driver faulted twice":"تعطّل تعريف الرسوميات مرتين","An outdated or faulty graphics driver":"تعريف رسوميات قديم أو معطوب","Update the graphics driver from the vendor and watch for a week":"حدّث تعريف الرسوميات من موقع الشركة المصنّعة وراقب لمدة أسبوع","A restart is waiting":"إعادة تشغيل بانتظارك","5 days ago":"قبل 5 أيام","A pending restart blocks new updates":"إعادة تشغيل معلّقة تمنع التحديثات الجديدة","Restart the PC, then check for updates again":"أعد تشغيل الجهاز ثم افحص التحديثات مجدداً","Health 92%":"الصحة 92%","No critical errors":"لا أخطاء حرجة","No major problem found":"لم تُرصد مشكلة كبيرة","Restart the PC to clear the long uptime":"أعد تشغيل الجهاز لإنهاء مدة التشغيل الطويلة",
    "System":"النظام","Disks":"الأقراص","Item":"البند","Value":"القيمة","Drive":"القرص","Type":"النوع","Size":"الحجم","Free":"المتاح","Device":"الجهاز","Last connected":"آخر اتصال","Name":"الاسم","Location":"الموقع","Memory modules":"وحدات الذاكرة","Slot":"الفتحة","Speed":"السرعة","Computer":"الكمبيوتر","Memory":"الذاكرة","Processor":"المعالج"};
  function iso(x) { return typeof x === 'string' && /[A-Za-z]/.test(x) ? '\u2066' + x + '\u2069' : x; }
  function tr(x) { return AR[x] !== undefined ? AR[x] : iso(x); }
  function localize(r) {
    if (lang() !== 'ar' || !r || !r.verdicts) return r;
    r.verdicts = r.verdicts.map(function (v) { return { name: tr(v.name), status: v.status, detail: tr(v.detail) }; });
    r.sections = (r.sections || []).map(function (s) { return { title: tr(s.title), cols: (s.cols || []).map(tr), rows: (s.rows || []).map(function (row) { return row.map(function (c) { return iso(String(c)); }); }), note: s.note }; });
    return r;
  }

  /* ---------- backup job ---------- */
  function bkStart(b) {
    var arch = b.mode === 'archive', id = 'b' + (st.seq++), total = b.kind === 'file' ? 1.2 * GB : b.kind === 'partition' ? 41 * GB : 14.6 * GB;
    st.jobs[id] = { id: id, bk: true, o: b, start: Date.now(), pausedTotal: 0, paused: false, pauseAt: 0, cancelled: false, dur: arch ? 15000 : 10000, total: total, files: b.kind === 'file' ? 1 : 48210, arch: arch };
    return id;
  }
  var CUR = ['C:\\Users\\Demo\\Documents\\Projects\\plan-2026.xlsx', 'C:\\Users\\Demo\\Pictures\\Trip\\IMG_4021.jpg', 'C:\\Users\\Demo\\Videos\\meeting-recording.mp4', 'C:\\Users\\Demo\\Documents\\Contracts\\agreement.pdf', 'C:\\Users\\Demo\\Desktop\\notes.docx', 'C:\\Users\\Demo\\Music\\playlist.mp3'];
  function bkStatus(id) {
    var j = st.jobs[id]; if (!j) return { state: 'error', message: 'Unknown job' };
    var now = j.paused ? j.pauseAt : Date.now(), el = now - j.start - j.pausedTotal, p = Math.max(0, Math.min(1, el / j.dur)), vs = el * 3 / 1000;
    var pct = p < 0.06 ? 0 : Math.min(100, (p - 0.06) / 0.94 * 100), done = j.total * pct / 100, base = j.arch ? 300e6 : 540e6;
    var sp = pct > 0 && p < 1 ? base * (0.82 + 0.2 * Math.sin(vs / 2.1) + 0.08 * Math.sin(vs * 1.7)) : 0, avg = vs > 0 && pct > 0 ? done / vs : 0;
    var state = j.cancelled ? 'cancelled' : j.paused ? 'paused' : p >= 1 ? 'done' : p < 0.06 ? 'scanning' : (j.o.verify && p > 0.92 ? 'verifying' : (j.arch ? 'compressing' : 'copying'));
    var ci = Math.floor(el / 450);
    return { state: state, percent: pct, speed: sp, avgSpeed: avg, bytesDone: Math.round(done), bytesTotal: Math.round(j.total), filesDone: Math.floor(j.files * pct / 100), filesTotal: p < 0.06 ? Math.floor(j.files * p / 0.06) : j.files, filesSkipped: 0, cloudSkipped: 0, elapsed: vs, eta: pct > 1 && avg > 0 ? (j.total - done) / avg : -1, threads: 8, errors: 0, current: [CUR[ci % 6], CUR[(ci + 2) % 6], CUR[(ci + 4) % 6]], phase: state === 'done' ? 'Completed' : state === 'scanning' ? 'Reading the file list' : '', dest: j.o.dst || 'E:\\Backup', mode: j.o.mode, outputSize: j.arch ? Math.round(j.total * 0.62) : 0, sameDisk: false, move: j.o.op === 'move', instant: false, message: state === 'done' ? '' : '' };
  }

  /* ---------- router ---------- */
  var PRN = ['HP Universal Printing PCL 6', 'Microsoft Print To PDF', 'Canon Generic Plus PCL6', 'Brother Universal Printer'];
  function printers() { if (!st.printers) st.printers = [{ name: 'HP LaserJet Pro M404dn', driver: PRN[0], port: 'IP_192.168.1.45', host: '192.168.1.45', isDefault: true, network: true }, { name: 'Microsoft Print to PDF', driver: PRN[1], port: 'PORTPROMPT:', isDefault: false, network: false }]; return st.printers; }
  var FLEET = [['ACC-PC-01', 'sara', '192.168.1.21', 'Windows 11 Pro', 'OptiPlex 7090', 61, 92, 4, 0, []], ['ACC-PC-02', 'omar', '192.168.1.22', 'Windows 11 Pro', 'OptiPlex 7090', 14, 88, 12, 0, ['disk']], ['HR-LAP-03', 'mona', '192.168.1.35', 'Windows 10 Pro', 'ThinkPad E14', 48, 64, 41, 0, ['sec', 'uptime']], ['SALES-PC-04', 'adel', '192.168.1.41', 'Windows 11 Pro', 'EliteDesk 800', 37, 90, 2, 0, []], ['SALES-PC-05', 'hany', '192.168.1.42', 'Windows 11 Pro', 'EliteDesk 800', 52, 86, 9, 4, ['stale']], ['MGR-LAP-06', 'khaled', '192.168.1.50', 'Windows 11 Pro', 'Latitude 5440', 70, 95, 1, 0, []]];
  function route(url, b) {
    switch (url) {
      case '/api/sysinfo': return { ok: true, osKey: 'win11', osName: 'Windows 11 Pro', osVersion: '23H2', build: '22631', arch: '64-bit', maker: 'Dell', model: 'OptiPlex 7090', cpu: 'Intel Core i7-11700', ram: 16, gpus: [{ name: 'Intel UHD Graphics 750', version: '31.0.101.2125' }], arm: false, vm: false, problems: [], vendor: [{ n: 'Dell Command | Update', w: 'Dell.CommandUpdate', u: 'https://www.dell.com/support' }] };
      case '/api/generate': return { ok: true, count: (b.packages || []).length, path: DOCS + '\\JupiterOX\\Install-Selected.bat' };
      case '/api/run': say('Demo: on a real PC this would start the installer.', 'تجربة: على جهاز حقيقي سيبدأ المثبّت هنا.'); return { ok: true };
      case '/api/open-folder': say('Demo: this would open the folder in Explorer.', 'تجربة: سيفتح المجلد في المستكشف هنا.'); return { ok: true };
      case '/api/open-url': say('Demo: this would open the page in your browser.', 'تجربة: ستفتح الصفحة في المتصفح هنا.'); return { ok: true };
      case '/api/browse': return { ok: true, path: b.kind === 'file' ? DOCS + '\\report.xlsx' : DOCS };
      case '/api/driver-action': say('Demo: this would start on a real PC.', 'تجربة: سيبدأ هذا على جهاز حقيقي.'); return { ok: true };
      case '/api/printers/installed': return { ok: true, installed: printers(), drivers: PRN };
      case '/api/printers/scan': return { ok: true, installed: printers(), drivers: PRN, subnets: ['192.168.1.0/24'], found: [{ ip: '192.168.1.45', model: 'HP LaserJet Pro M404dn', host: 'HP-M404', mac: '3C:2A:F4:1B:22:9E', ports: [80, 443, 9100], installed: true }, { ip: '192.168.1.52', model: 'Canon imageRUNNER 2630i', host: 'CANON-2630', mac: '00:1E:8F:7A:10:C4', ports: [80, 515, 9100], installed: printers().some(function (p) { return p.host === '192.168.1.52'; }) }, { ip: '192.168.1.60', model: 'Brother HL-L2350DW', host: 'BRW0C9D92', mac: '84:25:3F:11:A0:5B', ports: [80, 9100], installed: printers().some(function (p) { return p.host === '192.168.1.60'; }) }] };
      case '/api/printers/add': printers().push({ name: b.name, driver: b.driver, port: 'IP_' + b.ip, host: b.ip, isDefault: false, network: true }); return { ok: true };
      case '/api/backup/info': return { ok: true, running: false, job: null, cores: 8, has7z: true, drives: [{ letter: 'C:', label: 'System', type: 'SSD', fs: 'NTFS', free: 182, size: 476 }, { letter: 'D:', label: 'Data', type: 'HDD', fs: 'NTFS', free: 640, size: 931 }, { letter: 'E:', label: 'Backup', type: 'USB', fs: 'exFAT', free: 118, size: 119 }] };
      case '/api/backup/start': return { ok: true, id: bkStart(b) };
      case '/api/backup/status': return bkStatus(b.id);
      case '/api/backup/control': var j = st.jobs[b.id]; if (j) { if (b.action === 'pause' && !j.paused) { j.paused = true; j.pauseAt = Date.now(); } else if (b.action === 'resume' && j.paused) { j.pausedTotal += Date.now() - j.pauseAt; j.paused = false; } else if (b.action === 'cancel') j.cancelled = true; else if (b.action === 'open' || b.action === 'log') say('Demo: this would open the destination on a real PC.', 'تجربة: سيفتح الوجهة على جهاز حقيقي.'); } return { ok: true };
      case '/api/tool/info': return { ok: true, folders: { downloads: 'C:\\Users\\Demo\\Downloads', desktop: 'C:\\Users\\Demo\\Desktop', documents: DOCS, pictures: 'C:\\Users\\Demo\\Pictures', videos: 'C:\\Users\\Demo\\Videos', music: 'C:\\Users\\Demo\\Music' }, logs: st.orgLogs };
      case '/api/tool/run': return { ok: true, id: newJob(b.tool, b.opts) };
      case '/api/tool/status': return toolStatus(b.id);
      case '/api/tool/result': var jj = st.jobs[b.id]; return jj && R[jj.tool] ? localize(R[jj.tool](jj.opts || {})) : { ok: false };
      case '/api/tool/control': if (st.jobs[b.id]) st.jobs[b.id].cancelled = true; return { ok: true };
      case '/api/speed/targets': return { ok: false };
      case '/api/profiles/list': return { ok: true, profiles: st.profiles };
      case '/api/profiles/save': if (!b.name || !String(b.name).trim()) return { ok: false, message: 'Enter a name' }; st.profiles = st.profiles.filter(function (p) { return p.name !== b.name; }); st.profiles.push({ name: String(b.name).slice(0, 60), apps: b.apps || [] }); return { ok: true, profiles: st.profiles };
      case '/api/profiles/delete': st.profiles = st.profiles.filter(function (p) { return p.name !== b.name; }); return { ok: true, profiles: st.profiles };
      case '/api/settings/get': return { ok: true, version: '1.5.0', updateUrl: st.updateUrl, log: 'C:\\ProgramData\\JupiterOX\\activity.log', sessionMin: 30, legacy: false };
      case '/api/settings/set': st.updateUrl = String(b.updateUrl || '').trim(); return { ok: true };
      case '/api/auth/change': if (b.current !== st.pass) return { ok: false, message: 'The current password is incorrect.' }; if (!b['new'] || String(b['new']).length < 8) return { ok: false, message: 'The new password must be 8 characters or more.' }; st.pass = b['new']; return { ok: true };
      case '/api/update/check': return st.updateUrl ? { ok: true, latest: '1.5.0', newer: false, notes: '' } : { ok: false, message: 'Enter the update manifest address first.' };
      case '/api/update/download': return { ok: false, message: 'Demo mode: nothing is downloaded.' };
      case '/api/log/tail': return { ok: true, text: stamp() + '  INFO  Session started\n' + stamp() + '  INFO  Interface opened (demo)\n' + stamp() + '  INFO  Sample data loaded' };
      case '/api/agent/status': return { ok: true, installed: st.agent, state: st.agent ? 'Ready' : '', last: st.agent ? stamp() : '', lastResult: 0, next: st.agent ? 'Tomorrow 12:00' : '', share: st.share, fleet: st.share };
      case '/api/agent/install': if (!b.share || !String(b.share).trim()) return { ok: false, message: 'Enter the shared folder first.' }; st.agent = true; st.share = b.share; st.fleetOn = true; return { ok: true, installed: true, state: 'Ready', last: '', lastResult: 0, next: 'Tomorrow ' + (b.time || '12:00'), share: b.share, fleet: b.share };
      case '/api/agent/run': return { ok: true };
      case '/api/agent/remove': st.agent = false; return { ok: true, installed: false, state: '', share: st.share };
      case '/api/fleet/list': if (b.path) { st.share = b.path; st.fleetOn = true; } if (!st.fleetOn) return { ok: true, computers: [] };
        return { ok: true, computers: FLEET.map(function (f) { return { computer: f[0], user: f[1], ip: f[2], os: f[3], model: f[4], diskFreePct: f[5], score: f[6], uptimeDays: f[7], time: stamp().slice(0, 10) + ' 0' + (6 + f[8]) + ':30', alerts: f[9] }; }) };
      default: return { ok: true };
    }
  }
  var wait = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };
  window.fetch = function (url, opt) {
    if (typeof url === 'string' && url.indexOf('/api/') === 0) {
      var b = {}; try { b = JSON.parse((opt && opt.body) || '{}'); } catch (e) { }
      return wait(40 + Math.random() * 90).then(function () { var out; try { out = route(url, b); } catch (e) { out = { ok: false, message: String(e && e.message || e) }; } return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); });
    }
    return realFetch(url, opt);
  };
})();
