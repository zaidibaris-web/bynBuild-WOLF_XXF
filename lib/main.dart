import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart' show SSHClient, SSHSocket;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart' show FilePicker;
import 'package:flutter_v2ray/flutter_v2ray.dart';
import 'package:openvpn_flutter/openvpn_flutter.dart' show OpenVPN;
import 'package:mobile_scanner/mobile_scanner.dart' show MobileScanner;
import 'package:qr_flutter/qr_flutter.dart' show QrImageView;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const ch = MethodChannel('mytunnel/vpn');
void Function(V2RayStatus)? v2Listener;
final FlutterV2ray v2 =
    FlutterV2ray(onStatusChanged: (s) => v2Listener?.call(s));

const telegramUrl = 'https://t.me/ZAIDIOFFCIEL_FREE';
const appName = 'WOLF TUNNEL';
const devUrl = 'https://t.me/zaidi_vps';
const bool isAdmin = bool.fromEnvironment('ADMIN', defaultValue: true);
const String subUrl = String.fromEnvironment('SUB_URL', defaultValue: '');
const buildTag = isAdmin ? 'build 13 • ADMIN' : 'build 13 • USER';

const kBg = Color(0xFF0A0E1A);
const kBg2 = Color(0xFF0D1324);
const kCard = Color(0xFF131A2E);
const kCyan = Color(0xFF00E5FF);
const kViolet = Color(0xFF7C4DFF);
const kGreen = Color(0xFF00F5A0);


Future<void> openLink(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

String applySharing(String cfg, bool on, String user, String pass) {
  if (!on) return cfg;
  try {
    final j = Map<String, dynamic>.from(jsonDecode(cfg) as Map);
    final inb = List<dynamic>.from(j['inbounds'] as List);
    final hasAuth = user.isNotEmpty;
    final accounts = [
      {'user': user, 'pass': pass}
    ];
    inb.add({
      'tag': 'in_share_socks',
      'port': 1081,
      'protocol': 'socks',
      'listen': '0.0.0.0',
      'settings': {
        'auth': hasAuth ? 'password' : 'noauth',
        if (hasAuth) 'accounts': accounts,
        'udp': false,
        'userLevel': 8
      },
    });
    inb.add({
      'tag': 'in_share_http',
      'port': 10809,
      'protocol': 'http',
      'listen': '0.0.0.0',
      'settings': {if (hasAuth) 'accounts': accounts, 'userLevel': 8},
    });
    j['inbounds'] = inb;
    return jsonEncode(j);
  } catch (_) {
    return cfg;
  }
}

Future<Map<String, dynamic>> ghUser(String token) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await c.getUrl(Uri.parse('https://api.github.com/user'));
    req.headers.set('Authorization', 'Bearer $token');
    req.headers.set('Accept', 'application/vnd.github+json');
    req.headers.set('User-Agent', 'WolfTunnel');
    final res = await req.close().timeout(const Duration(seconds: 25));
    final text = await res.transform(utf8.decoder).join();
    var login = '', m = '';
    try {
      final j = jsonDecode(text) as Map;
      login = '${j['login'] ?? ''}';
      m = '${j['message'] ?? ''}';
    } catch (_) {}
    return {
      'code': res.statusCode,
      'scopes': res.headers.value('x-oauth-scopes') ?? '',
      'login': login,
      'msg': m
    };
  } finally {
    c.close(force: true);
  }
}

Future<Map<String, dynamic>> ghRequest(
    String method, String url, String token, Map<String, dynamic> body) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await c.openUrl(method, Uri.parse(url));
    req.headers.set('Authorization', 'Bearer $token');
    req.headers.set('Accept', 'application/vnd.github+json');
    req.headers.set('User-Agent', 'WolfTunnel');
    req.headers.set('X-GitHub-Api-Version', '2022-11-28');
    req.headers.contentType = ContentType.json;
    final data = utf8.encode(jsonEncode(body));
    req.headers.contentLength = data.length;
    req.add(data);
    final res = await req.close().timeout(const Duration(seconds: 30));
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      var m = '';
      try {
        m = '${(jsonDecode(text) as Map)['message'] ?? ''}';
      } catch (_) {}
      throw 'فشل النشر (HTTP ${res.statusCode}) $m';
    }
    return Map<String, dynamic>.from(jsonDecode(text) as Map);
  } finally {
    c.close(force: true);
  }
}

String? parseSubInput(String input) {
  final t = input.trim();
  try {
    if (t.toUpperCase().startsWith('WOLF:')) {
      final u = utf8
          .decode(base64Url.decode(base64Url.normalize(t.substring(5).trim())));
      return u.startsWith('http') ? u : null;
    }
  } catch (_) {
    return null;
  }
  return t.startsWith('http') ? t : null;
}

Future<String> fetchUrl(String url) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final req = await c.getUrl(Uri.parse(url));
    req.headers.set('Cache-Control', 'no-cache');
    final res = await req.close().timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw 'تعذّر جلب الملف (HTTP ${res.statusCode})';
    return await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
  } finally {
    c.close(force: true);
  }
}

int parseBytes(dynamic v) {
  if (v is num) return v.toInt();
  final m = RegExp(r'([\d.]+)\s*([kKmMgG]?)').firstMatch('$v');
  if (m == null) return 0;
  final n = double.tryParse(m.group(1)!) ?? 0;
  const mul = {'': 1, 'k': 1024, 'm': 1048576, 'g': 1073741824};
  return (n * (mul[m.group(2)!.toLowerCase()] ?? 1)).toInt();
}

List<int> xorCrypt(List<int> data, String hwid, List<int> nonce) {
  final key = sha256.convert(utf8.encode('wolf-tunnel-v2|$hwid|k9#Zp')).bytes;
  final ks = <int>[];
  var i = 0;
  while (ks.length < data.length) {
    ks.addAll(Hmac(sha256, key)
        .convert([...nonce, i & 255, (i >> 8) & 255, (i >> 16) & 255]).bytes);
    i++;
  }
  return List<int>.generate(data.length, (k) => data[k] ^ ks[k]);
}

Map<String, dynamic> buildEnvelope(
    {required List<Server> list,
    required String name,
    required String note,
    required bool lock,
    String hwid = '',
    int expiry = 0,
    bool noWifi = false,
    bool noRoot = false}) {
  final payload = utf8.encode(jsonEncode({
    'servers': list
        .map((e) => {'n': e.name, 'c': e.config, 't': e.type, 'x': e.extra})
        .toList()
  }));
  final rnd = Random.secure();
  final nonce = List<int>.generate(12, (_) => rnd.nextInt(256));
  final data = lock ? xorCrypt(payload, hwid, nonce) : payload;
  return {
    'app': appName,
    'v': 2,
    'name': name,
    'note': note,
    'enc': lock,
    'hwid': hwid,
    'expiry': expiry,
    'noWifi': noWifi,
    'noRoot': noRoot,
    'nonce': base64.encode(nonce),
    'data': base64.encode(data),
  };
}

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: appName,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
                  seedColor: kViolet, brightness: Brightness.dark)
              .copyWith(
                  primary: kCyan,
                  secondary: kViolet,
                  surface: kCard,
                  primaryContainer: const Color(0xFF12324A)),
          scaffoldBackgroundColor: kBg,
          appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true),
          cardTheme: CardTheme(
              color: kCard,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: Colors.white10))),
          drawerTheme: const DrawerThemeData(backgroundColor: kBg2),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: kViolet, foregroundColor: Colors.white),
        ),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Home(),
      );
}

class Server {
  String name;
  String config;
  String type; // v2 | ssh | ovpn
  bool locked;
  String extra;
  Map<String, dynamic> rules;
  Server(this.name, this.config,
      [this.type = 'v2',
      this.locked = false,
      this.extra = '',
      this.rules = const <String, dynamic>{}]);
  bool get hard => rules['hard'] == true;
  Map<String, dynamic> toJson() => {
        'n': name,
        'c': config,
        't': type,
        'l': locked,
        'x': extra,
        'r': rules
      };
  factory Server.fromJson(Map<String, dynamic> j) => Server(
      j['n'] as String,
      j['c'] as String,
      (j['t'] as String?) ?? 'v2',
      (j['l'] as bool?) ?? false,
      (j['x'] as String?) ?? '',
      j['r'] is Map
          ? Map<String, dynamic>.from(j['r'] as Map)
          : <String, dynamic>{});
  bool get isV2 => type == 'v2';
  bool get isSsh => type == 'ssh';
  bool get isOvpn => type == 'ovpn';
  Map<String, dynamic> get sshCfg {
    try {
      return Map<String, dynamic>.from(jsonDecode(config) as Map);
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  String get endpoint => locked
      ? 'محمي 🔒'
      : isV2
          ? 'V2Ray • ${config.split('://').first.toUpperCase()}'
          : isSsh
              ? '${sshCfg['ws'] == true ? 'SSH WS' : 'SSH'}${sshCfg['tls'] == true ? ' + TLS' : ''} • ${sshCfg['host'] ?? ''}:${sshCfg['port'] ?? ''}'
              : isOvpn
                  ? 'OpenVPN • ${RegExp(r'^\s*remote\s+(\S+)', multiLine: true).firstMatch(config)?.group(1) ?? ''}'
                  : '';
}

String fmt(int b) {
  const u = ['B', 'KB', 'MB', 'GB', 'TB'];
  double v = b.toDouble();
  int i = 0;
  while (v >= 1024 && i < 4) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(i == 0 ? 0 : 2)} ${u[i]}';
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  List<Server> servers = [];
  int sel = 0;
  bool connected = false, busy = false;
  String? active; // wg | v2
  Completer<bool>? v2c;
  final ssh = SshTunnel();
  String lastCfg = '';
  OpenVPN? ovpn;
  Completer<bool>? ovc;
  int ovRx = 0, ovTx = 0;
  int rx = 0, tx = 0, rxSpeed = 0, txSpeed = 0;
  DateTime? start;
  Timer? timer;
  SharedPreferences? prefs;
  bool shareOn = false;
  DateTime? lastSync;
  String subUrlPref = '';
  String shareUser = '', sharePass = '';

  @override
  void initState() {
    super.initState();
    v2Listener = onV2;
    WidgetsBinding.instance.addObserver(this);
    init();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    v2Listener = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkIncoming();
      final ls = lastSync;
      if (ls == null || DateTime.now().difference(ls).inMinutes >= 15) {
        syncSubscription(silent: true);
      }
    }
  }

  Future<void> checkIncoming() async {
    try {
      final t = await ch.invokeMethod<String>('takeImport');
      if (t != null && t.isNotEmpty && mounted) {
        importText(t, fallback: 'Server');
      }
    } catch (_) {}
  }

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    shareOn = prefs?.getBool('share_on') ?? false;
    shareUser = prefs?.getString('share_user') ?? '';
    sharePass = prefs?.getString('share_pass') ?? '';
    subUrlPref = prefs?.getString('sub_url') ?? '';
    final raw = prefs!.getString('servers');
    if (raw != null) {
      try {
        servers = (jsonDecode(raw) as List)
            .map((e) => Server.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((e) => e.type == 'v2' || e.type == 'ssh' || e.type == 'ovpn')
            .toList();
      } catch (_) {}
    }
    sel = prefs!.getInt('sel') ?? 0;
    if (sel >= servers.length) sel = 0;
    try {
      await v2.initializeV2Ray();
    } catch (_) {}
    ssh.onDrop = () {
      if (active == 'ssh') v2.stopV2Ray();
    };
    try {
      ovpn = OpenVPN(
        onVpnStatusChanged: (d) => onOvStatus(d),
        onVpnStageChanged: (st, raw) => onOvStage(st),
      );
      await ovpn!.initialize(
          groupIdentifier: 'group.com.vpn.mytunnel',
          providerBundleIdentifier: 'com.vpn.mytunnel.VPNExtension',
          localizedDescription: appName);
    } catch (_) {}
    if (mounted) setState(() {});
    checkIncoming();
    syncSubscription(silent: true);
  }

  void onV2(V2RayStatus s) {
    if (!mounted) return;
    if (s.state == 'CONNECTED') {
      final c = v2c;
      if (c != null && !c.isCompleted) c.complete(true);
      setState(() {
        if (active == null) {
          active = 'v2';
          connected = true;
          start ??= DateTime.now();
        }
        if (active == 'v2' || active == 'ssh') {
          rx = s.download;
          tx = s.upload;
          rxSpeed = s.downloadSpeed;
          txSpeed = s.uploadSpeed;
        }
      });
    } else if (s.state == 'DISCONNECTED' &&
        (active == 'v2' || active == 'ssh')) {
      if (active == 'ssh') ssh.stop();
      setState(() {
        connected = false;
        active = null;
        start = null;
        rxSpeed = 0;
        txSpeed = 0;
      });
    }
  }

  void onOvStage(dynamic st) {
    if (!mounted) return;
    final n = st.toString().split('.').last.toLowerCase();
    if (n == 'connected') {
      final c = ovc;
      if (c != null && !c.isCompleted) c.complete(true);
    } else if (n == 'denied' || n == 'error') {
      final c = ovc;
      if (c != null && !c.isCompleted) c.complete(false);
    } else if (n == 'disconnected' && active == 'ovpn') {
      setState(() {
        connected = false;
        active = null;
        start = null;
        rxSpeed = 0;
        txSpeed = 0;
      });
    }
  }

  void onOvStatus(dynamic d) {
    if (d == null) return;
    try {
      ovRx = parseBytes(d.byteIn);
      ovTx = parseBytes(d.byteOut);
    } catch (_) {}
  }

  void save() {
    prefs?.setString(
        'servers', jsonEncode(servers.map((e) => e.toJson()).toList()));
    prefs?.setInt('sel', sel);
  }

  String hashPin(String p) =>
      sha256.convert(utf8.encode('mytunnel:$p')).toString();

  Future<String?> pinDialog(String title) {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 8,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(hintText: '••••'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('تأكيد')),
        ],
      ),
    );
  }

  Future<bool> verifyPin() async {
    final saved = prefs?.getString('pin');
    if (saved == null) return true;
    final p = await pinDialog('أدخل الرمز السري');
    if (p == null) return false;
    if (hashPin(p) == saved) return true;
    msg('الرمز غير صحيح');
    return false;
  }

  Future<bool> createPin() async {
    final a = await pinDialog('أنشئ رمزًا سريًا (4 أرقام على الأقل)');
    if (a == null) return false;
    if (a.length < 4) {
      msg('الرمز قصير جدًا');
      return false;
    }
    final b = await pinDialog('أعد إدخال الرمز');
    if (b == null) return false;
    if (b != a) {
      msg('الرمزان غير متطابقين');
      return false;
    }
    await prefs?.setString('pin', hashPin(a));
    return true;
  }

  Future<bool> gate(int i) async {
    if (servers[i].hard) {
      msg('هذا السيرفر مقفل من صاحبه ولا يمكن تعديله أو مشاركته');
      return false;
    }
    return !servers[i].locked || await verifyPin();
  }

  Future<void> toggleLock(int i) async {
    final s = servers[i];
    if (s.hard) {
      msg('هذا السيرفر مقفل من صاحبه');
      return;
    }
    if (s.locked) {
      if (!await verifyPin()) return;
      setState(() => s.locked = false);
      msg('تم إلغاء حماية السيرفر');
    } else {
      if (prefs?.getString('pin') == null && !await createPin()) return;
      setState(() => s.locked = true);
      msg('تم حماية السيرفر');
    }
    save();
  }

  Future<void> shareApp() async {
    try {
      final src = await ch.invokeMethod<String>('apkPath');
      if (src == null) throw 'no apk';
      final dest = '${Directory.systemTemp.path}/WOLF_TUNNEL.apk';
      await File(src).copy(dest);
      await Share.shareXFiles(
          [XFile(dest, mimeType: 'application/vnd.android.package-archive', name: 'WOLF_TUNNEL.apk')],
          text: 'حمّل تطبيق $appName\n$telegramUrl');
    } catch (_) {
      msg('تعذّرت مشاركة التطبيق');
    }
  }

  Future<void> shareConfig([String fileName = 'wolf_tunnel_config']) async {
    var list = servers.where((e) => !e.hard).toList();
    if (list.any((e) => e.locked) && !await verifyPin()) {
      list = list.where((e) => !e.locked).toList();
      msg('السيرفرات المحمية لن تُضمَّن في الملف');
    }
    if (list.isEmpty) {
      msg('لا توجد سيرفرات قابلة للتصدير');
      return;
    }
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                ExportPage(list: list, defaultName: fileName)));
  }

  Future<String> deviceId() async {
    try {
      final id = await ch.invokeMethod<String>('hwid') ?? '';
      return sha256.convert(utf8.encode('wolf:$id')).toString().substring(0, 16);
    } catch (_) {
      return '';
    }
  }

  Future<void> showHwid() async {
    final id = await deviceId();
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('معرّف جهازك (HWID)'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SelectableText(id,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: 22, letterSpacing: 2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text('تم نسخه تلقائيًا. أرسله لمن سيصدّر لك ملفًا مرتبطًا بجهازك.',
              style: TextStyle(fontSize: 13)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسنًا'))
        ],
      ),
    );
  }

  Future<String?> checkRules(Server s) async {
    final r = s.rules;
    if (r.isEmpty) return null;
    final exp = (r['expiry'] as num?)?.toInt() ?? 0;
    if (exp > 0 && DateTime.now().millisecondsSinceEpoch > exp) {
      return 'انتهت صلاحية هذا السيرفر';
    }
    final hw = (r['hwid'] as String?) ?? '';
    if (hw.isNotEmpty && hw != await deviceId()) {
      return 'هذا السيرفر مخصص لجهاز آخر';
    }
    try {
      if (r['noWifi'] == true && await ch.invokeMethod<bool>('isWifi') == true) {
        return 'هذا السيرفر لا يعمل عبر WiFi، استخدم بيانات الهاتف';
      }
      if (r['noRoot'] == true &&
          await ch.invokeMethod<bool>('isRooted') == true) {
        return 'هذا السيرفر لا يعمل على أجهزة الروت';
      }
    } catch (_) {}
    return null;
  }

  Future<List<Server>> readEnvelope(Map j) async {
    final exp = (j['expiry'] as num?)?.toInt() ?? 0;
    if (exp > 0 && DateTime.now().millisecondsSinceEpoch > exp) {
      throw 'انتهت صلاحية هذا الملف';
    }
    final hw = ((j['hwid'] as String?) ?? '').toLowerCase();
    if (hw.isNotEmpty && hw != await deviceId()) {
      throw 'هذا الملف مخصص لجهاز آخر';
    }
    if (j['noRoot'] == true && await ch.invokeMethod<bool>('isRooted') == true) {
      throw 'هذا الملف لا يعمل على أجهزة الروت';
    }
    final enc = j['enc'] == true;
    final raw = base64.decode(j['data'] as String);
    final nonce = base64.decode(j['nonce'] as String);
    final bytes = enc ? xorCrypt(raw, hw, nonce) : raw;
    final m = jsonDecode(utf8.decode(bytes)) as Map;
    final rules = <String, dynamic>{
      'hard': enc,
      'hwid': hw,
      'noWifi': j['noWifi'] == true,
      'noRoot': j['noRoot'] == true,
      'expiry': exp,
      'note': (j['note'] ?? '').toString(),
    };
    return (m['servers'] as List).map((e) {
      final sv = Server.fromJson(Map<String, dynamic>.from(e as Map));
      sv.rules = rules;
      sv.locked = enc;
      return sv;
    }).toList();
  }

  Future<int> importText(String text, {String fallback = 'Server'}) async {
    final t = text.trim();
    final found = <Server>[];
    try {
      final j = jsonDecode(t);
      if (j is Map && j['v'] == 2 && j['data'] is String) {
        try {
          found.addAll(await readEnvelope(j));
        } on String catch (e) {
          msg(e);
          return 0;
        } catch (_) {
          msg('تعذّر فتح الملف (تالف أو مرتبط بجهاز آخر)');
          return 0;
        }
      } else if (isAdmin && j is Map && j['servers'] is List) {
        for (final e in j['servers'] as List) {
          found.add(
              Server.fromJson(Map<String, dynamic>.from(e as Map))..locked = false);
        }
      }
    } catch (_) {}
    if (!isAdmin && found.isEmpty) {
      msg('هذا الإصدار يقبل ملفات التحديث الرسمية فقط');
      return 0;
    }
    if (found.isEmpty &&
        RegExp(r'^\s*remote\s+\S+', multiLine: true).hasMatch(t) &&
        RegExp(r'^\s*(client|dev\s|proto\s)', multiLine: true).hasMatch(t)) {
      found.add(Server(fallback, t, 'ovpn'));
    }
    if (found.isEmpty) {
      for (final line in t.split(RegExp(r'\s+'))) {
        if (!RegExp(r'^(vmess|vless|trojan)://', caseSensitive: false)
            .hasMatch(line)) {
          continue;
        }
        try {
          final p = FlutterV2ray.parseFromURL(line);
          found.add(Server(p.remark.isEmpty ? fallback : p.remark, line, 'v2'));
        } catch (_) {}
      }
    }
    var added = 0;
    setState(() {
      for (final n in found) {
        if (!servers.any((e) => e.config == n.config)) {
          servers.add(n);
          added++;
        }
      }
    });
    if (added > 0) save();
    msg(found.isEmpty
        ? 'لم أجد سيرفرًا صالحًا في المحتوى'
        : added == 0
            ? 'لا توجد سيرفرات جديدة'
            : 'تمت إضافة $added سيرفر');
    final notes = found
        .map((e) => (e.rules['note'] ?? '').toString())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (added > 0 && notes.isNotEmpty && mounted) {
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('ملاحظة من المُرسل'),
          content: Text(notes.join('\n')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('حسنًا'))
          ],
        ),
      );
    }
    return added;
  }

  Future<void> importConfig() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    importText(d?.text ?? '');
  }

  Future<void> importFile() async {
    try {
      final r = await FilePicker.platform.pickFiles(withData: true);
      if (r == null) return;
      final f = r.files.single;
      final bytes = f.bytes ?? await File(f.path!).readAsBytes();
      importText(utf8.decode(bytes, allowMalformed: true),
          fallback: f.name.replaceAll(RegExp(r'\.[^.]*$'), ''));
    } catch (_) {
      msg('تعذّرت قراءة الملف');
    }
  }

  Future<void> addScan() async {
    final r = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const ScanPage()));
    if (r != null && mounted) importText(r);
  }

  Future<void> serverMenu(int i) async {
    final s = servers[i];
    final act = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.link),
              title: const Text('مشاركة كرابط / نص'),
              onTap: () => Navigator.pop(c, 'text')),
          ListTile(
              leading: const Icon(Icons.insert_drive_file_outlined),
              title: const Text('تصدير كملف (خيارات)'),
              onTap: () => Navigator.pop(c, 'file')),
          ListTile(
              leading: const Icon(Icons.qr_code_2),
              title: const Text('QR code'),
              onTap: () => Navigator.pop(c, 'qr')),
          ListTile(
              leading: Icon(s.locked ? Icons.lock_open : Icons.lock),
              title: Text(s.locked ? 'إلغاء الحماية' : 'حماية السيرفر'),
              onTap: () => Navigator.pop(c, 'lock')),
        ]),
      ),
    );
    if (act == null) return;
    if (act == 'lock') {
      toggleLock(i);
      return;
    }
    if (!await gate(i)) return;
    try {
      if (act == 'text') {
        await Share.share(s.config, subject: s.name);
      } else if (act == 'file') {
        if (!mounted) return;
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ExportPage(list: [s], defaultName: s.name)));
      } else if (act == 'qr') {
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis),
            content: SizedBox(
              width: 260,
              height: 260,
              child: QrImageView(
                data: s.config,
                backgroundColor: Colors.white,
                padding: const EdgeInsets.all(10),
                errorStateBuilder: (_, __) =>
                    const Center(child: Text('الإعداد طويل جدًا لعرضه كـ QR')),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c), child: const Text('إغلاق'))
            ],
          ),
        );
      }
    } catch (_) {
      msg('تعذّرت المشاركة');
    }
  }

  void msg(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> tick() async {
    if (!connected || !mounted) return;
    if (active == 'ovpn') {
      setState(() {
        rxSpeed = ovRx >= rx ? ovRx - rx : 0;
        txSpeed = ovTx >= tx ? ovTx - tx : 0;
        rx = ovRx;
        tx = ovTx;
      });
      return;
    }
    setState(() {});
  }

  Future<bool> hasInternet() async {
    try {
      final r = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return r.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (connected) {
        if (active == 'v2' || active == 'ssh') {
          v2.stopV2Ray();
        }
        if (active == 'ssh') await ssh.stop();
        if (active == 'ovpn') ovpn?.disconnect();
        connected = false;
        active = null;
        start = null;
        rxSpeed = 0;
        txSpeed = 0;
      } else {
        if (servers.isEmpty) {
          msg('أضف سيرفر أولاً');
          return;
        }
        if (!await hasInternet()) {
          msg('لا يوجد اتصال بالإنترنت');
          return;
        }
        final s = servers[sel];
        final why = await checkRules(s);
        if (why != null) {
          msg(why);
          return;
        }
        if (s.isV2) {
          final p = FlutterV2ray.parseFromURL(s.config);
          if (!await v2.requestPermission()) {
            msg('تم رفض إذن VPN');
            return;
          }
          v2c = Completer<bool>();
          v2.startV2Ray(
            remark: p.remark,
            config: applySharing(
                p.getFullConfiguration(), shareOn, shareUser, sharePass),
            blockedApps: null,
            bypassSubnets: null,
            proxyOnly: false,
          );
          final ok = await v2c!.future
              .timeout(const Duration(seconds: 20), onTimeout: () => false);
          if (!ok) {
            v2.stopV2Ray();
            msg('فشل الاتصال بالسيرفر');
            return;
          }
          active = 'v2';
        } else if (s.isSsh) {
          int lp;
          try {
            lp = await ssh.start(s.sshCfg);
          } catch (e) {
            await ssh.stop();
            msg(e is String ? e : 'فشل الاتصال بخادم SSH');
            return;
          }
          String cfg;
          try {
            cfg = FlutterV2ray.parseFromURL('socks://127.0.0.1:$lp#SSH')
                .getFullConfiguration();
          } catch (_) {
            await ssh.stop();
            msg('تعذّر إعداد النفق');
            return;
          }
          cfg = applySharing(cfg, shareOn, shareUser, sharePass);
          lastCfg = cfg;
          if (!await v2.requestPermission()) {
            await ssh.stop();
            msg('تم رفض إذن VPN');
            return;
          }
          var pkg = 'com.vpn.mytunnel';
          try {
            pkg = await ch.invokeMethod<String>('pkg') ?? pkg;
          } catch (_) {}
          v2c = Completer<bool>();
          v2.startV2Ray(
            remark: 'SSH',
            config: cfg,
            blockedApps: [pkg],
            bypassSubnets: null,
            proxyOnly: false,
          );
          final ok = await v2c!.future
              .timeout(const Duration(seconds: 20), onTimeout: () => false);
          if (!ok) {
            v2.stopV2Ray();
            await ssh.stop();
            msg('فشل تشغيل النفق');
            return;
          }
          active = 'ssh';
          if (ssh.testTcp != 'ok' || ssh.testDns != 'ok') showSshReport();
        } else if (s.isOvpn) {
          ovRx = 0;
          ovTx = 0;
          ovc = Completer<bool>();
          final cred = s.extra.split('\n');
          ovpn!.connect(s.config, s.name,
              username: cred.isNotEmpty && cred[0].isNotEmpty ? cred[0] : null,
              password: cred.length > 1 && cred[1].isNotEmpty ? cred[1] : null,
              certIsRequired: false);
          final ok = await ovc!.future
              .timeout(const Duration(seconds: 40), onTimeout: () => false);
          if (!ok) {
            ovpn?.disconnect();
            msg('فشل الاتصال بالسيرفر');
            return;
          }
          active = 'ovpn';
        } else {
          msg('نوع سيرفر غير مدعوم');
          return;
        }
        connected = true;
        start = DateTime.now();
        rx = 0;
        tx = 0;
      }
    } on PlatformException catch (e) {
      msg(e.message ?? 'حدث خطأ');
    } catch (e) {
      msg('حدث خطأ: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> add() async {
    final t = await showModalBottomSheet<String>(
        context: context,
        builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.cloud_queue),
                  title: const Text('SSH WebSocket + TLS (Cloudflare)'),
                  onTap: () => Navigator.pop(c, 'sshws')),
              ListTile(
                  leading: const Icon(Icons.terminal),
                  title: const Text('SSH + Payload'),
                  onTap: () => Navigator.pop(c, 'ssh')),
              ListTile(
                  leading: const Icon(Icons.security),
                  title: const Text('OpenVPN (ملف .ovpn)'),
                  onTap: () => Navigator.pop(c, 'ovpn')),
              ListTile(
                  leading: const Icon(Icons.cloud),
                  title: const Text('Cloudflare WebSocket (VLESS / VMess / Trojan)'),
                  onTap: () => Navigator.pop(c, 'cf')),
              ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('V2Ray من رابط (vmess / vless / trojan)'),
                  onTap: () => Navigator.pop(c, 'v2')),
              ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: const Text('من ملف'),
                  onTap: () => Navigator.pop(c, 'file')),
              ListTile(
                  leading: const Icon(Icons.qr_code_scanner),
                  title: const Text('QR code / رابط'),
                  onTap: () => Navigator.pop(c, 'qr')),
            ])));
    if (t == 'ssh') editSsh();
    if (t == 'sshws') editSshWs();
    if (t == 'ovpn') editOvpn();
    if (t == 'v2') editV2();
    if (t == 'cf') addCf();
    if (t == 'file') importFile();
    if (t == 'qr') addScan();
  }

  Future<void> addCf() async {
    final r = await Navigator.push<Server>(
        context, MaterialPageRoute(builder: (_) => const CfPage()));
    if (r == null) return;
    setState(() {
      servers.add(r);
      if (!connected) sel = servers.length - 1;
    });
    save();
  }

  Future<void> editV2([int? i]) async {
    if (connected && i != null && i == sel) {
      msg('افصل الاتصال أولاً');
      return;
    }
    final r = await Navigator.push<List<Server>>(
        context,
        MaterialPageRoute(
            builder: (_) => V2Page(server: i == null ? null : servers[i])));
    if (r == null || r.isEmpty) return;
    setState(() {
      if (i == null) {
        servers.addAll(r);
        if (!connected) sel = servers.length - 1;
      } else {
        r.first.locked = servers[i].locked;
        r.first.rules = servers[i].rules;
        servers[i] = r.first;
      }
    });
    save();
  }

  Future<void> showSubDialog() async {
    if (!mounted) return;
    final c = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('كود التحديث'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'الصق الكود الذي أرسله لك المسؤول (يبدأ بـ WOLF: أو رابط). تدخله مرة واحدة فقط، وبعدها تتحدث السيرفرات تلقائيًا.',
              style: TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          TextField(
              controller: c,
              maxLines: 3,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(border: OutlineInputBorder())),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: () async {
                  final d = await Clipboard.getData(Clipboard.kTextPlain);
                  c.text = d?.text ?? '';
                },
                icon: const Icon(Icons.paste, size: 18),
                label: const Text('لصق')),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () {
                final u = parseSubInput(c.text);
                if (u == null) {
                  msg('الكود غير صالح');
                  return;
                }
                subUrlPref = u;
                prefs?.setString('sub_url', u);
                Navigator.pop(ctx);
                syncSubscription();
              },
              child: const Text('حفظ وتحديث')),
        ],
      ),
    );
  }

  Future<void> showPublishSettings() async {
    if (!mounted) return;
    final t = TextEditingController(text: prefs?.getString('gh_token') ?? '');
    final g = TextEditingController(text: prefs?.getString('gist_id') ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعدادات النشر (GitHub)'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
                'مرة واحدة فقط: ادخل github.com/settings/tokens ثم Generate new token (classic)، وفعّل صلاحية gist وحدها، وانسخ التوكن والصقه هنا.',
                style: TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
                controller: t,
                maxLines: 2,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'GitHub Token', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: g,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'Gist ID (اتركه فارغًا لإنشاء واحد جديد)',
                    border: OutlineInputBorder())),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () {
                prefs?.setString('gh_token', t.text.trim());
                final newId = g.text.trim();
                if (newId != (prefs?.getString('gist_id') ?? '')) {
                  prefs?.setString('gist_owner', '');
                }
                prefs?.setString('gist_id', newId);
                Navigator.pop(ctx);
              },
              child: const Text('حفظ')),
        ],
      ),
    );
  }

  void showErr(String text, {String title = 'تعذّر النشر'}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: SelectableText(text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('حسنًا'))
        ],
      ),
    );
  }

  Future<void> publishGist() async {
    var list = servers.where((e) => !e.hard && e.rules['sub'] != true).toList();
    if (list.any((e) => e.locked) && !await verifyPin()) {
      list = list.where((e) => !e.locked).toList();
      msg('السيرفرات المحمية لن تُنشر');
    }
    if (list.isEmpty) {
      msg('لا توجد سيرفرات قابلة للنشر');
      return;
    }
    var token = (prefs?.getString('gh_token') ?? '').replaceAll(RegExp(r'\s'), '');
    if (token.isEmpty) {
      await showPublishSettings();
      token = (prefs?.getString('gh_token') ?? '').replaceAll(RegExp(r'\s'), '');
      if (token.isEmpty) return;
    }
    msg('جارٍ النشر...');
    try {
      final content = jsonEncode(
          buildEnvelope(list: list, name: 'servers', note: '', lock: true));
      var id = prefs?.getString('gist_id') ?? '';
      var owner = prefs?.getString('gist_owner') ?? '';
      final who = await ghUser(token);
      final wc = who['code'];
      if (wc == 401) {
        showErr(
            'رفض GitHub التوكن (401).\nالتوكن خاطئ أو محذوف أو منسوخ ناقصًا. أنشئ توكن classic جديدًا والصقه كاملًا.');
        return;
      }
      if (wc != 200) {
        showErr('أجاب GitHub بالرمز $wc: ${who['msg']}');
        return;
      }
      final scopes = '${who['scopes']}';
      if (scopes.isNotEmpty &&
          !scopes.split(',').map((e) => e.trim()).contains('gist')) {
        showErr(
            'التوكن صالح لكن ينقصه صلاحية gist.\nالصلاحيات الحالية: $scopes\n\nافتح github.com/settings/tokens واضغط على التوكن، علّم gist، ثم Update token.');
        return;
      }
      if (owner.isEmpty) owner = '${who['login']}';
      if (id.isEmpty) {
        final r = await ghRequest('POST', 'https://api.github.com/gists', token, {
          'description': 'WOLF TUNNEL servers',
          'public': false,
          'files': {
            'servers.wolf': {'content': content}
          }
        });
        id = '${r['id']}';
        final ro = '${(r['owner'] as Map?)?['login'] ?? ''}';
        if (ro.isNotEmpty) owner = ro;
        prefs?.setString('gist_id', id);
        prefs?.setString('gist_owner', owner);
      } else {
        final r = await ghRequest('PATCH', 'https://api.github.com/gists/$id', token, {
          'files': {
            'servers.wolf': {'content': content}
          }
        });
        if (owner.isEmpty) {
          owner = '${(r['owner'] as Map?)?['login'] ?? ''}';
          prefs?.setString('gist_owner', owner);
        }
      }
      final url = 'https://gist.githubusercontent.com/$owner/$id/raw/servers.wolf';
      final code = 'WOLF:${base64Url.encode(utf8.encode(url))}';
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('تم نشر ${list.length} سيرفر'),
          content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'أرسل هذا الكود لأصدقائك مرة واحدة فقط. بعدها كل نشر جديد يصلهم تلقائيًا (قد يتأخر نحو 5 دقائق).',
                      style: TextStyle(fontSize: 13)),
                  const SizedBox(height: 10),
                  SelectableText(code,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 12)),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
                child: const Text('نسخ')),
            TextButton(
                onPressed: () =>
                    Share.share('كود تحديث WOLF TUNNEL:\n$code'),
                child: const Text('مشاركة')),
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق')),
          ],
        ),
      );
    } catch (e) {
      showErr(e is String
          ? e
          : 'تعذّر الاتصال بـ GitHub.\nتحقق من الإنترنت، وأوقف الـ VPN إن كان يعمل.\n\n${e.toString().split('\n').first}');
    }
  }

  Future<void> syncSubscription({bool silent = false}) async {
    final link = subUrlPref.isNotEmpty ? subUrlPref : subUrl;
    if (link.isEmpty) {
      if (!silent) showSubDialog();
      return;
    }
    if (connected) {
      if (!silent) msg('افصل الاتصال أولاً ثم حدّث');
      return;
    }
    lastSync = DateTime.now();
    try {
      final text = await fetchUrl(link);
      final j = jsonDecode(text.trim());
      if (j is! Map || j['v'] != 2 || j['data'] is! String) {
        throw 'ملف التحديث غير صالح';
      }
      final list = await readEnvelope(j);
      for (final sv in list) {
        sv.rules = <String, dynamic>{...sv.rules, 'sub': true};
      }
      if (!mounted) return;
      setState(() {
        String? selName;
        if (servers.isNotEmpty && sel >= 0 && sel < servers.length) {
          selName = servers[sel].name;
        }
        servers.removeWhere((e) => e.rules['sub'] == true);
        servers.addAll(list);
        final ni =
            selName == null ? -1 : servers.indexWhere((e) => e.name == selName);
        sel = ni >= 0 ? ni : 0;
      });
      save();
      if (!silent) msg('تم تحديث ${list.length} سيرفر');
    } catch (e) {
      if (!silent) msg(e is String ? e : 'تعذّر التحديث، تحقق من الإنترنت');
    }
  }

  Future<List<String>> localIps() async {
    final out = <String>[];
    try {
      for (final i
          in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final a in i.addresses) {
          if (!a.isLoopback) out.add('${a.address}  (${i.name})');
        }
      }
    } catch (_) {}
    return out;
  }

  Future<void> showShare() async {
    final ips = await localIps();
    if (!mounted) return;
    final u = TextEditingController(text: shareUser);
    final p = TextEditingController(text: sharePass);
    var on = shareOn;
    await showDialog(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setS) {
        final addr = ips.isEmpty ? 'IP-الهاتف' : ips.first.split(' ').first;
        return AlertDialog(
          title: const Text('مشاركة الإنترنت (Proxy)'),
          content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تفعيل المشاركة'),
                    subtitle: const Text('يُطبَّق عند الاتصال القادم'),
                    value: on,
                    onChanged: (v) => setS(() => on = v),
                  ),
                  TextField(
                      controller: u,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                          labelText: 'اسم المستخدم (اختياري)')),
                  TextField(
                      controller: p,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                          labelText: 'كلمة المرور (اختياري)')),
                  const SizedBox(height: 12),
                  SelectableText(
                      'SOCKS5:  $addr:1081\nHTTP:  $addr:10809\n\n${ips.join('\n')}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 8),
                  const Text(
                      'وصّل الجهاز الآخر بنقطة اتصال هاتفك (Hotspot) أو بنفس الشبكة، ثم اضبط البروكسي يدويًا بهذه البيانات. بدون كلمة مرور يستطيع أي جهاز على الشبكة استعمال نفقك. المشاركة تعمل مع V2Ray و SSH فقط، وليست مع OpenVPN.',
                      style: TextStyle(fontSize: 12, color: Colors.white60)),
                ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
            FilledButton(
                onPressed: () {
                  shareOn = on;
                  shareUser = u.text.trim();
                  sharePass = p.text;
                  prefs?.setBool('share_on', on);
                  prefs?.setString('share_user', shareUser);
                  prefs?.setString('share_pass', sharePass);
                  Navigator.pop(c);
                  msg(connected ? 'أعد الاتصال لتطبيق الإعدادات' : 'تم الحفظ');
                },
                child: const Text('حفظ')),
          ],
        );
      }),
    );
  }

  void showSshReport() {
    if (!mounted) return;
    var cfgInfo = 'لا توجد';
    try {
      final j = jsonDecode(lastCfg) as Map;
      String cut(Object? o) {
        final t = jsonEncode(o);
        return t.length > 600 ? '${t.substring(0, 600)}…' : t;
      }

      final outs = (j['outbounds'] as List?)
          ?.map((e) => '${e['tag']}:${e['protocol']}')
          .join(', ');
      cfgInfo =
          'inbounds: ${cut(j['inbounds'])}\noutbounds: $outs\ndns: ${cut(j['dns'])}\nrouting: ${cut(j['routing'])}';
    } catch (_) {}
    final text = '$buildTag\n\n${ssh.report()}\n\nإعدادات النفق (V2Ray):\n$cfgInfo';
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تقرير تشخيص SSH'),
        content: SingleChildScrollView(
          child: SelectableText(text,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 12)),
        ),
        actions: [
          TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: text)),
              child: const Text('نسخ')),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Future<void> editOvpn([int? i]) async {
    final r = await Navigator.push<Server>(
        context,
        MaterialPageRoute(
            builder: (_) => OvPage(server: i == null ? null : servers[i])));
    if (r == null) return;
    setState(() {
      if (i == null) {
        servers.add(r);
        if (!connected) sel = servers.length - 1;
      } else {
        r.locked = servers[i].locked;
        r.rules = servers[i].rules;
        servers[i] = r;
      }
    });
    save();
  }

  Future<void> editSshWs([int? i]) async {
    final r = await Navigator.push<Server>(
        context,
        MaterialPageRoute(
            builder: (_) => SshWsPage(server: i == null ? null : servers[i])));
    if (r == null) return;
    setState(() {
      if (i == null) {
        servers.add(r);
        if (!connected) sel = servers.length - 1;
      } else {
        r.locked = servers[i].locked;
        r.rules = servers[i].rules;
        servers[i] = r;
      }
    });
    save();
  }

  Future<void> editSsh([int? i]) async {
    final r = await Navigator.push<Server>(
        context,
        MaterialPageRoute(
            builder: (_) => SshPage(server: i == null ? null : servers[i])));
    if (r == null) return;
    setState(() {
      if (i == null) {
        servers.add(r);
        if (!connected) sel = servers.length - 1;
      } else {
        r.locked = servers[i].locked;
        r.rules = servers[i].rules;
        servers[i] = r;
      }
    });
    save();
  }

  Future<void> edit([int? i]) async {
    if (i == null) return;
    if (connected && i == sel) {
      msg('افصل الاتصال أولاً');
      return;
    }
    if (!await gate(i)) return;
    if (servers[i].isOvpn) {
      editOvpn(i);
    } else if (servers[i].isSsh) {
      if (servers[i].sshCfg['ws'] == true) {
        editSshWs(i);
      } else {
        editSsh(i);
      }
    } else if (servers[i].isV2) {
      editV2(i);
    }
  }

  Future<void> remove(int i) async {
    if (connected && i == sel) {
      msg('افصل الاتصال أولاً');
      return;
    }
    if (!servers[i].hard && !await gate(i)) return;
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: const Text('حذف السيرفر'),
              content: Text('هل تريد حذف "${servers[i].name}"؟'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('إلغاء')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('حذف')),
              ],
            ));
    if (ok != true) return;
    setState(() {
      servers.removeAt(i);
      if (i < sel) sel--;
      if (sel >= servers.length) sel = servers.isEmpty ? 0 : servers.length - 1;
    });
    save();
  }

  String dur() {
    if (start == null) return '00:00:00';
    final d = DateTime.now().difference(start!);
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(d.inHours)}:${t(d.inMinutes % 60)}:${t(d.inSeconds % 60)}';
  }

  Widget statCard(IconData icon, String title, int total, int speed, Color c) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Icon(icon, color: c),
              const SizedBox(height: 6),
              Text(title),
              const SizedBox(height: 4),
              Text(fmt(total),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              Text('${fmt(speed)}/s',
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = connected ? kGreen : Colors.white54;
    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (r) =>
              const LinearGradient(colors: [kCyan, kViolet]).createShader(r),
          child: const Text(appName,
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.5,
                  color: Colors.white)),
        ),
        actions: [
          IconButton(
            tooltip: 'مشاركة التطبيق مع الأصدقاء',
            icon: const Icon(Icons.share_rounded, color: kCyan),
            onPressed: shareApp,
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(padding: EdgeInsets.zero, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                    colors: [Color(0xFF0F2A4A), Color(0xFF2B1B5E)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft),
              ),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white10,
                    border: Border.all(color: kCyan.withOpacity(0.6), width: 2),
                    boxShadow: [
                      BoxShadow(
                          color: kCyan.withOpacity(0.35), blurRadius: 24)
                    ],
                  ),
                  child: const Icon(Icons.vpn_lock, size: 44, color: kCyan),
                ),
                const SizedBox(height: 14),
                ShaderMask(
                  shaderCallback: (r) => const LinearGradient(
                      colors: [kCyan, Colors.white, kViolet]).createShader(r),
                  child: const Text(appName,
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          color: Colors.white)),
                ),
              ]),
            ),
            const SizedBox(height: 6),
            const Text(buildTag,
                style: TextStyle(fontSize: 11, color: Colors.white38)),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF2AABEE), Color(0xFF1B6FD1)]),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                          color: const Color(0xFF2AABEE).withOpacity(0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6))
                    ],
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.pop(context);
                      openLink(telegramUrl);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        const CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.send_rounded,
                                color: Colors.white, size: 24)),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('انضم إلى قناتنا',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white)),
                                SizedBox(height: 2),
                                Text('@ZAIDIOFFCIEL_FREE',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                        fontSize: 13, color: Colors.white70)),
                              ]),
                        ),
                        const Icon(Icons.open_in_new,
                            color: Colors.white70, size: 20),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.sync, color: kCyan),
              title: const Text('تحديث السيرفرات'),
              subtitle: const Text('جلب آخر سيرفرات المسؤول'),
              onTap: () {
                Navigator.pop(context);
                syncSubscription();
              },
            ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.cloud_upload_outlined, color: kViolet),
                title: const Text('نشر تحديث للمستخدمين'),
                subtitle: const Text('ضغطة واحدة، يصل أصدقاءك تلقائيًا'),
                onTap: () {
                  Navigator.pop(context);
                  publishGist();
                },
              ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.settings_outlined, color: kViolet),
                title: const Text('إعدادات النشر (GitHub)'),
                onTap: () {
                  Navigator.pop(context);
                  showPublishSettings();
                },
              ),
            if (isAdmin)
              ListTile(
                leading: const Icon(Icons.insert_drive_file_outlined, color: kViolet),
                title: const Text('تصدير ملف التحديث (يدوي)'),
                onTap: () {
                  Navigator.pop(context);
                  shareConfig('servers');
                },
              ),
            ListTile(
              leading: const Icon(Icons.vpn_key_outlined, color: kCyan),
              title: const Text('إدخال كود التحديث'),
              subtitle: const Text('الكود الذي أرسله لك المسؤول'),
              onTap: () {
                Navigator.pop(context);
                showSubDialog();
              },
            ),
            ListTile(
              leading: const Icon(Icons.wifi_tethering, color: kGreen),
              title: const Text('مشاركة الإنترنت (Proxy)'),
              subtitle: const Text('لأجهزة أخرى عبر الهوتسبوت'),
              onTap: () {
                Navigator.pop(context);
                showShare();
              },
            ),
            ListTile(
              leading: const Icon(Icons.support_agent, color: kCyan),
              title: const Text('تواصل مع المطور'),
              subtitle: const Text('@zaidi_vps',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right),
              onTap: () {
                Navigator.pop(context);
                openLink(devUrl);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded, color: kViolet),
              title: const Text('مشاركة التطبيق'),
              subtitle: const Text('أرسل ملف التطبيق لأصدقائك'),
              onTap: () {
                Navigator.pop(context);
                shareApp();
              },
            ),
            if (isAdmin)
            ListTile(
              leading: const Icon(Icons.bug_report_outlined, color: kCyan),
              title: const Text('تقرير تشخيص SSH'),
              subtitle: const Text('لمعرفة سبب عدم مرور الإنترنت'),
              onTap: () {
                Navigator.pop(context);
                showSshReport();
              },
            ),
            ListTile(
              leading: const Icon(Icons.fingerprint, color: kViolet),
              title: const Text('معرّف جهازي (HWID)'),
              subtitle: const Text('لربط ملف تكوين بجهازك'),
              onTap: () {
                Navigator.pop(context);
                showHwid();
              },
            ),
            if (isAdmin)
            ListTile(
              leading: const Icon(Icons.upload_file_rounded, color: kCyan),
              title: const Text('مشاركة ملف التكوين'),
              subtitle: const Text('تصدير السيرفرات كملف'),
              onTap: () {
                Navigator.pop(context);
                shareConfig();
              },
            ),
            if (isAdmin)
            ListTile(
              leading: const Icon(Icons.download_rounded, color: kGreen),
              title: const Text('استيراد ملف التكوين'),
              subtitle: const Text('انسخ محتوى الملف ثم اضغط هنا'),
              onTap: () {
                Navigator.pop(context);
                importConfig();
              },
            ),
          ]),
        ),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: const Text('إضافة سيرفر'))
          : FloatingActionButton.extended(
              onPressed: () => syncSubscription(),
              icon: const Icon(Icons.refresh),
              label: const Text('تحديث السيرفرات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: toggle,
              child: Container(
                width: 170,
                height: 170,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: connected
                          ? [kGreen, kCyan]
                          : [kViolet, const Color(0xFF2A3350)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  boxShadow: [
                    BoxShadow(
                        color: (connected ? kGreen : kViolet)
                            .withOpacity(connected ? 0.5 : 0.25),
                        blurRadius: 40,
                        spreadRadius: 4)
                  ],
                ),
                child: Container(
                  decoration:
                      const BoxDecoration(shape: BoxShape.circle, color: kBg2),
                  child: busy
                      ? const Center(child: CircularProgressIndicator())
                      : Icon(Icons.power_settings_new, size: 80, color: color),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
              child: Text(connected ? 'متصل' : 'غير متصل',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold, color: color))),
          Center(
              child: Text(
                  connected
                      ? dur()
                      : (servers.isEmpty
                          ? 'لا يوجد سيرفرات'
                          : servers[sel].name),
                  style: const TextStyle(fontSize: 16, color: Colors.grey))),
          if (connected && active == 'ssh')
            Center(
              child: Text(
                  'SOCKS ${ssh.accepted}→${ssh.reqTotal} • ✓${ssh.fwOk} ✗${ssh.fwFail} • HS✗${ssh.hsFail} • DNS ${ssh.dnsOk}/${ssh.dnsReq}',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 12, color: Colors.white38)),
            ),
          const SizedBox(height: 16),
          Row(children: [
            statCard(Icons.arrow_downward, 'تحميل', rx, rxSpeed, kGreen),
            statCard(Icons.arrow_upward, 'رفع', tx, txSpeed, kViolet),
          ]),
          const SizedBox(height: 12),
          const Text('السيرفرات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          if (servers.isEmpty)
            Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                    child: Text(isAdmin
                        ? 'اضغط "إضافة سيرفر" لإضافة سيرفرك'
                        : 'اضغط "تحديث السيرفرات" وأدخل كود التحديث')))
          else
            for (int i = 0; i < servers.length; i++)
              Card(
                color: i == sel ? cs.primaryContainer.withOpacity(0.35) : null,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                        color: i == sel
                            ? kCyan.withOpacity(0.7)
                            : Colors.white10)),
                child: ListTile(
                  leading: Icon(
                      i == sel ? Icons.check_circle : Icons.circle_outlined,
                      color: i == sel ? cs.primary : null),
                  title: Text(servers[i].name),
                  subtitle: Text(servers[i].endpoint,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.right),
                  onTap: () {
                    if (connected) {
                      msg('افصل الاتصال أولاً');
                      return;
                    }
                    setState(() => sel = i);
                    save();
                  },
                  trailing: !isAdmin
                      ? null
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit),
                        onPressed: () => edit(i)),
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete),
                        onPressed: () => remove(i)),
                    IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'مشاركة',
                        icon: Icon(
                            servers[i].locked ? Icons.lock : Icons.share,
                            color: servers[i].locked ? kGreen : null),
                        onPressed: () => serverMenu(i)),
                  ]),
                ),
              ),
        ],
      ),
    );
  }
}

class V2Page extends StatefulWidget {
  final Server? server;
  const V2Page({super.key, this.server});
  @override
  State<V2Page> createState() => _V2PageState();
}

class _V2PageState extends State<V2Page> {
  final name = TextEditingController();
  final links = TextEditingController();
  String? err;
  int? delay;
  bool testing = false;
  static const schemes = ['vmess://', 'vless://', 'trojan://'];

  @override
  void initState() {
    super.initState();
    final s = widget.server;
    if (s != null) {
      name.text = s.name;
      links.text = s.config;
    }
  }

  List<String> get lines => links.text
      .split(RegExp(r'[\r\n]+'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> paste() async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text;
    if (t == null || t.trim().isEmpty) {
      setState(() => err = 'الحافظة فارغة');
      return;
    }
    setState(() {
      links.text = t.trim();
      err = null;
    });
  }

  Future<void> test() async {
    final ls = lines;
    if (ls.isEmpty) {
      setState(() => err = 'الصق رابط السيرفر');
      return;
    }
    setState(() {
      testing = true;
      delay = null;
      err = null;
    });
    try {
      final p = FlutterV2ray.parseFromURL(ls.first);
      final int d = await v2.getServerDelay(config: p.getFullConfiguration());
      if (mounted) setState(() => delay = d);
    } catch (_) {
      if (mounted) setState(() => delay = -1);
    } finally {
      if (mounted) setState(() => testing = false);
    }
  }

  void save() {
    final ls = lines;
    if (ls.isEmpty) {
      setState(() => err = 'الصق رابط السيرفر');
      return;
    }
    final out = <Server>[];
    for (final l in ls) {
      if (!schemes.any((s) => l.toLowerCase().startsWith(s))) {
        setState(() => err = 'الرابط يجب أن يبدأ بـ vmess:// أو vless:// أو trojan://');
        return;
      }
      try {
        final p = FlutterV2ray.parseFromURL(l);
        p.getFullConfiguration();
        var n = (ls.length == 1 && name.text.trim().isNotEmpty)
            ? name.text.trim()
            : p.remark.trim();
        if (n.isEmpty) n = 'V2Ray';
        out.add(Server(n, l, 'v2'));
      } catch (_) {
        setState(() => err = 'رابط غير صالح');
        return;
      }
    }
    Navigator.pop(context, out);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.server == null ? 'إضافة V2Ray' : 'تعديل V2Ray')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        OutlinedButton.icon(
            onPressed: paste,
            icon: const Icon(Icons.paste),
            label: const Text('لصق الرابط من الحافظة')),
        const SizedBox(height: 14),
        TextField(
          controller: name,
          decoration: const InputDecoration(
              labelText: 'اسم السيرفر (اختياري)',
              border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: links,
          minLines: 4,
          maxLines: 8,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
              labelText: 'رابط vmess:// أو vless:// أو trojan://',
              helperText: widget.server == null
                  ? 'يمكنك لصق عدة روابط، كل رابط في سطر'
                  : null,
              errorText: err,
              border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Row(children: [
          OutlinedButton.icon(
              onPressed: testing ? null : test,
              icon: testing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.speed),
              label: const Text('اختبار التأخير')),
          const SizedBox(width: 12),
          if (delay != null)
            Text(delay! < 0 ? 'فشل' : '$delay ms',
                style: TextStyle(
                    color: delay! < 0 ? Colors.redAccent : Colors.greenAccent)),
        ]),
        const SizedBox(height: 16),
        FilledButton.icon(
            onPressed: save,
            icon: const Icon(Icons.save),
            label: const Text('حفظ')),
      ]),
    );
  }
}

class CfPage extends StatefulWidget {
  const CfPage({super.key});
  @override
  State<CfPage> createState() => _CfPageState();
}

class _CfPageState extends State<CfPage> {
  final formKey = GlobalKey<FormState>();
  String proto = 'vless';
  String net = 'ws';
  bool tls = true;
  final name = TextEditingController();
  final addr = TextEditingController();
  final port = TextEditingController(text: '443');
  final id = TextEditingController();
  final path = TextEditingController(text: '/');
  final host = TextEditingController();
  final sni = TextEditingController();
  String? err;
  static final uuidRe = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  String buildLink() {
    final n = name.text.trim();
    final a = addr.text.trim();
    final p = port.text.trim();
    final i = id.text.trim();
    var pa = path.text.trim();
    if (pa.isEmpty) pa = '/';
    final h = (net != 'ws' || host.text.trim().isEmpty) ? a : host.text.trim();
    final s = sni.text.trim().isEmpty ? h : sni.text.trim();
    final sec = tls ? 'tls' : 'none';
    final tail = tls ? '&sni=${Uri.encodeComponent(s)}&fp=chrome' : '';
    final svc = pa.startsWith('/') ? pa.substring(1) : pa;
    final String q;
    if (net == 'grpc') {
      q = 'type=grpc&security=$sec&serviceName=${Uri.encodeComponent(svc)}&mode=gun$tail';
    } else if (net == 'tcp') {
      q = 'type=tcp&security=$sec&headerType=none$tail';
    } else {
      q = 'type=ws&security=$sec&path=${Uri.encodeComponent(pa)}&host=${Uri.encodeComponent(h)}$tail';
    }
    final tag = Uri.encodeComponent(n);
    if (proto == 'vless') return 'vless://$i@$a:$p?encryption=none&$q#$tag';
    if (proto == 'trojan') {
      return 'trojan://${Uri.encodeComponent(i)}@$a:$p?$q#$tag';
    }
    final j = {
      'v': '2',
      'ps': n,
      'add': a,
      'port': p,
      'id': i,
      'aid': '0',
      'scy': 'auto',
      'net': net,
      'type': net == 'grpc' ? 'gun' : 'none',
      'host': net == 'ws' ? h : '',
      'path': net == 'grpc' ? svc : (net == 'ws' ? pa : ''),
      'tls': tls ? 'tls' : '',
      'sni': tls ? s : '',
      'fp': tls ? 'chrome' : '',
    };
    return 'vmess://${base64.encode(utf8.encode(jsonEncode(j)))}';
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final link = buildLink();
    try {
      FlutterV2ray.parseFromURL(link).getFullConfiguration();
    } catch (_) {
      setState(() => err = 'البيانات غير صالحة، راجع الحقول');
      return;
    }
    Navigator.pop(context, Server(name.text.trim(), link, 'v2'));
  }

  Widget tf(TextEditingController c, String label,
      {String? hint,
      bool req = true,
      TextInputType? type,
      String? Function(String)? extra}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
            labelText: label, hintText: hint, border: const OutlineInputBorder()),
        validator: (v) {
          final t = (v ?? '').trim();
          if (t.isEmpty) return req ? 'مطلوب' : null;
          return extra?.call(t);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('V2Ray عبر Cloudflare')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'vless', label: Text('VLESS')),
              ButtonSegment(value: 'vmess', label: Text('VMess')),
              ButtonSegment(value: 'trojan', label: Text('Trojan')),
            ],
            selected: {proto},
            onSelectionChanged: (s) => setState(() => proto = s.first),
          ),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ws', label: Text('WebSocket')),
              ButtonSegment(value: 'grpc', label: Text('gRPC')),
              ButtonSegment(value: 'tcp', label: Text('TCP')),
            ],
            selected: {net},
            onSelectionChanged: (s) => setState(() => net = s.first),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextFormField(
              controller: name,
              decoration: const InputDecoration(
                  labelText: 'اسم السيرفر', border: OutlineInputBorder()),
              validator: (v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null,
            ),
          ),
          tf(addr, 'العنوان (دومين Cloudflare أو IP)', hint: 'example.com'),
          tf(port, 'المنفذ (Port)', type: TextInputType.number, extra: (t) {
            final n = int.tryParse(t);
            return (n == null || n < 1 || n > 65535) ? 'منفذ غير صالح' : null;
          }),
          tf(id, proto == 'trojan' ? 'كلمة السر (Password)' : 'UUID',
              extra: (t) => proto != 'trojan' && !uuidRe.hasMatch(t)
                  ? 'UUID غير صالح'
                  : null),
          if (net == 'ws') tf(path, 'مسار WebSocket (Path)', hint: '/', req: false),
          if (net == 'grpc') tf(path, 'اسم الخدمة (serviceName)', req: false),
          if (net == 'ws') tf(host, 'Host (اتركه فارغًا ليأخذ العنوان)', req: false),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('TLS'),
              subtitle: const Text('فعّله مع المنافذ 443 / 2053 / 2083 / 2087 / 2096 / 8443'),
              value: tls,
              onChanged: (v) => setState(() => tls = v)),
          if (tls) tf(sni, 'SNI (اتركه فارغًا ليأخذ Host)', req: false),
          if (err != null)
            Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(err!, style: const TextStyle(color: Colors.redAccent))),
          FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ')),
        ]),
      ),
    );
  }
}


class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool done = false;

  Future<void> paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    final t = d?.text ?? '';
    if (t.trim().isNotEmpty && mounted) Navigator.pop(context, t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR code / رابط')),
      body: Stack(children: [
        MobileScanner(
          onDetect: (cap) {
            if (done || cap.barcodes.isEmpty) return;
            final v = cap.barcodes.first.rawValue;
            if (v != null && v.isNotEmpty) {
              done = true;
              Navigator.pop(context, v);
            }
          },
        ),
        Center(
          child: IgnorePointer(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                  border: Border.all(color: kCyan, width: 3),
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: FilledButton.icon(
              onPressed: paste,
              icon: const Icon(Icons.link),
              label: const Text('لصق رابط من الحافظة')),
        ),
      ]),
    );
  }
}

class ExportPage extends StatefulWidget {
  final List<Server> list;
  final String defaultName;
  const ExportPage({super.key, required this.list, required this.defaultName});
  @override
  State<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends State<ExportPage> {
  final fileName = TextEditingController();
  final hwid = TextEditingController();
  final note = TextEditingController();
  bool lock = false,
      useHwid = false,
      noWifi = false,
      noRoot = false,
      useExpiry = false,
      saveUnlocked = false;
  DateTime expiry = DateTime.now().add(const Duration(days: 30));

  @override
  void initState() {
    super.initState();
    fileName.text = widget.defaultName;
  }

  void snack(String t) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t)));

  Future<void> pickDate() async {
    final d = await showDatePicker(
        context: context,
        initialDate: expiry,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 3650)));
    if (d != null) setState(() => expiry = d);
  }

  Widget cb(String label, bool v, void Function(bool)? on) => Expanded(
        child: CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(label, style: const TextStyle(fontSize: 14)),
          value: v,
          onChanged: on == null ? null : (x) => on(x ?? false),
        ),
      );

  Future<void> save() async {
    final name = fileName.text.trim();
    if (name.isEmpty) {
      snack('اكتب اسم الملف');
      return;
    }
    final hw = hwid.text.trim().toLowerCase();
    if (useHwid && !RegExp(r'^[0-9a-f]{16}$').hasMatch(hw)) {
      snack('معرّف الجهاز يجب أن يكون 16 حرفًا (أرقام وحروف a-f)');
      return;
    }
    final exp = useExpiry
        ? DateTime(expiry.year, expiry.month, expiry.day, 23, 59, 59)
            .millisecondsSinceEpoch
        : 0;
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    try {
      final env = buildEnvelope(
          list: widget.list,
          name: name,
          note: note.text.trim(),
          lock: lock,
          hwid: useHwid ? hw : '',
          expiry: exp,
          noWifi: lock && noWifi,
          noRoot: lock && noRoot);
      final f = File('${Directory.systemTemp.path}/$safe.wolf');
      await f.writeAsString(jsonEncode(env));
      await Share.shareXFiles(
          [XFile(f.path, mimeType: 'application/octet-stream', name: '$safe.wolf')],
          subject: name,
          text: note.text.trim().isEmpty ? null : note.text.trim());
      if (lock && saveUnlocked) {
        final u = buildEnvelope(
            list: widget.list, name: name, note: '', lock: false);
        final f2 = File('${Directory.systemTemp.path}/${safe}_unlocked.wolf');
        await f2.writeAsString(jsonEncode(u));
        await Share.shareXFiles([
          XFile(f2.path,
              mimeType: 'application/octet-stream', name: '${safe}_unlocked.wolf')
        ], subject: '$name (نسخة غير مقفلة)');
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      snack('تعذّر إنشاء الملف');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = '${expiry.year}-${expiry.month.toString().padLeft(2, '0')}-${expiry.day.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('تصدير التكوين'),
        actions: [
          IconButton(
              tooltip: 'حفظ ومشاركة',
              icon: const Icon(Icons.save_rounded, color: kCyan),
              onPressed: save),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: fileName,
          decoration: InputDecoration(
              labelText: 'اسم الملف',
              helperText: 'سيتم تصدير ${widget.list.length} سيرفر',
              filled: true,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none)),
        ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
        Row(children: [
          cb('قفل التكوين', lock, (v) {
            setState(() {
              lock = v;
              if (!v) {
                noWifi = false;
                noRoot = false;
                saveUnlocked = false;
              }
            });
          }),
          cb('ربط بجهاز (HWID)', useHwid, (v) => setState(() => useHwid = v)),
        ]),
        Row(children: [
          cb('منع WiFi', noWifi,
              lock ? (bool v) => setState(() => noWifi = v) : null),
          cb('منع الروت', noRoot,
              lock ? (bool v) => setState(() => noRoot = v) : null),
        ]),
        Row(children: [
          cb('تحديد انتهاء', useExpiry, (v) => setState(() => useExpiry = v)),
          cb('نسخة غير مقفلة لي', saveUnlocked,
              lock ? (bool v) => setState(() => saveUnlocked = v) : null),
        ]),
        if (useHwid)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: TextField(
              controller: hwid,
              textDirection: TextDirection.ltr,
              maxLength: 16,
              decoration: const InputDecoration(
                  labelText: 'معرّف جهاز المستلم (HWID)',
                  helperText: 'يجده المستلم في القائمة الجانبية',
                  border: OutlineInputBorder()),
            ),
          ),
        if (useExpiry)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event, color: kViolet),
            title: Text('ينتهي في $d'),
            trailing: TextButton(onPressed: pickDate, child: const Text('تغيير')),
          ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
        TextField(
          controller: note,
          maxLines: 3,
          decoration: const InputDecoration(
              labelText: 'ملاحظة (اختياري)', border: OutlineInputBorder()),
        ),
        if (lock)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text(
                'القفل يخفي الإعدادات عن المستلم ويمنعه من تعديلها أو إعادة مشاركتها داخل التطبيق.',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
          ),
      ]),
    );
  }
}


List<String> buildPayload(String raw, String host, int port,
    [String sni = '']) {
  var p = raw;
  if (!RegExp(r'\[(crlf|cr|lf)\]', caseSensitive: false).hasMatch(p)) {
    p = p.replaceAll(RegExp(r'\r?\n'), '\r\n');
  }
  p = p
      .replaceAll(RegExp(r'\[crlf\]', caseSensitive: false), '\r\n')
      .replaceAll(RegExp(r'\[cr\]', caseSensitive: false), '\r')
      .replaceAll(RegExp(r'\[lf\]', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'\[host_port\]', caseSensitive: false), '$host:$port')
      .replaceAll(RegExp(r'\[sni\]', caseSensitive: false), sni.isEmpty ? host : sni)
      .replaceAll(RegExp(r'\[host\]', caseSensitive: false), host)
      .replaceAll(RegExp(r'\[port\]', caseSensitive: false), '$port');
  return p.split(RegExp(r'\[split\]', caseSensitive: false));
}

class PayloadSocket implements SSHSocket {
  final Socket _s;
  final StreamController<Uint8List> _in = StreamController<Uint8List>();
  PayloadSocket._(this._s);
  final List<int> first = [];

  void _push(Uint8List d) {
    if (first.length < 80) first.addAll(d.take(80 - first.length));
    _in.add(d);
  }

  static int _indexOf(List<int> b, String needle) {
    final p = utf8.encode(needle);
    for (var i = 0; i + p.length <= b.length; i++) {
      var ok = true;
      for (var j = 0; j < p.length; j++) {
        if (b[i + j] != p[j]) {
          ok = false;
          break;
        }
      }
      if (ok) return i;
    }
    return -1;
  }

  static int _headerEnd(List<int> b) {
    for (var i = 0; i + 3 < b.length; i++) {
      if (b[i] == 13 && b[i + 1] == 10 && b[i + 2] == 13 && b[i + 3] == 10) {
        return i;
      }
    }
    return -1;
  }

  static Future<PayloadSocket> open({
    required String host,
    required int port,
    String payload = '',
    String proxyHost = '',
    int proxyPort = 0,
    bool tls = false,
    String sni = '',
  }) async {
    final useProxy = proxyHost.isNotEmpty && proxyPort > 0;
    Socket sock = await Socket.connect(
        useProxy ? proxyHost : host, useProxy ? proxyPort : port,
        timeout: const Duration(seconds: 15));
    sock.setOption(SocketOption.tcpNoDelay, true);
    if (tls) {
      try {
        sock = await SecureSocket.secure(sock,
            host: sni.isNotEmpty ? sni : host, onBadCertificate: (_) => true);
      } catch (_) {
        sock.destroy();
        throw 'فشلت مصافحة TLS (تحقق من SNI والمنفذ)';
      }
    }
    final ps = PayloadSocket._(sock);
    var raw = payload;
    if (raw.trim().isEmpty && useProxy) {
      raw = 'CONNECT [host_port] HTTP/1.1[crlf]Host: [host_port][crlf][crlf]';
    }
    final expectReply = raw.trim().isNotEmpty;
    final parts = expectReply ? buildPayload(raw, host, port, sni) : <String>[];
    final reqCount = expectReply
        ? RegExp(r'HTTP/1\.[01]', caseSensitive: false)
            .allMatches(parts.join())
            .length
        : 0;
    final ready = Completer<void>();
    ready.future.catchError((_) {});
    final buf = <int>[];
    var passthrough = !expectReply;
    var respCount = 0;
    var skip = 0;
    var seek = false;
    if (passthrough) ready.complete();

    var settling = false;
    Timer? timer;

    void fail(String m) {
      passthrough = true;
      timer?.cancel();
      if (!ready.isCompleted) ready.completeError(m);
    }

    void finish() {
      passthrough = true;
      timer?.cancel();
      if (buf.isNotEmpty) ps._push(Uint8List.fromList(buf));
      buf.clear();
      if (!ready.isCompleted) ready.complete();
    }

    void handle() {
      final need = reqCount < 1 ? 1 : reqCount;
      while (!passthrough) {
        if (skip > 0) {
          final n = buf.length < skip ? buf.length : skip;
          buf.removeRange(0, n);
          skip -= n;
          if (skip > 0) return;
        }
        if (buf.length >= 4 &&
            buf[0] == 0x53 &&
            buf[1] == 0x53 &&
            buf[2] == 0x48 &&
            buf[3] == 0x2D) {
          finish();
          return;
        }
        if (settling) {
          // بعد الرد الناجح: إن تبعه ردود HTTP أخرى نستهلكها، وإن جاءت بيانات أخرى نسلّمها لـ SSH
          if (buf.isEmpty) return;
          final txt = String.fromCharCodes(buf.take(7));
          if (txt.length < 7 && 'HTTP/1.'.startsWith(txt)) return;
          if (!txt.startsWith('HTTP/1.')) {
            finish();
            return;
          }
        }
        if (seek) {
          final p = _indexOf(buf, 'HTTP/1.');
          if (p < 0) {
            if (buf.length > 7) buf.removeRange(0, buf.length - 7);
            return;
          }
          buf.removeRange(0, p);
          seek = false;
        }
        final idx = _headerEnd(buf);
        if (idx < 0) {
          if (buf.length > 65536) fail('رد غير مفهوم من الخادم');
          return;
        }
        final head = utf8.decode(buf.sublist(0, idx), allowMalformed: true);
        buf.removeRange(0, idx + 4);
        final code = int.tryParse(
                RegExp(r'^HTTP/\S+\s+(\d{3})').firstMatch(head)?.group(1) ??
                    '') ??
            0;
        respCount++;
        final okCode = code == 101 || (code >= 200 && code < 300);
        if (respCount >= need || settling) {
          if (!okCode) {
            fail('رد غير متوقع من الخادم (HTTP $code)');
            return;
          }
          // الرد النهائي ناجح: ننتظر لحظة لنرى هل تتبعه ردود HTTP أخرى قبل بانر SSH
          settling = true;
          timer?.cancel();
          timer = Timer(const Duration(milliseconds: 1500), () {
            if (!passthrough) finish();
          });
          continue;
        }
        if (okCode) {
          // رد ناجح لكن ننتظر ردودًا أخرى (طلبات متعددة في الـ Payload)
          timer?.cancel();
          timer = Timer(const Duration(seconds: 4), () {
            if (!passthrough) finish();
          });
        }
        final cl = int.tryParse(RegExp(r'content-length:\s*(\d+)',
                        caseSensitive: false)
                    .firstMatch(head)
                    ?.group(1) ??
                '') ??
            0;
        if (cl > 0) {
          skip = cl;
        } else {
          seek = true;
        }
      }
    }

    sock.listen((data) {
      if (passthrough) {
        ps._push(data);
        return;
      }
      buf.addAll(data);
      handle();
    }, onDone: () {
      ps._in.close();
      if (!ready.isCompleted) ready.completeError('أُغلق الاتصال قبل وصول الرد');
    }, onError: (e) {
      ps._in.addError(e);
      if (!ready.isCompleted) ready.completeError('خطأ في الاتصال');
    }, cancelOnError: true);
    if (expectReply) {
      for (var i = 0; i < parts.length; i++) {
        sock.add(utf8.encode(parts[i]));
        await sock.flush();
        if (i < parts.length - 1) {
          await Future.delayed(const Duration(milliseconds: 250));
        }
      }
    }
    try {
      await ready.future.timeout(const Duration(seconds: 20));
    } catch (e) {
      sock.destroy();
      throw e is String ? e : 'انتهت مهلة رد الخادم';
    }
    return ps;
  }

  @override
  Stream<Uint8List> get stream => _in.stream;
  @override
  StreamSink<List<int>> get sink => _s;
  @override
  Future<void> get done => _s.done.then((_) {});
  @override
  Future<void> close() async {
    await _s.close();
  }

  @override
  void destroy() => _s.destroy();
}

class _Reader {
  final List<int> _buf = [];
  Completer<void>? _wait;
  bool _done = false;
  void Function(List<int>)? _forward;
  void Function()? _onDone;

  _Reader(Stream<Uint8List> s) {
    s.listen((d) {
      if (_forward != null) {
        _forward!(d);
        return;
      }
      _buf.addAll(d);
      _wake();
    }, onDone: _finish, onError: (_) => _finish(), cancelOnError: true);
  }

  void _finish() {
    _done = true;
    _wake();
    _onDone?.call();
  }

  void _wake() {
    final w = _wait;
    _wait = null;
    if (w != null && !w.isCompleted) w.complete();
  }

  Future<List<int>> read(int n) async {
    while (_buf.length < n) {
      if (_done) throw 'closed';
      _wait = Completer<void>();
      await _wait!.future;
    }
    final out = _buf.sublist(0, n);
    _buf.removeRange(0, n);
    return out;
  }

  void startForward(void Function(List<int>) f, void Function() onDone) {
    _onDone = onDone;
    if (_buf.isNotEmpty) {
      f(List<int>.from(_buf));
      _buf.clear();
    }
    _forward = f;
    if (_done) onDone();
  }
}

class SshTunnel {
  SSHClient? _client;
  ServerSocket? _server;
  final Set<Socket> _conns = {};
  void Function()? onDrop;
  int reqTotal = 0,
      fwOk = 0,
      fwFail = 0,
      udpAssoc = 0,
      udpOther = 0,
      dnsReq = 0,
      dnsOk = 0,
      bytesUp = 0,
      bytesDown = 0;
  int accepted = 0, hsFail = 0;
  String lastFwError = '', testTcp = '-', testDns = '-';
  String lastHsError = '', lastMethods = '';

  String _short(Object e) {
    final t = e.toString().replaceAll('\n', ' ');
    return t.length > 120 ? t.substring(0, 120) : t;
  }

  Future<String> _tcpTest() async {
    try {
      final dynamic fw = await _client!
          .forwardLocal('1.1.1.1', 80)
          .timeout(const Duration(seconds: 8));
      final c = Completer<String>();
      final buf = <int>[];
      fw.stream.listen((d) {
        buf.addAll(d as List<int>);
        if (buf.length >= 5 && !c.isCompleted) {
          c.complete(String.fromCharCodes(buf.take(12)));
        }
      }, onDone: () {
        if (!c.isCompleted) c.complete('أُغلق الاتصال');
      }, onError: (_) {
        if (!c.isCompleted) c.complete('خطأ في القناة');
      });
      fw.sink.add(utf8.encode(
          'HEAD / HTTP/1.1\r\nHost: 1.1.1.1\r\nConnection: close\r\n\r\n'));
      final r = await c.future.timeout(const Duration(seconds: 8));
      try {
        fw.sink.close();
      } catch (_) {}
      return r.startsWith('HTTP/') ? 'ok' : 'رد غير متوقع: $r';
    } catch (e) {
      return 'فشل: ${_short(e)}';
    }
  }

  Future<String> _dnsTest() async {
    try {
      final dynamic fw = await _client!
          .forwardLocal('8.8.8.8', 53)
          .timeout(const Duration(seconds: 8));
      final q = <int>[
        0x12, 0x34, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0, //
        7, ...'example'.codeUnits, 3, ...'com'.codeUnits, 0, 0, 1, 0, 1
      ];
      fw.sink.add([(q.length >> 8) & 255, q.length & 255, ...q]);
      final buf = <int>[];
      final c = Completer<String>();
      fw.stream.listen((d) {
        buf.addAll(d as List<int>);
        if (buf.length >= 12 && !c.isCompleted) {
          final rcode = buf[5] & 15;
          final an = (buf[8] << 8) | buf[9];
          c.complete(rcode == 0 && an > 0
              ? 'ok'
              : 'رد غير متوقع (rcode=$rcode, answers=$an)');
        }
      }, onDone: () {
        if (!c.isCompleted) c.complete('أُغلق الاتصال');
      }, onError: (_) {
        if (!c.isCompleted) c.complete('خطأ في القناة');
      });
      final r = await c.future.timeout(const Duration(seconds: 8));
      try {
        fw.sink.close();
      } catch (_) {}
      return r;
    } catch (e) {
      return 'فشل: ${_short(e)}';
    }
  }

  String report() => 'اختبار النفق بعد تسجيل الدخول:\n'
      '  TCP عبر SSH: $testTcp\n'
      '  DNS عبر SSH: $testDns\n'
      'عدّادات الاستخدام:\n'
      '  اتصالات SOCKS المقبولة: $accepted | فشل مصافحة: $hsFail\n'
      '  آخر خطأ مصافحة: ${lastHsError.isEmpty ? '-' : lastHsError} | طرق المصادقة: ${lastMethods.isEmpty ? '-' : lastMethods}\n'
      '  طلبات SOCKS: $reqTotal (نجح $fwOk / فشل $fwFail)\n'
      '  آخر خطأ توجيه: ${lastFwError.isEmpty ? '-' : lastFwError}\n'
      '  UDP: ارتباطات $udpAssoc | DNS $dnsOk/$dnsReq | مُسقَط $udpOther\n'
      '  بايتات: ↑$bytesUp ↓$bytesDown';

  Future<int> start(Map<String, dynamic> c) async {
    await stop();
    reqTotal = fwOk = fwFail = udpAssoc = udpOther = dnsReq = dnsOk = 0;
    bytesUp = bytesDown = 0;
    accepted = hsFail = 0;
    lastHsError = lastMethods = '';
    lastFwError = '';
    testTcp = testDns = '-';
    final host = '${c['host'] ?? ''}'.trim();
    final port = int.tryParse('${c['port']}') ?? 22;
    if (host.isEmpty) throw 'عنوان الخادم فارغ';
    final PayloadSocket sock;
    try {
      sock = await PayloadSocket.open(
          host: host,
          port: port,
          payload: '${c['payload'] ?? ''}',
          proxyHost: '${c['proxyHost'] ?? ''}'.trim(),
          proxyPort: int.tryParse('${c['proxyPort']}') ?? 0,
          tls: c['tls'] == true,
          sni: '${c['sni'] ?? ''}'.trim());
    } catch (e) {
      throw e is String ? e : 'تعذّر الوصول إلى الخادم';
    }
    final client = SSHClient(sock,
        username: '${c['user'] ?? ''}',
        onPasswordRequest: () => '${c['pass'] ?? ''}');
    try {
      await client.authenticated.timeout(const Duration(seconds: 25));
    } catch (e) {
      client.close();
      final t = e.runtimeType.toString();
      var m = e.toString().replaceAll('\n', ' ');
      if (m.length > 140) m = m.substring(0, 140);
      final seen = String.fromCharCodes(
          sock.first.map((b) => b >= 32 && b < 127 ? b : 46));
      final got = seen.isEmpty ? 'لم يصل أي شيء' : '"$seen"';
      if (t.contains('AuthFail') || t.contains('AuthAbort')) {
        throw 'رفض الخادم المستخدم أو كلمة المرور [$t]\nأول ما وصل: $got';
      }
      if (t.contains('Timeout')) {
        throw 'انتهت مهلة SSH (الخادم لم يكمل المصافحة)\nأول ما وصل: $got';
      }
      throw 'فشل SSH [$t] $m\nأول ما وصل: $got';
    }
    _client = client;
    client.done.then((_) {
      if (identical(_client, client)) onDrop?.call();
    }, onError: (_) {
      if (identical(_client, client)) onDrop?.call();
    });
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_handle, onError: (_) {});
    final tr = await Future.wait([_tcpTest(), _dnsTest()]);
    testTcp = tr[0];
    testDns = tr[1];
    return server.port;
  }

  Future<void> stop() async {
    final cl = _client;
    _client = null;
    for (final s in _conns.toList()) {
      s.destroy();
    }
    _conns.clear();
    try {
      await _server?.close();
    } catch (_) {}
    _server = null;
    try {
      cl?.close();
    } catch (_) {}
  }

  Future<dynamic> _open(String host, int port) async {
    try {
      final c = _client;
      if (c == null) {
        lastFwError = 'لا يوجد اتصال SSH';
        return null;
      }
      return await c.forwardLocal(host, port);
    } catch (e) {
      lastFwError = _short(e);
      return null;
    }
  }

  Future<void> _handle(Socket s) async {
    _conns.add(s);
    s.done.catchError((_) {}).whenComplete(() => _conns.remove(s));
    final r = _Reader(s);
    accepted++;
    try {
      final h = await r.read(2);
      if (h[0] != 5) throw 'ver ${h[0]}';
      final methods = await r.read(h[1]);
      lastMethods = methods.join(',');
      if (methods.contains(0)) {
        s.add([5, 0]);
      } else if (methods.contains(2)) {
        // العميل يطلب اسم مستخدم وكلمة مرور (RFC 1929): نقبل أي قيمة
        s.add([5, 2]);
        final ah = await r.read(2);
        await r.read(ah[1]);
        final pl = (await r.read(1))[0];
        await r.read(pl);
        s.add([1, 0]);
      } else {
        s.add([5, 255]);
        throw 'no auth method';
      }
      final q = await r.read(4);
      String host;
      final atyp = q[3];
      if (atyp == 1) {
        host = (await r.read(4)).join('.');
      } else if (atyp == 3) {
        final l = (await r.read(1))[0];
        host = utf8.decode(await r.read(l), allowMalformed: true);
      } else if (atyp == 4) {
        host = InternetAddress.fromRawAddress(
                Uint8List.fromList(await r.read(16)))
            .address;
      } else {
        throw 'atyp';
      }
      final pb = await r.read(2);
      final port = (pb[0] << 8) | pb[1];
      if (q[1] == 3) {
        await _udp(s, r);
        return;
      }
      if (q[1] != 1) {
        s.add([5, 7, 0, 1, 0, 0, 0, 0, 0, 0]);
        throw 'cmd';
      }
      reqTotal++;
      final dynamic fw = await _open(host, port);
      if (fw == null) {
        fwFail++;
        s.add([5, 5, 0, 1, 0, 0, 0, 0, 0, 0]);
        throw 'refused';
      }
      fwOk++;
      s.add([5, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
      fw.stream.listen((d) {
        try {
          final List<int> dd = d;
          bytesDown += dd.length;
          s.add(dd);
        } catch (_) {}
      }, onDone: () {
        try {
          s.close();
        } catch (_) {}
      }, onError: (_) => s.destroy(), cancelOnError: true);
      r.startForward((d) {
        try {
          bytesUp += d.length;
          fw.sink.add(d);
        } catch (_) {}
      }, () {
        try {
          fw.sink.close();
        } catch (_) {}
      });
    } catch (e) {
      if (e != 'refused') {
        hsFail++;
        lastHsError = _short(e);
      }
      s.destroy();
    }
  }

  Future<void> _udp(Socket s, _Reader r) async {
    udpAssoc++;
    final u = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    s.add([5, 0, 0, 1, 127, 0, 0, 1, (u.port >> 8) & 255, u.port & 255]);
    u.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      final d = u.receive();
      if (d != null) _dns(u, d);
    });
    r.startForward((_) {}, () => u.close());
  }

  // UDP عبر SOCKS: ندعم طلبات DNS فقط (تُحوَّل إلى DNS عبر TCP داخل نفق SSH)
  Future<void> _dns(RawDatagramSocket u, Datagram d) async {
    final b = d.data;
    if (b.length < 10) return;
    int off;
    String host;
    final atyp = b[3];
    if (atyp == 1) {
      host = b.sublist(4, 8).join('.');
      off = 8;
    } else if (atyp == 3) {
      final l = b[4];
      if (b.length < 5 + l + 2) return;
      host = utf8.decode(b.sublist(5, 5 + l), allowMalformed: true);
      off = 5 + l;
    } else if (atyp == 4) {
      if (b.length < 22) return;
      host = InternetAddress.fromRawAddress(
              Uint8List.fromList(b.sublist(4, 20)))
          .address;
      off = 20;
    } else {
      return;
    }
    if (b.length < off + 2 || b[2] != 0) return;
    final port = (b[off] << 8) | b[off + 1];
    if (port != 53) {
      udpOther++;
      return;
    }
    dnsReq++;
    final q = b.sublist(off + 2);
    final dynamic fw = await _open(host, 53);
    if (fw == null) return;
    try {
      fw.sink.add([(q.length >> 8) & 255, q.length & 255, ...q]);
      final buf = <int>[];
      final done = Completer<List<int>>();
      fw.stream.listen((c) {
        buf.addAll(c as List<int>);
        if (buf.length >= 2) {
          final len = (buf[0] << 8) | buf[1];
          if (buf.length >= 2 + len && !done.isCompleted) {
            done.complete(buf.sublist(2, 2 + len));
          }
        }
      }, onDone: () {
        if (!done.isCompleted) done.completeError('closed');
      }, onError: (_) {
        if (!done.isCompleted) done.completeError('err');
      });
      final resp = await done.future.timeout(const Duration(seconds: 6));
      u.send([...b.sublist(0, off + 2), ...resp], d.address, d.port);
      dnsOk++;
      fw.sink.close();
    } catch (_) {}
  }
}

class SshPage extends StatefulWidget {
  final Server? server;
  const SshPage({super.key, this.server});
  @override
  State<SshPage> createState() => _SshPageState();
}

class _SshPageState extends State<SshPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final host = TextEditingController();
  final port = TextEditingController(text: '22');
  final user = TextEditingController();
  final pass = TextEditingController();
  final payload = TextEditingController();
  final proxyHost = TextEditingController();
  final proxyPort = TextEditingController();
  final sni = TextEditingController();
  bool showPass = false;
  bool tls = false;

  @override
  void initState() {
    super.initState();
    final s = widget.server;
    if (s != null) {
      final c = s.sshCfg;
      name.text = s.name;
      host.text = '${c['host'] ?? ''}';
      port.text = '${c['port'] ?? 22}';
      user.text = '${c['user'] ?? ''}';
      pass.text = '${c['pass'] ?? ''}';
      payload.text = '${c['payload'] ?? ''}';
      proxyHost.text = '${c['proxyHost'] ?? ''}';
      tls = c['tls'] == true;
      sni.text = '${c['sni'] ?? ''}';
      final pp = c['proxyPort'];
      proxyPort.text = (pp == null || pp == 0) ? '' : '$pp';
    }
  }

  String? req(String? v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null;
  String? portCheck(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 1 || n > 65535) ? 'منفذ غير صالح' : null;
  }

  String? optPort(String? v) {
    final t = (v ?? '').trim();
    return t.isEmpty ? null : portCheck(t);
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final cfg = jsonEncode({
      'host': host.text.trim(),
      'port': int.tryParse(port.text.trim()) ?? 22,
      'user': user.text.trim(),
      'pass': pass.text,
      'payload': payload.text,
      'proxyHost': proxyHost.text.trim(),
      'proxyPort': int.tryParse(proxyPort.text.trim()) ?? 0,
      'tls': tls,
      'sni': sni.text.trim(),
    });
    Navigator.pop(context, Server(name.text.trim(), cfg, 'ssh'));
  }

  Widget tf(TextEditingController c, String label,
      {String? Function(String?)? v,
      TextInputType? type,
      bool ltr = true,
      bool obscure = false,
      int lines = 1,
      Widget? suffix,
      String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        obscureText: obscure,
        minLines: lines,
        maxLines: obscure ? 1 : (lines > 1 ? lines + 3 : 1),
        textDirection: ltr ? TextDirection.ltr : null,
        validator: v,
        decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            suffixIcon: suffix,
            alignLabelWithHint: lines > 1,
            border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SSH + Payload')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          tf(name, 'اسم السيرفر', v: req, ltr: false),
          tf(host, 'عنوان الخادم (Host / IP)', v: req),
          tf(port, 'منفذ SSH', v: portCheck, type: TextInputType.number),
          tf(user, 'اسم المستخدم', v: req),
          tf(pass, 'كلمة المرور',
              obscure: !showPass,
              suffix: IconButton(
                  icon: Icon(showPass ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => showPass = !showPass))),
          const Divider(height: 28),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('TLS / SSL'),
            subtitle: const Text('تغليف الاتصال بـ TLS (يُطبَّق على أول اتصال)'),
            value: tls,
            onChanged: (v) => setState(() => tls = v),
          ),
          if (tls)
            tf(sni, 'SNI (اختياري)', hint: 'مثال: www.example.com'),
          tf(payload, 'Payload (اختياري)',
              lines: 4,
              hint: 'GET / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf][crlf]'),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => payload.text =
                  'GET / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf][crlf]',
              icon: const Icon(Icons.auto_fix_high, size: 18),
              label: const Text('إدراج مثال'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
                'الرموز المدعومة: [crlf] [cr] [lf] [host] [port] [host_port] [sni] [split]',
                style: TextStyle(fontSize: 12, color: Colors.white54)),
          ),
          tf(proxyHost, 'بروكسي HTTP (اختياري)'),
          tf(proxyPort, 'منفذ البروكسي',
              v: optPort, type: TextInputType.number),
          const SizedBox(height: 4),
          FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ')),
        ]),
      ),
    );
  }
}


class OvPage extends StatefulWidget {
  final Server? server;
  const OvPage({super.key, this.server});
  @override
  State<OvPage> createState() => _OvPageState();
}

class _OvPageState extends State<OvPage> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final cfg = TextEditingController();
  final user = TextEditingController();
  final pass = TextEditingController();

  @override
  void initState() {
    super.initState();
    final s = widget.server;
    if (s != null) {
      name.text = s.name;
      cfg.text = s.config;
      final c = s.extra.split('\n');
      user.text = c.isNotEmpty ? c[0] : '';
      pass.text = c.length > 1 ? c[1] : '';
    }
  }

  Future<void> paste() async {
    final d = await Clipboard.getData(Clipboard.kTextPlain);
    if (d?.text != null) setState(() => cfg.text = d!.text!);
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(
        context,
        Server(name.text.trim(), cfg.text.trim(), 'ovpn', false,
            '${user.text.trim()}\n${pass.text}'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OpenVPN')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: name,
            decoration: const InputDecoration(
                labelText: 'اسم السيرفر', border: OutlineInputBorder()),
            validator: (v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: cfg,
            minLines: 8,
            maxLines: 14,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
                labelText: 'محتوى ملف .ovpn',
                alignLabelWithHint: true,
                border: OutlineInputBorder()),
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return 'مطلوب';
              if (!RegExp(r'^\s*remote\s+\S+', multiLine: true).hasMatch(t)) {
                return 'ملف OpenVPN غير صالح (لا يحتوي على remote)';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
                onPressed: paste,
                icon: const Icon(Icons.paste),
                label: const Text('لصق من الحافظة')),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: user,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
                labelText: 'اسم المستخدم (اختياري)',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: pass,
            obscureText: true,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
                labelText: 'كلمة المرور (اختياري)',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ')),
        ]),
      ),
    );
  }
}


class SshWsPage extends StatefulWidget {
  final Server? server;
  const SshWsPage({super.key, this.server});
  @override
  State<SshWsPage> createState() => _SshWsPageState();
}

class _SshWsPageState extends State<SshWsPage> {
  static const tlsPorts = {443, 8443, 2053, 2083, 2087, 2096};
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final addr = TextEditingController();
  final wsHost = TextEditingController();
  final path = TextEditingController(text: '/');
  final port = TextEditingController(text: '443');
  final sni = TextEditingController();
  final user = TextEditingController();
  final pass = TextEditingController();
  bool tls = true;
  bool showPass = false;

  @override
  void initState() {
    super.initState();
    final s = widget.server;
    if (s != null) {
      final c = s.sshCfg;
      name.text = s.name;
      addr.text = '${c['host'] ?? ''}';
      wsHost.text = '${c['wsHost'] ?? ''}';
      path.text = '${c['wsPath'] ?? '/'}';
      port.text = '${c['port'] ?? 443}';
      sni.text = '${c['wsSni'] ?? ''}';
      user.text = '${c['user'] ?? ''}';
      pass.text = '${c['pass'] ?? ''}';
      tls = c['tls'] == true;
    }
  }

  void pickPort(int p) {
    setState(() {
      port.text = '$p';
      tls = tlsPorts.contains(p);
    });
  }

  String? req(String? v) => (v ?? '').trim().isEmpty ? 'مطلوب' : null;
  String? portCheck(String? v) {
    final n = int.tryParse((v ?? '').trim());
    return (n == null || n < 1 || n > 65535) ? 'منفذ غير صالح' : null;
  }

  void save() {
    if (!formKey.currentState!.validate()) return;
    final address = addr.text.trim();
    final hostHeader = wsHost.text.trim().isEmpty ? address : wsHost.text.trim();
    var p = path.text.trim();
    if (p.isEmpty) p = '/';
    if (!p.startsWith('/')) p = '/$p';
    final payload =
        'GET $p HTTP/1.1[crlf]Host: $hostHeader[crlf]Upgrade: websocket[crlf]Connection: Upgrade[crlf]Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==[crlf]Sec-WebSocket-Version: 13[crlf][crlf]';
    final cfg = jsonEncode({
      'host': address,
      'port': int.tryParse(port.text.trim()) ?? 443,
      'user': user.text.trim(),
      'pass': pass.text,
      'payload': payload,
      'proxyHost': '',
      'proxyPort': 0,
      'tls': tls,
      'sni': tls ? (sni.text.trim().isEmpty ? hostHeader : sni.text.trim()) : '',
      'ws': true,
      'wsHost': wsHost.text.trim(),
      'wsPath': p,
      'wsSni': sni.text.trim(),
    });
    Navigator.pop(context, Server(name.text.trim(), cfg, 'ssh'));
  }

  Widget tf(TextEditingController c, String label,
      {String? Function(String?)? v,
      TextInputType? type,
      bool ltr = true,
      bool obscure = false,
      Widget? suffix,
      String? hint,
      String? helper,
      void Function(String)? onChanged}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        obscureText: obscure,
        textDirection: ltr ? TextDirection.ltr : null,
        validator: v,
        onChanged: onChanged,
        decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            helperText: helper,
            suffixIcon: suffix,
            border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cur = int.tryParse(port.text.trim());
    return Scaffold(
      appBar: AppBar(title: const Text('SSH WebSocket + TLS')),
      body: Form(
        key: formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          tf(name, 'اسم السيرفر', v: req, ltr: false),
          tf(addr, 'عنوان الاتصال (Domain أو IP لـ Cloudflare)', v: req),
          tf(wsHost, 'Host / النطاق في الطلب (اختياري)',
              helper: 'إن تُرك فارغًا يُستعمل عنوان الاتصال'),
          const Text('المنفذ',
              style: TextStyle(fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final p in [80, 8080, 443])
              ChoiceChip(
                label: Text('$p'),
                selected: cur == p,
                onSelected: (_) => pickPort(p),
              ),
          ]),
          const SizedBox(height: 10),
          tf(port, 'منفذ آخر', v: portCheck, type: TextInputType.number,
              onChanged: (t) {
            final n = int.tryParse(t.trim());
            setState(() {
              if (n != null) tls = tlsPorts.contains(n);
            });
          }),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('TLS / SSL'),
            subtitle: const Text('443 مع TLS • 80 و8080 بدون TLS'),
            value: tls,
            onChanged: (v) => setState(() => tls = v),
          ),
          if (tls)
            tf(sni, 'SNI (اختياري)',
                helper: 'إن تُرك فارغًا يُستعمل Host'),
          tf(path, 'مسار WebSocket', hint: '/'),
          const Divider(height: 24),
          tf(user, 'اسم المستخدم (SSH)', v: req),
          tf(pass, 'كلمة المرور',
              obscure: !showPass,
              suffix: IconButton(
                  icon: Icon(showPass ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => showPass = !showPass))),
          const SizedBox(height: 4),
          FilledButton.icon(
              onPressed: save,
              icon: const Icon(Icons.save),
              label: const Text('حفظ')),
        ]),
      ),
    );
  }
}
